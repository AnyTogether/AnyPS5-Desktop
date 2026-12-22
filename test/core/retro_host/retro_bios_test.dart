import 'dart:io';
import 'dart:typed_data';

import 'package:anyps5_desktop/core/game_library.dart';
import 'package:anyps5_desktop/core/retro_host/retro_bios.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/fixtures.dart';

/// The files a player may choose as a BIOS: the sizes SwanStation takes, and the ROM directory
/// LRPS2 looks for (`IsBIOS`, BiosTools.c). No real BIOS is here: these are only their frame.
void main() {
  late Directory temp;
  setUp(() => temp = temporaryFolder('retro-bios'));
  tearDown(() => temp.deleteSync(recursive: true));

  String file(String name, List<int> bytes) =>
      (File(p.join(temp.path, 'chosen', name))
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes))
          .path;

  Uint8List ps2Image({bool version = true}) {
    final image = Uint8List(4 * 1024 * 1024);
    void entry(int at, String name, int size) {
      image.setAll(at, name.codeUnits);
      ByteData.sublistView(image).setUint32(at + 12, size, Endian.little);
    }

    entry(0x2700, 'RESET', 0x2700);
    entry(0x2710, 'ROMDIR', 0x40);
    if (version) entry(0x2720, 'ROMVER', 16);
    return image;
  }

  test('a PS1 BIOS is taken by its size, whatever its name, and is then the one added', () async {
    final bios = RetroBios(RetroPlatform.ps1, p.join(temp.path, 'system'));
    expect(bios.added, isNull);
    await bios.add(file('SCPH1001.BIN', Uint8List(512 * 1024)));
    expect(bios.added, 'SCPH1001.BIN');
    await expectLater(bios.add(file('game.bin', Uint8List(512 * 1024 + 1))), throwsA(isA<NotABios>()));
    expect(Directory(bios.folder).listSync(), hasLength(1));
  });

  test('a PS2 BIOS is told by its ROM directory, so its other dumps of the same size are refused', () async {
    final bios = RetroBios(RetroPlatform.ps2, p.join(temp.path, 'pcsx2', 'bios'));
    await expectLater(bios.add(file('scph.DIFF', Uint8List(4 * 1024 * 1024))), throwsA(isA<NotABios>()));
    await expectLater(bios.add(file('scph.ROM1', ps2Image(version: false))), throwsA(isA<NotABios>()));
    expect(bios.added, isNull);

    final chosen = file('scph.ROM0', ps2Image());
    file('scph.nvm', [1, 2, 3]);
    file('other.nvm', [4]);
    await bios.add(chosen);
    expect(bios.added, 'scph.ROM0');
    expect(Directory(bios.folder).listSync().map((entry) => p.basename(entry.path)).toSet(), {'scph.ROM0', 'scph.nvm'});

    File(p.join(bios.folder, 'scph.nvm')).writeAsBytesSync([9]);
    await bios.add(chosen);
    expect(File(p.join(bios.folder, 'scph.nvm')).readAsBytesSync(), [9], reason: "the console's settings are kept");
  });

  test('a different BIOS of the same name keeps the one there, which may be the only copy', () async {
    final bios = RetroBios(RetroPlatform.ps2, p.join(temp.path, 'pcsx2', 'bios'));
    final first = ps2Image();
    File(p.join(bios.folder, 'scph.ROM0'))
      ..createSync(recursive: true)
      ..writeAsBytesSync(first);
    final second = ps2Image()..[0] = 1;
    final chosen = file('scph.ROM0', second);
    file('scph.nvm', [1, 2, 3]);
    await bios.add(chosen);
    expect(File(p.join(bios.folder, 'scph.ROM0')).readAsBytesSync(), first);
    expect(File(p.join(bios.folder, 'scph (2).ROM0')).readAsBytesSync(), second);
    expect(File(p.join(bios.folder, 'scph (2).nvm')).readAsBytesSync(), [1, 2, 3], reason: 'its companion follows');

    await bios.add(chosen);
    expect(Directory(bios.folder).listSync(), hasLength(3), reason: 'the same BIOS again is not copied twice');
  });

  test('the file already in the folder can be chosen again', () async {
    final bios = RetroBios(RetroPlatform.ps1, p.join(temp.path, 'chosen'));
    final path = file('SCPH1001.BIN', Uint8List(512 * 1024));
    await bios.add(path);
    expect(File(path).lengthSync(), 512 * 1024);
  });
}
