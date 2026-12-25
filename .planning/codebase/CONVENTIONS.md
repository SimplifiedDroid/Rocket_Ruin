</Codebase Structure>
<Coding Conventions>
**Analysis Date:** 2026-12-23

## Layer & Architecture Boundaries

Enforce the four-layer separation defined in `AGENTS.md`, `docs/TECHNICAL_ARCHITECTURE.md`, and `docs/DECISIONS.md` (`ADR-006`):

1. **`src/core/` (Pure Logic — `RefCounted` only):**
   - Extend `RefCounted` exclusively (`src/core/game_config.gd`, `src/core/arrow_data.gd`, `src/core/level_data.gd`, `src/core/board_state.gd`, `src/core/level_loader.gd`).
   - Keep zero dependencies on `Node`, `SceneTree`, `Input`, `DisplayServer`, `AudioStreamPlayer`, or scene paths.
   - Keep `BoardState` (`src/core/board_state.gd`) as the single source of truth for occupancy (`PackedInt32Array`), escape legality (`can_arrow_escape`), removal (`try_remove_arrow`), completion (`is_cleared`), and hints (`get_hint_arrow_id`).
2. **`src/autoload/` (Thin Platform/IO Singletons):**
   - Register autoload singletons in `project.godot` under `[autoload]` (`SaveManager="*res://src/autoload/save_manager.gd"`, `AudioManager="*res://src/autoload/audio_manager.gd"`).
   - Keep puzzle rules out of autoloads; isolate `ConfigFile` I/O (`user://save.cfg`) in `src/autoload/save_manager.gd` and pooled `AudioStreamPlayer` synthesis/playback in `src/autoload/audio_manager.gd`.
3. **`src/features/` (Presentation, Input & Scene Controllers):**
   - `GameController` (`src/features/game/game_controller.gd`) owns `BoardState` and coordinates explicit `GameState` enum transitions, HUD updates, popups, safe-area insets, and Android Back handling (`src/features/game/main.tscn`).
   - `BoardView` (`src/features/board/board_view.gd`) and `ArrowView` (`src/features/arrow/arrow_view.gd`) handle layout, rendering, tweens, particles, and hit-testing only; they never decide win/loss or escape legality.
   - Views communicate upward via typed signals (`signal arrow_tapped(arrow_id: int)` in `src/features/board/board_view.gd`) and receive downward commands via explicit methods (`build_board`, `play_arrow_escape`, `play_arrow_bump`).
   - Never edit the unused legacy root `main.tscn`; the active main scene is `src/features/game/main.tscn` (`uid://tailis5irx6p` in `project.godot`).
4. **`tools/` (Offline Tooling — Excluded from Builds):**
   - Keep `tools/.gdignore` intact so `tools/generate_levels.py` and `tools/run_tests.gd` are excluded from Godot asset imports and Android `.aab` exports.
   - Never run `tools/bootstrap_game.py` (`AGENTS.md` §14).

## GDScript 2.0 Strict Typing

`project.godot` enables strict GDScript compiler warnings under `[debug]`:

```ini
[debug]

gdscript/warnings/untyped_declaration=1
gdscript/warnings/inferred_declaration=1
gdscript/warnings/unsafe_property_access=1
gdscript/warnings/unsafe_method_access=1
```

Follow these mandatory typing rules across all `.gd` files:

- **Explicitly type every variable, parameter, loop iterator, and return type** (including `-> void`):
  ```gdscript
  # Pattern from src/core/board_state.gd
  func load_level(level: LevelData) -> void:
  	width = level.width
  	height = level.height
  	_arrows.clear()

  	for arrow: ArrowData in level.arrows:
  		_arrows[arrow.id] = arrow
  		for cell: Vector2i in arrow.cells:
  			if is_in_bounds(cell):
  				_occupancy[_cell_index(cell)] = arrow.id
  ```
- **Avoid `:=` type inference** (`inferred_declaration=1` treats inferred declarations as warnings); declare the concrete type explicitly (`var count: int = ...`).
- **Use typed collections** everywhere instead of untyped `Array` or `Dictionary`:
  - `Array[Vector2i]`, `Array[ArrowData]`, `Array[int]`, `Array[AudioStreamPlayer]`, `Array[Color]`
  - `Dictionary[int, ArrowData]`, `Dictionary[int, int]`, `Dictionary[int, ArrowView]`, `Dictionary[Vector2i, int]`
  - `PackedInt32Array`, `PackedVector2Array`, `PackedByteArray`
  - When copying an untyped or source array into a typed array, use `.assign(...)` (`cells.assign(p_cells)` in `src/core/arrow_data.gd`, `ids.assign(_arrows.keys())` in `src/core/board_state.gd`).
- **Narrow `Variant` values explicitly** when parsing external JSON (`src/core/level_loader.gd`) or `ConfigFile` (`src/autoload/save_manager.gd`):
  ```gdscript
  # Pattern from src/core/level_loader.gd
  var parsed: Variant = JSON.parse_string(raw_text)
  if not (parsed is Dictionary):
  	push_error("LevelLoader: invalid JSON root in %s" % path)
  	return null
  var root: Dictionary = parsed
  ```
- **Use `StringName` literals (`&"..."`)** for Godot theme overrides and audio buses to satisfy typed APIs and avoid implicit allocations:
  - `&"font_color"`, `&"panel"`, `&"normal"`, `&"hover"`, `&"pressed"`, `&"disabled"`, `&"focus"` in `src/features/game/game_controller.gd` and `src/features/ui/ui_styles.gd`
  - `&"Master"` in `src/autoload/audio_manager.gd`
- **Cast `@onready` node lookups** with `as` (`@onready var _board_view: BoardView = %BoardRoot as BoardView`).

## Naming Patterns

**Files:**
- Use `snake_case.gd` for all GDScript files (`src/core/board_state.gd`, `src/features/game/hearts_view.gd`, `src/features/ui/ui_styles.gd`).
- Use `snake_case.tscn` for scenes (`src/features/game/main.tscn`).
- Use `level_%03d.json` zero-padded 3-digit naming for level files (`data/levels/level_001.json` through `data/levels/level_020.json`).

**Classes & Scene Nodes:**
- Use `PascalCase` for `class_name` declarations (`GameConfig`, `ArrowData`, `LevelData`, `BoardState`, `LevelLoader`, `ArrowView`, `BoardView`, `GameController`, `HeartsView`, `UIStyles`).
- Autoload scripts (`src/autoload/save_manager.gd`, `src/autoload/audio_manager.gd`) omit `class_name` because Godot registers `SaveManager` and `AudioManager` as autoload singleton names in `project.godot`.
- Use `PascalCase` for scene node names in `src/features/game/main.tscn` (`Main`, `BgLayer`, `BoardRoot`, `TopBar`, `LevelLabel`, `HeartsView`, `BottomBar`, `ResultPopup`, `QuitPopup`).

**Functions & Signals:**
- Use `snake_case` for public methods (`try_remove_arrow`, `get_hint_arrow_id`, `play_arrow_escape`, `compute_safe_insets`).
- Prefix private/internal methods and signal handlers with `_` (`_cell_index`, `_apply_safe_area`, `_on_arrow_tapped`, `_on_restart_pressed`, `_draw_dot_grid`).
- Use `snake_case` past-tense/event names for signals (`signal arrow_tapped(arrow_id: int)`).

**Variables & Parameters:**
- Use `snake_case` for public member fields (`arrow_id`, `is_busy`, `is_escaping`, `current_level`).
- Prefix private member variables with `_` (`_occupancy`, `_arrows`, `_board_state`, `_cell_size`, `_active_touch_index`).
- Prefix constructor/method parameters with `p_` when disambiguating from member names (`p_id`, `p_direction`, `p_cells` in `src/core/arrow_data.gd`; `p_cell_size` in `src/features/arrow/arrow_view.gd`; `p_save_path`, `p_path` in `src/autoload/save_manager.gd`).

**Constants & Enums:**
- Use `UPPER_SNAKE_CASE` for `const` values (`EMPTY_CELL`, `TAP_TOLERANCE_CELLS`, `HAPTIC_ESCAPE_MS`, `POOL_SIZE`).
- Use `PascalCase` for enum type names (`GameState`, `PopupAction`, `ButtonVariant`) and `UPPER_SNAKE_CASE` for enum members (`GameState.READY`, `GameState.LEVEL_CLEARED`, `ButtonVariant.PRIMARY`).

## Scene Unique Names & Node Wiring

All interactive/styled nodes in `src/features/game/main.tscn` opt into `unique_name_in_owner = true`, and `src/features/game/game_controller.gd` binds them via `%UniqueName` with explicit `as` casts rather than fragile relative node paths:

```gdscript
# Pattern from src/features/game/game_controller.gd
@onready var _background: ColorRect = %Background as ColorRect
@onready var _board_view: BoardView = %BoardRoot as BoardView
@onready var _top_bar: HBoxContainer = %TopBar as HBoxContainer
@onready var _level_label: Label = %LevelLabel as Label
@onready var _hearts_view: HeartsView = %HeartsView as HeartsView
@onready var _bottom_bar: HBoxContainer = %BottomBar as HBoxContainer
@onready var _restart_button: Button = %RestartButton as Button
@onready var _hint_button: Button = %HintButton as Button
@onready var _result_popup: ColorRect = %ResultPopup as ColorRect
@onready var _result_card: PanelContainer = %ResultCard as PanelContainer
@onready var _status_label: Label = %StatusLabel as Label
@onready var _action_button: Button = %ActionButton as Button
@onready var _quit_popup: ColorRect = %QuitPopup as ColorRect
@onready var _quit_card: PanelContainer = %QuitCard as PanelContainer
@onready var _quit_label: Label = %QuitLabel as Label
@onready var _quit_cancel_button: Button = %QuitCancelButton as Button
@onready var _quit_confirm_button: Button = %QuitConfirmButton as Button
```

- Connect signals programmatically in `_ready()` (`_board_view.arrow_tapped.connect(_on_arrow_tapped)`, `_restart_button.pressed.connect(_on_restart_pressed)`, `get_viewport().size_changed.connect(_on_viewport_size_changed)`) rather than burying `.tscn` `[connection]` blocks.
- Keep Godot closed when editing `.tscn` or `project.godot` directly, and never invent `uid://` strings manually (`AGENTS.md` §9).

## Design Tokens & Shared UI Styling

Centralize all colors, layout metrics, animation timings, haptic durations, and UI copy in `GameConfig` (`src/core/game_config.gd`), and apply `StyleBoxFlat` styles through `UIStyles` (`src/features/ui/ui_styles.gd`):

- **Palette & Surface Tokens (`src/core/game_config.gd`):**
  - Backdrop & surfaces: `BG_COLOR` (`#0D192B`), `SURFACE_PANEL` (`#16243A`), `SURFACE_BORDER` (`#2A4063`), `BOARD_SURFACE` (`#1B2B44`), `BOARD_BORDER` (`#2B4060`), `SCRIM_COLOR`, `SHADOW_COLOR`.
  - Accents & state colors: `RUNE_CYAN` (`#42DFFF`), `HINT_COLOR` (`RUNE_CYAN`), `ERROR_COLOR` (`#E55353`), `DOT_COLOR`, `DOT_CORE_COLOR`.
  - Piece palette (`PALETTE: Array[Color]`): `#2B9E98` (Teal), `#E0713C` (Terracotta), `#F2B84B` (Gold), `#8E74C9` (Plum), `#4CAF6E` (Emerald).
  - Typography & hearts: `TEXT_PRIMARY` (`#F3F6FC`), `TEXT_MUTED` (`#8FA4C4`), `HEART_ACTIVE_HIGHLIGHT`, `HEART_ACTIVE_BORDER` (`#B53538`), `HEART_LOST_FILL` (`#16243A`), `HEART_LOST_OUTLINE` (`#2B3E5C`).
  - Button variants: `BTN_PRIMARY_*`, `BTN_SECONDARY_*`, `BTN_DANGER_*`.
- **Layout, Interaction & Timing Tokens (`src/core/game_config.gd`):**
  - Margins & gaps: `BOARD_MARGIN_X = 72.0`, `BOARD_TOP_INSET = 150.0`, `BOARD_BOTTOM_INSET = 90.0`, `SAFE_AREA_HUD_GAP = 16.0`, `BOARD_HUD_GAP = 28.0`, `BOARD_CORNER_RADIUS = 18`.
  - Touch & rendering ratios: `LINE_WIDTH_RATIO = 0.22`, `DOT_RADIUS_RATIO = 0.048`, `TAP_TOLERANCE_CELLS = 0.65`, `BUMP_DISTANCE_CELLS = 0.28`, `SPARK_PARTICLE_COUNT = 12`, `SPARK_LIFETIME = 0.35`.
  - Durations & haptics: `ESCAPE_STEP_DURATION = 0.055`, `ESCAPE_MIN_DURATION = 0.30`, `ESCAPE_MAX_DURATION = 0.70`, `BUMP_OUT_DURATION = 0.09`, `BUMP_BACK_DURATION = 0.12`, `HINT_PULSE_HALF_DURATION = 0.45`, `HEART_LOSS_DURATION = 0.24`, `LEVEL_CLEAR_DELAY = 0.45`, `GAME_OVER_DELAY = 0.30`, `HAPTIC_ESCAPE_MS = 15`, `HAPTIC_BLOCKED_MS = 45`.
  - Localized/UI strings: `TEXT_LEVEL_FMT`, `TEXT_CLEARED_FMT`, `TEXT_ALL_CLEARED`, `TEXT_OUT_OF_HEARTS`, `TEXT_BTN_*`, `TEXT_QUIT_PROMPT`.
- **Programmatic Styling (`src/features/ui/ui_styles.gd`):**
  - Apply popup card styles via `UIStyles.apply_popup_card(panel)` and 5-state (`normal`, `hover`, `pressed`, `disabled`, `focus`) button overrides via `UIStyles.apply_button_style(button, UIStyles.ButtonVariant.*)` inside `GameController._apply_theme()`.
  - Avoid scattering raw hex literals across feature scripts (note: `src/features/game/main.tscn` still carries matching serialized fallback colors on nodes that `_apply_theme()` overrides at runtime).

## Code Style & Formatting

**Formatting:**
- **GDScript (`.gd`) & Scenes (`.tscn`):** Use **tabs** for all indentation across every `.gd` file in `src/` and `tools/run_tests.gd`.
- **Encoding & Line Endings:** `.editorconfig` enforces `charset = utf-8`; `.gitattributes` enforces `* text=auto eol=lf`.
- **Python (`tools/generate_levels.py`):** Use 4-space indentation, `from __future__ import annotations`, PEP 484 type hints, and UTF-8 LF output when writing level JSON (`indent=2`, `newline="\n"`).
- **Spacing:** Separate top-level methods with two blank lines in GDScript scripts (`src/core/board_state.gd`, `src/features/game/game_controller.gd`, `tools/run_tests.gd`). Wrap multi-argument signatures and long expressions across lines cleanly with tab continuation.

**Linting & Static Checks:**
- No external `gdlint`, `gdformat`, ESLint, or Prettier config files exist in the repository.
- Enforce static validation via Godot's built-in parser and warning settings (`godot --headless --quit --check-only`).

## Script Organization & Dependency Wiring

Follow a consistent top-to-bottom structure within GDScript files:
1. `class_name` and `extends` (or `extends` only for autoloads and `SceneTree` runners).
2. `signal` declarations.
3. `enum` and `const` declarations.
4. `@onready` node references (in scene controllers).
5. Public `var` fields, then private `_var` fields.
6. Engine lifecycle callbacks (`_init`, `_ready`, `_exit_tree`, `_notification`, `_unhandled_input`, `_draw`, `_get_minimum_size`).
7. Public API methods.
8. Private `_helper` methods and `_on_*` signal callbacks.

**Cross-Script Referencing:**
- Scripts with `class_name` (`GameConfig`, `ArrowData`, `LevelData`, `BoardState`, `LevelLoader`, `ArrowView`, `BoardView`, `UIStyles`, `HeartsView`) are referenced globally without `preload()`.
- Scripts without `class_name` (`src/autoload/save_manager.gd`, `src/autoload/audio_manager.gd`) are accessed as autoloads (`SaveManager`, `AudioManager`) in runtime code, via safe tree lookup (`get_node_or_null("/root/SaveManager")` in `src/features/arrow/arrow_view.gd`, `src/features/game/hearts_view.gd`, `src/autoload/audio_manager.gd`) so standalone/headless tests do not crash when autoloads are absent, or via `preload(...)` in `tools/run_tests.gd`.

## Error Handling & Defensive Patterns

- **Boundary Validation & Null/Bounds Checks:**
  - `LevelLoader.load_level()` (`src/core/level_loader.gd`) checks `FileAccess.file_exists()`, validates `JSON.parse_string()` root type, board dimensions (`width > 0 and height > 0`), and array types, emitting `push_error(...)` and returning `null` on invalid files.
  - `SaveManager.load_save()` (`src/autoload/save_manager.gd`) resets to `_apply_defaults()`, checks `FileAccess.file_exists(_save_path)`, validates `ConfigFile.load()` returns `OK`, emits `push_warning(...)` on error, and clamps loaded numeric values with `maxi(...)` while checking each `Variant` type before assignment.
  - `BoardState` (`src/core/board_state.gd`) checks `is_in_bounds(cell)` and `_arrows.has(arrow_id)` before indexing `_occupancy` or `_arrows`.
- **Lifecycle & Tween Safety:**
  - Kill active `Tween` instances in `_exit_tree()` and before starting replacements (`_kill_tween()`, `_kill_hint_tween()` in `src/features/arrow/arrow_view.gd`; `_kill_loss_tween()` in `src/features/game/hearts_view.gd`).
  - Guard post-`await` continuations with `if not is_inside_tree() or _state != ...: return` (`GameController._handle_level_cleared`, `GameController._handle_game_over` in `src/features/game/game_controller.gd`).
  - Guard node cleanup with `is_instance_valid(...)` (`src/autoload/audio_manager.gd`, `src/features/board/board_view.gd`).
- **Explicit State Machine & Input Locking:**
  - Centralize state transitions in `GameController._set_state(new_state: GameState)` (`src/features/game/game_controller.gd`), which synchronously enables/disables `_board_view.set_input_enabled(is_ready)` and bottom action buttons (`_restart_button.disabled`, `_hint_button.disabled`).
  - Track `_active_touch_index` in `BoardView._unhandled_input()` (`src/features/board/board_view.gd`) to reject simultaneous multi-finger touches and ignore emulated mouse events (`InputEvent.DEVICE_ID_EMULATION`).

## Logging & Comments

- **Logging:** Use `push_error(...)` for unrecoverable asset/level load failures (`src/core/level_loader.gd`, `src/features/game/game_controller.gd`), `push_warning(...)` for recoverable save-file failures (`src/autoload/save_manager.gd`), and `print(...)` / `printerr(...)` only in offline tools (`tools/run_tests.gd`, `tools/generate_levels.py`). Do not leave ad-hoc `print()` calls in `src/`.
- **Comments:** Keep production scripts minimal and self-documenting; add comments only for non-obvious invariants or platform quirks (e.g., the desktop `DisplayServer.get_display_safe_area()` monitor-bounds comment in `src/features/board/board_view.gd:84-86`, palette color names in `src/core/game_config.gd:18-22`, and file-level purpose headers in `tools/generate_levels.py:1-2`).

## Persistence & Reduced Motion Conventions

- **Save Data:** Always use `ConfigFile` (`user://save.cfg`) with a `[meta] schema_version` key (`src/autoload/save_manager.gd`), never `.tres` user saves (`AGENTS.md` §9, `ADR-009`).
- **Reduced Motion:** Gate particle bursts (`ArrowView.play_escape` in `src/features/arrow/arrow_view.gd`), pulsing hint tweens (`ArrowView.set_hint_active`), and heart-loss pop tweens (`HeartsView.set_hearts` in `src/features/game/hearts_view.gd`) on `SaveManager.reduced_motion`.

---

*Convention analysis: 2026-12-23*
