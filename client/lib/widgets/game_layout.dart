import 'package:flutter/foundation.dart';

bool get usesTouchControls =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
