import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/input/pointer_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.flutter3d/flutter3d_pointer_lock');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));
  test('A stale runner without the plugin falls back before opening an event stream', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw MissingPluginException(),
    );
    expect(await nativePointerCaptureAvailable(), isFalse);
  });
  test('A registered native pointer plugin is reset and enabled', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'reset');
      return null;
    });
    expect(await nativePointerCaptureAvailable(), isTrue);
  });
}
