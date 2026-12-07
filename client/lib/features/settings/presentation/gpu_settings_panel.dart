import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/rendering/gpu_selection.dart';
import '../../../widgets/game_button.dart';

class GpuSettingsPanel extends StatefulWidget {
  const GpuSettingsPanel({super.key});
  @override
  State<GpuSettingsPanel> createState() => _GpuSettingsPanelState();
}

class _GpuSettingsPanelState extends State<GpuSettingsPanel> {
  final _service = const GpuSelectionService();
  List<GraphicsAdapter> _adapters = [];
  String _selected = 'auto', _startup = 'auto', _message = '';
  bool _available = false, _busy = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final configuration = await _service.configuration();
      final adapters = await discoverLinuxAdapters();
      if (!mounted) return;
      setState(() {
        _available = true;
        _adapters = adapters;
        _selected = configuration['saved'] as String? ?? 'auto';
        _startup = configuration['startup'] as String? ?? 'auto';
        _message = configuration['warning'] as String? ?? '';
        _busy = false;
      });
    } on MissingPluginException {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'GPU selection is available in the Linux desktop build.';
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'GPU discovery failed: $error';
        });
      }
    }
  }

  Future<void> _select(String id) async {
    setState(() => _busy = true);
    try {
      await _service.select(id);
      if (mounted) {
        setState(() {
          _selected = id;
          _message = '';
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _message = error.message ?? 'Could not save GPU preference.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restart() async {
    setState(() => _busy = true);
    try {
      await _service.restart();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = error.message ?? 'Restart failed.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(border: Border.all(color: GameColors.line)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GRAPHICS ADAPTER',
          style: gameText(size: 12, color: GameColors.teal),
        ),
        const SizedBox(height: 8),
        Text(
          _busy
              ? 'Detecting graphics adapters…'
              : 'Launch selection: $_startup',
          style: gameText(size: 10),
        ),
        if (_available) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GameButton(
                label: 'SYSTEM DEFAULT',
                compact: true,
                primary: _selected == 'auto',
                onPressed: () {
                  if (!_busy) _select('auto');
                },
              ),
              for (final gpu in _adapters)
                GameButton(
                  label: gpu.name,
                  compact: true,
                  primary: _selected == gpu.id,
                  onPressed: () {
                    if (!_busy && gpu.selectable) _select(gpu.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final gpu in _adapters)
            Text(
              '${gpu.id} · ${gpu.driver}${gpu.selectable ? '' : ' · driver unavailable'}',
              style: gameText(size: 9, color: GameColors.muted),
            ),
          const SizedBox(height: 10),
          Text(
            'Changes apply on the next launch. Restart returns to the main menu. '
            'Launch selection is a driver request, not a measured GPU identity.',
            style: gameText(size: 10, color: GameColors.muted),
          ),
          if (_selected != _startup) ...[
            const SizedBox(height: 12),
            GameButton(
              label: 'RESTART TO APPLY GPU',
              compact: true,
              onPressed: () {
                if (!_busy) _restart();
              },
            ),
          ],
        ],
        if (_message.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_message, style: gameText(size: 10, color: GameColors.muted)),
        ],
      ],
    ),
  );
}
