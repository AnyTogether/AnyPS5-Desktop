import 'dart:typed_data';

/// A file parallel-ps3 takes for a whole PS3UPDAT.PUP by its header, with nothing of Sony's in it:
/// the magic, then the package version, the image version, the file count, the header length and
/// the data length, big-endian, as the core's Loader/PUP.h lays `PUPHeader` out, then [data].
Uint8List ps3UpdateStandIn({List<int> data = const [1, 2, 3, 4]}) {
  final header = ByteData(48);
  for (final (index, byte) in 'SCEUF'.codeUnits.indexed) {
    header.setUint8(index, byte);
  }
  header
    ..setUint64(8, 1)
    ..setUint64(24, 1)
    ..setUint64(32, 48)
    ..setUint64(40, data.length);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...data]);
}
