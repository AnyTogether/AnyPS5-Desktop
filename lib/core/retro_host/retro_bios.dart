import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../game_library.dart' show RetroPlatform;

/// A file chosen as a console's BIOS that its emulator would not take.
class NotABios implements Exception {
  const NotABios();

  @override
  String toString() => 'not a BIOS of this console';
}

/// The player's own PS1 or PS2 BIOS, in the [folder] its emulator looks in by itself. The launcher
/// only copies the file the player chose there. Nothing of Sony's is shipped or downloaded.
class RetroBios {
  const RetroBios(this.platform, this.folder);

  final RetroPlatform platform;
  final String folder;

  static const _mib = 1024 * 1024;

  /// The sizes SwanStation takes a BIOS at (`BIOS_SIZE` and the PS2's and PS3's of its bios.h).
  static const _ps1Sizes = {512 * 1024, 4 * _mib, 0x3E66F0};

  bool _rightSize(int size) => switch (platform) {
    RetroPlatform.ps1 => _ps1Sizes.contains(size),
    RetroPlatform.ps2 => size >= 4 * _mib && size <= 8 * _mib,
    RetroPlatform.ps3 => false,
  };

  /// The name of a BIOS there, by its size alone, so also one put there by hand; null without one.
  String? get added {
    try {
      final names = [
        for (final entry in Directory(folder).listSync())
          if (entry is File && !entry.path.endsWith(_part) && _rightSize(entry.lengthSync())) p.basename(entry.path),
      ]..sort();
      return names.firstOrNull;
    } on FileSystemException {
      return null;
    }
  }

  static const _part = '.part';

  /// What LRPS2 keeps of the console beside its BIOS, under the same name.
  static const _ps2Companions = {'.nvm', '.mec'};

  /// Copies the BIOS the player chose at [path] into [folder], a PS2's with its `.nvm` and `.mec`
  /// files where they sit beside it and none is there yet. A different file of the same name there,
  /// which may be the player's only copy, is kept: the chosen one gets a free name such as
  /// `scph1001 (2).bin`, and its companions that name too. Throws [NotABios] for another file, and
  /// [FileSystemException] when it cannot be copied; what was there before is then left as it was.
  Future<void> add(String path) async {
    final chosen = File(path);
    if (!_rightSize(await chosen.length())) throw const NotABios();
    final bytes = await chosen.readAsBytes();
    if (platform == RetroPlatform.ps2 && !isPs2Bios(bytes)) throw const NotABios();
    await Directory(folder).create(recursive: true);
    final to = await _freeFor(chosen, bytes);
    await _copy(chosen, to);
    if (platform != RetroPlatform.ps2) return;
    final name = p.basenameWithoutExtension(path).toLowerCase();
    final stem = p.basenameWithoutExtension(to.path);
    await for (final entry in chosen.parent.list()) {
      final extension = p.extension(entry.path);
      final companion = File(p.join(folder, '$stem$extension'));
      if (entry is File &&
          p.basenameWithoutExtension(entry.path).toLowerCase() == name &&
          _ps2Companions.contains(extension.toLowerCase()) &&
          !await companion.exists()) {
        await _copy(entry, companion);
      }
    }
  }

  /// Where in [folder] the BIOS [from], whose content is [bytes], goes: under its own name unless a
  /// different file has it, the same BIOS included where it is already there.
  Future<File> _freeFor(File from, Uint8List bytes) async {
    final stem = p.basenameWithoutExtension(from.path);
    final extension = p.extension(from.path);
    for (var number = 1; ; number++) {
      final to = File(p.join(folder, number == 1 ? '$stem$extension' : '$stem ($number)$extension'));
      if (!await to.exists() || await FileSystemEntity.identical(from.path, to.path)) return to;
      if (await to.length() == bytes.length && _same(await to.readAsBytes(), bytes)) return to;
    }
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var at = 0; at < a.length; at++) {
      if (a[at] != b[at]) return false;
    }
    return true;
  }

  Future<void> _copy(File from, File to) async {
    if (await to.exists() && await FileSystemEntity.identical(from.path, to.path)) return;
    final part = File('${to.path}$_part');
    try {
      await from.copy(part.path);
      await part.rename(to.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  /// Whether [image] is a PS2 BIOS as LRPS2 tells one (`IsBIOS` in its BiosTools.c): its ROM
  /// directory starts with `RESET`, on a 16-byte boundary, and lists a `ROMVER` whose 14 bytes are
  /// in the file. Entries are 16 bytes: a name of ten, two of extra information, the file's size.
  static bool isPs2Bios(Uint8List image) {
    final data = ByteData.sublistView(image);
    String name(int at) => String.fromCharCodes(image.sublist(at, at + 10).takeWhile((byte) => byte != 0));
    for (var start = 0; start + 16 <= image.length; start += 16) {
      if (image[start] != 0x52 || name(start) != 'RESET') continue;
      var offset = 0;
      for (var at = start; at + 16 <= image.length && image[at] != 0; at += 16) {
        if (name(at) == 'ROMVER') return offset + 14 <= image.length;
        offset += (data.getUint32(at + 12, Endian.little) + 15) & ~15;
      }
      return false;
    }
    return false;
  }
}
