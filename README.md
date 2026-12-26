# Color Pour — Sculpt Burst

A Godot 4.8 portrait water-sort puzzle: pour layered liquids between glass
tubes, complete levels, and burst the pure colors into a growing tile
sculpt collection. Arabic/English UI, AdMob ads (mock fallback off-device),
Google Play Billing IAP, procedural audio.

## Run

Godot binary: `godot` on your `PATH`, or set `GODOT` to your local
binary path (e.g. `~/Apps/Godot_v4.8-stable_linux.x86_64`).

```bash
GODOT=/path/to/godot
$GODOT --headless --import --path .          # first-time import
$GODOT --path .                              # play (desktop)
```

## Verify

```bash
# Logic/level/IAP-mock tests (BFS-solves and replays all levels)
$GODOT --headless --path . --script tests/run_tests.gd

# Runtime smoke: animated pour + undo through the real tap path
$GODOT --headless --path . res://tests/smoke_run.tscn

# Layout regression: +Tube/Undo overlap at full grids and short boards
$GODOT --headless --path . res://tests/layout_check.tscn

# Ads/IAP gating: rewards and purchase grants only on real completion
$GODOT --headless --path . res://tests/ads_gate_check.tscn

# Main scene cold start
$GODOT --headless --path . --quit-after 30
```

## Export Android

```bash
$GODOT --headless --path . --export-debug "Android Debug" export/colorpour-debug.apk
$GODOT --headless --path . --export-release "Android Release AAB" export/colorpour-release.aab
```

The AAB preset uses Gradle (`android/` template, gitignored) and a local
upload keystore under `export/` (gitignored, see `export/keystore.properties`).
Non-Gradle presets leave min/target SDK to the export template defaults.
ETC2/ASTC texture compression is enabled in `project.godot`.

## Layout

| Path | What |
|---|---|
| `core/` | Pure pour logic: palette, tube/board state, pour rules, validator + BFS solver, UI theme |
| `autoload/` | EventBus, SaveManager, LocalizationManager (5 languages: EN/AR/ES/ZH/HI), AudioManager, AdsManager (Poing AdMob + mock fallback), IAPManager (Google Play Billing + mock off-device) |
| `scenes/game/` | TubeNode, PourStream, DropParticle, SculptPreview, Companion (droplet buddy), TutorialTour, Gameplay |
| `scenes/ui/` | MainMenu, Gallery, Shop, Settings, Studio, Onboarding, Win/Fail modals |
| `scenes/main/` | Main screen host (`main.tscn` entry point) |
| `data/levels/` | 18 JSON levels (schema v1); `data/sculpts/` per-chapter sculpt story files (legacy `sculpts.json` fallback) |
| `shaders/` | liquid_surface, glass, glow |
| `assets/branding/` | `logo.png` artwork + generated app icons |
| `tests/` | `run_tests.gd` (headless suite), `smoke_run.tscn` (runtime smoke) |

## How to play

Tap a tube to select it, tap another tube to pour. Only the top same-color
segment moves; the destination must be empty or match on top. Pouring onto
a full matching tube uses your 1-unit overflow tolerance — exceed it and
you fail (watch a rewarded ad for a second chance, or retry). Boosters:
Undo, +Tube, Clean Spill. Finish levels to grow the current sculpt
(mug → rocket → flower → cat) in the Gallery.

First launch: a rich animated tour (moving spotlight highlights, speech
bubbles, hands-on select-and-pour steps) teaches the rules once; it can
be skipped at any time.
