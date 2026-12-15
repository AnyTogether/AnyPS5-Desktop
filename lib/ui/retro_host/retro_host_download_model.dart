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
/// downloads of their own from the same release ([cores]), which move with the host. A debug build that runs the
/// host `ANYPS5_RETRO_HOST` names offers none.
class RetroHostDownloadModel {
  RetroHostDownloadModel(this.app)
    : store = RetroHostStore(app.paths.retroHost, keys: app.services.retroHostReleases?.signingKeys) {
    _look();
  }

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

  /// Downloads the newest signed host, or a newer one than the installed host, checks it and puts
  /// it in place. Runs only when the player pressed for it; said to the player however it ends.
  /// The first host installed turns on Run PS1 games in the separate host.
  Future<void> download() async {
    if (downloading || coreBusy || _closed) return;
    final source = app.services.retroHostReleases;
    if (source == null || store.system == null) return;
    if (hostInUse) {
      app.show(T.text('retroHostDownloadCloseGame'));
      return;
    }
    final cancel = DownloadCancel();
    _cancel = cancel;
    error = null;
    notYet = false;
    progress = const ToolkitProgress(ToolkitPhase.download, 0, 0);
    app.refresh();
    final before = store.version;
    final added = store.installedCores;
    var shown = -1;
    try {
      final release = RetroHostStore.newest(await source.all());
      final offered = release == null ? null : RetroHostVersion.tryParse(release.version);
      if (before != null &&
          broken == null &&
          offered != null &&
          offered.compareTo(before) <= 0 &&
          await _installedPassesCheck()) {
        app.show(T.format('retroHostUpToDate', ['$before']));
        return;
      }
      final download = await store.fetch(
        release,
        cores: added,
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
        version = await store.putInPlace(download, cores: added);
      } finally {
        lookAgain();
      }
      broken = null;
      if (before == null) app.setRetroHostPs1(true);
      app.sounds.play(Cue.unlocked);
      final kept = store.installedCores;
      final dropped = [
        for (final core in cores)
          if (added.contains(core.core) && !kept.contains(core.core)) core.droppedText(version),
      ];
      app.show(dropped.isEmpty ? T.format('retroHostReady', ['$version']) : dropped.join(' '));
    } on FileSystemException catch (failure) {
      error = failure.osError?.message ?? failure.message;
      app.show(T.format('retroHostDownloadFailed', [error!]));
    } on ToolkitFailure catch (failure) {
      switch (failure.kind) {
        case ToolkitFailureKind.cancelled:
          break;
        case ToolkitFailureKind.notAvailable:
          notYet = true;
          app.show(T.text('retroHostNotYet'));
        default:
          error = failure.message;
          app.show(T.format('retroHostDownloadFailed', [failure.message]));
      }
    } finally {
      installing = false;
      placing = false;
      _cancel = null;
      progress = null;
      app.refresh();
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

  /// Settings › Emulators' row for the download: one press to download the host, then how it
  /// goes; once installed, its version, and a press looks for a newer one. Nothing where no host
  /// can be downloaded, or the unchecked host `ANYPS5_RETRO_HOST` names is used (a debug or test
  /// build, `RetroHostBuild`).
  List<PanelRow> rows({required bool uncheckedHost}) {
    if (!offered || uncheckedHost) return const [];
    if (downloading) {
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
    final version = _version;
    final String detail;
    if (broken != null) {
      detail = T.text('retroHostBrokenDetail');
    } else if (error != null) {
      detail = error!;
    } else if (notYet) {
      detail = T.text('retroHostNotYet');
    } else {
      detail = T.text(version == null ? 'retroHostDownloadDetail' : 'retroHostInstalledDetail');
    }
    return [
      PanelRow(
        id: 'retro-host-download',
        title: version == null || broken != null
            ? T.text('retroHostDownload')
            : T.format('retroHostInstalled', ['$version']),
        detail: detail,
        kind: ActionRow(() => unawaited(download())),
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
