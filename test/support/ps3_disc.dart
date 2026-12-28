import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Writes the PARAM.SFO of an extracted PS3 disc in [folder], whose PS3_GAME is there, with one
/// value: the title ID BLUS01234.
void writePs3Title(String folder) {
  const key = 'TITLE_ID\x00';
  const value = 'BLUS01234\x00';
  const keyStart = 36;
  const valueStart = keyStart + key.length;
  final bytes = ByteData(valueStart + value.length)
    ..setUint32(0, 0x00505346)
    ..setUint32(8, keyStart, Endian.little)
    ..setUint32(12, valueStart, Endian.little)
    ..setUint32(16, 1, Endian.little)
    ..setUint16(22, 0x0204, Endian.little)
    ..setUint32(24, value.length, Endian.little);
  final data = bytes.buffer.asUint8List();
  data.setRange(keyStart, valueStart, key.codeUnits);
  data.setRange(valueStart, data.length, value.codeUnits);
  File(p.join(folder, 'PS3_GAME', 'PARAM.SFO')).writeAsBytesSync(data);
}
