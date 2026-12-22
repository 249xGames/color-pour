# Color Pour — Agent Spec

Senior Godot 4 game engineer brief. Build and ship **Color Pour** (portrait
9:16, Android first via AAB, iOS later) with strict separation between pour
logic, presentation/juice, and monetization.

## Core concept

Hybrid-casual water-sort pouring. Transparent tubes hold stacked liquid
layers. The player pours the top contiguous same-color segment into an
empty tube or onto a matching color, capped by free space. Completing a
level adds `sculpt_target.add_progress` (typically 0.25) to a cumulative
2D sculpt; at 1.0 the sculpt completes and the next one starts. A
"Sculpt Burst" celebration plays on level completion.

## Approved rules (decisions locked 2026-12-22)

- **Classic pours only for the base puzzle**: move the top contiguous
  segment; destination empty or top color matches; amount =
  `min(segment, free_space)`.
- **Overflow is a separate tension mechanic**: pouring onto a full tube
  whose top matches moves exactly 1 unit above capacity. The level-wide
  overflow counter must stay `<= overflow_tolerance` (default 1). Exceeding
  it triggers the fail modal; a rewarded second chance (free with No Ads)
  pops the last overflow layer. `Clean Spill` booster removes one overflow
  layer from the selected/first overflowing tube.
- **Locks**: `{"type":"color_clear","color":"berry","role":"both"}`.
  `role` is `source`, `target`, or `both`. `color_clear` is satisfied when
  all units of that color outside the locked tube are consolidated into at
  most one other tube.
- **Win**: every tube is empty or a single pure color with
  `size <= capacity` (partial pure tubes count), and no overflow remains.
- **Sculpt is flat 2D** (v1). Gallery "rotation" is a fake horizontal-scale
  oscillation. 3D is post-launch.
- **Interstitial**: after every 3 finished levels, minimum 60 s cooldown,
  never during a pour/animation. Rewarded placements: `second_chance`
  (free with No Ads), `undo`, `extra_tube`, `clean_spill`, `win_double`.

## Architecture

- `core/` — pure `RefCounted` logic, no scene tree, no autoloads:
  `PourColorPalette` (8 colors × skins default/pastel/neon/crystal),
  `TubeState`, `PourRules`, `BoardState` (pour/undo/overflow/locks/win),
  `LevelLoader`, `LevelValidator` (schema checks + BFS solver),
  `UITheme` (widget factories).
  NOTE: the palette class is named `PourColorPalette` because Godot 4.8
  already has a native `ColorPalette` class — do not rename back.
- `autoload/` — `EventBus` (signals + `track()` analytics stub),
  `SaveManager` (atomic `user://save.json` via tmp+rename, schema v1),
  `LocalizationManager` (EN/AR, 76 keys, RTL via `layout_direction`,
  respects `no_rtl` meta on the tube board), `AudioManager` (procedural
  WAVs, no assets), `AdsManager` / `IAPManager` (Mock providers with
  `TODO(poing)` / store seams).
- `scenes/game/` — `TubeNode` (custom `_draw` glass + wavy liquid),
  `PourStream`, `DropParticle`, `SculptPreview`, `Companion` (droplet buddy reacting via EventBus), `Gameplay` (programmatic
  UI, tap-to-pour, animated stream, HUD, boosters, pause, win/fail via
  modal scenes with internal fallbacks).
- `scenes/ui/` — `MainMenu`, `Gallery`, `Shop`, `Settings`, `WinModal`,
  `FailModal`. `scenes/main/` — `Main` screen host.
- `data/levels/level_01..08.json` (schema v1, `par_moves` from BFS),
  `data/sculpts/<id>.json` per-chapter sculpt files (id/chapter/name_key/story_key/unlock_after/pattern; legacy `data/sculpts.json` retained as fallback, patterns identical).
- `shaders/` — `liquid_surface`, `glass`, `glow` (canvas_item, mobile-safe).
  Note: tubes currently draw procedurally; shaders are wired for overlays
  and decorative surfaces, not yet as tube materials.
- `assets/branding/` — `logo.png` (provided artwork, 1024²), generated
  `app_icon_512.png` / `app_icon_192.png`. Brand indigo sampled from the
  logo corner: `#27276D` = `Color(0.153, 0.153, 0.427)`. Used for the boot
  splash, app icon, and the main-menu hero + background. The root
  `icon.svg` is superseded and unused.

## Level schema (v1)

```json
{
  "schema_version": 1,
  "level_id": 1,
  "capacity": 4,
  "overflow_tolerance": 1,
  "par_moves": 6,
  "sculpt_target": { "id": "mug_01", "add_progress": 0.25 },
  "tubes": [
    { "id": "t1", "layers": ["berry", "mango", "mint"], "lock": null }
  ]
}
```

`layers` are **bottom → top**. Every shipped level must pass
`LevelValidator.validate()` and BFS `solve()` (classic pours only;
overflow is a rescue mechanic, never required). Generator used for the
shipped levels: a local generator script (random shuffle + BFS; not shipped).

## Workflow / definition of done

- Sprint 1: core pour logic + animated pour + overflow/win detection +
  solvable JSON levels + pitch-shifted sounds. ✅
- Sprint 2: sculpt loop, all UI screens, safe save, AR/EN. ✅
- Sprint 3: Ads/IAP interfaces with Mock tests, glass/liquid shaders,
  FPS/size work. ✅ (mock providers; real Poing AdMob / store billing is
  the remaining seam — see Current State)
- Sprint 4: size/aspect QA, Android release artifacts, store data. 🔄

## Current State

Updated: 2026-12-22 (build session, Godot 4.8.stable invoked via a local
binary path or `PATH`).

Verified by execution:

- `godot --headless --import` clean; all class_name scripts register.
- `tests/run_tests.gd`: **119 passed, 0 failed** (logic, overflow,
  locks, undo, validator, BFS solve + replay for all 8 levels).
  Run: `godot --headless --path . --script tests/run_tests.gd`
- Smoke scene `tests/smoke_run.tscn` (headless): starts level 1, performs
  an animated tap-pour, verifies board mutation, undo restores. ✅
- Main scene headless run: no script errors after fixes. ✅
- Landscape fixes applied during integration: `ColorPalette` →
  `PourColorPalette` (native-class collision), `draw_stylebox` →
  `draw_style_box`, one wrong test expectation (destination top color).
- Android Debug APK exported and signed:
  `export/colorpour-debug.apk` (54 MB), and **Android Release AAB
  exported successfully**: `export/colorpour-release.aab` (53 MB,
  Gradle build, signed with the local upload keystore). Presets:
  Android Debug (APK), Android Release APK, Android Release AAB.
  ETC2/ASTC enabled; min/target SDK left to template defaults for
  non-Gradle presets. AAB gotcha: the Gradle wrapper download resets
  from Java in this environment — point `distributionUrl` at the
  locally cached `gradle-8.14.5-all.zip` (done in `android/` template
  and `android/build/`; both gitignored, redo per machine).
- Release signing (local only, gitignored under `export/`):
  `export/colorpour-upload.keystore` + `export/keystore.properties`,
  wired into the AAB preset's `keystore/release*` + `keystore/debug*`
  triples (path + alias + password — local values only, never commit). Gradle template
  extracted to `android/` (gitignored); its wrapper was pointed at the
  locally cached `gradle-8.14.5-all.zip` because direct download resets.
- Logo/branding verified in-engine (import + screenshots below).
- **Design pass (2026-12-22, `ui-ux-pro-max` skill consulted — local
  data only, nothing downloaded):** flush tube liquid stacking (square
  segments, only the bottom layer rounded into the glass), wave reduced
  to a thin surface band, softer double glass highlight, darker glass
  edge for light backgrounds, lock badge backing, ghost tiles (10%
  alpha) for unrevealed sculpt tiles, complete Button states
  (focus/disabled everywhere), StyleBox content margins, darker berry
  primary (white text 3.91:1 → ≥4.5:1), stronger button borders
  (1.5:1 → ~3:1), taller tubes (~1:2.55 aspect), fixed 58×52 pause
  button, safe-area insets in `Main` (notch/gesture bars), Reduced
  Motion gates in TubeNode/SculptPreview/PourStream.
- **Visual QA:** `tests/capture_screens.tscn` (needs a display, e.g.
  the desktop `:0`; headless renders blank). Captured menu, gameplay,
  and selected-tube states at three expand viewports (986×1280,
  1480×1280, 2192×1280): no clipping, distortion, or overlap; the
  ultra-wide tablet view centers the board with side space (expected
  for portrait design). True 9:16 / 19.5:9 portrait viewports could
  not be forced through this window manager (minimum window width),
  but expand behavior was verified in both directions available.

- **Story & animation pass (2026-12-22):** per-chapter sculpt data in
  `data/sculpts/` (title + one-line story + Locked/In Progress/Completed
  via save state) consumed by `SculptPreview` (per-file pattern loading +
  `all_sculpt_metas()`) and `Gallery` (Chapter N / name / story / status
  cards, story in the detail overlay). Droplet `Companion` at the board
  corner reacts to `pour_started`, `spill_warning`, `spilled`,
  `sculpt_burst`, `level_won` (EventBus; mouse_filter IGNORE) with mood
  faces, speech bubble (AR/EN `companion_*` keys), bob/jump/burst
  sparkles — all gated by Reduced Motion. Modal/pause/gallery entrances:
  scale Back-out + fade + button stagger, instant under Reduced Motion.
  `SculptPreview` gained a completion pulse when bursting at 100%.
  `AdsManager.block_interstitial` is held during pours/animations.
  Gameplay now emits `pour_started`, `spill_warning` (overflow within
  tolerance), and `sculpt_burst` (on win). Visual QA via extended
  `capture_screens` (win burst/modal, gallery, shop, settings, and
  `_reduced` variants): normal win shows the animated sculpt burst;
  reduced shows the modal immediately (0.15 s preview).
- **Latent UI bug fixed by visual QA:** Gallery/Shop/Settings scroll
  containers computed height 0 (outer `MarginContainer` lacked vertical
  expand-fill), so those screens rendered blank; also the gallery story
  label's autowrap minimum width collapsed to 1 px, inflating card
  height to ~1800 px. Both fixed (expand-fill margins, explicit
  min-widths); all three screens verified by screenshot.

- **Gallery redesign (2026-12-22, professional-agent pass):** featured
  current-sculpt hero card (indigo, progress bar + quarter pips + status
  pill), collection cards with preview zones, chapter/story, progress
  bars and state pills, gold border on completed, locked cards hide
  their story behind `locked_hint`; detail overlay adds chapter/story/
  progress and shows Rotate only when completed. Screenshot-verified;
  featured sculpt follows `SaveManager.current_sculpt_id()`.
- **Levels 9-18 + onboarding + studio (2026-12-22):** 10 new
  BFS-verified levels (flower/cat/crown chapters, locks on 11/13/16/17/18,
  tolerance 0 on 12/16/18) with two new sculpt patterns (`crown_01`,
  `cake_01` in `data/sculpts/`); suite now 159 checks. Animation pass:
  idle liquid wave on all filled tubes, pouring surges wave amplitude,
  squash-and-stretch landing bounce, staggered tube intro drops and win
  bounces. Studio screen (249X Games x Smart, external links) from the
  main menu. First-launch Onboarding: language choice with OS
  auto-detection suggestion, then numeric age entry (3-120) persisted
  via SaveManager (`age`, `onboarding_done`); `AdsManager.age_group()`
  (child/teen/adult) + lang targeting feeds the real SDK later.
  Screenshot-verified (AR onboarding flow, studio, menu).
- **Languages + studio expansion (2026-12-22):** audience languages
  extended to the five most widely spoken (EN/AR/ES/ZH/HI) — full
  103-key tables in `localization/Loc{ES,ZH,HI}.gd`, parity-verified
  (placeholders intact); `LocalizationManager` resolves saved/OS locale
  across all five (RTL only AR); Onboarding and Settings offer all five.
  Studio screen now carries the real SmartTeam / 249X Games identity
  sourced from smart.sd and 249xgames.github.io (SmartTeam founded
  Khartoum 2015, Saudi/UAE work; 249X its game studio, six published
  games), both brand logos in `assets/branding/studio/`, and tappable
  links to all six published games plus Astro Blast.
- **Coin economy (2026-12-22):** coins earned per win (50 + 10xlevel,
  doubled via rewarded ads) now have sinks: skins buyable with coins
  (Pastel 400 / Neon 900 / Crystal 1500, alternative to IAP) and booster
  refills priced in coins (Undo 40 / Clean 80 / +Tube 120, charged
  before falling back to rewarded ads; free with No Ads). Shop shows
  the balance; earn-before-spend loop screenshot-verified.
- **External assets received (2026-12-22):** companion mood art
  (`assets/companion/companion_{idle,happy,worried,excited,win}.png`,
  integrated in `Companion` with procedural fallback), store feature
  graphic (`assets/branding/feature_graphic.png`), updated
  `assets/branding/logo.png`; interface and ads reviewed by owner.
  No open external help requests.

Open items / tech debt:

1. Real monetization: replace Mock bodies in `AdsManager` (Poing Studios
   AdMob plugin) and `IAPManager` (Play Billing / StoreKit). `package/signed`
   release builds need the local keystore above (per-machine values in
   `export_presets.cfg` preset.1 — reset them per developer).
2. iOS export needs macOS/Xcode for final build/signing (template present).
3. Analytics is an `EventBus.track()` stub + debug print; pick a backend
   (Firebase/GameAnalytics) before store release.
4. Shaders not yet applied as tube materials; audio is procedural
   placeholders; sculpt patterns are code-data placeholders.
5. `BoardState.clone()` does not copy undo history (BFS cheapness);
   documented in code.
6. Lemon/mint liquid hues are low-contrast against white by design
   (hue + position carry the info, as in the genre); consider a subtle
   dark outline pass on liquid edges if playtests flag color-vision
   confusion.

