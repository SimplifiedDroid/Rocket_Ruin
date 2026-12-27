# Codebase Structure

**Analysis Date:** 2026-12-23

## Directory Layout

```text
arrow-escape/
├── AGENTS.md                        # Permanent AI agent rules & Phase 2 roadmap
├── ArrowEscape.apk                  # Root local APK artifact (gitignored via *.apk)
├── ArrowEscape.apk.idsig            # APK signature metadata (gitignored via *.apk.idsig)
├── export_presets.cfg               # Android AAB export preset (com.aryabytes.rocketruin)
├── icon.svg                         # Default Godot SVG icon
├── icon.svg.import                  # Godot import metadata for icon.svg
├── main.tscn                        # LEGACY unused v1.0.0 root scene (do not edit)
├── project.godot                    # Godot 4.8 project config, autoloads, display & warnings
├── .editorconfig                    # Editor formatting config
├── .gitattributes                   # Git line-ending / attribute rules
├── .gitignore                       # Ignores .godot/, /android/, builds/, *.aab, *.apk, keystores
├── android/
│   └── build/                       # Godot Android Gradle build template & intermediates (gitignored)
├── assets/
│   ├── audio/
│   │   ├── music/                   # Placeholder directory (currently empty; SFX synthesized in code)
│   │   └── sfx/                     # Placeholder directory (currently empty; SFX synthesized in code)
│   ├── fonts/                       # Placeholder directory (currently empty)
│   ├── textures/
│   │   ├── icon_192.png             # 192x192 launcher icon (+ .import)
│   │   ├── icon_512.png             # 512x512 store/boot icon (+ .import)
│   │   ├── icon_adaptive_bg.png     # 432x432 adaptive icon background (+ .import)
│   │   └── icon_adaptive_fg.png     # 432x432 adaptive icon foreground (+ .import)
│   └── themes/                      # Placeholder directory (currently empty)
├── builds/                          # Exported .aab/.apk output directory (gitignored, not inspected)
├── data/
│   └── levels/
│       ├── level_001.json           # Generated 5x5–8x8 verified solvable levels (001–020)
│       └── ... level_020.json
├── docs/
│   ├── DECISIONS.md                 # Architectural & product decision log (ADR register)
│   ├── GAME_DESIGN.md               # Gameplay pillars, progression, visual & UX spec
│   └── TECHNICAL_ARCHITECTURE.md    # Technical architecture & scene composition reference
├── src/
│   ├── autoload/
│   │   ├── audio_manager.gd         # Pooled AudioStreamPlayer SFX & streak pitch controller (+ .uid)
│   │   └── save_manager.gd          # ConfigFile persistence at user://save.cfg (+ .uid)
│   ├── core/
│   │   ├── arrow_data.gd            # Arrow value object: id, direction, cells (+ .uid)
│   │   ├── board_state.gd           # Occupancy grid, ray escape logic, hint solver (+ .uid)
│   │   ├── game_config.gd           # Brand palette tokens, layout ratios, timings, strings (+ .uid)
│   │   ├── level_data.gd            # Level data container (+ .uid)
│   │   └── level_loader.gd          # Static JSON loader & validator (+ .uid)
│   ├── features/
│   │   ├── arrow/
│   │   │   └── arrow_view.gd        # Single piece Line2D/Polygon2D, tweens, sparks (+ .uid)
│   │   ├── board/
│   │   │   └── board_view.gd        # Grid rendering, tap picking, touch guard, insets (+ .uid)
│   │   ├── game/
│   │   │   ├── game_controller.gd   # Main scene controller & GameState machine (+ .uid)
│   │   │   ├── hearts_view.gd       # Vector _draw() heart meter & loss animation (+ .uid)
│   │   │   └── main.tscn            # ACTIVE main scene (uid://tailis5irx6p)
│   │   └── ui/
│   │       └── ui_styles.gd         # StyleBoxFlat builders for cards, board, buttons (+ .uid)
│   └── ui/
│       ├── hud/                     # Reserved scaffold directory (currently empty)
│       └── popups/                  # Reserved scaffold directory (currently empty)
└── tools/
    ├── .gdignore                    # Excludes tools/ from Godot resource imports & AAB exports
    ├── bootstrap_game.py            # Historical v1.0.0 bootstrap script (do not run)
    ├── generate_levels.py           # Offline reverse-placement generator + verify_solvable()
    ├── run_tests.gd                 # Headless SceneTree unit/regression test runner
    ├── setup_project.py             # Historical folder & scene migration helper
    └── __pycache__/                 # Python bytecode cache (gitignored)
```

## Directory Purposes

**Project Root (`./`):**
- Purpose: Godot project manifest, Android export configuration, project governance rules, and legacy root files.
- Contains: `project.godot`, `export_presets.cfg`, `AGENTS.md`, `.gitignore`, `.gitattributes`, `.editorconfig`, `icon.svg`, unused `main.tscn`, and local `.apk`/`.apk.idsig` artifacts.
- Key files: `project.godot`, `export_presets.cfg`, `AGENTS.md`.

**Core Logic (`src/core/`):**
- Purpose: Pure `RefCounted` puzzle logic, data schemas, JSON parsing, and design/timing constants with zero `Node` or UI dependencies.
- Contains: 5 `.gd` scripts and 5 Godot `.gd.uid` sidecars.
- Key files: `src/core/game_config.gd`, `src/core/board_state.gd`, `src/core/level_loader.gd`, `src/core/arrow_data.gd`, `src/core/level_data.gd`.

**Autoload Singletons (`src/autoload/`):**
- Purpose: Global Godot autoload nodes registered in `project.godot` under `[autoload]`.
- Contains: `SaveManager` and `AudioManager` scripts plus `.gd.uid` sidecars.
- Key files: `src/autoload/save_manager.gd`, `src/autoload/audio_manager.gd`.

**Feature Modules (`src/features/`):**
- Purpose: Feature-grouped scenes, presentation views, input handlers, and styling helpers.
- Contains:
  - `src/features/game/`: Active scene `main.tscn`, `game_controller.gd`, `hearts_view.gd`.
  - `src/features/board/`: `board_view.gd`.
  - `src/features/arrow/`: `arrow_view.gd`.
  - `src/features/ui/`: `ui_styles.gd`.
- Key files: `src/features/game/main.tscn`, `src/features/game/game_controller.gd`, `src/features/board/board_view.gd`, `src/features/arrow/arrow_view.gd`.

**Reserved UI Folders (`src/ui/`):**
- Purpose: Pre-created scaffold subdirectories (`src/ui/hud/`, `src/ui/popups/`) from `tools/setup_project.py`; currently empty because HUD/popups live inside `src/features/game/main.tscn` and `src/features/ui/ui_styles.gd`.

**Level Data (`data/levels/`):**
- Purpose: Shipped puzzle JSON definitions loaded at runtime via `GameConfig.LEVEL_PATH_TEMPLATE`.
- Contains: 20 verified solvable files (`level_001.json` through `level_020.json`) scaling from `5×5` (levels 1–3) and `6×6` (levels 4–8) to `7×7` (levels 9–14) and `8×8` (levels 15–20).

**Assets (`assets/`):**
- Purpose: Binary art/icon assets and empty placeholder folders for future audio, fonts, and themes.
- Contains: `assets/textures/` (`icon_192.png`, `icon_512.png`, `icon_adaptive_bg.png`, `icon_adaptive_fg.png` + `.import` files) and empty `assets/audio/music/`, `assets/audio/sfx/`, `assets/fonts/`, `assets/themes/`.

**Documentation (`docs/`):**
- Purpose: Living design, architecture, and decision records.
- Contains: `docs/GAME_DESIGN.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `docs/DECISIONS.md`.

**Offline Tooling (`tools/`):**
- Purpose: Python level generation and headless GDScript testing, isolated from exported builds by `tools/.gdignore`.
- Contains: `tools/.gdignore`, `tools/generate_levels.py`, `tools/run_tests.gd`, `tools/setup_project.py`, `tools/bootstrap_game.py`.

## Key File Locations

**Entry Points:**
- `project.godot`: Sets `run/main_scene="uid://tailis5irx6p"` and registers `SaveManager` and `AudioManager`.
- `src/features/game/main.tscn`: Active root scene (`Main` node with `GameController`).
- `tools/generate_levels.py`: CLI entry point for generating `data/levels/level_*.json`.
- `tools/run_tests.gd`: Headless `SceneTree` test runner (`godot --headless --script tools/run_tests.gd`).

**Configuration:**
- `project.godot`: Display (`720x1280`, `canvas_items`/`expand`, portrait `handheld/orientation=1`), GL Compatibility renderer, GDScript strict warnings.
- `export_presets.cfg`: Android Gradle `arm64-v8a` `.aab` preset (`com.aryabytes.rocketruin`, `version/code=101`, `version/name="1.0.1"`).
- `src/core/game_config.gd`: All visual tokens, board ratios, animation durations, haptic durations, and UI copy constants.

**Core Logic:**
- `src/core/board_state.gd`: Grid occupancy, ray escape check, piece removal, and deterministic hint selection.
- `src/core/level_loader.gd`: JSON parsing and validation for `data/levels/`.
- `src/core/arrow_data.gd` & `src/core/level_data.gd`: Typed data models.

**Testing:**
- `tools/run_tests.gd`: 12 automated test suites covering `BoardState`, `LevelLoader`, `SaveManager`, `BoardView`, `AudioManager`, `HeartsView`, and `UIStyles`/sparks.

## Naming Conventions

**Files:**
- GDScript files: `snake_case.gd` with matching Godot-generated `.gd.uid` sidecars (e.g., `board_state.gd`, `board_state.gd.uid`).
- Level JSON files: `level_%03d.json` (`data/levels/level_001.json`).
- Scenes: `snake_case.tscn` (`src/features/game/main.tscn`).

**Directories:**
- `snake_case` across `src/` (`features/game/`, `features/board/`, `features/arrow/`, `features/ui/`) and `assets/`.

**Code & Scene Symbols:**
- `class_name`: `PascalCase` (`BoardState`, `GameController`, `BoardView`, `ArrowView`, `HeartsView`, `UIStyles`).
- Scene nodes & unique names: `PascalCase` (`%BoardRoot`, `%TopBar`, `%LevelLabel`, `%HeartsView`, `%BottomBar`, `%RestartButton`, `%HintButton`, `%ResultPopup`, `%ResultCard`, `%StatusLabel`, `%ActionButton`, `%QuitPopup`, `%QuitCard`, `%QuitLabel`, `%QuitCancelButton`, `%QuitConfirmButton`).
- Private fields & methods: leading underscore `snake_case` (`_board_state`, `_apply_safe_area()`).
- Constants & enums: `UPPER_SNAKE_CASE` (`EMPTY_CELL`, `TAP_TOLERANCE_CELLS`, `GameState.READY`).

## Where to Add New Code

**New Pure Game Rule or Data Model:**
- Implementation: `src/core/<module_name>.gd` (must extend `RefCounted`, zero `Node`/`SceneTree`/`Input`/`DisplayServer` deps).
- Tests: Add test functions to `tools/run_tests.gd`.

**New Global Platform / IO Service:**
- Implementation: `src/autoload/<service_name>.gd` (register in `project.godot` under `[autoload]`).
- Tests: Preload script in `tools/run_tests.gd` and inject dependencies if needed.

**New Gameplay Feature or Overlay (e.g., Level Select, Settings):**
- Implementation: Create `src/features/<feature_name>/` (for example `src/features/level_select/`) with its `.tscn` and `.gd` controller, and wire into `GameController` (`src/features/game/game_controller.gd`) using `GameState.OVERLAY_OPEN`.
- Styling: Reuse or extend static `StyleBoxFlat` builders in `src/features/ui/ui_styles.gd` and color tokens in `src/core/game_config.gd`.

**New Level Content:**
- Generator: Update tier configuration in `tools/generate_levels.py` (`generate_all`) and output `data/levels/level_%03d.json`. Never hardcode levels in `.gd` files.

## Special Directories

**`tools/`:**
- Purpose: Offline Python tooling and headless GDScript tests.
- Generated: `tools/__pycache__/` is Python-generated (gitignored).
- Committed: Source scripts and `tools/.gdignore` are committed; `tools/.gdignore` keeps the entire directory out of Godot imports and Android `.aab` exports.

**`android/build/`:**
- Purpose: Godot Android Gradle build template and build intermediates.
- Generated: Yes (Gradle intermediates/caches).
- Committed: Ignored by `.gitignore` (`/android/` and `android/build/`).

**`.godot/` and `builds/`:**
- Purpose: `.godot/` holds Godot editor import/UID caches; `builds/` holds exported `.aab` packages (e.g., `export_path="builds/rocket_ruin_v1.aab"` in `export_presets.cfg`).
- Generated: Yes.
- Committed: No (excluded via `.gitignore`; `builds/` and signing credentials are never inspected or committed).

**Legacy & Empty Scaffold Directories:**
- `main.tscn` (project root): Legacy unused v1.0.0 scene retained until cleanup; active scene is `src/features/game/main.tscn`.
- `src/ui/hud/`, `src/ui/popups/`, `assets/audio/music/`, `assets/audio/sfx/`, `assets/fonts/`, `assets/themes/`: Empty directories created by `tools/setup_project.py`.

---

*Structure analysis: 2026-12-23*
