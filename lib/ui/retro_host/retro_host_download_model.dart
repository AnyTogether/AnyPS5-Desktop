import 'dart:async';
import 'dart:io';

import '../../core/audio/tones.dart';
import '../../core/retro_host/retro_host_install.dart';
import '../../core/retro_host/retro_host_release.dart';
import '../../core/retro_host/retro_host_store.dart';
import '../../core/toolkit_download.dart';
import '../app_model.dart';
import '../components.dart';
import '../strings.dart';
import 'retro_host_core_download_model.dart';

/// The PS1 emulator host as a managed download, as ffmpeg is: Settings › Emulators offers it from
/// the host repository's signed releases, the player presses to download or update it, and it is
/// checked on download and before every game ([RetroHostStore]). The PS2 and PS3 emulators are
/// downloads of their own from the same release ([cores]). Each can be set up first, or alone, and
/// the player never has to know that they share a host. A debug build that runs the
/// host `ANYPS5_RETRO_HOST` names offers none.
class RetroHostDownloadModel {
  RetroHostDownloadModel(this.app)
    : store = RetroHostStore(app.paths.retroHost, keys: app.services.retroHostReleases?.signingKeys) {
    _look();
    // Before this was kept, a host here was always the PS1 emulator's: PS2 was added to it.
    app.preferences.retroHostPs1SetUp ??= app.preferences.retroHostPs1 || _installed != null;
  }

  /// Whether the PS1 emulator is set up ([Preferences.retroHostPs1SetUp]) and its host here.
  bool get ps1SetUp => _installed != null && app.preferences.retroHostPs1SetUp == true;

  final AppModel app;
  final RetroHostStore store;

  /// The PS2 emulator, LRPS2, added beside the installed host from its release.
  late final ps2 = RetroHostCoreDownloadModel(this, RetroHostCorePackage.lrps2);

  /// The PS3 emulator, parallel-ps3, added in the same way.
  late final ps3 = RetroHostCoreDownloadModel(this, RetroHostCorePackage.ps3);

  /// The core packages' downloads, in the order Settings › Emulators lists them.
  late final cores = [ps2, ps3];

  /// A core package is being downloaded or removed: nothing else changes the host's folder.
  bool get coreBusy => cores.any((core) => core.busy);

  /// The installed host to start, as [RetroHostStore.installed] last found it; checked before each
  /// start all the same.
  RetroHostInstall? get installed => _installed;
  RetroHostInstall? _installed;

  /// The installed host's version, for its rows.
  RetroHostVersion? get version => _version;
  RetroHostVersion? _version;

  /// The core packages added beside the installed host, and those its release has, as the last
  /// look found them ([RetroHostStore.installedCores], [RetroHostStore.offeredCores]).
  Set<RetroHostCorePackage> get installedCores => _installedCores;
  Set<RetroHostCorePackage> _installedCores = const {};
  Set<RetroHostCorePackage> get offeredCores => _offeredCores;
  Set<RetroHostCorePackage> _offeredCores = const {};

  /// Reads the installed host from disk: when the model is made, and again only when its folder
  /// may have changed (a new host put in place, a core package added or removed, or the installed
  /// one failing its check), not on every play or Settings row.
  void _look() {
    _installed = store.installed();
    _version = _installed == null ? null : store.version;
    _installedCores = _installed == null ? const {} : store.installedCores;
    _offeredCores = _installed == null ? const {} : store.offeredCores;
  }

  /// [_look] once the model is made: where the host gained or lost LRPS2, the library is scanned
  /// again, as it lists PS2 cue sheets only while the host plays PS2 discs.
  void lookAgain() {
    final ps2 = _installed?.ps2Core != null;
    _look();
    if ((_installed?.ps2Core != null) != ps2) app.rescan();
  }

  /// The last look found no signed host release yet.
  bool notYet = false;

  /// Why the last download failed; a sentence, or null.
  String? error;

  /// Why the installed host failed its check before a start, until it is downloaded again.
  String? broken;

  ToolkitProgress? progress;
  DownloadCancel? _cancel;
  bool get downloading => _cancel != null;

  /// The new host is being put in place of the old, or a core package is being added or removed:
  /// no host may start until it is.
  bool installing = false;

  /// The checked files are being written over the old host's: past the point of stopping, so the
  /// row no longer offers it ([cancel] does nothing).
  bool placing = false;

  int _starts = 0;

  /// A start of a game in the host holds the installed host from its checks until its play is set
  /// ([releaseStart]), so a download does not put a new host in place meanwhile: it refuses, as for
  /// a game playing. False, and nothing held, while a new host is being put in place.
  bool holdForStart() {
    if (installing) return false;
    _starts++;
    return true;
  }

  /// The start [holdForStart] held has its play, or did not start.
  void releaseStart() {
    assert(_starts > 0);
    _starts--;
  }

  /// Whether this launcher can download a host: it has the releases to read and a system the host
  /// is released for.
  bool get offered => app.services.retroHostReleases != null && store.system != null;

  /// The installed host failed its check before a start: [reason] says how. Its row then offers it
  /// again.
  void failedCheck(String reason) {
    broken = reason;
    lookAgain();
    app.refresh();
  }

  /// The package of the emulator the download under way is for, whose row shows it; null for PS1.
  RetroHostCoreDownloadModel? get asking => _asking;
  RetroHostCoreDownloadModel? _asking;

  /// Sets up the PS1 emulator: the host downloaded, or, where the PS2 emulator's setup already
  /// brought it, PS1 games only turned on.
  Future<void> setUp() async {
    if (installed == null || broken != null) return download(turnOn: true);
    app.setRetroHostPs1(true);
    app.sounds.play(Cue.unlocked);
    app.show(T.format('retroHostReady', ['$version']));
  }

  /// Downloads the newest signed host, or a newer one than the installed host, checks it and puts
  /// it in place, with the packages added before. Runs only when the player pressed for it; said
  /// to the player however it ends. It is the PS1 emulator's, which a first host turns on, or, with
  /// [asking], that package's: added in the same step, turned on, and spoken of instead of PS1. With [turnOn] the emulator is
  /// turned on even where its files were there before, as when a damaged one is set up again.
  Future<void> download({RetroHostCoreDownloadModel? asking, bool turnOn = false}) async {
    if (downloading || coreBusy || _closed) return;
    final source = app.services.retroHostReleases;
    if (source == null || store.system == null) return;
    if (hostInUse) {
      app.show(T.text('retroHostDownloadCloseGame'));
      return;
    }
    final cancel = DownloadCancel();
    _cancel = cancel;
    _asking = asking;
    final words = asking?.words ?? 'retroHost';
    void failed(String? reason, {bool notYet = false}) {
      if (asking == null) {
        error = reason;
        this.notYet = notYet;
      } else {
        asking
          ..error = reason
          ..notYet = notYet;
      }
    }

    failed(null);
    progress = const ToolkitProgress(ToolkitPhase.download, 0, 0);
    app.refresh();
    final before = store.version;
    final had = store.installedCores;
    final adding = asking != null && !had.contains(asking.core);
    final wanted = {...had, if (asking != null) asking.core};
    var shown = -1;
    try {
      final release = RetroHostStore.newest(await source.all());
      final offered = release == null ? null : RetroHostVersion.tryParse(release.version);
      // A newer release without an emulator added here is not taken: it would remove it.
      final losesCore =
          release != null &&
          offered != null &&
          [ps2, ps3].any((package) => had.contains(package.core) && !package.isIn(release, offered));
      if (!adding &&
          before != null &&
          broken == null &&
          offered != null &&
          (offered.compareTo(before) <= 0 || losesCore) &&
          await _installedPassesCheck()) {
        app.show(T.format('${words}UpToDate', ['$before']));
        return;
      }
      if (adding && release != null && offered != null && !asking.isIn(release, offered)) {
        throw ToolkitFailure(ToolkitFailureKind.notAvailable, '${release.tag} has no ${asking.core.name}');
      }
      final download = await store.fetch(
        release,
        cores: wanted,
        cancel: cancel,
        onProgress: (next) {
          progress = next;
          final step = (next.fraction * 200).floor();
          if (step != shown) {
            shown = step;
            app.refresh();
          }
        },
      );
      if (_closed) return;
      progress = const ToolkitProgress(ToolkitPhase.unpack, 1, 1);
      installing = true;
      app.refresh();
      if (hostInUse) throw ToolkitFailure(ToolkitFailureKind.badLayout, T.text('retroHostDownloadCloseGame'));
      await app.stopKeptRetroHost();
      if (hostInUse) throw ToolkitFailure(ToolkitFailureKind.badLayout, T.text('retroHostDownloadCloseGame'));
      if (_closed) return;
      if (cancel.cancelled) throw ToolkitFailure(ToolkitFailureKind.cancelled, 'the download was stopped');
      placing = true;
      app.refresh();
      final RetroHostVersion version;
      try {
        version = await store.putInPlace(download, cores: wanted);
      } finally {
        lookAgain();
      }
      broken = null;
      if (asking == null) {
        if (before == null || turnOn) app.setRetroHostPs1(true);
      } else if (adding || turnOn) {
        asking.enable();
      }
      app.sounds.play(Cue.unlocked);
      final kept = store.installedCores;
      final dropped = [
        for (final core in cores)
          if (had.contains(core.core) && !kept.contains(core.core)) core.droppedText,
      ];
      app.show(dropped.isEmpty ? T.format('${words}Ready', ['$version']) : dropped.join(' '));
    } on FileSystemException catch (failure) {
      final reason = failure.osError?.message ?? failure.message;
      failed(reason);
      app.show(T.format('${words}DownloadFailed', [reason]));
    } on ToolkitFailure catch (failure) {
      switch (failure.kind) {
        case ToolkitFailureKind.cancelled:
          break;
        case ToolkitFailureKind.notAvailable:
          failed(null, notYet: true);
          app.show(T.text('${words}NotYet'));
        default:
          failed(failure.message);
          app.show(T.format('${words}DownloadFailed', [failure.message]));
      }
    } finally {
      installing = false;
      placing = false;
      _cancel = null;
      _asking = null;
      progress = null;
      app.refresh();
    }
  }

  /// Removes the PS1 emulator: PS1 games no longer play in it, and the host goes too unless the
  /// PS2 emulator runs on it. The PS1 BIOS, memory cards and save states stay.
  Future<void> remove() async {
    if (installed == null || downloading || installing || coreBusy || _closed) return;
    if (hostInUse) {
      app.show(T.text('retroHostDownloadCloseGame'));
      return;
    }
    installing = true;
    app.refresh();
    try {
      await app.stopKeptRetroHost();
      if (hostInUse) throw ToolkitFailure(ToolkitFailureKind.badLayout, T.text('retroHostDownloadCloseGame'));
      if (installedCores.isEmpty) store.remove();
      broken = null;
      app.forgetRetroHostPs1();
      app.show(T.text('retroHostRemoved'));
    } on ToolkitFailure catch (failure) {
      app.show(T.format('retroHostRemoveFailed', [failure.message]));
    } finally {
      installing = false;
      lookAgain();
      app
        ..fitPanelFocus()
        ..refresh();
    }
  }

  /// Whether the installed host is there whole and passes the checks before a start; only then
  /// is a release of the same version not downloaded again.
  Future<bool> _installedPassesCheck() async {
    if (store.installed() == null) return false;
    try {
      (await store.check()).release();
      return true;
    } on RetroHostReleaseFailure {
      return false;
    }
  }

  /// Stops the download; what came is kept, to carry on next time. Once the new host is being put
  /// in place it runs to the end.
  void cancel() {
    if (!placing) _cancel?.cancel();
  }

  /// The launcher is going ([close]).
  bool get closed => _closed;
  bool _closed = false;

  /// The launcher goes: a download stops, and one already fetched is not put in place, since the
  /// hosts the launcher shuts down as it goes may not have exited yet.
  void close() {
    _closed = true;
    cancel();
    for (final core in cores) {
      core.cancel();
    }
  }

  /// A game plays in a host, or one is starting.
  bool get hostInUse => _starts > 0 || app.retroPlay != null;

  /// The PS1 page's first row: one press to set the emulator up, then how it goes; once set up
  /// ([setUpBefore]: not only brought by the PS2 emulator's setup), its version, and a press looks for a newer
  /// one. Nothing where no host can be downloaded, or the unchecked host `ANYPS5_RETRO_HOST` names
  /// is used (a debug or test build, `RetroHostBuild`).
  List<PanelRow> rows({required bool uncheckedHost, required bool setUpBefore}) {
    if (!offered || uncheckedHost) return const [];
    if (downloading && _asking == null) {
      return [
        retroDownloadProgressRow(
          id: 'retro-host-download',
          title: 'retroHostDownloading',
          progress: progress,
          placing: placing,
          cancel: cancel,
        ),
      ];
    }
    final ready = _version != null && broken == null && setUpBefore;
    final String detail;
    if (broken != null && setUpBefore) {
      detail = T.text('retroHostBrokenDetail');
    } else if (error != null) {
      detail = error!;
    } else if (notYet) {
      detail = T.text('retroHostNotYet');
    } else {
      detail = T.text(ready ? 'retroHostInstalledDetail' : 'retroHostDownloadDetail');
    }
    return [
      PanelRow(
        id: 'retro-host-download',
        title: ready ? T.format('retroHostInstalled', ['$_version']) : T.text('retroHostDownload'),
        detail: detail,
        kind: ActionRow(() => unawaited(ready ? download() : setUp())),
      ),
    ];
  }

  /// The row that removes the PS1 emulator, once it is set up and nothing changes the host.
  List<PanelRow> removeRows({required bool uncheckedHost, required bool setUpBefore}) {
    if (uncheckedHost || _installed == null || !setUpBefore || downloading || installing || coreBusy) return const [];
    return [
      PanelRow(
        id: 'retro-host-remove',
        title: T.text('retroHostRemove'),
        detail: T.text('retroHostRemoveDetail'),
        kind: ActionRow(() => unawaited(remove()), destructive: true),
      ),
    ];
  }
}

/// A Settings › Emulators row for an emulator download under way, the host's or a core package's:
/// [title] (a text with the percentage) and how far it is, pressed to stop it ([cancel]) until
/// its files are [placing], past the point of stopping.
PanelRow retroDownloadProgressRow({
  required String id,
  required String title,
  required ToolkitProgress? progress,
  required bool placing,
  required void Function() cancel,
}) => PanelRow(
  id: id,
  title: T.format(title, [((progress?.fraction ?? 0) * 100).floor()]),
  detail: placing
      ? T.text('retroHostChecking')
      : T.format('retroHostProgress', [
          switch (progress?.phase) {
            ToolkitPhase.download when (progress?.total ?? 0) > 0 => T.format('engineProgress', [
              byteText(progress!.received),
              byteText(progress.total),
            ]),
            ToolkitPhase.unpack || ToolkitPhase.finish => T.text('retroHostChecking'),
            _ => T.text('retroHostLooking'),
          },
        ]),
  kind: ActionRow(cancel),
);
