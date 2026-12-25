import 'package:flutter/widgets.dart';

/// Protocol-106's initial industrial field-equipment palette.
abstract final class GameTokens {
  static const carbon = Color(0xff101418);
  static const gunmetal = Color(0xff272f35);
  static const bone = Color(0xffe1dfd5);
  static const amber = Color(0xffe89542);
  static const cyan = Color(0xff65bcc7);
  static const muted = Color(0xffa7b1b7);
  static const line = Color(0xff47555f);
  static const success = Color(0xff87c995);
  static const warning = amber;
  static const danger = Color(0xffff8c82);
  static const panel = Color(0xed272f35);
  static const space = 8.0;
  static const transition = Duration(milliseconds: 140);
  static const interfaceFont = 'monospace';
}
