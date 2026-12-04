import 'dart:convert';
import 'dart:typed_data';

Map<String, dynamic> validateGlb(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 20 ||
      data.getUint32(0, Endian.little) != 0x46546c67 ||
      data.getUint32(4, Endian.little) != 2 ||
      data.getUint32(8, Endian.little) != bytes.length) {
    throw const FormatException(
      'GLB: expected a complete glTF 2.0 binary container',
    );
  }
  var offset = 12;
  Map<String, dynamic>? document;
  var chunks = 0;
  var binaryLength = 0;
  while (offset < bytes.length) {
    if (offset + 8 > bytes.length) {
      throw const FormatException('GLB: truncated chunk header');
    }
    final size = data.getUint32(offset, Endian.little);
    final type = data.getUint32(offset + 4, Endian.little);
    offset += 8;
    if (size % 4 != 0 || offset + size > bytes.length) {
      throw const FormatException('GLB: invalid chunk length');
    }
    if (chunks == 0) {
      if (type != 0x4e4f534a) {
        throw const FormatException('GLB: JSON must be the first chunk');
      }
      final value = jsonDecode(
        utf8.decode(bytes.sublist(offset, offset + size)),
      );
      if (value is! Map<String, dynamic>) {
        throw const FormatException('GLB: invalid JSON document');
      }
      document = value;
    } else if (chunks == 1 && type == 0x004e4942) {
      binaryLength = size;
    } else {
      throw const FormatException(
        'GLB: only JSON and an optional BIN chunk are supported',
      );
    }
    chunks++;
    offset += size;
  }
  if (document?['asset']?['version'] != '2.0' ||
      document?['meshes'] is! List ||
      (document!['meshes'] as List).isEmpty) {
    throw const FormatException('GLB: expected glTF 2.0 render meshes');
  }
  final buffers = document['buffers'] as List? ?? [];
  if (buffers.length != 1 ||
      buffers.first is! Map ||
      buffers.first['uri'] != null ||
      buffers.first['byteLength'] is! int ||
      buffers.first['byteLength'] > binaryLength ||
      binaryLength - (buffers.first['byteLength'] as int) > 3) {
    throw const FormatException(
      'GLB: level geometry must use one embedded binary buffer',
    );
  }
  for (final image in document['images'] as List? ?? []) {
    if (image is! Map ||
        (image['uri'] != null &&
            !(image['uri'] as String).startsWith('data:'))) {
      throw const FormatException(
        'GLB: textures must be embedded; external image URI found',
      );
    }
  }
  return document;
}
