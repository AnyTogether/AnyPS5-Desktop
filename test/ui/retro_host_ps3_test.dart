import 'dart:async';
import 'dart:io';

import 'package:anyps5_desktop/core/game_library.dart';
import 'package:anyps5_desktop/core/retro_host/ps3_firmware.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_protocol.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_release.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_store.dart';
import 'package:anyps5_desktop/ui/app_model.dart';
import 'package:anyps5_desktop/ui/retro_host/retro_host_game.dart';
import 'package:anyps5_desktop/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fake_github.dart';
import '../support/ps1_launcher.dart';
import '../support/ps3_host_recording.dart';
import '../support/ps3_update.dart';
import '../support/retro_host_release_fixture.dart';
import 'retro_host/real_host_support.dart' show until;

/// PS3 discs in the emulator host, experimental (anyps5-retro-host docs/ps3.md): Settings ›
/// Emulators' PS3 rows, the player's own firmware, a PS3 game started with `start.console` `ps3` on
/// parallel-ps3, its missing firmware, its menu, and the signed release's PS3 package. The statuses
/// are from a host with the real core ([Ps3HostRecording]).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final recording = Ps3HostRecording.load();
  late Ps1Launcher launcher;
  tearDown(() => launcher.dispose());

  /// What the player picks when the launcher asks for a file.
  late Future<String?> Function(String label, List<String> extensions) pick;

  /// A launcher with parallel-ps3 beside its host, whose file picker is [pick].
  Ps1Launcher withPicker() => Ps1Launcher(ps3: true, pickFile: (label, extensions) => pick(label, extensions));

  PanelRow? row(String id) => launcher.emulatorPage(RetroPlatform.ps3).where((row) => row.id == id).firstOrNull;

  Future<void> startPs3(RetroStatus status) async {
    final playing = launcher.model.play(launcher.ps3Game);
    await until(() => launcher.opened.isNotEmpty, const Duration(seconds: 10));
    launcher.session.nextStatus = status;
    launcher.session.readyCompleter.complete();
    await playing;
    await pumpEventQueue();
  }

  File firmwareFile(AppModel model) => File(p.join(model.paths.retroPs3, Ps3Firmware.fileName));

  /// A file in the launcher's folder for the player to choose.
  String chosen(List<int> bytes) =>
      (File(p.join(launcher.folders.first.path, 'PS3UPDAT.PUP'))..writeAsBytesSync(bytes)).path;

  test('a host with no parallel-ps3 beside it shows no PS3 rows and plays no PS3 disc', () {
    launcher = Ps1Launcher(ps2: true);
    final model = launcher.model..setRetroHostPs3(true);
    expect(model.retroHostInstall!.ps3Core, isNull);
    expect(launcher.emulatorPage(RetroPlatform.ps3).map((row) => row.id), ['retro-ps3']);
    expect(model.playsInHost(RetroPlatform.ps3), isFalse);
  });

  test('with parallel-ps3 beside the host: off until turned on, then its firmware is asked for', () {
    launcher = Ps1Launcher(ps3: true);
    final model = launcher.model;
    expect(model.playsInHost(RetroPlatform.ps3), isFalse);
    expect((row('emulator-choice')!.kind as ChoiceRow).selected, 1);
    (row('emulator-choice')!.kind as ChoiceRow).set(0);
    expect(model.playsInHost(RetroPlatform.ps3), isTrue);
    expect(model.playsInHost(RetroPlatform.ps1), isFalse, reason: 'each console has its own setting');
    expect(Preferences.fromJson(model.preferences.toJson()).retroHostPs3, isTrue);
    expect(row('retro-host-ps3-firmware')!.detail, T.text('retroHostPs3FirmwareDetail'));
    expect(model.emulatorStatus(RetroPlatform.ps3), T.text('emulatorNeedsFirmware'));
  });

  test('the firmware row copies the file the player chooses, and refuses another file', () async {
    launcher = withPicker();
    final model = launcher.model..setRetroHostPs3(true);
    String? path;
    var asked = 0;
    pick = (label, extensions) async {
      asked++;
      expect(label, T.text('retroHostPs3Firmware'));
      expect(extensions, contains('PUP'));
      return path;
    };
    await model.ps3Firmware.choose();
    expect((asked, model.ps3Firmware.firmware.added), (1, false), reason: 'nothing chosen, nothing done');

    path = chosen([0, 1, 2]);
    await model.ps3Firmware.choose();
    expect(model.toast, T.text('retroHostPs3FirmwareWrong'));
    expect(model.ps3Firmware.firmware.added, isFalse);

    path = chosen(ps3UpdateStandIn());
    await model.ps3Firmware.choose();
    expect(model.toast, T.text('retroHostPs3FirmwareReady'));
    expect(firmwareFile(model).readAsBytesSync(), ps3UpdateStandIn());
    expect(row('retro-host-ps3-firmware')!.detail, T.text('retroHostPs3FirmwareAddedDetail'));
    expect(model.emulatorStatus(RetroPlatform.ps3), T.text('emulatorReady'));
  });

  test('no PS3 game starts while the firmware is being copied', () async {
    launcher = withPicker();
    final model = launcher.model..setRetroHostPs3(true);
    final path = chosen(ps3UpdateStandIn());
    pick = (label, extensions) async => path;
    final game = launcher.ps3Game;
    final said = <String?>[];
    void playWhileAdding() {
      if (!model.ps3Firmware.adding || said.isNotEmpty) return;
      said.add(null);
      unawaited(model.play(game));
      said.add(model.toast);
    }

    model.addListener(playWhileAdding);
    await model.ps3Firmware.choose();
    expect(said.last, T.text('retroHostPs3FirmwareAddingDetail'));
    expect(launcher.opened, isEmpty);
  });

  test('a PS3 disc starts on parallel-ps3 with console ps3, its own options and no save states', () async {
    launcher = Ps1Launcher(ps3: true);
    final model = launcher.model..setRetroHostPs3(true);
    model.preferences.retroHostOptions.addAll({
      'swanstation_Console_Region': 'NTSC-J',
      'pcsx2_fastboot': 'disabled',
      'rpcs3_language': 'french',
    });
    expect(model.stateOf(launcher.ps3Game), isA<Installed>(), reason: 'no RPCS3 needed');
    launcher.session.canSaveStates = true;
    await startPs3(recording.playingStatus());
    final core = launcher.opened.single.$1.ps3Core!;
    expect(launcher.play.core, core);
    expect(launcher.session.startArgs, {
      'console': RetroConsole.ps3,
      'core': core,
      'disc': p.normalize(launcher.ps3Disc!),
      'system': p.normalize(model.paths.retroSystem),
      'saves': p.normalize(model.paths.retroPs3Saves),
      'options': {'rpcs3_language': 'french'},
    });
    expect(launcher.play.host.phase, RetroHostGamePhase.playing);

    model.openRetroMenu();
    await pumpEventQueue();
    final ids = [for (final row in model.panelCategories().single.rows) row.id];
    expect(ids, containsAllInOrder(['resume', 'section-audio', 'section-console', 'section-advanced', 'closeGame']));
    expect(ids, isNot(contains('section-graphics')));
    expect(ids.where((id) => id.toLowerCase().contains('state')), isEmpty, reason: 'the host saves no PS3 state');
    expect(launcher.row('section-console').detail, T.text('retroMenuConsolePs3Detail'));
    (launcher.row('section-console').kind as ActionRow).run();
    expect(launcher.row('option-rpcs3_language').detail, T.text('retroMenuOptionRestartOnlyDetail'));
  });

  test('a missing firmware says so, and the options key asks for it and leaves it for the next start', () async {
    launcher = withPicker();
    final model = launcher.model..setRetroHostPs3(true);
    await startPs3(recording.lastStatus('ps3-no-firmware'));
    expect(launcher.play.problem, retroHostPs3FirmwareProblem);
    expect(T.text(launcher.play.problem!), contains(T.text('retroHostPs3Firmware')));
    final path = chosen(ps3UpdateStandIn());
    pick = (label, extensions) async => path;
    model.handle(Command.options);
    await until(() => model.toast == T.text('retroHostPs3FirmwareReady'), const Duration(seconds: 10));
    expect(firmwareFile(model).existsSync(), isTrue);
    expect(launcher.fixture.folders, isEmpty, reason: 'no BIOS folder opens for PS3');
    expect(model.retroPlay, isNotNull, reason: 'the error screen stays');
  });

  test('a running PS3 game keeps its firmware: nothing is asked', () async {
    launcher = withPicker();
    final model = launcher.model..setRetroHostPs3(true);
    pick = (label, extensions) async => fail('asked while a game plays');
    await startPs3(recording.playingStatus());
    await model.ps3Firmware.choose();
    expect(model.ps3Firmware.adding, isFalse);
  });

  test('a host without ps3 is never sent a PS3 game, and says it needs updating', () async {
    launcher = Ps1Launcher(ps3: true);
    launcher.model.setRetroHostPs3(true);
    launcher.session.canPlayPs3 = false;
    await startPs3(recording.lastStatus('ps3-no-firmware'));
    expect(launcher.session.startArgs, isNull);
    expect(launcher.play.problem, retroHostNoPs3Problem);
  });

  test('loading says that a first start takes minutes, for PS3 only', () {
    launcher = Ps1Launcher(ps3: true);
    expect(retroLoadingText(null), T.text('retroHostLoading'));
    expect(retroLoadingText(null, console: RetroConsole.ps3), T.text('retroHostPs3Loading'));
  });

  group('the signed release', () {
    test('plays a PS3 disc on its checked parallel-ps3', () async {
      launcher = await Ps1Launcher.withRelease(ps3: true);
      final model = launcher.model..setRetroHostPs3(true);
      final install = model.retroHostInstall!;
      expect(install.ps3Core, p.join(p.dirname(install.host), RetroHostSystem.current!.ps3Core));
      expect(install.ps2Core, isNull, reason: 'LRPS2 was not added');
      model.closeOverlay();
      await startPs3(recording.lastStatus('ps3-no-firmware'));
      final checked = launcher.checked.single!;
      expect((checked.held, checked.ps3Core), (true, install.ps3Core));
      expect(launcher.session.startArgs?['core'], install.ps3Core);
    });

    group('downloaded', () {
      late FakeGitHub github;
      setUp(() async {
        HttpOverrides.global = null;
        github = await FakeGitHub.start(repository: RetroHostStore.repository);
      });
      tearDown(() async => github.close());
      final system = RetroHostSystem.current!.name;

      test('added on its own, moved with the host, kept from a release that lacks it, the firmware kept', () async {
        github.releases.add(retroHostFixtureRelease(ps3: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        expect(row('retro-host-ps3-download')!.title, contains('experimental'));
        expect(github.downloads.where((path) => path.contains('-ps3')), isEmpty, reason: 'never unasked');

        final seen = github.downloads.length;
        await model.retroHostDownload.ps3.add();
        expect(model.toast, T.format('retroHostPs3Ready', ['1.3.0']));
        expect(github.downloads.skip(seen).map(p.posix.basename).where((name) => name.startsWith('anyps5-')), [
          'anyps5-retro-host-1.3.0-$system-ps3.files',
          'anyps5-retro-host-1.3.0-$system-ps3.zip',
        ]);
        expect((model.preferences.retroHostPs3, model.preferences.retroHostPs2), (true, false));
        expect(row('retro-host-ps3-remove'), isNotNull);
        await model.retroHostDownload.ps2.add();

        github.releases.insert(0, retroHostFixtureRelease(tag: 'v1.3.1', ps3: true));
        await model.retroHostDownload.download();
        expect(model.retroHostDownload.installedCores, {RetroHostCorePackage.lrps2, RetroHostCorePackage.ps3});

        firmwareFile(model)
          ..createSync(recursive: true)
          ..writeAsBytesSync(ps3UpdateStandIn());
        github.releases.insert(0, retroHostFixtureRelease(tag: 'v1.4.0', ps2: true));
        await model.retroHostDownload.download();
        expect(model.toast, T.format('retroHostUpToDate', ['1.3.1']), reason: 'an update would remove PS3');
        expect(model.retroHostDownload.installedCores, {RetroHostCorePackage.lrps2, RetroHostCorePackage.ps3});
        expect(firmwareFile(model).existsSync(), isTrue);
        expect(row('retro-host-ps3-remove'), isNotNull);
      });

      test('set up alone, with nothing of PS1 or PS2 turned on, and nothing left once removed', () async {
        github.releases.add(retroHostFixtureRelease(ps3: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.ps3.add();
        expect(model.toast, T.format('retroHostPs3Ready', ['1.3.0']));
        final preferences = model.preferences;
        expect((preferences.retroHostPs1, preferences.retroHostPs2, preferences.retroHostPs3), (false, false, true));
        expect(model.playsInHost(RetroPlatform.ps3), isTrue);
        await model.retroHostDownload.ps3.remove();
        expect(model.retroHostDownload.store.folder.existsSync(), isFalse);
      });

      test('removed again, with LRPS2 and the firmware left alone', () async {
        github.releases.add(retroHostFixtureRelease(ps3: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        await model.retroHostDownload.ps2.add();
        await model.retroHostDownload.ps3.add();
        firmwareFile(model)
          ..createSync(recursive: true)
          ..writeAsBytesSync(ps3UpdateStandIn());
        await model.retroHostDownload.ps3.remove();
        expect(model.toast, T.text('retroHostPs3Removed'));
        expect(model.retroHostInstall!.ps3Core, isNull);
        expect(model.retroHostInstall!.ps2Core, isNotNull);
        expect(firmwareFile(model).existsSync(), isTrue);
      });

      test('while one core downloads, the other and the host wait', () async {
        github.releases.add(retroHostFixtureRelease(ps3: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        final zip = 'anyps5-retro-host-1.3.0-$system-ps3.zip';
        github.holdAfter[zip] = 64;
        final adding = model.retroHostDownload.ps3.add();
        await until(() => github.requests.any((r) => p.posix.basename(r.$1) == zip), const Duration(seconds: 10));
        final seen = github.requests.length;
        await model.retroHostDownload.ps2.add();
        await model.retroHostDownload.download();
        expect(github.requests, hasLength(seen));
        github.release();
        await adding;
        expect(model.retroHostDownload.installedCores, {RetroHostCorePackage.ps3});
      });
    });
  });
}
