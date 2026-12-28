import 'dart:io';

import 'package:anyps5_desktop/core/retro_host/ps3_firmware.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../support/fixtures.dart';
import '../../support/ps3_update.dart';

/// The player's PS3UPDAT.PUP, copied where parallel-ps3 finds it (anyps5-retro-host docs/ps3.md
/// "The firmware"), against stand-ins with the header the core checks. No firmware is used.
void main() {
  late Directory temp;
  late Ps3Firmware firmware;
  setUp(() {
    temp = temporaryFolder('ps3_firmware');
    firmware = Ps3Firmware(p.join(temp.path, 'system', 'parallel-ps3'));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  File chosen(List<int> bytes) => File(p.join(temp.path, 'chosen.PUP'))..writeAsBytesSync(bytes);
  List<String> inFolder() => Directory(firmware.folder).existsSync()
      ? [for (final entry in Directory(firmware.folder).listSync()) p.basename(entry.path)]
      : const [];
  File mark() => File(p.join(firmware.folder, 'dev_flash', 'sys', 'external', 'liblv2.sprx'));

  test('none at first; the chosen file is copied under the name the core looks for, and stays', () async {
    expect(firmware.added, isFalse);
    final file = chosen(ps3UpdateStandIn());
    await firmware.add(file.path);
    expect(firmware.added, isTrue);
    expect(inFolder(), [Ps3Firmware.fileName]);
    expect(File(p.join(firmware.folder, Ps3Firmware.fileName)).readAsBytesSync(), file.readAsBytesSync());
  });

  test('another file, and a download cut short, are refused and leave the firmware there as it was', () async {
    await firmware.add(chosen(ps3UpdateStandIn()).path);
    mark().createSync(recursive: true);
    final before = File(p.join(firmware.folder, Ps3Firmware.fileName)).readAsBytesSync();
    final whole = ps3UpdateStandIn(data: List.filled(100, 7));
    for (final (bytes, reason) in [
      (<int>[], 'empty'),
      (List.filled(4096, 0), 'zeros'),
      (whole.take(20).toList(), 'cut in the header'),
      (whole.take(whole.length - 1).toList(), 'cut in the data'),
      (ps3UpdateStandIn(data: const []), 'no data'),
    ]) {
      await expectLater(firmware.add(chosen(bytes).path), throwsA(isA<NotPs3Firmware>()), reason: reason);
      expect(inFolder().toSet(), {Ps3Firmware.fileName, 'dev_flash'}, reason: reason);
      expect(File(p.join(firmware.folder, Ps3Firmware.fileName)).readAsBytesSync(), before, reason: reason);
      expect(mark().existsSync(), isTrue, reason: reason);
    }
  });

  test('a newer file replaces the one there, and the installed firmware is installed again from it', () async {
    File(p.join(firmware.folder, 'ps3updat.pup'))
      ..createSync(recursive: true)
      ..writeAsStringSync('older');
    mark().createSync(recursive: true);
    final save = File(p.join(firmware.folder, 'dev_hdd0', 'home', '00000001', 'savedata', 'GAME', 'SAVE'))
      ..createSync(recursive: true);
    final newer = ps3UpdateStandIn(data: [9, 9]);
    await firmware.add(chosen(newer).path);
    final files = inFolder().where((name) => name.toLowerCase() == 'ps3updat.pup').toList();
    expect(files, hasLength(1), reason: 'the core takes any letter case, so no older one may stay beside it');
    expect(File(p.join(firmware.folder, files.single)).readAsBytesSync(), newer);
    expect(mark().existsSync(), isFalse, reason: 'the core installs a file only while it finds none installed');
    expect(save.existsSync(), isTrue);
  });

  test('a firmware the core installed counts as added without its file', () {
    mark().createSync(recursive: true);
    expect(firmware.added, isTrue);
  });

  test('choosing the file already in place keeps it, to be installed again', () async {
    await firmware.add(chosen(ps3UpdateStandIn()).path);
    mark().createSync(recursive: true);
    await firmware.add(p.join(firmware.folder, Ps3Firmware.fileName));
    expect(File(p.join(firmware.folder, Ps3Firmware.fileName)).readAsBytesSync(), ps3UpdateStandIn());
    expect(mark().existsSync(), isFalse);
  });
}
