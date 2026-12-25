import 'package:flutter/widgets.dart';

/// Protocol-106's initial industrial field-equipment palette.
abstract final class GameTokens {
  static const carbon = Color(0xff0e1722);
  static const gunmetal = Color(0xff1c2b38);
  static const bone = Color(0xffece8df);
  static const coral = Color(0xffff596a);
  static const amber = Color(0xffe89542);
  static const cyan = Color(0xff65bcc7);
  static const muted = Color(0xffb1bfc7);
  static const line = Color(0xff405361);
  static const success = Color(0xff87c995);
  static const warning = amber;
  static const danger = Color(0xffff8c82);
  static const panel = Color(0xe61b2936);
  static const space = 8.0;
  static const transition = Duration(milliseconds: 140);
  static const interfaceFont = 'Barlow';
  static const displayFont = 'Rajdhani';
  static const fontFallback = ['Cairo'];
}
