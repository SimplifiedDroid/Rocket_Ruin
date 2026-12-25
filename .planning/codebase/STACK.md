# Technology Stack

**Analysis Date:** 2026-12-23

## Languages

**Primary:**
- GDScript 2.0 (strictly typed) - All runtime game logic, autoload singletons, UI/scene controllers, and headless test runner across `src/` and `tools/run_tests.gd`.
- Strict typing enforced in `project.godot` under `[debug]`:
  - `gdscript/warnings/untyped_declaration=1`
  - `gdscript/warnings/inferred_declaration=1`
  - `gdscript/warnings/unsafe_property_access=1`
  - `gdscript/warnings/unsafe_method_access=1`
- Style conventions observed across all `.gd` files: tab indentation, explicit parameter/variable/return types (`-> void`), `class_name` declarations, and typed collections (`Array[Vector2i]`, `Array[ArrowData]`, `Array[AudioStreamPlayer]`, `Dictionary[int, ArrowData]`, `Dictionary[int, ArrowView]`, `Dictionary[int, int]`, `PackedInt32Array`, `PackedVector2Array`, `PackedByteArray`).

**Secondary:**
- Python `3.10.10` - Offline level generation and deterministic solvability verification in `tools/generate_levels.py` (uses `from __future__ import annotations`, `json`, `random`, and `pathlib.Path`). Historical setup scripts `tools/bootstrap_game.py` and `tools/setup_project.py` also reside in `tools/`.

## Runtime

**Environment:**
- Godot Engine `4.8` (`config_version=5`, `config/features=PackedStringArray("4.8", "GL Compatibility")` in `project.godot`). Note: `godot` CLI was not on the system `PATH` during inspection.
- Android `arm64-v8a` runtime for production `.aab` builds (`export_presets.cfg`), plus Windows desktop preview (`d3d12` / `gl_compatibility`).

**Package Manager:**
- None (zero Godot AssetLib plugins, addons, or external Python `pip` packages; `tools/generate_levels.py` relies solely on the Python 3.10 standard library).
- Lockfile: Not applicable.

## Frameworks

**Core:**
- Godot Engine `4.8` 2D & Control framework:
  - Pure logic layer (`src/core/*.gd`) extends `RefCounted` with zero `Node`/`SceneTree`/`Input`/`DisplayServer` dependencies (`GameConfig`, `ArrowData`, `LevelData`, `BoardState`, `LevelLoader`).
  - Presentation & scene layer (`src/features/`) uses `Node2D`, `CanvasLayer`, `ColorRect`, `PanelContainer`, `HBoxContainer`, `VBoxContainer`, `Label`, `Button`, `Line2D`, `Polygon2D`, `CPUParticles2D`, `Tween`, and programmatic `StyleBoxFlat` builders (`src/features/ui/ui_styles.gd`).
  - Audio & persistence singletons (`src/autoload/`) extend `Node` using `ConfigFile` and pooled `AudioStreamPlayer` with procedural `AudioStreamWAV`.

**Testing:**
- Custom headless Godot `SceneTree` runner (`tools/run_tests.gd`, 713 lines) covering `BoardState`, `LevelLoader`, `SaveManager`, `BoardView`, `AudioManager`, `HeartsView`, `UIStyles`, and `CPUParticles2D` escape sparks.
- Python solvability verifier (`verify_solvable()` in `tools/generate_levels.py`) validating every generated level JSON.

**Build/Dev:**
- Godot Android Gradle build pipeline (`gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` for `.aab` in `export_presets.cfg`).
- `tools/.gdignore` excludes `tools/` scripts and `__pycache__/` from Godot resource imports and release exports.

## Key Dependencies

**Critical:**
- Zero third-party libraries or SDKs. Core Godot Engine APIs relied upon:
  - `ConfigFile` & `FileAccess` — save-game persistence (`src/autoload/save_manager.gd`) and JSON level loading (`src/core/level_loader.gd`).
  - `JSON` — level parsing (`src/core/level_loader.gd`).
  - `DisplayServer` — display safe-area and window bounds queries (`src/features/game/game_controller.gd`, `src/features/board/board_view.gd`).
  - `AudioStreamPlayer` & `AudioStreamWAV` — pooled procedural sound synthesis (`src/autoload/audio_manager.gd`).
  - `Geometry2D` — segment proximity hit-testing (`src/features/board/board_view.gd`).
  - `Input.vibrate_handheld` — tactile haptic feedback (`src/features/game/game_controller.gd`).

**Infrastructure:**
- Static JSON level assets: `data/levels/level_001.json` through `data/levels/level_020.json` (`GameConfig.LEVEL_PATH_TEMPLATE = "res://data/levels/level_%03d.json"`).
- App icon & splash textures: `assets/textures/icon_192.png`, `assets/textures/icon_512.png`, `assets/textures/icon_adaptive_bg.png`, `assets/textures/icon_adaptive_fg.png`, and `icon.svg`. Note: `assets/audio/`, `assets/fonts/`, and `assets/themes/` contain only empty directories.

## Configuration

**Environment:**
- `project.godot`:
  - `[application]`: `config/name="ArrowEscape"`, `run/main_scene="uid://tailis5irx6p"` (`res://src/features/game/main.tscn`), `boot_splash/bg_color=Color(0.050980393, 0.09803922, 0.16862746, 1)` (`#0D192B`), `boot_splash/image="uid://0516sb2u74ap"`, `config/icon="uid://0516sb2u74ap"`.
  - `[autoload]`: `SaveManager="*res://src/autoload/save_manager.gd"`, `AudioManager="*res://src/autoload/audio_manager.gd"`.
  - `[display]`: `window/size/viewport_width=720`, `window/size/viewport_height=1280`, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, `window/handheld/orientation=1` (portrait).
  - `[gui]` / `[input_devices]`: `common/auto_focus_strategy=1`, `joypads/ignore_joypad_on_unfocused_application=true`.
  - `[physics]`: `3d/physics_engine="Jolt Physics"`.
  - `[rendering]`: `rendering_device/driver.windows="d3d12"`, `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `textures/vram_compression/import_etc2_astc=true`, `lights_and_shadows/multi_bounce_occlusion/enabled=true`.
- `src/core/game_config.gd`: Centralizes brand color tokens (`#0D192B`, `#16243A`, `#1B2B44`, `#42DFFF`, `#E55353`, `#F3F6FC`, 5-color piece palette), layout insets/margins, `TAP_TOLERANCE_CELLS = 0.65`, animation timings, `SPARK_PARTICLE_COUNT = 12`, haptic durations (`15 ms` / `45 ms`), and UI copy constants.
- `.editorconfig` (`charset = utf-8`) and `.gitattributes` (`* text=auto eol=lf`).

**Build:**
- `export_presets.cfg` (`[preset.0]`, `name="com.aryabytes.rocketruin"`):
  - Platform: `Android`, `export_filter="all_resources"`, `script_export_mode=2`, `export_path="builds/rocket_ruin_v1.aab"`.
  - Gradle & packaging: `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` (`.aab`), `gradle_build/compress_native_libraries=false`, `gradle_build/minification=false`.
  - ABI targets: `architectures/arm64-v8a=true` (`armeabi-v7a`, `x86`, `x86_64` all `false`).
  - Package & version: `package/unique_name="com.aryabytes.rocketruin"`, `package/name="Rocket Ruin"`, `version/code=101`, `version/name="1.0.1"`, `package/signed=true`, `package/app_category=2`, `package/retain_data_on_uninstall=false`, `user_data_backup/allow=false`.
  - Screen & icons: `screen/immersive_mode=true`, `screen/edge_to_edge=false`, `screen/support_small/normal/large/xlarge=true`, `launcher_icons/main_192x192`, `adaptive_foreground_432x432`, `adaptive_background_432x432` linked via `uid://` references.
  - Permissions: All `permissions/*` entries in `export_presets.cfg` (lines 78–230) are `false`.

## Platform Requirements

**Development:**
- Windows host (PowerShell 5.1) with Godot `4.8` (`d3d12` / `gl_compatibility` desktop preview) and Python `3.10.10` (`tools/generate_levels.py`).
- Android SDK, JDK, and Gradle build tools required when exporting signed `.aab` bundles.

**Production:**
- Android (`arm64-v8a`, portrait orientation, `gl_compatibility` renderer with ETC2/ASTC VRAM compression), distributed as a signed Google Play `.aab` under `com.aryabytes.rocketruin`.

---

*Stack analysis: 2026-12-23*
