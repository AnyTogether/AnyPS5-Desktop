import 'package:anyps5_desktop/core/retro_host/retro_graphics.dart';
import 'package:anyps5_desktop/core/retro_host/retro_host_protocol.dart';
import 'package:anyps5_desktop/core/retro_host/retro_resolution.dart';
import 'package:anyps5_desktop/ui/app_model.dart';
import 'package:anyps5_desktop/ui/retro_host/retro_option_sections.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/ps3_host_recording.dart';

/// The PS3 part of the protocol (anyps5-retro-host docs/ps3.md), against what a host with the real
/// parallel-ps3 sent ([Ps3HostRecording]).
void main() {
  final recording = Ps3HostRecording.load();

  test('the host with PS3 lists ps3 beside ps2', () {
    final capabilities = (recording.welcome('ps3-welcome')['capabilities']! as List).cast<String>();
    expect(capabilities, containsAll([retroCapabilityPs2, retroCapabilityPs3]));
  });

  test('a start with no firmware, or with a file that is none, ends as a missing firmware', () {
    for (final scenario in ['ps3-no-firmware', 'ps3-not-a-firmware']) {
      final ended = recording.lastStatus(scenario);
      expect((ended.console, ended.ended), (RetroConsole.ps3, true), reason: scenario);
      expect((ended.errorCode, ended.error), (RetroErrorCode.bios, 'No PS3 firmware is installed.'), reason: scenario);
      final problem = retroHostErrorKey(ended.errorCode, console: RetroConsole.ps3);
      expect(problem, retroHostPs3FirmwareProblem, reason: scenario);
      expect(retroBiosFolderOf(problem), 'retroHostPs3Firmware', reason: scenario);
    }
  });

  test('console ps3 is read only from a host that lists ps3', () {
    expect(() => recording.lastStatus('ps3-no-firmware', ps3: false), throwsA(isA<RetroProtocolError>()));
  });

  test('a start with initialDisc is refused by the host, so the launcher never sends it for PS3', () {
    final start = recording.calls('ps3-initial-disc-refused', 'start').single;
    expect((start.call['args']! as Map)['console'], RetroConsole.ps3);
    expect((start.reply['error']! as Map)['code'], 'argument');
  });

  test("of the core's options only the chosen few are shown or sent, and to PS3 games only", () {
    final keys = recording.lastStatus('ps3-no-firmware').options.keys.toList();
    expect(keys, hasLength(greaterThan(70)));
    expect(keys, everyElement(startsWith('rpcs3_')));
    final shown = {
      for (final key in keys)
        if (retroOptionSection(key) case final section?) key: section,
    };
    expect(shown, {
      'rpcs3_language': RetroOptionSection.console,
      'rpcs3_license_area': RetroOptionSection.console,
      'rpcs3_enter_button': RetroOptionSection.console,
      'rpcs3_write_color_buffers': RetroOptionSection.advanced,
      'rpcs3_shader_mode': RetroOptionSection.advanced,
      'rpcs3_spu_block_size': RetroOptionSection.advanced,
    });
    for (final key in keys) {
      expect(retroOptionSent(key, console: RetroConsole.ps3), shown.containsKey(key), reason: key);
      expect(retroOptionSent(key), isFalse, reason: '$key is no PS1 option');
      expect(retroOptionSent(key, console: RetroConsole.ps2), isFalse, reason: '$key is no PS2 option');
    }
    expect(retroOptionSection('rpcs3_new_option'), isNull, reason: 'a later core adds no row by itself');
    expect(retroOptionSent('pcsx2_fastboot', console: RetroConsole.ps3), isFalse);
    expect(retroOptionSent('swanstation_Console_Region', console: RetroConsole.ps3), isFalse);
  });

  test('a PS3 start sends no graphics default, and its game has no resolution or graphics row', () {
    expect(retroStartOptions({}, console: RetroConsole.ps3), isEmpty);
    expect(retroStartOptions({'rpcs3_language': 'french', 'rpcs3_fps_overlay': 'enabled'}, console: RetroConsole.ps3), {
      'rpcs3_language': 'french',
    });
    final playing = recording.playingStatus();
    expect(RetroResolutionChoice.of(playing, limitsPs2: true), isNull);
    for (final setting in retroGraphicsSettings) {
      expect(RetroGraphicsChoice.of(playing, setting), isNull, reason: setting.key);
    }
  });
}
