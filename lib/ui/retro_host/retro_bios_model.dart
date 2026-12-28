import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;

import '../../core/audio/tones.dart';
import '../../core/game_library.dart';
import '../../core/retro_host/retro_bios.dart';
import '../app_model.dart';
import '../strings.dart';

/// The BIOS step of a console's page in Settings › Emulators: the player chooses their own file,
/// and it is checked and copied where the emulator looks ([RetroBios]). Also offered on the error
/// screen of a game that found none.
class RetroBiosModel {
  RetroBiosModel(this.app, RetroPlatform platform, String folder) : bios = RetroBios(platform, folder);

  final AppModel app;
  final RetroBios bios;

  bool _choosing = false;

  String get _console => bios.platform.console;

  /// Asks for the file and adds it; said to the player however it ends.
  Future<void> choose() async {
    if (_choosing) return;
    _choosing = true;
    try {
      final path = await app.services.pickFile?.call(T.format('emulatorBios', [_console]), const []);
      if (path == null) return;
      await bios.add(path);
      app.sounds.play(Cue.unlocked);
      app.show(T.format('emulatorBiosReady', [_console]));
    } on NotABios {
      app.show(T.format('emulatorBiosWrong', [_console]));
    } on FileSystemException catch (failure) {
      app.show(T.format('emulatorBiosFailed', [failure.osError?.message ?? failure.message]));
    } on PlatformException catch (failure) {
      app.show(T.format('emulatorBiosFailed', [failure.message ?? failure.code]));
    } finally {
      _choosing = false;
    }
  }

  PanelRow row() {
    final added = bios.added;
    return PanelRow(
      id: 'emulator-bios',
      title: T.format('emulatorBios', [_console]),
      detail: added == null ? T.text('emulatorBiosMissing') : T.format('emulatorBiosAdded', [added]),
      kind: ActionRow(() => unawaited(choose())),
    );
  }
}
