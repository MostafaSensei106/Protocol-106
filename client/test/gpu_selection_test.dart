import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/rendering/gpu_selection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'DRM inventory deduplicates PCI devices and retains IDs without pciutils',
    () async {
      final root = await Directory.systemTemp.createTemp('p106-gpu-test-');
      addTearDown(() => root.delete(recursive: true));
      Future<void> card(String name, String contents) async {
        final folder = Directory('${root.path}/$name/device');
        await folder.create(recursive: true);
        await File('${folder.path}/uevent').writeAsString(contents);
      }

      const nv =
          'DRIVER=nvidia\nPCI_ID=10DE:249D\nPCI_SLOT_NAME=0000:01:00.0\n';
      await card('card1', nv);
      await card('card3', nv);
      await card(
        'card2',
        'DRIVER=amdgpu\nPCI_ID=1002:1638\nPCI_SLOT_NAME=0000:06:00.0\n',
      );
      await card('card1-HDMI-A-1', nv);
      await card('card5', 'PCI_ID=10DE:0000\nPCI_SLOT_NAME=../../bad\n');
      final adapters = await discoverLinuxAdapters(
        drmDirectory: root.path,
        pciNames: () async =>
            '0000:01:00.0 "VGA compatible controller" "NVIDIA" "RTX Laptop"',
      );
      expect(adapters.map((v) => v.id), ['0000:01:00.0', '0000:06:00.0']);
      expect(adapters.first.name, 'RTX Laptop');
      expect(adapters.last.name, 'PCI 1002:1638');
      expect(adapters.every((v) => v.selectable), isTrue);
      final fallback = await discoverLinuxAdapters(
        drmDirectory: root.path,
        pciNames: () async => throw ProcessException('lspci', []),
      );
      expect(fallback.length, 2);
      expect(fallback.first.name, 'PCI 10DE:249D');
      expect(
        (await discoverLinuxAdapters(
          drmDirectory: '${root.path}/missing',
          pciNames: () async => '',
        )).isEmpty,
        isTrue,
      );
    },
  );

  test('Selection bridge preserves saved/startup distinction and propagates restart errors', () async {
    final calls = <String>[];
    var saved = 'auto';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(GpuSelectionService.channel, (
      call,
    ) async {
      calls.add(call.method);
      return switch (call.method) {
        'configuration' => {'saved': saved, 'startup': 'auto', 'warning': ''},
        'select' => saved = call.arguments as String,
        'restart' => throw PlatformException(
          code: 'restart',
          message: 'Executable unavailable',
        ),
        _ => null,
      };
    });
    addTearDown(
      () =>
          messenger.setMockMethodCallHandler(GpuSelectionService.channel, null),
    );
    const service = GpuSelectionService();
    await service.select('0000:01:00.0');
    final config = await service.configuration();
    expect(config['saved'], '0000:01:00.0');
    expect(config['startup'], 'auto');
    await expectLater(service.restart(), throwsA(isA<PlatformException>()));
    expect(calls, ['select', 'configuration', 'restart']);
  });
}
