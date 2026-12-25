<!-- refreshed: 2026-12-23 -->
# Architecture

**Analysis Date:** 2026-12-23

## System Overview

Rocket Ruin (`project.godot` name `ArrowEscape`, Android package `com.aryabytes.rocketruin` in `export_presets.cfg`) is a Godot 4.8 portrait directional grid-escape puzzle structured into four strict layers: pure `RefCounted` domain logic (`src/core/`), singleton platform/IO autoloads (`src/autoload/`), scene presentation and input controllers (`src/features/`), and offline content generation/testing tools (`tools/`).

```text
┌────────────────────────────────────────────────────────────────────────────┐
│                        Features & Presentation Layer                       │
│   `src/features/game/main.tscn` (`GameController` + `UI` + `BgLayer`)      │
├──────────────────────┬──────────────────────────┬──────────────────────────┤
│     `BoardView`      │       `HeartsView`       │        `UIStyles`        │
│ `src/features/board/ │ `src/features/game/      │ `src/features/ui/        │
│   board_view.gd`     │   hearts_view.gd`        │   ui_styles.gd`          │
│     └─ `ArrowView`   │ (custom `_draw()` hearts)│ (`StyleBoxFlat` factory) │
└──────────┬───────────┴────────────┬─────────────┴────────────┬─────────────┘
           │ signals up             │ calls down               │
           ▼                        ▼                          │
┌────────────────────────────────────────────────────────────────────────────┐
│                          Autoload Services Layer                           │
│  `SaveManager` (`src/autoload/save_manager.gd` -> `user://save.cfg`)       │
│  `AudioManager` (`src/autoload/audio_manager.gd` -> 6x `AudioStreamPlayer`)│
└──────────┬─────────────────────────────────────────────────────────────────┘
           │ owned by `GameController`
           ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                        Pure Core Logic Layer (`RefCounted`)                │
│  `BoardState` (`src/core/board_state.gd`)                                  │
│  `LevelLoader` (`src/core/level_loader.gd`)                                │
│  `LevelData` (`src/core/level_data.gd`) · `ArrowData` (`src/core/arrow_data.gd`)
│  `GameConfig` (`src/core/game_config.gd`)                                  │
└──────────┬─────────────────────────────────────────────────────────────────┘
           │ reads JSON
           ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                     Data & Offline Tooling (`tools/.gdignore`)             │
│  `data/levels/level_001.json` .. `level_020.json`                          │
│  `tools/generate_levels.py` · `tools/run_tests.gd`                         │
└────────────────────────────────────────────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| `GameConfig` | Centralized palette tokens, layout ratios, timings, haptics, and UI strings | `src/core/game_config.gd` |
| `ArrowData` | Immutable-by-convention value object (`id`, `direction`, `cells`, `get_head()`, `get_segment_length()`) | `src/core/arrow_data.gd` |
| `LevelData` | Container for level metadata (`level_number`, `width`, `height`, `hearts`) and `arrows` | `src/core/level_data.gd` |
| `BoardState` | Authoritative occupancy (`PackedInt32Array`), bounds checks, ray escape validation, removal, and hint lookup | `src/core/board_state.gd` |
| `LevelLoader` | Static JSON reader/validator for `res://data/levels/level_%03d.json` | `src/core/level_loader.gd` |
| `SaveManager` | `ConfigFile` persistence (`user://save.cfg`) for progression, `best_hearts`, and settings | `src/autoload/save_manager.gd` |
| `AudioManager` | Pooled `AudioStreamPlayer` SFX playback, procedural WAV synthesis, and escape streak pitch ramp | `src/autoload/audio_manager.gd` |
| `GameController` | Scene root controller, explicit `GameState` machine, HUD/popups, safe-area layout, Android Back handling | `src/features/game/game_controller.gd` |
| `BoardView` | Grid rendering, screen-to-cell tap picking, multi-touch guard, `ArrowView` lifecycle, safe-area inset conversion | `src/features/board/board_view.gd` |
| `ArrowView` | Single piece rendering (`Line2D` + `Polygon2D`), track sampling, escape/bump tweens, hint pulse, escape sparks | `src/features/arrow/arrow_view.gd` |
| `HeartsView` | Vector heart rendering via `_draw()`, minimum size calculation, and heart-loss pop tween | `src/features/game/hearts_view.gd` |
| `UIStyles` | `StyleBoxFlat` builders for popup cards, board backing, and `PRIMARY`/`SECONDARY`/`DANGER` buttons | `src/features/ui/ui_styles.gd` |

## Pattern Overview

**Overall:** Four-layer separation (`core` / `autoload` / `features` / `tools`) with authoritative state in `GameController` + `BoardState` and signal-driven upward view events.

**Key Characteristics:**
- **Pure logic isolation:** Every script in `src/core/` extends `RefCounted` and contains zero references to `Node`, `SceneTree`, `Input`, `DisplayServer`, or scene paths.
- **Unidirectional control:** `BoardView` emits `arrow_tapped(arrow_id: int)` upward; `GameController` validates against `BoardState` and commands `BoardView`, `HeartsView`, `AudioManager`, and `SaveManager` downward.
- **Strict GDScript 2.0 typing:** `project.godot` enables warnings (`untyped_declaration=1`, `inferred_declaration=1`, `unsafe_property_access=1`, `unsafe_method_access=1`), and all `.gd` files use explicit types, typed arrays/dictionaries, and tab indentation.

## Layers

**Core Logic Layer (`src/core/`):**
- Purpose: Deterministic puzzle rules, data models, JSON level parsing, and centralized visual/gameplay constants.
- Location: `src/core/` (`game_config.gd`, `arrow_data.gd`, `level_data.gd`, `board_state.gd`, `level_loader.gd`).
- Contains: `RefCounted` classes only.
- Depends on: Godot built-in types (`Vector2i`, `PackedInt32Array`, `Color`, `FileAccess`, `JSON`).
- Used by: `src/features/` and `tools/run_tests.gd`.

**Autoload Services Layer (`src/autoload/`):**
- Purpose: Persistent state and global audio playback registered in `project.godot` under `[autoload]`.
- Location: `src/autoload/save_manager.gd`, `src/autoload/audio_manager.gd`.
- Contains: `Node`-derived singletons (`SaveManager`, `AudioManager`).
- Depends on: `ConfigFile`, `FileAccess`, `AudioStreamPlayer`, `AudioStreamWAV`, `Time`. `AudioManager` reads `sound_enabled` from `/root/SaveManager` (or `_save_manager_override` in tests).
- Used by: `GameController` (`src/features/game/game_controller.gd`). Note: `ArrowView` and `HeartsView` also query `/root/SaveManager` for `reduced_motion` via `get_node_or_null("/root/SaveManager")`.

**Features & Presentation Layer (`src/features/`):**
- Purpose: Interactive scene tree, responsive layout, input handling, custom drawing, animations, and UI styling.
- Location: `src/features/game/`, `src/features/board/`, `src/features/arrow/`, `src/features/ui/`.
- Contains: Scene (`src/features/game/main.tscn`), controllers (`GameController`), views (`BoardView`, `ArrowView`, `HeartsView`), and static style helpers (`UIStyles`).
- Depends on: `src/core/` and `src/autoload/`.
- Used by: Engine entry point (`run/main_scene="uid://tailis5irx6p"` in `project.godot`).

**Offline Tooling Layer (`tools/`):**
- Purpose: Deterministic puzzle generation, solvability verification, and headless regression testing. Excluded from Godot imports and `.aab` exports by `tools/.gdignore`.
- Location: `tools/generate_levels.py`, `tools/run_tests.gd` (plus historical setup scripts `tools/setup_project.py` and `tools/bootstrap_game.py`).
- Contains: Python 3.10 level generator and Godot `SceneTree` test runner.
- Depends on: `src/core/`, `src/autoload/`, `src/features/`, and `data/levels/`.
- Used by: Developer CLI workflows (`python .\tools\generate_levels.py`, `godot --headless --script tools/run_tests.gd`).

## Data Flow

### Primary Tap-to-Escape / Tap-to-Bump Path

1. `BoardView._unhandled_input(event)` (`src/features/board/board_view.gd:168-189`) captures `InputEventScreenTouch` (enforcing single active finger via `_active_touch_index`) or non-emulated `InputEventMouseButton` left-press when `_input_enabled` is `true`.
2. `BoardView._handle_tap_at_screen_pos(screen_pos)` (`src/features/board/board_view.gd:191-199`) converts screen coordinates to world space via `get_canvas_transform().affine_inverse()`, runs `_pick_arrow_at(world_pos)` (`src/features/board/board_view.gd:237-278`), marks the viewport input handled, and emits `arrow_tapped(arrow_id)`.
3. `_pick_arrow_at` (`src/features/board/board_view.gd:237-278`) checks exact grid-cell occupancy first (`view.cells.has(tapped_cell)`), then falls back to closest segment distance within `GameConfig.TAP_TOLERANCE_CELLS` (`0.65` cells) using `Geometry2D.get_closest_point_to_segment()`.
4. `GameController._on_arrow_tapped(arrow_id)` (`src/features/game/game_controller.gd:172-193`) verifies `_state == GameState.READY` and `not _board_view.is_arrow_busy(arrow_id)`, clears any active hint via `_board_view.clear_hint()`, and calls `_board_state.try_remove_arrow(arrow_id)`.
5. If `_board_state.try_remove_arrow(arrow_id)` returns `true` (`src/core/board_state.gd:72-81`):
   - `BoardState` clears the piece's cells in `_occupancy` (`EMPTY_CELL = -1`) and erases it from `_arrows` immediately so subsequent taps on newly unblocked pieces can chain cleanly.
   - `GameController` triggers `_board_view.play_arrow_escape(arrow_id)` (erasing from `_arrow_views`, spawning `CPUParticles2D` sparks unless `reduced_motion`, tweening `_apply_offset` along `_track_grid`, then `queue_free()`), `AudioManager.play_escape()`, and `_vibrate(GameConfig.HAPTIC_ESCAPE_MS)`.
   - If `_board_state.is_cleared()` is `true`, `_handle_level_cleared()` transitions to `GameState.LEVEL_CLEARED`, calls `SaveManager.record_level_clear(_current_level, _hearts, _current_level + 1)`, waits `GameConfig.LEVEL_CLEAR_DELAY` (`0.45s`), plays `AudioManager.play_level_clear()`, and displays `%ResultPopup` (`src/features/game/game_controller.gd:211-223`).
6. If `_board_state.try_remove_arrow(arrow_id)` returns `false`:
   - `GameController` triggers `_board_view.play_arrow_bump(arrow_id)` (tinting `GameConfig.ERROR_COLOR` and tweening `0 -> BUMP_DISTANCE_CELLS -> 0`), `AudioManager.play_blocked()` (resets streak), decrements `_hearts`, calls `_update_hud(true)` (animating heart loss in `HeartsView`), and vibrates `GameConfig.HAPTIC_BLOCKED_MS`.
   - If `_hearts <= 0`, `_handle_game_over()` transitions to `GameState.GAME_OVER`, waits `GameConfig.GAME_OVER_DELAY` (`0.30s`), plays `AudioManager.play_game_over()`, and shows the retry popup (`src/features/game/game_controller.gd:225-235`).

### BoardState Ray Logic

`BoardState` (`src/core/board_state.gd`) stores occupancy in a flat `PackedInt32Array` of size `width * height` indexed by `cell.y * width + cell.x` (`_cell_index`, line 84-85), with `EMPTY_CELL = -1`:
- `load_level(level)` (`src/core/board_state.gd:13-25`): Resizes and fills `_occupancy` with `EMPTY_CELL`, registers each `ArrowData` by `id` in `_arrows: Dictionary[int, ArrowData]`, and marks all in-bounds `arrow.cells` with `arrow.id`.
- `can_arrow_escape(arrow_id)` (`src/core/board_state.gd:59-69`): Reads `arrow.get_head()` (last element of `cells`, `src/core/arrow_data.gd:15-16`), initializes `cursor = arrow.get_head() + arrow.direction`, and steps `cursor += arrow.direction` while `is_in_bounds(cursor)`. Any non-`EMPTY_CELL` slot returns `false`; reaching the board edge unobstructed returns `true`.

### Hint Engine

1. Player taps `%HintButton`, invoking `GameController._on_hint_pressed()` (`src/features/game/game_controller.gd:202-209`) when `_state == GameState.READY`.
2. `BoardState.get_hint_arrow_id()` (`src/core/board_state.gd:46-56`) collects `_arrows.keys()`, sorts IDs ascending for deterministic lowest-ID selection, and returns the first `arrow_id` where `can_arrow_escape(arrow_id)` is `true` (or `EMPTY_CELL` if none).
3. `GameController` passes `hint_id` and `SaveManager.reduced_motion` to `BoardView.show_hint(hint_id, SaveManager.reduced_motion)` (`src/features/board/board_view.gd:130-138`), which delegates to `ArrowView.set_hint_active(true, reduced_motion)` (`src/features/arrow/arrow_view.gd:59-89`).
4. `ArrowView` either snaps to static highlight (`_apply_hint_pulse(1.0)`) when reduced motion is enabled, or runs an infinite looping sine `Tween` between `0.0` and `1.0` over `GameConfig.HINT_PULSE_HALF_DURATION` (`0.45s`), scaling line width, head scale, `RUNE_CYAN` tint, and alpha. Any subsequent tap, bump, escape, or board clear invokes `BoardView.clear_hint()`.

### Safe-Area Layout & Responsive Sizing

1. `GameController._ready()` (`src/features/game/game_controller.gd:56-91`) records base HUD offsets from `src/features/game/main.tscn`, connects `get_viewport().size_changed` to `_on_viewport_size_changed()`, and calls `_apply_safe_area()`.
2. `GameController._apply_safe_area()` (`src/features/game/game_controller.gd:308-360`) passes `DisplayServer.get_display_safe_area()`, window rect (`DisplayServer.window_get_position()` / `window_get_size()`), `viewport_size`, and `OS.has_feature("mobile")` into `BoardView.compute_safe_insets()` (`src/features/board/board_view.gd:68-101`).
3. `BoardView.compute_safe_insets()` returns `Vector4(left_vp, top_vp, right_vp, bottom_vp)` scaled to viewport coordinates; on desktop it returns `Vector4.ZERO` unless `window_rect.encloses(safe_area)` so monitor usable-area rects do not inset desktop windows.
4. `GameController` repositions `%TopBar` and `%BottomBar` outside safe insets with `GameConfig.SAFE_AREA_HUD_GAP` (`16.0`), computes `board_top_inset`, `board_bottom_inset`, and `board_horizontal_inset` (`GameConfig.BOARD_HUD_GAP = 28.0`, `GameConfig.BOARD_MARGIN_X = 72.0`), and calls `_board_view.set_safe_insets(...)` + `_board_view.update_layout(viewport_size)`.
5. `BoardView._layout(viewport_size)` (`src/features/board/board_view.gd:202-211`) computes integer-floored `_cell_size` to fit `_grid_w × _grid_h` cleanly inside usable space and centers `BoardRoot.position`. `ArrowView.update_cell_size(_cell_size)` rescales active pieces and `BoardView._dots_layer.queue_redraw()` redraws the backing panel and rune dots.

### Audio, Hearts & UIStyles

- **Audio (`src/autoload/audio_manager.gd`):** `_ensure_initialized()` creates a pool of `POOL_SIZE = 6` `AudioStreamPlayer` children on bus `&"Master"` and procedurally synthesizes 5 `AudioStreamWAV` assets (16-bit mono PCM at `22050 Hz`): `_stream_escape`, `_stream_blocked`, `_stream_level_clear`, `_stream_game_over`, and `_stream_ui_click`. `_play_stream()` selects an idle player or advances `_pool_cursor` round-robin, gating playback on `_is_sound_enabled()`. `play_escape()` increments `_streak_count` within `STREAK_TIMEOUT_MS = 1800` ms, ramping `pitch_scale` from `1.0` by `+0.06` up to `STREAK_PITCH_MAX = 1.36`.
- **Hearts (`src/features/game/hearts_view.gd`):** `HeartsView` extends `Control` and renders `_max_hearts` parametric heart polygons (`HEART_SAMPLES = 28`) in `_draw()` using `GameConfig` tokens (`ERROR_COLOR`, `HEART_ACTIVE_BORDER`, `HEART_ACTIVE_HIGHLIGHT`, `HEART_LOST_FILL`, `HEART_LOST_OUTLINE`). On heart loss without `reduced_motion`, `set_hearts(..., true)` runs a `GameConfig.HEART_LOSS_DURATION` (`0.24s`) tween animating a pop scale (`1.0 + 0.28 * sin(p * PI)`) and color transition on the newly lost heart index.
- **UIStyles (`src/features/ui/ui_styles.gd`):** Static `RefCounted` helper creating rounded `StyleBoxFlat` resources with drop shadows for `%ResultCard`/`%QuitCard` (`apply_popup_card`), the board backing (`create_board_backing_style`), and `ButtonVariant.PRIMARY` / `SECONDARY` / `DANGER` (`apply_button_style`).

### State Management

`GameController` (`src/features/game/game_controller.gd:4-18`) enforces an explicit `GameState` enum and `PopupAction` enum:

```text
INITIALIZING ──► LOADING_LEVEL ──► READY
                      │               ├──(all cleared)──► LEVEL_CLEARED ──► ResultPopup (NEXT_LEVEL)
                      │               ├──(hearts == 0)──► GAME_OVER ──────► ResultPopup (RETRY_LEVEL)
                      │               └──(Android Back)─► OVERLAY_OPEN ───► QuitPopup (dismiss -> READY)
                      └──(missing next level JSON)──────► OVERLAY_OPEN ───► ResultPopup (REPLAY_FROM_START)
```

`_set_state(new_state)` (`src/features/game/game_controller.gd:120-128`) centrally toggles `_board_view.set_input_enabled(is_ready)`, `_restart_button.disabled`, and `_hint_button.disabled`. Concurrently, `ArrowView.is_busy` and `ArrowView.is_escaping` prevent double-tapping an animating piece while allowing fast chaining on other pieces during `READY`.

## Key Abstractions

- **Pure Grid Model (`BoardState`, `LevelData`, `ArrowData`):** `src/core/board_state.gd`, `src/core/level_data.gd`, `src/core/arrow_data.gd` — decouples puzzle rules and solver/hint verification from rendering.
- **Path-Sampling Piece Renderer (`ArrowView`):** `src/features/arrow/arrow_view.gd` — constructs `_track_grid` from `cells` plus an exit ray extension (`_build_track`), then samples continuous grid distance `_apply_offset(offset)` so bent multi-cell pieces slide smoothly around corners when escaping or bumping.
- **Theme Token Registry (`GameConfig`):** `src/core/game_config.gd` — single source of truth for `#0D192B` Rocket Ruin colors, layout spacing, durations, and UI copy.

## Entry Points

- **Runtime Main Scene:** `res://src/features/game/main.tscn` (referenced by `uid://tailis5irx6p` in `project.godot`). Note: root `main.tscn` (`uid://by5vrbjpkuhhm`) is a legacy unused v1.0.0 scene with no attached script.
- **Autoloads:** `SaveManager` (`res://src/autoload/save_manager.gd`) and `AudioManager` (`res://src/autoload/audio_manager.gd`), instantiated automatically before the main scene.
- **Offline Level Generator:** `tools/generate_levels.py` (`main()` -> `generate_all(..., count=20)`).
- **Headless Test Suite:** `tools/run_tests.gd` (`SceneTree` script running 12 unit/integration test groups via `godot --headless --script tools/run_tests.gd`).

## Architectural Constraints

- **Pure `src/core/` boundary:** Core classes must remain `RefCounted` without `Node`, `SceneTree`, `Input`, or `DisplayServer` dependencies so `tools/run_tests.gd` and future logic checks stay headless-safe.
- **Single-touch input lock:** `BoardView` tracks `_active_touch_index` (`-1` when idle) and ignores `InputEvent.DEVICE_ID_EMULATION` mouse events to prevent double-firing and multi-touch race conditions on Android.
- **Portrait canvas scaling:** `project.godot` fixes `viewport_width=720`, `viewport_height=1280`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, and `handheld/orientation=1`.
- **Android export exclusions:** `tools/.gdignore` prevents `tools/` scripts and caches from entering Godot's resource graph and `.aab` builds.
- **Persistence format:** `SaveManager` uses `ConfigFile` (`user://save.cfg`) with `SCHEMA_VERSION = 1` rather than `.tres` resources.

## Anti-Patterns

### Mutating Puzzle State in View Nodes

**What happens:** Putting occupancy checks, win detection, or heart deduction inside `BoardView` or `ArrowView`.
**Why it's wrong:** `BoardView` frees escaping `ArrowView` nodes asynchronously over `0.30s–0.70s`; using visual nodes as state breaks fast-tap chaining and headless testing.
**Do this instead:** Query and mutate `BoardState` (`src/core/board_state.gd`) inside `GameController` (`src/features/game/game_controller.gd:179-192`), then issue fire-and-forget animation commands to `BoardView`.

### Editing Legacy Root `main.tscn` or Running `tools/bootstrap_game.py`

**What happens:** Modifying `main.tscn` at project root or re-running `tools/bootstrap_game.py`.
**Why it's wrong:** `project.godot` launches `src/features/game/main.tscn` (`uid://tailis5irx6p`), and `tools/bootstrap_game.py` overwrites `src/` files with initial v1.0.0 prototype code.
**Do this instead:** Edit `src/features/game/main.tscn` and keep `tools/bootstrap_game.py` archived only as historical reference.

## Error Handling

**Strategy:** Graceful fallbacks at boundaries (`LevelLoader`, `SaveManager`, `GameController`) with `push_error` / `push_warning` diagnostics and zero crashes on corrupt/missing data.

**Patterns:**
- **Level JSON validation:** `LevelLoader.load_level()` (`src/core/level_loader.gd:16-76`) verifies file existence, `Dictionary` root, positive `width`/`height`, `Array` arrows, 2-element `dir`, and `>= 2` valid 2-element `cells`, logging `push_error` and returning `null` on invalid roots.
- **Save file resilience:** `SaveManager.load_save()` (`src/autoload/save_manager.gd:31-82`) falls back to `_apply_defaults()` if `user://save.cfg` is missing or `ConfigFile.load()` returns non-`OK`, and type-checks every field before assignment.
- **Startup level clamping:** `GameController._resolve_startup_level()` (`src/features/game/game_controller.gd:131-138`) clamps saved `current_level` to `[1, LevelLoader.get_max_level()]` and falls back to `1` if missing.
- **Audio fallback:** `AudioManager._is_sound_enabled()` (`src/autoload/audio_manager.gd:123-130`) defaults to `true` if `/root/SaveManager` is absent (such as isolated unit tests).

## Cross-Cutting Concerns

**Logging:** Uses Godot's `push_error` (`LevelLoader`, `GameController`) and `push_warning` (`SaveManager`); no custom file logger or third-party analytics SDK is present.
**Validation:** Level solvability is enforced offline by `verify_solvable()` in `tools/generate_levels.py:67-89` and verified across all shipped levels by `tools/run_tests.gd:31-32`.
**Android Lifecycle:** `GameController._ready()` disables auto-quit (`get_tree().set_auto_accept_quit(false)`) and `_notification()` intercepts `NOTIFICATION_WM_GO_BACK_REQUEST` to toggle `%QuitPopup` while in `GameState.READY`, and handles `NOTIFICATION_WM_CLOSE_REQUEST` cleanly (`src/features/game/game_controller.gd:94-99, 270-277`).
**Accessibility / Preferences:** `SaveManager` persists `sound_enabled`, `haptics_enabled`, and `reduced_motion`, respected across `AudioManager`, `GameController._vibrate()`, `ArrowView` (hint pulse & escape sparks), and `HeartsView` (loss tween).

---

*Architecture analysis: 2026-12-23*
