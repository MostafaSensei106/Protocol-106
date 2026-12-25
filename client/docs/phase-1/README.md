# Phase 1 — input and weapon foundation

This increment extends the existing player, inventory and combat systems.
It does not replace the fixed-step motor, create a second physics loop or
change the map coordinate contract.

## Controls

Settings → Controls now contains persistent keyboard rebinding, an aim
sensitivity multiplier, toggle/hold aim and toggle/hold crouch. Defaults remain
the current game controls: F interacts, E throws smoke, C slides, Q throws flash.
V cycles supported fire modes. Escape and F3 remain reserved for pause and
diagnostics. Left/right Shift, Ctrl and Alt normalize to the same binding.
Mouse wheel cycles carried slots with a bounded repeat interval; touch's switch
button uses the same slot-cycle action.

Conflicting or reserved keys are rejected with an inline explanation. Escape
cancels capture before it can leave the settings page. Reset Keyboard affects
only bindings; the settings reset still restores all settings. Missing fields
in older preferences retain the existing defaults. Invalid binding maps fall
back to defaults rather than hiding a critical action.

Keyboard events resolve to actions; movement samples held keys while one-shot
commands accept only fresh presses. Jump/slide requests survive until the next
fixed step. A fire press/release between ticks also survives as a one-shot edge,
including on touch. Menus, reset and focus loss clear transient controls and
toggle states. HUD pickup/equipment/utility hints and pause-screen controls use
the saved bindings.

## Weapons

`assets/data/weapons.json` is a version 1 content catalogue. It supplies display
names, models, price/slot, ammunition supply, magazine and reserve counts,
cadence, reload duration/commit, equip duration, damage, pellet/spread,
presentation kick and ADS sensitivity, plus supported fire modes.

Startup parses the catalogue atomically and checks model references against the
bundled asset manifest before starting the app. Invalid or incomplete content
shows a content error instead of mixing half-loaded definitions. The six known
weapon types remain the stable inventory/rendering interface. Restart the game
after editing content; live reinstallation during a session is unsupported.

Immutable definitions are separate from `WeaponInstance` ammunition and timers.
The definition table also has matching built-in values for headless consumers
and development entrypoints that do not run the application bootstrap.

M4A1, SCAR-L and MP5A5 support AUTO/SEMI; M1911, M870 and M24 remain SEMI.
V switches only when the weapon is equipped and not reloading. A mode switch
requires releasing the trigger before firing; a held trigger cannot produce an
accidental shot at the transition. Owned weapons retain the selected mode when
dropped or re-equipped; the practice range retains it per weapon until reset.
The HUD shows the active mode on desktop and touch layouts.

Weapon phases expose unequipped, equipping, reloading, cooldown and ready.
Existing reload commit and shell accounting are retained, with duration and
commit values taken from the definition. Current gameplay values are preserved.

## Remaining gate

The existing movement, stance checks, target scoring, armor/economy and range
reset are retained. Regression cases for this increment are supplied separately.
Per the user's instruction, no new verification, test run, benchmark or native
capture is part of this increment. A complete practice session with the two
polishing weapons remains the Phase 1 exit criterion; this document does not
claim that a verification run occurred.
