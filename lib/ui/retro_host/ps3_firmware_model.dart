import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;

import '../../core/audio/tones.dart';
import '../../core/retro_host/ps3_firmware.dart';
import '../app_model.dart';
import '../strings.dart';

/// Settings › Emulators › PS3 firmware: the player chooses their own PS3UPDAT.PUP, and it is
/// copied where parallel-ps3 installs it from ([Ps3Firmware]). Also offered on the error screen of
/// a PS3 game that found no firmware, or too old a one.
class Ps3FirmwareModel {
  Ps3FirmwareModel(this.app) : firmware = Ps3Firmware(app.paths.retroPs3);

  final AppModel app;
  final Ps3Firmware firmware;

  /// The chosen file is being checked and copied: no PS3 game starts until it is there.
  bool get adding => _adding;
  bool _adding = false;

  bool _choosing = false;
  bool _closed = false;

  /// The launcher is going: what is under way ends without a word.
  void close() => _closed = true;

  /// Asks for the firmware file and adds it; said to the player however it ends. Nothing while a
  /// game plays, which may be reading the firmware installed; its error screen is not playing.
  Future<void> choose() async {
    if (_choosing || _adding || _playing) return;
    _choosing = true;
    final String? path;
    try {
      path = await app.services.pickFile?.call(T.text('retroHostPs3Firmware'), const ['PUP', 'pup']);
    } on PlatformException catch (failure) {
      if (!_closed) app.show(T.format('retroHostPs3FirmwareFailed', [failure.message ?? failure.code]));
      return;
    } finally {
      _choosing = false;
    }
    if (path == null || _closed || _playing) return;
    _adding = true;
    app.refresh();
    String said;
    try {
      await firmware.add(path);
      said = T.text('retroHostPs3FirmwareReady');
      if (!_closed) app.sounds.play(Cue.unlocked);
    } on NotPs3Firmware {
      said = T.text('retroHostPs3FirmwareWrong');
    } on FileSystemException catch (failure) {
      said = T.format('retroHostPs3FirmwareFailed', [failure.osError?.message ?? failure.message]);
    } finally {
      _adding = false;
    }
    if (_closed) return;
    app
      ..show(said)
      ..refresh();
  }

  bool get _playing => app.retroPlay?.over == false;

  PanelRow row() => PanelRow(
    id: 'retro-host-ps3-firmware',
    title: T.text('retroHostPs3Firmware'),
    detail: T.text(
      _adding
          ? 'retroHostPs3FirmwareAddingDetail'
          : firmware.added
          ? 'retroHostPs3FirmwareAddedDetail'
          : 'retroHostPs3FirmwareDetail',
    ),
    kind: ActionRow(() => unawaited(choose())),
  );
}
