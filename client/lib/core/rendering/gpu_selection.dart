import 'dart:io';

import 'package:flutter/services.dart';

final class GraphicsAdapter {
  const GraphicsAdapter(this.id, this.name, this.driver, this.vendor);
  final String id, name, driver, vendor;
  bool get selectable =>
      ['nvidia', 'amdgpu', 'i915', 'xe', 'nouveau'].contains(driver);
}

/// Discovery runs once on the settings page, outside the frame loop.
Future<List<GraphicsAdapter>> discoverLinuxAdapters({
  String drmDirectory = '/sys/class/drm',
  Future<String> Function()? pciNames,
}) async {
  final adapters = <String, GraphicsAdapter>{};
  var names = <String, String>{};
  try {
    final output =
        await (pciNames?.call() ??
            Process.run('lspci', ['-Dmm'])
                .timeout(const Duration(seconds: 2))
                .then((result) => '${result.stdout}'));
    for (final line in output.split('\n')) {
      final fields = RegExp(r'"([^"]*)"')
          .allMatches(line)
          .map((m) => m[1]!)
          .toList();
      if (fields.length >= 3) names[line.split(' ').first] = fields[2];
    }
  } on ProcessException {
    // Vendor/device IDs still identify an adapter without optional pciutils.
  } on Exception {
    names = {};
  }
  final directory = Directory(drmDirectory);
  if (!await directory.exists()) return [];
  await for (final entry in directory.list()) {
    if (!RegExp(r'^card\d+$').hasMatch(entry.path.split('/').last)) continue;
    try {
      final values = <String, String>{};
      for (final line in await File(
        '${entry.path}/device/uevent',
      ).readAsLines()) {
        final equals = line.indexOf('=');
        if (equals > 0) {
          values[line.substring(0, equals)] = line.substring(equals + 1);
        }
      }
      final id = values['PCI_SLOT_NAME'], vendor = values['PCI_ID'];
      if (id == null ||
          vendor == null ||
          !RegExp(r'^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\.[0-7]$')
              .hasMatch(id)) {
        continue;
      }
      adapters[id] = GraphicsAdapter(
        id,
        names[id] ?? 'PCI $vendor',
        values['DRIVER'] ?? 'unbound',
        vendor,
      );
    } on FileSystemException {
      // A hot-unplugged or non-PCI display node is not a selectable GPU.
    }
  }
  final result = adapters.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  return result;
}

final class GpuSelectionService {
  const GpuSelectionService();
  static const channel = MethodChannel('protocol106/graphics');
  Future<Map<String, dynamic>> configuration() async =>
      Map<String, dynamic>.from(
        await channel.invokeMapMethod<String, dynamic>('configuration') ?? {},
      );
  Future<void> select(String id) => channel.invokeMethod('select', id);
  Future<void> restart() => channel.invokeMethod('restart');
}
