# Protocol-106 visual direction

## Identity

Original near-future field equipment, coastal concrete and controlled light.
The UI shares the sharp hierarchy and confident scale of tactical competitive
shooters. Artwork, branding, characters and layouts are original; no Riot
logos, agents, fonts, screenshots or extracted assets are included.

The newer UI request supersedes the roadmap's initial amber-primary proposal.
Coral now identifies primary actions; amber remains a warning color.

| Token | Color | Use |
| --- | --- | --- |
| Carbon | `#0E1722` | Background and dark text on primary actions |
| Gunmetal | `#1C2B38` | Panels |
| Bone | `#ECE8DF` | Primary text |
| Coral | `#FF596A` | Deploy/play and selected edge |
| Cyan | `#65BCC7` | Navigation metadata and information |
| Muted | `#B1BFC7` | Supporting copy |
| Amber | `#E89542` | Warning |

`GameTokens` is the source of truth. `GameColors` retains its existing public
names to keep consumers consistent.

## Typography and interaction

- Rajdhani 600/700: large titles and equipment numerals.
- Barlow 400/600: controls, descriptions and metadata.
- Cairo: bundled Arabic fallback; adding an Arabic translation/RTL navigation
  is a separate task, not implied by including the font.
- Font files come directly from Google Fonts' repository, with OFL notices and
  source checksums under `assets/fonts/`.
- Buttons use a clipped corner, a clear coral primary state, light hover and
  cyan focus border. Keyboard activation and touch targets remain native.
- No continuous decorative animation. Button transitions honor reduced motion.
- Decorative images are excluded from accessibility semantics; text and labels
  are real widgets. Diagnostic overlays are hidden by default and toggled by F3.

## Screens

Home: wide operator/facility artwork, left-aligned oversized title, one primary
play action, right-side field dossier and a restrained navigation header.

Deployment: facility background, numbered sections, only implemented modes,
map image, persistent selected edges and a deployment summary. Small screens
stack the same controls and scroll naturally.

Settings: darker facility artwork, readable native panels and shared type and
button treatments. Pause keeps its gameplay telemetry and action hierarchy.

## Artwork

`operation_dusk.png` and `training_facility.png` were generated with the built-in
image generation tool. The complete prompts, dimensions/checksums and intended
usage are recorded in `assets/ui/sources.json`. These are original concept
illustrations for the UI. The playable warehouse now follows the facility
illustration's concrete fins, glazed roof, balconies, cyan lights, coral paint
and coast using separate 3D geometry; see [Phase 4](../phase-4/README.md).
The illustration remains distinct from a runtime screenshot. No music or new
audio is added.
