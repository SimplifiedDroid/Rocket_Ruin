# ROCKET RUIN — Architecture and Product Decision Log

> **Document status:** Baseline decision register (`v1.0.0` + Sub-Phases 2.1–2.3 implemented)  
> **Last updated:** 2026-12-23  
> **Purpose:** Preserve important product and technical decisions so future prompts, AI agents, and releases remain aligned.

---

## How to Use This Document

- Record every decision that affects gameplay, architecture, data formats, privacy/monetization, or Play Store release constraints.
- Never silently reverse an **Accepted** decision in code or documentation.
- When a decision changes, add a new ADR that supersedes the old one; preserve the original entry for history.
- An explicit user instruction takes precedence over older entries—record the update here in the same task.

### Status Values
- **Accepted:** Established project direction currently in force.
- **Proposed:** Recommended direction awaiting user approval or validation.
- **Pending validation:** Selected for implementation but must be verified on physical Android hardware before finalizing.
- **Superseded:** Replaced by a later ADR (retained for history).

---

## ADR-001 — Brand Identity & Locked Android Package ID

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
The game title is **Rocket Ruin** (rebranded from the initial `ArrowEscape` prototype) with the locked Android package ID **`com.aryabytes.rocketruin`** and GitHub repository **`SimplifiedDroid/Rocket_Ruin`**.

### Rationale
Aligns the app identity with the chosen domain and Play Store listing before the first `.aab` upload permanently locks the package ID.

### Consequences
- Never modify `com.aryabytes.rocketruin` in `export_presets.cfg`.
- All new store graphics, UI titles, and documentation use **Rocket Ruin** (existing local folder path `E:\Projects\ArrowEscape\arrow-escape` remains unchanged to avoid breaking tooling/Git paths).

---

## ADR-002 — Portrait Single-Board Directional Escape Layout

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Rocket Ruin uses a **portrait** single-board layout centered on screen, with a compact Top HUD bar and a thumb-reachable Bottom Action bar (Sub-Phase 2.2+).

### Rationale
Portrait orientation enables effortless one-handed mobile play and maximizes readability for square `5×5` through `9×9` puzzle grids.

### Consequences
- Layout sizing must dynamically adapt to tall Android aspect ratios (`20:9`, `21:9`) and tablets.
- Do not switch the game to landscape or split-screen modes without an explicit product pivot.

---

## ADR-003 — Multi-Cell Directional Pieces & Pure Ray-Escape Rules

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Each piece occupies 2 or more orthogonally connected grid cells (`cells: Array[Vector2i]`) with a cardinal direction (`direction: Vector2i`). Escape legality is determined strictly by whether the straight ray from `head + direction` to the board edge is empty.

### Rationale
Pure deterministic line-of-sight rules make puzzles readable without tutorials and guarantee fast, exact solvability verification.

### Consequences
- Do not introduce drag-to-move, aiming, or physics-based collisions into core escape validation.
- Fast players may chain taps on newly freed pieces immediately because `BoardState` clears occupancy on tap commit.

---

## ADR-004 — 3-Heart Challenge System with Instant Free Retry

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Each level provides `3` hearts (configurable in level JSON). Blocked taps deduct 1 heart; losing all hearts opens an **Out of Hearts** prompt with an immediate, unlimited, free **Retry**. There is no countdown timer and no energy wait-gate.

### Rationale
Prevents mindless tap-spamming while preserving a relaxing, zero-frustration puzzle loop.

### Consequences
- Blocked attempts must clearly signal why a heart was lost (red bump + haptic + audio thud).
- Clearing a level with `3/3` hearts becomes the "Perfect Clear" mastery badge in Sub-Phase 2.4.

---

## ADR-005 — Godot 4.8 & Strictly Typed GDScript 2.0

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
The game is built in **Godot 4.8** using strictly typed **GDScript 2.0** (explicit types on all variables, parameters, iterators, return types, and typed collections, tab-indented).

### Rationale
Catches type mismatches early during static analysis, improves runtime performance on mobile, and gives AI coding agents clear, enforceable contracts.

### Consequences
- AI agents must target Godot 4.8 APIs and run headless parse checks (`godot --headless --quit --check-only`) when available.
- Never upgrade engine major/minor version or switch scripting languages without approval.

---

## ADR-006 — Strict Layered Architecture (`core` / `autoload` / `features` / `tools`)

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Code is partitioned into four strict layers:
1. `src/core/` — pure `RefCounted` logic with zero `Node`/UI/`Input` dependencies.
2. `src/autoload/` — thin IO/platform singletons (`SaveManager`, `AudioManager`).
3. `src/features/` — scenes, rendering, tweens, and input wiring.
4. `tools/` — offline Python generators and headless GDScript tests, isolated from Godot imports via `tools/.gdignore`.

### Rationale
Enables headless unit testing of puzzle logic, prevents UI animation state from corrupting game rules, and keeps development scripts out of release `.aab` builds.

### Consequences
- Puzzle rules and hint logic must live in `src/core/board_state.gd`, never in `BoardView` or `GameController`.
- `tools/.gdignore` must never be deleted.

---

## ADR-007 — JSON Level Format & Offline Reverse-Placement Generator

**Status:** Superseded (by ADR-014)  
**Date:** 2026-12-22 *(superseded 2026-12-23)*

### Decision
Levels are stored as `data/levels/level_%03d.json` and generated offline by `tools/generate_levels.py` using seeded reverse placement followed by mandatory `verify_solvable()` validation.

### Rationale
JSON is already working in `v1.0.0`, is trivial to generate/verify in Python, diffs cleanly in Git, and avoids runtime generation complexity on mobile.

### Consequences
- Do not introduce a competing `.tres` level format.
- Scaling from 20 to 100 levels (Sub-Phase 2.4) extends `tools/generate_levels.py` directly.

---

## ADR-008 — Rocket Ruin Visual Theme Alignment (Sub-Phase 2.3)

**Status:** Accepted; implemented in Sub-Phase 2.3  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Align the in-game visuals with the finished Rocket Ruin launcher icon and `#0D192B` boot splash: dark night-slate backdrop (`#0D192B`), stone board surface (`#1B2B44`), cyan rune accents (`#42DFFF`), high-contrast piece palette, vector/drawn hearts (replacing OEM-inconsistent `♥` glyphs), rounded `StyleBoxFlat` popup cards, and subtle `CPUParticles2D` escape sparks.

### Rationale
Eliminates visual disconnect between the Play Store listing/splash screen and the in-game board while keeping 60 FPS lightweight 2D rendering.

### Consequences
- Centralize all palette and style tokens in `src/core/game_config.gd` or shared theme resources rather than scattering hardcoded hex colors across views.

---

## ADR-009 — `ConfigFile` (`user://save.cfg`) for Local Progression Persistence

**Status:** Accepted; implemented in Sub-Phase 2.1  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Persist `current_level`, `highest_unlocked_level`, `best_hearts`, and settings (`sound_enabled`, `haptics_enabled`, `reduced_motion`) via `SaveManager` using Godot's `ConfigFile` at `user://save.cfg`.

### Rationale
`ConfigFile` preserves types safely, handles missing keys with defaults across app updates, and avoids the arbitrary-script-execution security risks of loading `.tres` user saves.

### Consequences
- Never store player progress in `.tres` files.
- Include `schema_version` under `[meta]` to support future migrations cleanly.

---

## ADR-010 — Dynamic Safe-Area Padding & Android Back Lifecycle

**Status:** Accepted; implemented in Sub-Phase 2.1 (pending validation on physical Android hardware)  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Use `DisplayServer.get_display_safe_area()` to dynamically inset HUD and bottom action bars on Android devices, and intercept `NOTIFICATION_WM_GO_BACK_REQUEST` in `GameController` to dismiss overlays or prompt before quitting.

### Rationale
Modern Android 15/16 devices enforce edge-to-edge system bars and camera cutouts; unhandled Back presses abruptly terminate the game and frustrate players.

### Consequences
- Test layout on physical Android hardware in Sub-Phase 2.1 before shipping `v1.0.1`.

---

## ADR-011 — Deterministic Non-Punishing Hint System

**Status:** Accepted; implemented in Sub-Phase 2.2  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Add `BoardState.get_hint_arrow_id()` to select a guaranteed-escapable piece and pulse it visually on `ArrowView`. Using a hint does not deduct hearts.

### Rationale
Unblocks stuck players on dense `7×7`–`9×9` grids without violating the relaxing puzzle philosophy.

### Consequences
- Hint logic stays in `src/core/board_state.gd` and is covered by headless unit tests.

---

## ADR-012 — Offline-First `v1.x` & Gated Third-Party SDKs

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Keep `v1.0.x` through `v1.1.0` 100% offline with zero ads, zero billing SDKs, and zero analytics/tracking SDKs unless the product owner explicitly approves adding Firebase or monetization.

### Rationale
Eliminates Google Play Data Safety friction during Closed Testing and Production Access review, and keeps the player experience clean.

### Consequences
- Any future Firebase (Analytics/Crashlytics) or AdMob/Billing integration requires explicit approval, an isolated `src/autoload/` wrapper, and synchronized updates to Google Play Data Safety and the Privacy Policy URL.

---

## ADR-013 — Signing Security, Git Hygiene & Closed Testing Cadence

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Store release signing keys strictly outside Git (`E:\Keys\rocket_ruin_release.keystore`, alias `rocket_ruin_key`), keep `export_credentials.cfg`, `builds/`, `.aab`/`.apk`, `.godot/`, and `android/build/` gitignored, work on one Git branch per Phase 2 sub-phase, and ship incremental `.aab` updates (`Version Code 2 → 4`) to Play Store Closed Testing during the mandatory 14-day / 12-tester window.

### Rationale
Protects the app's permanent signing identity, keeps the repository lightweight, and demonstrates active iterative testing for Google Play's Production Access review.

### Consequences
- AI agents are strictly forbidden from reading, printing, or staging `E:\Keys\`, `export_credentials.cfg`, or `builds/`.
- Unused legacy root `main.tscn` will be removed in Phase 4 (Pre-launch QA cleanup) after confirming zero references.

---

## ADR-014 — Deterministic Runtime Procedural Level Generator, `shape_mask` & Home Flow (`src/core/level_generator.gd`)

**Status:** Accepted & Implemented (`10×10` Shapes + Home Mode Flow)  
**Date:** 2026-12-23 (Updated 2026-12-24)

### Context
Static pre-generated JSON level files (`data/levels/level_%03d.json`) cap progression at a fixed file count and require offline regeneration whenever progression tiers or silhouettes change. Rocket Ruin also needed curated `10×10` non-rectangular silhouette puzzles (`heart`, `rocket`, `diamond`, `cross`, `ring`, `hourglass`) alongside continuous rectangular Infinite progression and a Home screen entry point.

### Decision
Adopt a deterministic runtime procedural level generator in `src/core/level_generator.gd` (pure `RefCounted` inside `src/core/`), arbitrary `W × H` `shape_mask` support (`ShapeDefinition`, `BoardShapes`), `PackedInt64Array` bitmask raychecks (`BoardState`), and a dual-mode Home flow (`Infinite` vs. `Shapes (10×10)`):
- **Isolated Seeded RNG & Stable Hash:** Each generated board uses an isolated `RandomNumberGenerator.new()`. Shape seeds combine an explicit deterministic FNV-1a integer hash of `shape_id`, `puzzle_index`, and retry salt (zero reliance on `String.hash()`).
- **`PackedInt64Array` Bitmasks & Void = Open Air:** `BoardState` uses `_row_masks` and `_col_masks` for `O(1)` ray validation when `width <= 63 and height <= 63` (with automatic linear scan fallback above 63). Void cells stay `0` in masks and block/allow rays naturally across notches or inner rings ("Void = Open Air"); `load_level()` rejects arrows placed on non-playable mask cells.
- **Deterministic Solvability & Coverage:** Levels are constructed via reverse-placement with dependency-chain scoring and verified with `BoardState` greedy peeling (`get_hint_arrow_id()` until `is_cleared()`). Infinite levels scale `5×5` → `6×6` → `7×7` → `8×8` → `7×9` → `9×9` → `8×10` → `10×10`; all 6 `10×10` zero-orphan shapes target `>= 65%` playable coverage.
- **Home Flow & `[shapes]` Persistence:** App boots into `HomeView` (`GameState.HOME` / `SHAPE_SELECT`) with per-shape level/cleared counts persisted in `SaveManager` (`[shapes]` section).

### Alternatives Considered
- Extending `tools/generate_levels.py` to pre-generate static JSON files (`ADR-007`) — rejected because it limits total replayable content, bloats bundles, and makes themed silhouette packs cumbersome to maintain.

### Rationale
A deterministic, pure-GDScript generator with `shape_mask` bitmask validation enables unlimited Infinite and Shape puzzles with zero bundle bloat, clean cross-void mechanics, exact seed reproducibility, and headless testability.

### Consequences
- `src/core/level_generator.gd`, `src/core/shape_definition.gd`, and `src/core/board_shapes.gd` remain 100% pure `RefCounted` (zero `Node`, `SceneTree`, `Input`, or UI dependencies) and pass deterministic solvability tests for Infinite `1..40` and all 6 shapes in `tools/run_tests.gd`.
- `BoardView` renders cell tiles and grid dots exclusively on playable cells (`is_cell_playable(cell)`), keeping silhouette voids cleanly open against the backdrop.
- `GameController` manages `HOME`, `SHAPE_SELECT`, and gameplay Back-navigation routes without duplicating safe-area or quit handling.

### Supersedes
- `ADR-007` (legacy `data/levels/` JSONs remain purely as regression test fixtures).

---

## ADR-015 — Heart-Loss-Only Vibration, Home Settings Modal & Grids Mode (`5×5`–`64×64`)

**Status:** Accepted & Implemented  
**Date:** 2026-12-24

### Context
Repeated buzzes on every valid escape tap fatiguing rapid chaining, players needed direct access on the Home screen to toggle **Sound** and **Vibration**, and larger square/rectangular boards (`16×16` through `64×64`) needed dedicated preset + custom selection alongside zoomed touch navigation.

### Decision
- **Heart-Loss-Only Vibration:** Remove `HAPTIC_ESCAPE_MS` buzz on valid escapes completely; trigger handheld vibration (`HAPTIC_BLOCKED_MS = 45 ms`) strictly when a heart is lost on a blocked tap, gated by `SaveManager.haptics_enabled`.
- **Home Settings Dialog:** Expose a top-right gear button on `HomeView` opening `%SettingsPopup` (`UIStyles` card, dimmed scrim, Android Back / Close button dismissal), binding **Sound** (`SaveManager.sound_enabled`) and **Vibration** (`SaveManager.haptics_enabled`) directly without duplicating persistence keys.
- **Grids Mode (`GridPresets` & `generate_grid_level`):** Add Home **Grids** mode with 5 presets (`9×9 Easy`, `16×16 Hard`, `32×32 Pro`, `48×48 Extreme`, `64×64 God`) plus inline-validated `5–64` Custom Width/Height launch. `BoardState` and `LevelGenerator` support plain row-major 1D indexing with O(1) row/column extreme tracking up to `64×64`; grids `>= 400` cells generate off the main thread (`WorkerThreadPool` + `"Generating..."` overlay).
- **Large-Board Navigation (`BoardView`):** When a grid exceeds comfortable static thumb scale (`_cell_size < 46 px` or `max(w, h) >= 15`), enable smooth pinch-to-zoom and single-finger drag-to-pan (distinguishing tap vs. drag via `PAN_DEADZONE_PX`, blocking taps during multi-touch pinch until all fingers release).

### Consequences
- Players never lose hearts accidentally while pinching or dragging large grids, nor feel repetitive haptic buzzes during smooth chains.
- Zero UI/Node dependencies leak into `src/core/` (`GridPresets`, `BoardState`, `LevelGenerator`).

---

## ADR-016 — 60 FPS Battery Cap, Idle-Process Policy, Reduced Motion & `SafeAreaHelper`

**Status:** Accepted & Implemented  
**Date:** 2026-12-25

### Context
High-refresh (90 Hz / 120 Hz) Android devices burn unnecessary GPU/battery on a turn-based logic puzzle, `low_processor_usage_mode` is unsupported/flicker-prone on Android, players needed an accessible **Reduced Motion** toggle in Settings, and safe-area inset math needed pure headless unit-test coverage.

### Decision
- **60 FPS Cap & Idle Process:** Set `application/run/max_fps=60` in `project.godot` while keeping `renderer/rendering_method.mobile="gl_compatibility"`. Keep `GameController._process()` disabled (`set_process(false)`) whenever no `WorkerThreadPool` generation task is running, and flush `SaveManager.save()` on `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_APPLICATION_FOCUS_OUT`.
- **Reduced Motion Toggle:** Add `%ReducedMotionToggleButton` to `%SettingsPopup` bound to `SaveManager.reduced_motion`, disabling `EscapeSparksPool` bursts, `HeartsView` recoil tweens, `ArrowView` bump shake, and hint pulsing.
- **Pure Safe-Area Helper:** Extract `SafeAreaHelper.compute_margins()` and `SafeAreaHelper.compute_insets_from_window()` into `src/core/safe_area_helper.gd` (`RefCounted`) for headless testing across desktop, punch-hole, gesture pill, and tall 20:9 notch scenarios.

---

## ADR-017 — Head-First Reverse-Growth Serpentine Maze Arrows (`LevelGenerator`, `ArrowView`)

**Status:** Accepted & Implemented  
**Date:** 2026-12-25

### Context
Short 2–6 cell pieces on `7×7`–`64×64` grids left too much open space and lacked the winding, interlocking maze aesthetic of classic directional-escape puzzles.

### Decision
- **Head-First Reverse-Growth (`LevelGenerator`):** Select `(head, dir)` with an unobstructed forward ray first, then grow `neck -> tail` using an O(1) `body_stamp` self-ray guard, **Warnsdorff tightness** (preferring `degree == 1` or `2` neighbors to hug borders and existing snakes without leaving 1-cell holes), **run-and-hairpin rhythm** (2–5 straight cells before 90° turns), dependency-blocking bonuses, and safe gap-filling passes.
- **Tiered Lengths:** `5×5`–`6×6` (`2..10`), `7×7`–`9×9` & `10×10` Shapes (`3..30`), `16×16`–`32×32` (`6..45`), `48×48`–`64×64` (`8..75`).
- **Crisp Maze Rendering & Normalized Escape Speed (`ArrowView`, `BoardView`):** Sharp 90° mitered `Line2D` corners (`LINE_JOINT_SHARP`, `LINE_CAP_BOX`) with proportional arrowheads, O(1) `_cell_to_arrow` hit-testing, and `sqrt(max_travel)`-normalized escape duration clamped to `0.28s–0.48s`.

### Consequences
- `7×7`+ boards pack densely (`~85%–95%`) with zero self-blocking and 100% deterministic solvability, while 75-cell snakes on `64×64` boards still escape in `<= 0.48s`.

---

## Pending Decisions

These items are intentionally unresolved. Agents must not silently assume an answer without user confirmation:

| ID | Decision Needed | Suggested Next Step |
| :--- | :--- | :--- |
| P-001 | Privacy Policy hosting URL for Play Console | Publish static HTML on GitHub Pages under `SimplifiedDroid/Rocket_Ruin` |
| P-002 | Whether to add **Undo** alongside Restart | Evaluate tester feedback during Closed Testing (`v1.0.1`–`v1.0.2`) |
| P-003 | Exact piece visual upgrade in Phase 1 / Sub-Phase 2.3 | Delivered in Phase 1 (2.3) via rocket-chevron noses, `#42DFFF` runes, and sparks; validate on device |
| P-004 | Strict `open_at_start` caps for high-tier levels (`50+`) | Tune `LevelGenerator` difficulty curves during Phase 2 headless & playtest validation |
| P-005 | Firebase Crashlytics/Analytics timing | Decide in Phase 4 (Pre-launch QA) before Play Store `v1.1.0` Production submission |
| P-006 | `armeabi-v7a` 32-bit Android support | Check tester device compatibility feedback; keep `arm64-v8a`-only unless needed |
| P-007 | Post-launch monetization provider & model | Defer until after `v1.1.0` Production launch and player retention metrics |

---

## Decision Change Template

```markdown
## ADR-XXX — Short Decision Title

**Status:** Proposed / Accepted / Pending validation / Superseded  
**Date:** YYYY-MM-DD

### Context
What problem or product question requires a decision?

### Decision
What was selected?

### Alternatives Considered
What other options were evaluated?

### Rationale
Why was this option chosen?

### Consequences
What changes in design, code, tests, content, or Play Store metadata?

### Supersedes
List an earlier ADR if this replaces one.
```

---

## Source-of-Truth Rule

- `AGENTS.md` — Permanent AI agent rules, coding standards, and workflow.
- `docs/GAME_DESIGN.md` — Player experience, mechanics, progression, and visual/audio direction.
- `docs/TECHNICAL_ARCHITECTURE.md` — System boundaries, scenes, data schemas, and testing.
- `docs/DECISIONS.md` — Why important choices were made and whether they are final.

When documents conflict, flag the discrepancy, follow the user's latest explicit instruction, and update all affected files together.