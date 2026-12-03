import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lightweight, production-safe BlocObserver.
///
/// Set [enableLogging] to `true` (e.g. in debug builds) to print detailed
/// bloc lifecycle state changes. Defaults to `kDebugMode`.
final class AppBlocObserver extends BlocObserver {
  const AppBlocObserver({this.enableLogging = kDebugMode, this.maxWidth = 80});

  /// Controls whether logs are printed. Defaults to `kDebugMode`.
  final bool enableLogging;

  final int maxWidth;

  // Pure Dart ANSI Escape Codes
  static const _resetColor = '\x1B[0m';
  static const _blueColor = '\x1B[34m';
  static const _redColor = '\x1B[31m';
  static const _greenColor = '\x1B[32m';

  bool get _shouldLog => kDebugMode && enableLogging;

  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    if (!_shouldLog) return;

    _printBoxed(
      header: '🚀 onCreate ══ ${bloc.runtimeType}',
      colorAnsi: _greenColor,
    );
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    if (!_shouldLog) return;

    _printBoxed(
      header: '✨ onChange ══ ${bloc.runtimeType}',
      text: _formatChange(change),
      colorAnsi: _blueColor,
    );
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    if (!_shouldLog) return;

    _printBoxed(
      header: '🚨 onError ══ ${bloc.runtimeType}',
      text: error.toString(),
      colorAnsi: _redColor,
    );
  }

  @override
  void onClose(BlocBase bloc) {
    super.onClose(bloc);
    if (!_shouldLog) return;

    _printBoxed(
      header: '👋 onClose ══ ${bloc.runtimeType}',
      colorAnsi: _redColor,
    );
  }

  void _printBoxed({
    required String header,
    required String colorAnsi,
    String? text,
  }) {
    final buffer = StringBuffer()
      ..writeln('$colorAnsi╔╣ $header')
      ..writeln('║ ${DateTime.now().toIso8601String()}');

    if (text != null && text.isNotEmpty) {
      final lines = _splitLinesIfNeeded(text);
      for (final line in lines) {
        buffer.writeln('║ $line');
      }
    }

    buffer.write('╚═${'═' * maxWidth}═╝$_resetColor');

    dev.log(buffer.toString(), name: 'BLOC');
  }

  String _formatChange(Change change) {
    final current = change.currentState.runtimeType;
    final next = change.nextState.runtimeType;
    return 'CurrentState: $current\nNextState:    $next\nDetails:$change';
  }

  List<String> _splitLinesIfNeeded(String text) {
    final lines = <String>[];
    var start = 0;
    while (start < text.length) {
      var end = start + maxWidth;
      if (end >= text.length) {
        end = text.length;
      } else {
        final lastSpace = text.lastIndexOf(', ', end);
        if (lastSpace > start) {
          end = lastSpace + 1;
        }
      }
      lines.add(text.substring(start, end).trim());
      start = end;
    }
    return lines;
  }
}
