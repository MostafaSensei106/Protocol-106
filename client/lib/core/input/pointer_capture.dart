import 'package:flutter/services.dart';

/// Probe the method channel before PointerLock opens its native event stream.
Future<bool> nativePointerCaptureAvailable() async {
  try {
    await const MethodChannel('dev.flutter3d/flutter3d_pointer_lock')
        .invokeMethod<void>('reset');
    return true;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
