import 'package:anyps5_desktop/core/retro_host/retro_host_protocol.dart';

import 'retro_host_recording.dart';

/// What the host of AnyTogether/anyps5-retro-host PR #32 (08d68b6, its Windows CI build) with the
/// real parallel-ps3 core (libretro-fork/parallel-ps3 b5be01e with the host's patches) sent for PS3
/// games, recorded in test/fixtures/retro_host_ps3_recording.json: no firmware at all
/// (`ps3-no-firmware`), a PS3UPDAT.PUP that is not one (`ps3-not-a-firmware`), and a start with
/// `initialDisc` (`ps3-initial-disc-refused`). No firmware and no game of any kind was used, so no
/// scenario reaches a running game. Paths were made generic after recording.
class Ps3HostRecording extends RetroHostRecording {
  /// The recording in this repository.
  Ps3HostRecording.load() : super.read('test/fixtures/retro_host_ps3_recording.json');

  /// The last `status` of [scenario] that had a game, read as a host listing `ps3` ([ps3]) is read.
  RetroStatus lastStatus(String scenario, {bool ps3 = true}) =>
      RetroStatus.parse(statusResults(scenario).last, ps2: true, ps3: ps3);

  /// [lastStatus] as it would be with the game running: the core's recorded options, and no error.
  /// Not recorded, as running one needs Sony's firmware.
  RetroStatus playingStatus() => RetroStatus.parse(
    {...statusResults('ps3-no-firmware').last, 'ready': true, 'ended': false, 'error': '', 'errorCode': ''},
    ps2: true,
    ps3: true,
  );
}
