import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

(int, int) jpegSize(Uint8List data) {
  var offset = 2;
  while (offset + 8 < data.length) {
    if (data[offset] != 255) {
      offset++;
      continue;
    }
    final marker = data[offset + 1];
    offset += 2;
    if (marker == 0xd8 || marker == 0xd9) continue;
    final length = (data[offset] << 8) | data[offset + 1];
    if ([0xc0, 0xc1, 0xc2].contains(marker)) {
      return (
        (data[offset + 5] << 8) | data[offset + 6],
        (data[offset + 3] << 8) | data[offset + 4],
      );
    }
    if (length < 2) break;
    offset += length;
  }
  throw const FormatException('JPEG dimensions missing');
}

void main() {
  test('PBR maps are the actual requested 1K/2K sources and stay within the download budget', () {
    final records = jsonDecode(
      File('assets/resources/materials/sources.json').readAsStringSync(),
    ) as List;
    var bytes = 0;
    expect(records.map((record) => record['id']).toSet(), {
      'concrete_floor_02',
      'painted_plaster_wall',
      'blue_metal_plate',
      'plywood',
      'gravelly_sand',
      'brown_mud_03',
    });
    for (final record in records) {
      expect(record['license'], 'CC0-1.0');
      final size = record['resolution'] == '2k' ? 2048 : 1024;
      for (final map in record['maps']) {
        final data = File(map['path'] as String).readAsBytesSync();
        bytes += data.length;
        expect(jpegSize(data), (size, size));
        expect(data.length, map['bytes']);
      }
    }
    expect(bytes, lessThan(18 * 1024 * 1024));
  });
}
