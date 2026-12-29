import 'dart:async';
import 'dart:math' as math;

import '../../../core/audio/game_audio.dart';
import '../../../core/rendering/sky_clock.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/game_settings.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';
import '../../../widgets/operation_backdrop.dart';
import 'gpu_settings_panel.dart';
import 'keyboard_bindings_editor.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late int _tab;
  GameAudio? _previewAudio;
  final _expanded = <String>{};
  static const _tabs = [
    'GRAPHICS',
    'ENVIRONMENT',
    'CONTROLS',
    'AUDIO',
    'GAMEPLAY',
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, _tabs.length - 1);
    if (!GameAudio.hasActive) {
      final audio = GameAudio();
      _previewAudio = audio;
      unawaited(
        audio.initialize().catchError((Object error) {
          debugPrint('Settings audio preview unavailable: $error');
        }),
      );
    }
  }

  @override
  void dispose() {
    _previewAudio?.dispose();
    super.dispose();
  }

  void _previewVoice(GameSettings settings, SoundCue cue) {
    _previewAudio?.applySettings(settings);
    GameAudio.interface(cue);
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: (_, event) {
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.escape) {
        Navigator.of(context).pop();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },
    child: OperationBackdrop(
      facility: true,
      dim: true,
      child: SafeArea(
        child: BlocBuilder<SettingsCubit, GameSettings>(
          builder: (context, s) {
            final cubit = context.read<SettingsCubit>();
            final mobile = usesTouchControls;
            return Column(
              children: [
                Padding(
                  padding: mobile
                      ? const EdgeInsets.fromLTRB(12, 8, 12, 8)
                      : const EdgeInsets.fromLTRB(28, 22, 28, 16),
                  child: Row(
                    children: [
                      GameButton(
                        label: '← BACK',
                        compact: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      SizedBox(width: mobile ? 12 : 22),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SETTINGS',
                              style: gameText(
                                size: mobile ? 18 : 26,
                                weight: FontWeight.w800,
                                spacing: 2,
                              ),
                            ),
                            if (!mobile)
                              Text(
                                'FIELD LAB / PERSONAL SETUP',
                                style: gameText(
                                  size: 9,
                                  color: GameColors.teal,
                                ),
                              ),
                          ],
                        ),
                      ),
                      GameButton(
                        label: 'RESET',
                        compact: true,
                        onPressed: cubit.reset,
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: GameColors.line),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 16,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(
                        _tabs.length,
                        (i) => GameButton(
                          label: _tabs[i],
                          compact: true,
                          primary: _tab == i,
                          onPressed: () => setState(() => _tab = i),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: switch (_tab) {
                            0 => [
                              const GpuSettingsPanel(),
                              _section(
                                'RENDERING',
                                'Presets reset lighting, exposure and effects to a neutral look. Audio and controls stay as set.',
                              ),
                              _choices(
                                'QUALITY PRESET',
                                GraphicsPreset.values
                                    .map(
                                      (v) => (
                                        v.name.toUpperCase(),
                                        v == s.graphicsPreset,
                                        () => cubit.applyPreset(v),
                                      ),
                                    )
                                    .toList(),
                              ),
                              _slider(
                                'RENDER RESOLUTION',
                                '${(s.renderScale * 100).round()}%',
                                s.renderScale,
                                0.6,
                                1,
                                (v) => cubit.update(s.copyWith(renderScale: v)),
                              ),
                              _choices(
                                'EDGE SMOOTHING',
                                EdgeSmoothing.values
                                    .map(
                                      (v) => (
                                        v.name.toUpperCase(),
                                        v == s.smoothing,
                                        () => cubit.update(
                                          s.copyWith(smoothing: v),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              _choices(
                                'FRAME RATE LIMIT',
                                [30, 60, 120]
                                    .map(
                                      (v) => (
                                        '$v FPS',
                                        v == s.frameRateLimit,
                                        () => cubit.update(
                                          s.copyWith(frameRateLimit: v),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              _details('LIGHTING & EFFECTS', [
                                _toggle(
                                  'DYNAMIC SHADOWS',
                                  'Sunlight and supported local lights cast shadows.',
                                  s.shadows,
                                  (v) => cubit.update(s.copyWith(shadows: v)),
                                ),
                                _toggle(
                                  'GLOBAL ILLUMINATION',
                                  'Live probe bounce lighting. Adds rendering work.',
                                  s.globalIllumination,
                                  (v) => cubit.update(
                                    s.copyWith(globalIllumination: v),
                                  ),
                                ),
                                _toggle(
                                  'CONTACT SHADOWS',
                                  'Fine shadowing where surfaces meet. Requires shadows.',
                                  s.contactShadows,
                                  (v) => cubit.update(
                                    s.copyWith(contactShadows: v),
                                  ),
                                ),
                                _toggle(
                                  'AMBIENT OCCLUSION',
                                  'Soft contact shading under objects.',
                                  s.ambientOcclusion,
                                  (v) => cubit.update(
                                    s.copyWith(ambientOcclusion: v),
                                  ),
                                ),
                                _toggle(
                                  'SCREEN REFLECTIONS',
                                  'Reflections on glossy surfaces. Uses extra rendering time.',
                                  s.screenReflections,
                                  (v) => cubit.update(
                                    s.copyWith(screenReflections: v),
                                  ),
                                ),
                                _slider(
                                  'OCCLUSION STRENGTH',
                                  s.aoIntensity.toStringAsFixed(2),
                                  s.aoIntensity,
                                  0,
                                  1.5,
                                  (v) =>
                                      cubit.update(s.copyWith(aoIntensity: v)),
                                ),
                                _slider(
                                  'OCCLUSION RADIUS',
                                  '${s.aoRadius.toStringAsFixed(2)} m',
                                  s.aoRadius,
                                  .05,
                                  1,
                                  (v) => cubit.update(s.copyWith(aoRadius: v)),
                                ),
                                _slider(
                                  'REFLECTION STRENGTH',
                                  s.reflectionIntensity.toStringAsFixed(2),
                                  s.reflectionIntensity,
                                  0,
                                  1,
                                  (v) => cubit.update(
                                    s.copyWith(reflectionIntensity: v),
                                  ),
                                ),
                                _toggle(
                                  'LIGHT BLOOM',
                                  'A restrained glow around bright lights.',
                                  s.bloom,
                                  (v) => cubit.update(s.copyWith(bloom: v)),
                                ),
                                _toggle(
                                  'ADAPTIVE QUALITY',
                                  'Lower the render scale when frames exceed the budget.',
                                  s.adaptiveQuality,
                                  (v) => cubit.update(
                                    s.copyWith(adaptiveQuality: v),
                                  ),
                                ),
                                Text(
                                  'MSAA uses the renderer fallback on unsupported GPUs. Frame rate is a limit, not a performance guarantee.',
                                  style: gameText(
                                    size: 10,
                                    color: GameColors.muted,
                                  ),
                                ),
                              ]),
                            ],
                            1 => [
                              _section(
                                'ATMOSPHERE',
                                'Shape the daylight and distance haze.',
                              ),
                              _choices(
                                'SKY / WEATHER',
                                SkyPreset.values
                                    .map(
                                      (v) => (
                                        v.name.toUpperCase(),
                                        s.skyPreset == v,
                                        () => cubit.update(
                                          s.copyWith(
                                            skyPreset: v,
                                            timeOfDay: v.hour,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              _slider(
                                'TIME OF DAY',
                                '${s.timeOfDay.toStringAsFixed(1)} h',
                                s.timeOfDay,
                                0,
                                24,
                                (v) => cubit.update(s.copyWith(timeOfDay: v)),
                              ),
                              _toggle(
                                'DAY / NIGHT CYCLE',
                                'Advance the sun while playing.',
                                s.dayCycle,
                                (v) => cubit.update(s.copyWith(dayCycle: v)),
                              ),
                              _slider(
                                'DAY LENGTH',
                                '${s.dayMinutes.round()} min',
                                s.dayMinutes,
                                1,
                                120,
                                (v) => cubit.update(s.copyWith(dayMinutes: v)),
                              ),
                              _slider(
                                'CLOUD SPEED',
                                s.cloudSpeed.toStringAsFixed(1),
                                s.cloudSpeed,
                                0,
                                5,
                                (v) => cubit.update(s.copyWith(cloudSpeed: v)),
                              ),
                              _details('EYE ADAPTATION & EXPOSURE', [
                                _toggle(
                                  'EYE ADAPTATION',
                                  'Your view gradually adjusts between sunlight and sheltered rooms.',
                                  s.autoExposure,
                                  (v) =>
                                      cubit.update(s.copyWith(autoExposure: v)),
                                ),
                                _slider(
                                  'EXPOSURE COMPENSATION',
                                  '${(math.log(s.exposure) / math.ln2).toStringAsFixed(2)} EV',
                                  math.log(s.exposure) / math.ln2,
                                  math.log(.4) / math.ln2,
                                  math.log(2.5) / math.ln2,
                                  (v) => cubit.update(
                                    s.copyWith(
                                      exposure: math.pow(2, v).toDouble(),
                                    ),
                                  ),
                                ),
                              ]),
                              _details('HEIGHT & VOLUMETRIC FOG', [
                                _toggle(
                                  'HEIGHT FOG',
                                  'Ground mist and aerial perspective.',
                                  s.fogEnabled,
                                  (v) =>
                                      cubit.update(s.copyWith(fogEnabled: v)),
                                ),
                                _toggle(
                                  'LOCAL VOLUMETRIC FOG',
                                  'Light shafts through warehouse air. Available on Balanced and High.',
                                  s.volumetricFog,
                                  (v) => cubit.update(
                                    s.copyWith(volumetricFog: v),
                                  ),
                                ),
                                _choices(
                                  'FOG COLOR',
                                  FogTint.values
                                      .map(
                                        (v) => (
                                          v.name.toUpperCase(),
                                          v == s.fogTint,
                                          () => cubit.update(
                                            s.copyWith(fogTint: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                _slider(
                                  'FOG DENSITY',
                                  s.fogDensity.toStringAsFixed(3),
                                  s.fogDensity,
                                  0,
                                  0.06,
                                  (v) =>
                                      cubit.update(s.copyWith(fogDensity: v)),
                                ),
                                _slider(
                                  'FOG START DISTANCE',
                                  s.fogStart.toStringAsFixed(0),
                                  s.fogStart,
                                  0,
                                  50,
                                  (v) => cubit.update(s.copyWith(fogStart: v)),
                                ),
                                _slider(
                                  'HEIGHT FALLOFF',
                                  s.fogHeightFalloff.toStringAsFixed(2),
                                  s.fogHeightFalloff,
                                  0,
                                  1,
                                  (v) => cubit.update(
                                    s.copyWith(fogHeightFalloff: v),
                                  ),
                                ),
                                _slider(
                                  'SUN SCATTER',
                                  s.fogSunScatter.toStringAsFixed(2),
                                  s.fogSunScatter,
                                  0,
                                  1,
                                  (v) => cubit.update(
                                    s.copyWith(fogSunScatter: v),
                                  ),
                                ),
                              ]),
                              _details('LIGHT MIXER', [
                                _slider(
                                  'SKY LIGHT',
                                  s.environmentLight.toStringAsFixed(2),
                                  s.environmentLight,
                                  0.1,
                                  2,
                                  (v) => cubit.update(
                                    s.copyWith(environmentLight: v),
                                  ),
                                ),
                                _slider(
                                  'SUN LIGHT',
                                  s.sunLight.toStringAsFixed(2),
                                  s.sunLight,
                                  0,
                                  5,
                                  (v) => cubit.update(s.copyWith(sunLight: v)),
                                ),
                              ]),
                              _details('COLOR & BLOOM', [
                                _slider(
                                  'BLOOM STRENGTH',
                                  s.bloomIntensity.toStringAsFixed(2),
                                  s.bloomIntensity,
                                  0,
                                  0.5,
                                  (v) => cubit.update(
                                    s.copyWith(bloomIntensity: v),
                                  ),
                                ),
                                _slider(
                                  'CONTRAST',
                                  s.contrast.toStringAsFixed(2),
                                  s.contrast,
                                  0.7,
                                  1.4,
                                  (v) => cubit.update(s.copyWith(contrast: v)),
                                ),
                                _slider(
                                  'SATURATION',
                                  s.saturation.toStringAsFixed(2),
                                  s.saturation,
                                  0,
                                  1.5,
                                  (v) =>
                                      cubit.update(s.copyWith(saturation: v)),
                                ),
                                _slider(
                                  'COLOR TEMPERATURE',
                                  s.temperature.toStringAsFixed(2),
                                  s.temperature,
                                  -1,
                                  1,
                                  (v) =>
                                      cubit.update(s.copyWith(temperature: v)),
                                ),
                              ]),
                            ],
                            2 => [
                              _section(
                                'LOOK & MOVEMENT',
                                'Desktop mouse capture and touch controls.',
                              ),
                              _slider(
                                'LOOK SENSITIVITY',
                                (s.sensitivity * 1000).toStringAsFixed(1),
                                s.sensitivity,
                                0.0003,
                                0.005,
                                (v) => cubit.update(s.copyWith(sensitivity: v)),
                              ),
                              _slider(
                                'FIELD OF VIEW',
                                '${s.fieldOfView.round()}°',
                                s.fieldOfView,
                                60,
                                100,
                                (v) => cubit.update(s.copyWith(fieldOfView: v)),
                              ),
                              _toggle(
                                'INVERT VERTICAL LOOK',
                                'Invert the camera Y axis.',
                                s.invertY,
                                (v) => cubit.update(s.copyWith(invertY: v)),
                              ),
                              _toggle(
                                'SMOOTH CAMERA',
                                'Filter mouse micro-jitter at the cost of a little latency.',
                                s.smoothLook,
                                (v) => cubit.update(s.copyWith(smoothLook: v)),
                              ),
                              _slider(
                                'AIM SENSITIVITY MULTIPLIER',
                                '${s.adsSensitivityScale.toStringAsFixed(2)}×',
                                s.adsSensitivityScale,
                                .25,
                                1.5,
                                (value) => cubit.update(
                                  s.copyWith(adsSensitivityScale: value),
                                ),
                              ),
                              _toggle(
                                'TOGGLE AIM',
                                'Press aim once to raise sights, again to lower them.',
                                s.toggleAim,
                                (value) =>
                                    cubit.update(s.copyWith(toggleAim: value)),
                              ),
                              _toggle(
                                'TOGGLE CROUCH',
                                'Press crouch once to lower your stance, again to stand.',
                                s.toggleCrouch,
                                (value) => cubit.update(
                                  s.copyWith(toggleCrouch: value),
                                ),
                              ),
                              _section(
                                'KEYBOARD MAP',
                                'Choose the keys used in the training arena.',
                              ),
                              const KeyboardBindingsEditor(),
                              _binding('LEFT MOUSE', 'FIRE'),
                              _binding('RIGHT MOUSE', 'AIM'),
                              _binding('ESC', 'PAUSE / RELEASE POINTER'),
                            ],
                            3 => [
                              _section(
                                'MASTER OUTPUT',
                                'Control overall game loudness across all audio channels.',
                              ),
                              _slider(
                                'MASTER VOLUME',
                                '${(s.volume * 100).round()}%',
                                s.volume,
                                0,
                                1,
                                (v) => cubit.update(s.copyWith(volume: v)),
                              ),
                              const SizedBox(height: 12),
                              _section(
                                'KILLSTREAK & ANNOUNCER',
                                'Dedicated control for First Blood, Double Kill, Triple Kill, Multi Kill, Rampage and round callouts.',
                              ),
                              _toggle(
                                'ANNOUNCER CALLOUTS',
                                'Play killstreak and round winner voice lines above combat audio.',
                                s.announcerEnabled,
                                (v) => cubit.update(
                                  s.copyWith(announcerEnabled: v),
                                ),
                              ),
                              _slider(
                                'ANNOUNCER VOICE VOLUME',
                                '${(s.announcerVolume * 100).round()}%',
                                s.announcerVolume,
                                0,
                                1,
                                (v) => cubit.update(
                                  s.copyWith(announcerVolume: v),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 4,
                                  bottom: 18,
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'PREVIEW CALLOUT',
                                      style: gameText(
                                        size: 10,
                                        color: GameColors.muted,
                                      ),
                                    ),
                                    GameButton(
                                      label: 'FIRST BLOOD',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.firstBlood),
                                    ),
                                    GameButton(
                                      label: 'DOUBLE KILL',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.doubleKill),
                                    ),
                                    GameButton(
                                      label: 'TRIPLE KILL',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.tripleKill),
                                    ),
                                    GameButton(
                                      label: 'RAMPAGE',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.multiKill),
                                    ),
                                    GameButton(
                                      label: 'DOMINATING',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.dominating),
                                    ),
                                    GameButton(
                                      label: 'UNSTOPPABLE',
                                      compact: true,
                                      onPressed: () => _previewVoice(
                                        s,
                                        SoundCue.unstoppable,
                                      ),
                                    ),
                                    GameButton(
                                      label: 'ANNIHILATION',
                                      compact: true,
                                      onPressed: () => _previewVoice(
                                        s,
                                        SoundCue.annihilation,
                                      ),
                                    ),
                                    GameButton(
                                      label: 'ERADICATION',
                                      compact: true,
                                      onPressed: () => _previewVoice(
                                        s,
                                        SoundCue.eradication,
                                      ),
                                    ),
                                    GameButton(
                                      label: 'HEADSHOT',
                                      compact: true,
                                      onPressed: () =>
                                          _previewVoice(s, SoundCue.headshot),
                                    ),
                                  ],
                                ),
                              ),
                              _section(
                                'COMBAT & WORLD MIX',
                                'Fine-tune gunfire, movement, map ambience and interface feedback.',
                              ),
                              _slider(
                                'WEAPONS & IMPACTS',
                                '${(s.effectsVolume * 100).round()}%',
                                s.effectsVolume,
                                0,
                                1,
                                (v) =>
                                    cubit.update(s.copyWith(effectsVolume: v)),
                              ),
                              _slider(
                                'FOOTSTEPS',
                                '${(s.footstepsVolume * 100).round()}%',
                                s.footstepsVolume,
                                0,
                                1,
                                (v) => cubit.update(
                                  s.copyWith(footstepsVolume: v),
                                ),
                              ),
                              _slider(
                                'AMBIENT & ENVIRONMENT',
                                '${(s.ambientVolume * 100).round()}%',
                                s.ambientVolume,
                                0,
                                1,
                                (v) =>
                                    cubit.update(s.copyWith(ambientVolume: v)),
                              ),
                              _slider(
                                'UI & MENU SOUNDS',
                                '${(s.uiVolume * 100).round()}%',
                                s.uiVolume,
                                0,
                                1,
                                (v) => cubit.update(s.copyWith(uiVolume: v)),
                              ),
                            ],
                            _ => [
                              _section(
                                'CAMERA & HUD',
                                'Keep the feedback, or choose a steadier view.',
                              ),
                              _slider(
                                'CAMERA & WEAPON MOTION',
                                '${(s.weaponSway * 100).round()}%',
                                s.weaponSway,
                                0,
                                1,
                                (v) => cubit.update(s.copyWith(weaponSway: v)),
                              ),
                              _slider(
                                'CROSSHAIR SIZE',
                                '${(s.crosshairScale * 100).round()}%',
                                s.crosshairScale,
                                0.6,
                                1.5,
                                (v) =>
                                    cubit.update(s.copyWith(crosshairScale: v)),
                              ),
                              _toggle(
                                'HIT CONFIRMATION',
                                'Show a hit marker when a target takes damage.',
                                s.hitMarkers,
                                (v) => cubit.update(s.copyWith(hitMarkers: v)),
                              ),
                            ],
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'SETTINGS SAVE AUTOMATICALLY ON THIS DEVICE',
                    style: gameText(size: 9, color: GameColors.teal),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
  Widget _details(String title, List<Widget> children) {
    final open = _expanded.contains(title);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: GameButton(
            label: '${open ? '−' : '+'} $title',
            compact: true,
            onPressed: () => setState(() {
              if (open) {
                _expanded.remove(title);
              } else {
                _expanded.add(title);
              }
            }),
          ),
        ),
        if (open) ...children,
      ],
    );
  }

  Widget _section(String title, String caption) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: gameText(size: 19, weight: FontWeight.w800, spacing: 1.5),
        ),
        const SizedBox(height: 8),
        Text(caption, style: gameText(size: 11, color: GameColors.muted)),
      ],
    ),
  );
  Widget _slider(
    String name,
    String display,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 15),
    child: SettingBar(
      label: name,
      value: value,
      min: min,
      max: max,
      onChanged: change,
      display: display,
    ),
  );
  Widget _choices(String label, List<(String, bool, VoidCallback)> options) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: gameText(size: 11, color: GameColors.muted)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: options
                  .map(
                    (v) => GameButton(
                      label: v.$1,
                      compact: true,
                      primary: v.$2,
                      onPressed: v.$3,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      );
  Widget _toggle(
    String label,
    String detail,
    bool value,
    ValueChanged<bool> change,
  ) => Semantics(
    label: label,
    toggled: value,
    child: GestureDetector(
      onTap: () => change(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: GameColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: gameText(size: 12)),
                  const SizedBox(height: 6),
                  Text(
                    detail,
                    style: gameText(size: 10, color: GameColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            GameButton(
              label: value ? 'ON' : 'OFF',
              compact: true,
              primary: value,
              onPressed: () => change(!value),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _binding(String key, String action) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        SizedBox(
          width: 180,
          child: Text(key, style: gameText(size: 12, color: GameColors.teal)),
        ),
        Expanded(
          child: Text(
            action,
            style: gameText(size: 11, color: GameColors.muted),
          ),
        ),
      ],
    ),
  );
}
