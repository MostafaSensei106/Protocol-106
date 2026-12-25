# Phase 0 — reliable foundation and visual identity

The agreed first slice is **Training Facility / RANGE 106**, with **M4A1 and
M1911** as the initial weapon pair. Linux desktop is the first verification
target; existing touch layouts remain supported by regression tests.

## Current decisions

- Keep the fixed 120 Hz simulation and existing gameplay systems.
- Bridge legacy +Z-forward gameplay to Scene 0.25's right-handed rendering at
  `GameSceneSpace`; preserve map manifests and authored skeletal animation.
- Use original tactical industrial artwork, navy/bone/coral/cyan UI tokens,
  Rajdhani headings, Barlow text and Cairo as an Arabic fallback.
- Native Flutter controls remain interactive above decorative bitmap artwork.
  No rasterized UI text or remotely loaded fonts.
- **Benchmark execution is deferred at the user's request.** The measurement
  tools are prepared, but no performance baseline or bottleneck is claimed.

## Evidence and acceptance

| Work | Evidence / status |
| --- | --- |
| Scene 0.25.1 migration | CPU coordinate, picking, animation and terrain-channel regression tests |
| Terrain shader budget | Six user samplers plus engine samplers, retaining AO/roughness in alpha |
| Lobby, deployment, settings and menu identity | Actual Flutter views, embedded original images and local fonts |
| Responsive controls | Phone portrait/landscape widget tests and native UI capture tool |
| Performance baseline | Deferred; remains an open Phase 0 exit condition |
| Full native movement/combat session | Still required before closing the engine/gameplay gate |
| Source/license inventory | New UI assets recorded; existing audio inventory needs reconciliation |

See [visual direction](VISUAL_DIRECTION.md), [map and weapon brief](FIRST_SLICE.md)
and [engineering audit](ENGINEERING_AUDIT.md).

## Reproduce

```sh
flutter pub get
flutter analyze
flutter test
flutter build linux --debug -t tool/ui_preview.dart
P106_UI_SCREEN=home build/linux/x64/debug/bundle/protocol106_client
P106_UI_SCREEN=deployment build/linux/x64/debug/bundle/protocol106_client
P106_UI_SCREEN=settings build/linux/x64/debug/bundle/protocol106_client
P106_UI_SCREEN=home P106_UI_MOBILE=1 build/linux/x64/debug/bundle/protocol106_client
```

The UI preview saves actual rendered frames under `/tmp/protocol106-ui/` and
closes itself. It uses the production widgets. Build the game again with
`flutter build linux --debug -t lib/main.dart` before distributing a game binary;
the preview is a separate development entrypoint.

Prepared performance tooling, for later use only:

```sh
flutter build linux --profile -t tool/benchmark.dart
python3 tool/run_benchmarks.py --output /tmp/protocol106-baseline
```

Defaults are 10 seconds settling, 60 seconds measurement, three independent
runs of each scenario. Debug output is never a performance baseline. Empty
samples fail, adaptive quality stays off, GPU time is explicitly unavailable,
and source/hardware/build metadata accompany the raw JSON results.
