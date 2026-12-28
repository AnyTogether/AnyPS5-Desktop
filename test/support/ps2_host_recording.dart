import 'package:anyps5_desktop/core/retro_host/retro_host_protocol.dart';

import 'retro_host_recording.dart';

/// What a host built from AnyTogether/anyps5-retro-host main 1b57932 (#18, PS2 on LRPS2) sent for
/// PS2 games, recorded in test/fixtures/retro_host_ps2_recording.json: every message each way as
/// its exact text, by scenario. `lrps2-*` ran the real LRPS2 core (LRPS2_COMMIT c0d39a58e with the
/// host's patch) with no BIOS: no `pcsx2` folder, then a 4 MiB file of zeros in `pcsx2/bios`.
/// `fake-*` ran the host's fake core in its fake-ps2 mode. No BIOS of any kind was used. Paths
/// were made generic after recording (`/tmp/retro-host-test`, `/build/...`).
class Ps2HostRecording extends RetroHostRecording {
  /// The recording in this repository.
  Ps2HostRecording.load() : super.read(path);

  static const path = 'test/fixtures/retro_host_ps2_recording.json';

  /// The last `status` of [scenario] that had a game, read as a host listing `ps2` ([ps2]) is read.
  RetroStatus lastStatus(String scenario, {bool ps2 = true}) =>
      RetroStatus.parse(statusResults(scenario).last, ps2: ps2);

  /// The first `status` of [scenario] whose game was [ready], read as a host listing `ps2` is read.
  RetroStatus readyStatus(String scenario) =>
      RetroStatus.parse(statusResults(scenario).firstWhere((result) => result['ready'] == true), ps2: true);
}
