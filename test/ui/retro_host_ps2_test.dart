import 'dart:convert';
import 'dart:io';

import 'package:anyps5_desktop/core/game_library.dart';
import 'package:anyps5_desktop/core/host.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_client.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_install.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_protocol.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_release.dart';
import 'package:anyps5_desktop/core/retro_host/retro_resolution.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_store.dart';
import 'package:anyps5_desktop/ui/app_model.dart';
import 'package:anyps5_desktop/ui/retro_host/retro_host_game.dart';
import 'package:anyps5_desktop/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fake_github.dart';
import '../support/ps1_launcher.dart';
import '../support/ps2_host_recording.dart';
import '../support/retro_host_release_fixture.dart';
import 'retro_host/real_host_support.dart' show until;

/// PS2 discs in the emulator host (anyps5-retro-host docs/ps2.md): Settings › Emulators' PS2 rows,
/// a PS2 game started with `start.console` `ps2` on LRPS2, its missing BIOS, its menu, and the
/// signed release's LRPS2, checked like SwanStation. The statuses are the ones a host built from
/// anyps5-retro-host main sent ([Ps2HostRecording]).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final recording = Ps2HostRecording.load();
  late Ps1Launcher launcher;
  tearDown(() => launcher.dispose());

  PanelRow? row(String id) => launcher.emulatorPage(RetroPlatform.ps2).where((row) => row.id == id).firstOrNull;

  Future<void> startPs2(RetroStatus status) async {
    final playing = launcher.model.play(launcher.ps2Game);
    await until(() => launcher.opened.isNotEmpty, const Duration(seconds: 10));
    launcher.session.nextStatus = status;
    launcher.session.readyCompleter.complete();
    await playing;
    await pumpEventQueue();
  }

  test('a host with no LRPS2 beside it shows no PS2 rows and plays no PS2 disc, whatever the setting', () {
    launcher = Ps1Launcher(ps2: false);
    final model = launcher.model..setRetroHostPs2(true);
    expect(model.retroHostInstall!.ps2Core, isNull);
    expect(launcher.emulatorPage(RetroPlatform.ps2).map((row) => row.id), ['retro-ps2']);
    expect(model.playsInHost(RetroPlatform.ps2), isFalse);
  });

  test('a PS2 cue sheet, which PCSX2 does not boot, is in the library only while PS2 discs play in the host', () {
    launcher = Ps1Launcher(ps2: true)..addPs2CueSheet('Cue Racer');
    final model = launcher.model;
    bool listed() => launcher.lists('Cue Racer');
    model.rescan();
    expect(listed(), isFalse, reason: 'it would start in PCSX2');
    model.setRetroHostPs2(true);
    expect(listed(), isTrue);
    expect(model.games.singleWhere((game) => game.name == 'Cue Racer').retro!.platform, RetroPlatform.ps2);
    model.setRetroHostPs2(false);
    expect(listed(), isFalse);
  });

  test('with LRPS2 beside the host: off until turned on, then its BIOS is asked for', () {
    launcher = Ps1Launcher(ps2: true);
    final model = launcher.model;
    expect(
      model.retroHostInstall!.ps2Core,
      p.join(p.dirname(launcher.host), RetroHostInstall.ps2CoreName(HostSystem.current)),
    );
    expect(model.preferences.retroHostPs2, isFalse);
    expect(model.playsInHost(RetroPlatform.ps2), isFalse);
    expect((row('emulator-choice')!.kind as ChoiceRow).selected, 1);
    (row('emulator-choice')!.kind as ChoiceRow).set(0);
    expect(model.playsInHost(RetroPlatform.ps2), isTrue);
    expect(model.playsInHost(RetroPlatform.ps1), isFalse, reason: 'each console has its own setting');
    expect(model.preferences.toJson()['retroHostPs2'], isTrue);
    expect(Preferences.fromJson(model.preferences.toJson()).retroHostPs2, isTrue);
    final bios = row('emulator-bios')!;
    expect((bios.title, bios.detail), ('PS2 BIOS', T.text('emulatorBiosMissing')));
    expect(model.paths.retroPs2Bios, p.join(model.paths.retroSystem, 'pcsx2', 'bios'));
  });

  test("a PS2 disc starts on LRPS2 with console ps2, its own memory cards and LRPS2's options only", () async {
    launcher = Ps1Launcher(ps2: true);
    final model = launcher.model..setRetroHostPs2(true);
    model.preferences.retroHostOptions.addAll({
      'swanstation_Console_Region': 'NTSC-J',
      'pcsx2_fastboot': 'disabled',
      'pcsx2_bios': 'scph-mine.bin',
    });
    expect(model.stateOf(launcher.ps2Game), isA<Installed>(), reason: 'no PCSX2 needed');
    await startPs2(recording.lastStatus('lrps2-no-bios-folder'));
    final ps2Core = launcher.opened.single.$1.ps2Core!;
    expect(launcher.play.core, ps2Core);
    expect(launcher.play.unchecked, isTrue, reason: "a debug or test build's host is marked as unchecked");
    expect(launcher.session.startArgs, {
      'console': RetroConsole.ps2,
      'core': ps2Core,
      'disc': p.normalize(launcher.ps2Disc!),
      'system': p.normalize(model.paths.retroSystem),
      'saves': p.normalize(model.paths.retroPs2Saves),
      'options': {'pcsx2_fastboot': 'disabled', 'pcsx2_bios': 'scph-mine.bin', 'pcsx2_anisotropic_filtering': '16x'},
    }, reason: 'sharper textures start on');
  });

  test("the real LRPS2's missing BIOS: the PS2 words, and the options key asks for the file", () async {
    launcher = Ps1Launcher(ps2: true);
    final model = launcher.model..setRetroHostPs2(true);
    await startPs2(recording.lastStatus('lrps2-not-a-bios'));
    expect(launcher.play.host.phase, RetroHostGamePhase.ended);
    expect(launcher.play.problem, retroHostPs2BiosProblem);
    expect(T.text(launcher.play.problem!), contains('Settings › Emulators › PS2'));
    expect(retroBiosNeeded(launcher.play.problem), RetroPlatform.ps2);
    model.handle(Command.options);
    expect(model.retroPlay, isNotNull, reason: 'the error screen stays');
  });

  test('a PS1 disc on the same host still starts as before, with no PS2 option', () async {
    launcher = Ps1Launcher(ps2: true);
    final model = launcher.model
      ..setRetroHostPs1(true)
      ..setRetroHostPs2(true)
      ..preferences.retroHostOptions.addAll({'pcsx2_fastboot': 'disabled', 'swanstation_Console_Region': 'NTSC-J'});
    await launcher.start();
    expect(launcher.session.startArgs, {
      'core': launcher.core,
      'disc': p.normalize(launcher.disc),
      'system': p.normalize(model.paths.retroSystem),
      'saves': p.normalize(model.paths.retroSaves),
      'options': {
        'swanstation_Console_Region': 'NTSC-J',
        'swanstation_GPU_PGXPEnable': 'true',
        'swanstation_GPU_TrueColor': 'true',
      },
    });
  });

  test('a PS2 game on a host without ps2 is never sent, and says the host needs updating', () async {
    launcher = Ps1Launcher(ps2: true);
    launcher.model.setRetroHostPs2(true);
    launcher.session.canPlayPs2 = false;
    await startPs2(recording.lastStatus('lrps2-no-bios-folder'));
    expect(launcher.session.startArgs, isNull);
    expect(launcher.play.host.consoleRefused, isTrue);
    expect(launcher.play.problem, retroHostNoPs2Problem);
  });

  test(
    "a running PS2 game's menu: the core's options under Advanced, its BIOS taking effect at the next start",
    () async {
      launcher = Ps1Launcher(ps2: true);
      final model = launcher.model..setRetroHostPs2(true);
      final ready = recording.readyStatus('fake-ps2-ready');
      await startPs2(ready);
      expect(launcher.play.host.phase, RetroHostGamePhase.playing);
      model.openRetroMenu();
      await pumpEventQueue();
      expect(model.overlay, Layer.retroMenu);
      expect(model.panelCategories().single.title, 'Sky Racer');
      final first = [for (final row in model.panelCategories().single.rows) row.id];
      expect(first, containsAllInOrder(['resume', 'section-audio', 'section-advanced', 'closeGame']));
      expect(first, isNot(contains('section-graphics')), reason: 'a host without ps2ResolutionLimits');
      (launcher.row('section-advanced').kind as ActionRow).run();
      final bios = launcher.row('option-pcsx2_bios');
      expect(bios.detail, T.text('retroMenuOptionRestartOnlyDetail'), reason: 'LRPS2 reads it only at a start');
      final choice = bios.kind as ChoiceRow;
      expect(choice.options, ready.options['pcsx2_bios']!.labels);
      model.handle(Command.back);
      model.handle(Command.home);
      expect(model.overlay, isNull, reason: 'back to the game');
    },
  );

  group('the internal resolution, from the real LRPS2 on a host with ps2ResolutionLimits', () {
    RetroStatus recorded() => RetroStatus.parse(
      ((jsonDecode(File('test/fixtures/retro-host-ps2-resolution-status.json').readAsStringSync()) as Map)['reply']
              as Map)['result']
          as Map<String, Object?>,
      ps2: true,
    );

    test('a saved 8x in stereo: the game uses 4x, the row offers Native, 2x and 4x and says why', () async {
      launcher = Ps1Launcher(ps2: true);
      final model = launcher.model..setRetroHostPs2(true);
      model.preferences.retroHostOptions[retroResolutionKeyPs2] = '8x';
      launcher.session.limitsPs2Resolution = true;
      await startPs2(recorded());
      expect(
        (launcher.session.startArgs!['options']! as Map)[retroResolutionKeyPs2],
        '8x',
        reason: 'the host judges it',
      );
      model.openRetroMenu();
      await pumpEventQueue();
      final first = [for (final row in model.panelCategories().single.rows) row.id];
      expect(first, containsAllInOrder(['section-audio', 'section-graphics']));
      expect(
        first,
        isNot(contains('section-advanced')),
        reason: "LRPS2's VR, the recording's other option, is not shown",
      );
      expect(
        launcher.row('section-graphics').detail,
        T.format('retroResolutionRefusedDetail', ['4x']),
        reason: 'the refusal shows before Graphics is opened',
      );
      (launcher.row('section-graphics').kind as ActionRow).run();
      expect([for (final row in model.panelCategories().single.rows) row.id], ['resolution']);
      final row = launcher.row('resolution');
      expect(row.detail, T.format('retroResolutionRefusedDetail', ['4x']));
      final choice = row.kind as ChoiceRow;
      expect(choice.options, ['Native', '2x', '4x']);
      expect(choice.selected, 2);

      launcher.session.callResults['option'] = true;
      final chosen = recorded().toJson();
      ((chosen['options']! as Map)[retroResolutionKeyPs2] as Map)['selected'] = 1;
      launcher.session.nextStatus = RetroStatus.parse({...chosen, 'resolutionError': ''}, ps2: true);
      choice.set(1);
      await pumpEventQueue();
      expect(launcher.session.calls.last.$1, 'option');
      expect(launcher.session.calls.last.$2, {'key': retroResolutionKeyPs2, 'value': '2x'});
      expect(model.preferences.retroHostOptions[retroResolutionKeyPs2], '2x');
      expect(
        launcher.row('resolution').detail,
        T.text('retroMenuOptionRestartDetail'),
        reason: 'LRPS2 reads it at a start',
      );
    });

    test("LRPS2's VR kept from before is not sent: AnyPS5 has no VR, and the host would judge stereo", () async {
      launcher = Ps1Launcher(ps2: true);
      final model = launcher.model..setRetroHostPs2(true);
      model.preferences.retroHostOptions.addAll({
        retroResolutionKeyPs2: '4x',
        'pcsx2_vr_mode': 'stereoscopic',
        'pcsx2_vr_depth': '75%',
        'pcsx2_fastboot': 'disabled',
      });
      launcher.session.limitsPs2Resolution = true;
      await startPs2(recorded());
      expect(launcher.session.startArgs!['options'], {
        retroResolutionKeyPs2: '4x',
        'pcsx2_fastboot': 'disabled',
        'pcsx2_anisotropic_filtering': '16x',
      });
    });

    test('a host without ps2ResolutionLimits is neither offered nor sent a PS2 resolution', () async {
      launcher = Ps1Launcher(ps2: true);
      final model = launcher.model..setRetroHostPs2(true);
      model.preferences.retroHostOptions.addAll({retroResolutionKeyPs2: '4x', 'pcsx2_fastboot': 'disabled'});
      await startPs2(recorded());
      expect(launcher.session.startArgs!['options'], {
        'pcsx2_fastboot': 'disabled',
        'pcsx2_anisotropic_filtering': '16x',
      });
      model.openRetroMenu();
      await pumpEventQueue();
      expect(
        [for (final row in model.panelCategories().single.rows) row.id],
        isNot(contains('section-graphics')),
        reason: 'the recording lists no other graphics option',
      );
    });
  });

  group('the signed release', () {
    test('1.0.0, without an LRPS2 package, is checked for SwanStation alone, and PS2 can still be set up', () async {
      launcher = await Ps1Launcher.withRelease(ps2: false);
      final model = launcher.model..setRetroHostPs2(true);
      expect(model.retroHostInstall!.ps2Core, isNull);
      expect(row('retro-host-ps2-download')!.title, T.text('retroHostPs2Download'));
      expect(row('retro-host-ps2-remove'), isNull);
      final checked = await model.retroHostDownload.store.check();
      addTearDown(checked.release);
      expect(checked.ps2Core, isNull);
    });

    test('one with LRPS2 plays a PS2 disc on its checked LRPS2, held beside the host', () async {
      launcher = await Ps1Launcher.withRelease(ps2: true);
      final model = launcher.model..setRetroHostPs2(true);
      final install = model.retroHostInstall!;
      expect(install.checked, isTrue);
      expect(install.ps2Core, p.join(p.dirname(install.host), RetroHostSystem.current!.ps2Core));
      expect(row('retro-host-ps2-download')!.title, T.format('retroHostPs2Installed', ['1.1.0']));
      expect(row('retro-host-ps2-remove')!.kind, isA<ActionRow>());
      model.closeOverlay();
      await startPs2(recording.lastStatus('lrps2-no-bios-folder'));
      final checked = launcher.checked.single!;
      expect(checked.held, isTrue);
      expect((checked.core, checked.ps2Core), (install.core, install.ps2Core));
      expect(launcher.session.startArgs?['core'], install.ps2Core);
      expect(launcher.session.startArgs?['console'], RetroConsole.ps2);
      expect(launcher.play.core, install.ps2Core);
      expect(launcher.play.unchecked, isFalse);
    });

    test('one whose LRPS2 was changed fails its check, for a PS1 game too, since one host plays both', () async {
      launcher = await Ps1Launcher.withRelease(ps2: true);
      final model = launcher.model
        ..setRetroHostPs1(true)
        ..setRetroHostPs2(true);
      File(model.retroHostInstall!.ps2Core!).writeAsStringSync('changed');
      await expectLater(model.retroHostDownload.store.check(), throwsA(isA<RetroHostReleaseFailure>()));
      await model.play(launcher.game);
      expect(launcher.opened, isEmpty);
      expect(model.toast, T.text('retroHostCheckFailed'));
    });

    test('one whose LRPS2 package is not added offers it on the PS2 page alone', () async {
      launcher = await Ps1Launcher.withRelease(ps2: true, addPs2: false);
      final model = launcher.model;
      final offer = row('retro-host-ps2-download')!;
      expect((offer.title, offer.detail), (T.text('retroHostPs2Download'), T.text('retroHostPs2DownloadDetail')));
      expect(offer.kind, isA<ActionRow>());
      expect(launcher.emulatorPage(RetroPlatform.ps2).map((row) => row.id), [
        'retro-host-ps2-download',
        'emulator-bios',
        'retro-ps2',
      ]);
      expect(launcher.emulatorPage(RetroPlatform.ps1).where((row) => row.title.contains('PS2')), isEmpty);
      expect(model.playsInHost(RetroPlatform.ps2), isFalse);
    });

    group('downloaded', () {
      late FakeGitHub github;
      setUp(() async {
        HttpOverrides.global = null;
        github = await FakeGitHub.start(repository: RetroHostStore.repository);
      });
      tearDown(() async => github.close());

      List<String> fetchedSince(int seen) => github.downloads.skip(seen).map(p.posix.basename).toList();
      final system = RetroHostSystem.current!.name;

      /// A PS2 BIOS, memory card and save state for Cue Racer, which neither Remove nor an update
      /// may touch.
      List<File> keptFiles(AppModel model) => [
        for (final (folder, name) in [
          (model.paths.retroPs2Bios, 'kept-bios.bin'),
          (model.paths.retroPs2Saves, 'kept-card.ps2'),
          (model.paths.retroStates('Cue Racer', ps2: true), 'kept.state'),
        ])
          File(p.join(folder, name))
            ..createSync(recursive: true)
            ..writeAsStringSync(name),
      ];

      void expectKept(List<File> files) {
        for (final file in files) {
          expect(file.readAsStringSync(), p.basename(file.path), reason: file.path);
        }
      }

      test(
        'the PS2 emulator is added on its own, moves with the host, and keeps it from a release without it',
        () async {
          github.releases.add(retroHostFixtureRelease(ps2: true));
          launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api)..addPs2CueSheet('Cue Racer');
          final model = launcher.model;
          expect(row('retro-host-ps2-download'), isNotNull, reason: 'offered with no host yet');

          await model.retroHostDownload.download();
          expect(model.toast, T.format('retroHostReady', ['1.1.0']));
          expect(fetchedSince(0).where((name) => name.contains('lrps2')), isEmpty, reason: 'never downloaded unasked');
          expect(model.retroHostInstall!.ps2Core, isNull);
          expect(launcher.lists('Cue Racer'), isFalse);

          var seen = github.downloads.length;
          await model.retroHostDownload.ps2.add();
          expect(model.toast, T.format('retroHostPs2Ready', ['1.1.0']));
          expect(fetchedSince(seen).where((name) => name.startsWith('anyps5-')), [
            'anyps5-retro-host-1.1.0-$system-lrps2.files',
            'anyps5-retro-host-1.1.0-$system-lrps2.zip',
          ]);
          expect(model.preferences.retroHostPs2, isTrue, reason: 'the first PS2 emulator turns its games on');
          expect(model.playsInHost(RetroPlatform.ps2), isTrue);
          expect(launcher.lists('Cue Racer'), isTrue, reason: 'scanned again once the host gained LRPS2');
          expect(row('retro-host-ps2-download')!.detail, T.text('retroHostInstalledDetail'));
          expect(row('retro-host-ps2-remove'), isNotNull);

          github.releases.insert(0, retroHostFixtureRelease(tag: 'v1.1.1', ps2: true));
          seen = github.downloads.length;
          await model.retroHostDownload.download();
          expect(model.toast, T.format('retroHostReady', ['1.1.1']));
          expect(fetchedSince(seen), contains('anyps5-retro-host-1.1.1-$system-lrps2.zip'));
          expect(model.retroHostDownload.installedCores, {RetroHostCorePackage.lrps2});
          expect(row('retro-host-ps2-download')!.title, T.format('retroHostPs2Installed', ['1.1.1']));
          (await model.retroHostDownload.store.check()).release();

          final kept = keptFiles(model);
          github.releases.insert(0, retroHostFixtureRelease(tag: 'v1.2.0'));
          seen = github.downloads.length;
          await model.retroHostDownload.download();
          expect(model.toast, T.format('retroHostUpToDate', ['1.1.1']), reason: 'an update would remove PS2');
          expect(fetchedSince(seen), isEmpty);
          expectKept(kept);
          expect(model.retroHostInstall!.ps2Core, isNotNull);
          expect(model.playsInHost(RetroPlatform.ps2), isTrue);
          expect(launcher.lists('Cue Racer'), isTrue);
        },
      );

      /// [platform]'s emulator on the computer (DuckStation, PCSX2), chosen in its page.
      String chooseEmulator(AppModel model, RetroPlatform platform) {
        final program = File(p.join(model.paths.retroHost, '..', 'emulators', '${platform.name}.exe'))
          ..createSync(recursive: true);
        return model.preferences.retroEmulators[platform.name] = p.normalize(program.absolute.path);
      }

      test(
        'with DuckStation chosen, PS2 set up alone offers the PS1 emulator still, and takes the host away',
        () async {
          github.releases.add(retroHostFixtureRelease(ps2: true));
          launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
          final model = launcher.model;
          chooseEmulator(model, RetroPlatform.ps1);
          await model.retroHostDownload.ps2.add();
          final ps1 = launcher.emulatorPage(RetroPlatform.ps1);
          expect(ps1.first.title, T.text('retroHostDownload'));
          expect(ps1.map((row) => row.id), isNot(anyOf(contains('retro-host-remove'), contains('emulator-choice'))));
          expect(model.emulatorStatus(RetroPlatform.ps1), T.format('emulatorPlaysIn', ['DuckStation']));

          final old = Directory('${model.retroHostDownload.store.folder.path}.old')..createSync(recursive: true);
          await model.retroHostDownload.ps2.remove();
          expect(model.toast, T.text('retroHostPs2Removed'));
          expect(model.retroHostDownload.store.folder.existsSync(), isFalse, reason: 'PS1 plays in DuckStation');
          expect(old.existsSync(), isFalse, reason: 'an older host left by an update would come back');
          model.retroHostDownload.lookAgain();
          expect(model.retroHostInstall, isNull);
        },
      );

      test('with DuckStation chosen, removing PS1 shows it removed while PS2 keeps the host', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        chooseEmulator(model, RetroPlatform.ps1);
        await model.retroHostDownload.ps2.add();
        await model.retroHostDownload.setUp();
        var ps1 = launcher.emulatorPage(RetroPlatform.ps1);
        expect(ps1.first.title, T.format('retroHostInstalled', ['1.1.0']));
        expect(ps1.map((row) => row.id), containsAll(['emulator-choice', 'retro-host-remove']));

        await model.retroHostDownload.remove();
        expect(model.toast, T.text('retroHostRemoved'));
        ps1 = launcher.emulatorPage(RetroPlatform.ps1);
        expect(ps1.first.title, T.text('retroHostDownload'));
        expect(ps1.map((row) => row.id), isNot(anyOf(contains('retro-host-remove'), contains('emulator-choice'))));
        expect(model.playsInHost(RetroPlatform.ps2), isTrue);
        expect(Preferences.fromJson(model.preferences.toJson()).retroHostPs1SetUp, isFalse, reason: 'kept as saved');
      });

      test('Remove pressed on the last row leaves the focus on a row that takes the presses', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        chooseEmulator(model, RetroPlatform.ps2);
        await model.retroHostDownload.ps2.add();
        var rows = launcher.emulatorPage(RetroPlatform.ps2);
        model.panelRow = rows.indexWhere((row) => row.id == 'retro-host-ps2-remove');
        expect(model.panelRow, rows.length - 1);
        model.handle(Command.select);
        await until(() => model.toast == T.text('retroHostPs2Removed'), const Duration(seconds: 10));
        rows = model.panelCategories().single.rows;
        expect(model.panelRow, lessThan(rows.length));
        expect(rows[model.panelRow].focusable, isTrue);
        final last = model.panelRow;
        model.handle(Command.up);
        expect(model.panelRow, isNot(last), reason: 'Up moves again');
      });

      test('PS2 is set up alone: nothing of PS1 is turned on or spoken of, and removing it leaves nothing', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        expect(model.emulatorStatus(RetroPlatform.ps2), T.text('emulatorNotSetUp'));

        final adding = model.retroHostDownload.ps2.add();
        expect(model.emulatorStatus(RetroPlatform.ps2), startsWith('Downloading the PS2 emulator'));
        expect(model.emulatorStatus(RetroPlatform.ps1), T.text('emulatorNotSetUp'));
        expect(row('retro-host-ps2-download')!.title, startsWith('Downloading the PS2 emulator'));
        await adding;
        expect(model.toast, T.format('retroHostPs2Ready', ['1.1.0']));
        expect((model.preferences.retroHostPs1, model.preferences.retroHostPs2), (false, true));
        expect(model.playsInHost(RetroPlatform.ps2), isTrue);
        expect(model.playsInHost(RetroPlatform.ps1), isFalse);
        expect(model.emulatorStatus(RetroPlatform.ps2), T.format('emulatorNeedsBios', ['PS2']));
        expect(model.emulatorStatus(RetroPlatform.ps1), T.text('emulatorNotSetUp'));
        final ps1 = launcher.emulatorPage(RetroPlatform.ps1);
        expect(ps1.first.title, T.text('retroHostDownload'));
        expect(ps1.map((row) => row.id), isNot(contains('retro-host-remove')));

        await model.retroHostDownload.ps2.remove();
        expect(model.toast, T.text('retroHostPs2Removed'));
        expect(model.retroHostDownload.store.folder.existsSync(), isFalse, reason: 'no console uses the host');
        expect(model.emulatorStatus(RetroPlatform.ps2), T.text('emulatorNotSetUp'));
      });

      test('PS1 set up after PS2 downloads nothing more, and removing PS1 leaves PS2 playing', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        await model.retroHostDownload.ps2.add();
        final seen = github.requests.length;
        await model.retroHostDownload.setUp();
        expect(model.toast, T.format('retroHostReady', ['1.1.0']));
        expect(github.requests, hasLength(seen));
        expect(model.playsInHost(RetroPlatform.ps1), isTrue);

        await model.retroHostDownload.remove();
        expect(model.toast, T.text('retroHostRemoved'));
        expect(model.playsInHost(RetroPlatform.ps1), isFalse);
        expect(model.playsInHost(RetroPlatform.ps2), isTrue);
        (await model.retroHostDownload.store.check()).release();
      });

      test('after Restore All each emulator is offered again, and turned on without a download', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        await model.retroHostDownload.ps2.add();
        await model.retroHostDownload.setUp();
        final seen = github.requests.length;
        model.resetSettingsSection('emulators');
        for (final (platform, title, toast) in [
          (RetroPlatform.ps1, 'retroHostDownload', 'retroHostReady'),
          (RetroPlatform.ps2, 'retroHostPs2Download', 'retroHostPs2Ready'),
        ]) {
          expect(model.playsInHost(platform), isFalse);
          expect(model.emulatorStatus(platform), T.text('emulatorNotSetUp'));
          final offer = launcher.emulatorPage(platform).first;
          expect(offer.title, T.text(title));
          (offer.kind as ActionRow).run();
          await until(() => model.toast == T.format(toast, ['1.1.0']), const Duration(seconds: 10));
          expect(model.playsInHost(platform), isTrue);
        }
        expect(github.requests, hasLength(seen), reason: 'its files are here');
      });

      test('a newest release without the PS2 emulator installs nothing for PS2, and says so on its page', () async {
        github.releases.add(retroHostFixtureRelease());
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api, ps2: true);
        final model = launcher.model;
        await model.retroHostDownload.ps2.add();
        expect(model.toast, T.text('retroHostPs2NotYet'));
        expect(row('retro-host-ps2-download')!.detail, T.text('retroHostPs2NotYet'));
        expect(model.retroHostInstall, isNull);
        expect(launcher.emulatorPage(RetroPlatform.ps1).first.detail, T.text('retroHostDownloadDetail'));
      });

      test('the PS2 emulator is removed again, and PS1 games still play', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api)..addPs2CueSheet('Cue Racer');
        final model = launcher.model;
        await model.retroHostDownload.download();
        await model.retroHostDownload.ps2.add();
        final ps2Core = model.retroHostInstall!.ps2Core!;
        final kept = keptFiles(model);
        model.retroHostDownload.installing = true;
        expect(row('retro-host-ps2-remove'), isNull, reason: 'Remove would do nothing while the host is put in place');
        model.retroHostDownload.installing = false;

        (row('retro-host-ps2-remove')!.kind as ActionRow).run();
        await until(() => model.toast == T.text('retroHostPs2Removed'), const Duration(seconds: 10));
        expect(File(ps2Core).existsSync(), isFalse);
        expectKept(kept);
        expect(model.retroHostInstall!.ps2Core, isNull);
        expect(launcher.lists('Cue Racer'), isFalse);
        expect(row('retro-host-ps2-remove'), isNull);
        expect(row('retro-host-ps2-download')!.title, T.text('retroHostPs2Download'), reason: 'offered again');

        model.closeOverlay();
        final playing = model.play(launcher.game);
        await until(() => launcher.opened.isNotEmpty, const Duration(seconds: 10));
        expect(launcher.checked.single?.ps2Core, isNull);
        launcher.session.readyCompleter.complete();
        await playing;
      });

      test('the PS2 emulator is neither added nor removed while a game plays', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        model.closeOverlay();
        await launcher.start();
        final seen = github.downloads.length;
        await model.retroHostDownload.ps2.add();
        expect(model.toast, T.text('retroHostPs2CloseGame'));
        expect(github.downloads, hasLength(seen));
        expect(model.retroHostInstall!.ps2Core, isNull);
      });

      test('the PS2 emulator is not removed while a game plays', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        await model.retroHostDownload.ps2.add();
        final ps2Core = model.retroHostInstall!.ps2Core!;
        model.closeOverlay();
        await launcher.start();
        await model.retroHostDownload.ps2.remove();
        expect(model.toast, T.text('retroHostPs2CloseGame'));
        expect(File(ps2Core).existsSync(), isTrue);
        await model.closeRetroGame();
      });

      test('no game starts while the kept host shuts down for Remove, and the row is hidden meanwhile', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        await model.retroHostDownload.ps2.add();
        final ps2Core = model.retroHostInstall!.ps2Core!;
        model
          ..closeOverlay()
          ..select(model.games.indexOf(launcher.game));
        await launcher.start();
        await model.closeRetroGame();
        expect(model.retroHostKeeper.holding, isTrue);
        launcher.checked.single!.release();
        final kept = launcher.session..exitsOnShutdown = false;
        final removing = model.retroHostDownload.ps2.remove();
        await until(() => kept.shutdownAsked, const Duration(seconds: 10));
        expect(row('retro-host-ps2-remove'), isNull, reason: 'nothing to press while the host changes');

        await model.play(launcher.game);
        expect(model.toast, T.text('retroHostUpdating'));
        expect(launcher.opened, hasLength(1), reason: 'no new host started');
        expect(File(ps2Core).existsSync(), isTrue, reason: 'still waiting for the kept host');

        kept.endedCompleter.complete(RetroHostEnd.clean);
        await removing;
        expect(model.toast, T.text('retroHostPs2Removed'));
        expect(File(ps2Core).existsSync(), isFalse);
      });

      test('a game started while the PS2 emulator downloads keeps it from being added', () async {
        github.releases.add(retroHostFixtureRelease(ps2: true));
        launcher = Ps1Launcher(hostFound: false, retroHostApi: github.api);
        final model = launcher.model;
        await model.retroHostDownload.download();
        final zip = 'anyps5-retro-host-1.1.0-$system-lrps2.zip';
        github.holdAfter[zip] = 64;
        final adding = model.retroHostDownload.ps2.add();
        await until(
          () => github.requests.any((request) => p.posix.basename(request.$1) == zip),
          const Duration(seconds: 10),
        );
        model.closeOverlay();
        await launcher.start();
        expect(launcher.opened, hasLength(1), reason: 'a game may start while the package only downloads');
        github.release();
        await adding;
        expect(
          model.toast,
          T.format('retroHostPs2DownloadFailed', [T.text('retroHostPs2CloseGame')]),
          reason: 'checked again once the download is done',
        );
        expect(model.retroHostInstall!.ps2Core, isNull);
        expect(model.retroHostDownload.installing, isFalse);
        await model.closeRetroGame();
      });

      test('without the release of its host on GitHub, the PS2 emulator is not available', () async {
        launcher = await Ps1Launcher.withRelease(ps2: true, addPs2: false, retroHostApi: github.api);
        final model = launcher.model;
        github.releases.add(retroHostFixtureRelease(tag: 'v1.1.1', ps2: true));
        await model.retroHostDownload.ps2.add();
        expect(model.toast, T.text('retroHostPs2NotYet'));
        expect(row('retro-host-ps2-download')!.detail, T.text('retroHostPs2NotYet'));
        expect(model.retroHostInstall!.ps2Core, isNull);
      });
    });
  });
}
