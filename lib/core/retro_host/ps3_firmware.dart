import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// A file chosen as the PS3 firmware that is not one, or not a whole one.
class NotPs3Firmware implements Exception {
  const NotPs3Firmware();

  @override
  String toString() => 'not a whole PS3UPDAT.PUP';
}

/// The player's own PS3 firmware, in the folder parallel-ps3 keeps the PS3's system in
/// (`parallel-ps3` in the host's system directory, anyps5-retro-host docs/ps3.md "The firmware").
/// The launcher only copies the file the player chose there; the core installs it when a game
/// starts. Nothing of Sony's is shipped or downloaded.
class Ps3Firmware {
  const Ps3Firmware(this.folder);

  final String folder;

  /// The name Sony serves it under. The core finds it in any letter case.
  static const fileName = 'PS3UPDAT.PUP';

  /// The file whose presence tells parallel-ps3 that a firmware is installed
  /// (`libretro_is_firmware_installed` in its libretro_firmware.cpp).
  File get _installedMark => File(p.join(folder, 'dev_flash', 'sys', 'external', 'liblv2.sprx'));

  /// Whether a firmware is there: one the core installed, or a file it installs at the next start.
  bool get added => _installedMark.existsSync() || _files().isNotEmpty;

  List<File> _files() {
    try {
      return [
        for (final entry in Directory(folder).listSync())
          if (entry is File && p.basename(entry.path).toLowerCase() == fileName.toLowerCase()) entry,
      ];
    } on FileSystemException {
      return const [];
    }
  }

  /// Copies the firmware the player chose at [path] into [folder], for the next PS3 game to install.
  /// Throws [NotPs3Firmware] for another file, and [FileSystemException] when it cannot be copied;
  /// the firmware there before is then left as it was.
  ///
  /// The core installs a file only while no firmware is installed, so the mark of the installed one
  /// is taken away last: otherwise a newer file chosen for a game that needs it would do nothing.
  /// The console's hard disk, with the games' saves, is not touched.
  Future<void> add(String path) async {
    final chosen = File(path);
    await _check(chosen);
    await Directory(folder).create(recursive: true);
    final target = File(p.join(folder, fileName));
    final already = await target.exists() && await FileSystemEntity.identical(path, target.path);
    if (!already) {
      final part = File('${target.path}.part');
      try {
        await chosen.copy(part.path);
        await _check(part);
        await part.rename(target.path);
        for (final other in _files()) {
          if (!await FileSystemEntity.identical(other.path, target.path)) await other.delete();
        }
      } finally {
        if (await part.exists()) await part.delete();
      }
    }
    if (await _installedMark.exists()) await _installedMark.delete();
  }

  /// The checks the core makes first (`pup_object` in its Loader/PUP.cpp): the header's magic, and
  /// its header and data lengths, big-endian at 32 and 40, within the file, so a download cut short
  /// is told at once and not by a game that does not start.
  static Future<void> _check(File file) async {
    const magic = [0x53, 0x43, 0x45, 0x55, 0x46, 0, 0, 0];
    final reader = await file.open();
    try {
      final length = await reader.length();
      final header = await reader.read(48);
      if (header.length < 48) throw const NotPs3Firmware();
      for (final (index, byte) in magic.indexed) {
        if (header[index] != byte) throw const NotPs3Firmware();
      }
      final fields = ByteData.sublistView(header);
      final headerLength = fields.getUint64(32);
      final dataLength = fields.getUint64(40);
      if (headerLength < 48 || headerLength > length || dataLength <= 0 || dataLength > length - headerLength) {
        throw const NotPs3Firmware();
      }
    } finally {
      await reader.close();
    }
  }
}
