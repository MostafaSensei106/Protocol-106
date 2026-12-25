import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/input/game_actions.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../../widgets/game_button.dart';

class KeyboardBindingsEditor extends StatefulWidget {
  const KeyboardBindingsEditor({super.key});
  @override
  State<KeyboardBindingsEditor> createState() => _KeyboardBindingsEditorState();
}

class _KeyboardBindingsEditorState extends State<KeyboardBindingsEditor> {
  final _captureFocus = FocusNode();
  GameAction? _editing;
  String? _error;

  void _begin(GameAction action) {
    setState(() {
      _editing = action;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _captureFocus.requestFocus();
    });
  }

  void _cancel() {
    setState(() {
      _editing = null;
      _error = null;
    });
    _captureFocus.unfocus();
  }

  KeyEventResult _capture(FocusNode node, KeyEvent event) {
    final action = _editing;
    if (action == null) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    final cubit = context.read<SettingsCubit>();
    try {
      final map = GameBindings(cubit.state.keyBindings)
          .rebind(action, event.logicalKey);
      unawaited(cubit.update(cubit.state.copyWith(keyBindings: map)));
      _cancel();
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _captureFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final bindings = GameBindings(settings.keyBindings);
    return Focus(
      focusNode: _captureFocus,
      onKeyEvent: _capture,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Select a binding, then press a key. Escape cancels; F3 opens diagnostics.',
            style: gameText(size: 12, color: GameColors.muted),
          ),
          const SizedBox(height: 16),
          if (_editing case final action?) ...[
            Container(
              padding: const EdgeInsets.all(16),
              color: GameColors.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PRESS A KEY FOR ${action.label}',
                    style: gameText(size: 15, color: GameColors.teal),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _error!,
                        style: gameText(size: 12, color: GameColors.accent),
                      ),
                    ),
                  const SizedBox(height: 12),
                  GameButton(
                    label: 'CANCEL',
                    compact: true,
                    onPressed: _cancel,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final action in GameAction.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(action.label, style: gameText(size: 12)),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    label: 'Rebind ${action.label.toLowerCase()}',
                    child: SizedBox(
                      width: 130,
                      child: GameButton(
                        label: _editing == action
                            ? 'PRESS A KEY'
                            : bindings.label(action),
                        compact: true,
                        primary: _editing == action,
                        onPressed: () => _begin(action),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: GameButton(
              label: 'RESET KEYBOARD',
              compact: true,
              onPressed: () {
                _cancel();
                final cubit = context.read<SettingsCubit>();
                unawaited(
                  cubit.update(cubit.state.copyWith(keyBindings: const {})),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
