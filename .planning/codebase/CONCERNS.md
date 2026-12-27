# Codebase Concerns

**Analysis Date:** 2026-12-23

## Tech Debt

**Legacy Unused Root Scene (`main.tscn`):**
- Issue: An unscripted `v1.0.0` prototype scene remains at the repository root (`main.tscn`, `uid://by5vrbjpkuhhm`), containing the legacy cream `Background` (`Color(0.95686275, 0.9372549, 0.9019608, 1)`), `HeartsLabel` (`"♥ ♥ ♥"`), and an older `ResultPopup/Panel` hierarchy without `BottomBar`, `QuitPopup`, or `HeartsView`. The active main scene configured in `project.godot` (`run/main_scene="uid://tailis5irx6p"`) is `src/features/game/main.tscn`.
- Files: `main.tscn`, `project.godot`, `src/features/game/main.tscn`, `export_presets.cfg`
- Impact: Increases risk of editing the wrong scene file and bundles an unused scene into exported Android builds because `export_presets.cfg` uses `export_filter="all_resources"`.
- Fix approach: Confirm zero remaining references to `main.tscn` / `uid://by5vrbjpkuhhm` across scenes and configs, then delete `main.tscn` (and any `.uid` sidecar) during pre-launch cleanup.

**Legacy Bootstrap & Setup Script Overwrite Hazards (`tools/bootstrap_game.py`, `tools/setup_project.py`):**
- Issue: `tools/bootstrap_game.py` embeds a `FILES` dictionary with hardcoded `v1.0.0` source code (`src/core/*.gd`, `src/features/arrow/arrow_view.gd`, `src/features/board/board_view.gd`, `src/features/game/game_controller.gd`), rewrites `src/features/game/main.tscn` in `attach_scripts_to_main_scene()`, and regenerates `data/levels/level_001.json`–`level_020.json` via `run_level_generator()`. Similarly, `tools/setup_project.py` creates legacy `src/ui/hud` / `src/ui/popups` directories and configures `unique_name_in_owner` for obsolete node names (`HeartsLabel`).
- Files: `tools/bootstrap_game.py`, `tools/setup_project.py`
- Impact: Running `python tools/bootstrap_game.py` silently overwrites all Phase 2.1–2.3 code (`SaveManager`, `AudioManager`, `HeartsView`, `UIStyles`, hints, safe-area padding, Android Back handling, Rocket Ruin theme) with `v1.0.0` templates.
- Fix approach: Remove `tools/bootstrap_game.py` and `tools/setup_project.py` (or add a hard deprecation guard/non-zero exit at the top of `main()`) once no longer needed for historical reference.

**Branch Divergence & Uncommitted Working-Tree Drift (`main`, `feat/phase-2-2-gameplay-aids`, `feat/phase-2-3-theme-audio`):**
- Issue:
  - `feat/phase-2-2-gameplay-aids` (`36e5d5a`) and `feat/phase-2-3-theme-audio` (`47aa2e8`) are parallel sibling branches both forked directly from `main` (`46b4b63`) rather than `2.3` descending from or merging `2.2` (`git rev-list --left-right --count main...feat/phase-2-2-gameplay-aids` is `0/1`; `main...feat/phase-2-3-theme-audio` is `0/1`). `feat/phase-2-1-persistence` (`b964899`) sits 1 commit behind the `46b4b63` merge on `main`.
  - On `main`, 18 files matching `47aa2e8` (`feat/phase-2-3-theme-audio`, 1,735 insertions / 114 deletions across `project.godot`, `.gitignore`, `src/`, `docs/`, `tools/run_tests.gd`) are staged in the index (`git diff --cached feat/phase-2-3-theme-audio` is empty) but uncommitted.
  - Five files also contain unstaged working-tree edits (`AGENTS.md`, `docs/DECISIONS.md`, `docs/GAME_DESIGN.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `export_presets.cfg`), leaving `docs/DECISIONS.md`, `docs/GAME_DESIGN.md`, and `docs/TECHNICAL_ARCHITECTURE.md` in a dual-modified (`MM`) staged + unstaged state.
  - `export_presets.cfg` has unstaged version bumps (`version/code=101`, `version/name="1.0.1"` vs `1` and `"1.0.0"` in `HEAD`), which conflict with `AGENTS.md` §14–15 (`v1.0.1` Code `2`, `v1.0.2` Code `3`, `v1.1.0` Code `4`) while `export_path` still points to `"builds/rocket_ruin_v1.aab"`.
- Files: `.gitignore`, `AGENTS.md`, `export_presets.cfg`, `project.godot`, `docs/DECISIONS.md`, `docs/GAME_DESIGN.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `src/autoload/audio_manager.gd`, `src/core/board_state.gd`, `src/core/game_config.gd`, `src/features/arrow/arrow_view.gd`, `src/features/board/board_view.gd`, `src/features/game/game_controller.gd`, `src/features/game/hearts_view.gd`, `src/features/game/main.tscn`, `src/features/ui/ui_styles.gd`, `tools/run_tests.gd`
- Impact: High risk of accidental `git reset`/checkout discarding staged Phase 2.2–2.3 work, merge conflicts across `docs/*.md`, and mismatched Android Play Store version codes.
- Fix approach: Reconcile and commit Phase 2.2/2.3 work cleanly on a dedicated branch or `main`, resolve `MM` doc diffs explicitly, revert or align `export_presets.cfg` version numbers to the intended release target, and prune merged feature branches.

**`ADR-007` vs `ADR-014` Architectural Conflict (Static JSON Levels vs Runtime Level Generation):**
- Issue: Staged documentation (`docs/DECISIONS.md`, `docs/GAME_DESIGN.md`, `docs/TECHNICAL_ARCHITECTURE.md` matching `47aa2e8`) specifies `ADR-007` (static `data/levels/level_%03d.json` files generated offline by `tools/generate_levels.py`, scaling from 20 to 100 levels in Sub-Phase 2.4). Unstaged working-tree edits across `AGENTS.md`, `docs/DECISIONS.md` (lines 132, 245–269), `docs/GAME_DESIGN.md`, and `docs/TECHNICAL_ARCHITECTURE.md` introduce `ADR-014`, superseding `ADR-007` with a runtime procedural generator (`src/core/level_generator.gd`, capped at `9×9`) and infinite/paginated Level Select. However, `src/core/level_generator.gd` does not exist yet: `GameController._resolve_startup_level()` and `_load_level()` (`src/features/game/game_controller.gd` lines 131–162) still exclusively load static JSONs via `LevelLoader` (`src/core/level_loader.gd`), capped at 20 files in `data/levels/`, and `tools/run_tests.gd` (lines 200–331) asserts against `res://data/levels/` JSON files.
- Files: `docs/DECISIONS.md`, `docs/GAME_DESIGN.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `AGENTS.md`, `src/core/level_loader.gd`, `src/features/game/game_controller.gd`, `tools/generate_levels.py`, `tools/run_tests.gd`
- Impact: Code and documentation currently disagree across staged vs unstaged state. Any premature deletion of `data/levels/` before `src/core/level_generator.gd` is implemented would cause `LevelLoader.get_max_level()` to return `0` and trigger `"All Levels Cleared!"` on startup.
- Fix approach: Finalize the `ADR-014` decision in Git, implement `src/core/level_generator.gd` with deterministic `BoardState` verification tests in `tools/run_tests.gd`, and update `GameController` and `SaveManager` clamping before deprecating `LevelLoader` / `data/levels/`.

**Stale Prototype Name, Root Artifacts, Missing Scene UID, and Duplicate `.gitignore` Rules:**
- Issue:
  - `project.godot` line 13 sets `config/name="ArrowEscape"` instead of `"Rocket Ruin"`, so Godot's `user://` data directory resolves under `ArrowEscape` while `export_presets.cfg` uses `package/name="Rocket Ruin"`.
  - Legacy root files `ArrowEscape.apk`, `ArrowEscape.apk.idsig`, and `icon.svg` remain in the project root alongside `assets/textures/icon_*.png`.
  - `src/features/game/main.tscn` line 5 declares `[ext_resource type="Script" path="res://src/features/game/hearts_view.gd" id="script_hearts_view"]` without a `uid="..."` attribute despite `src/features/game/hearts_view.gd.uid` existing on disk.
  - `.gitignore` lines 16–24 duplicate lines 5–13 (`*.apk`, `*.apk.idsig`, `*.aab`, `*.keystore`, `*.jks`, `android/build/`, `__pycache__/`, `*.pyc`).
- Files: `project.godot`, `src/features/game/main.tscn`, `.gitignore`, `icon.svg`
- Impact: Changing `config/name` later without migrating `user://` would strand existing desktop/Android `user://save.cfg` files; missing `uid` in `.tscn` relies on fallback path resolution; duplicate `.gitignore` blocks add clutter.
- Fix approach: Deduplicate `.gitignore`, let Godot re-save `src/features/game/main.tscn` with the `hearts_view.gd` UID, clean up leftover root prototype binaries/icons, and decide whether to preserve `config/name="ArrowEscape"` for save compatibility or add migration logic.

## Known Bugs

**Headless Dummy Audio `ObjectDB` Leak Warning (`17 ObjectDB instances were leaked at exit`):**
- Symptoms: Running `godot --headless --script tools/run_tests.gd` prints `WARNING: 17 ObjectDB instances were leaked at exit (run with --verbose for details).` at `core/object/object.cpp:2609`. Running with `--verbose` (observed with both default headless audio and `--audio-driver Dummy`) identifies `15` `AudioStreamPlaybackWAV` instances (RefCount 1), `2` `AudioStreamWAV` instances (RefCount 14 and RefCount 1), and `Orphan StringName: Master`.
- Files: `tools/run_tests.gd` (lines 570–623), `src/autoload/audio_manager.gd` (lines 30–34, 111–120, 133–149)
- Trigger: `_test_audio_manager()` calls `audio.play_escape()` 14 times and `audio.play_blocked()` 1 time, then loops `player.stop()`, calls `root.remove_child(audio)`, and synchronously calls `audio.free()` on the same frame before `await process_frame` and `quit(0)`. Under Godot's headless `Dummy` audio driver, `AudioServer` retains internal `Ref<AudioStreamPlaybackWAV>` instances (14 holding `_stream_escape`, 1 holding `_stream_blocked`) when players are stopped and immediately freed without audio mix cleanup.
- Workaround: None in place; tests still exit `0` when `user://` is writable, but exit-time leak warnings pollute CI logs and can mask real leaks.

**Headless `SaveManager` Tests Fail When `user://` Is Read-Only (`err=12`):**
- Symptoms: Running `godot --headless --script tools/run_tests.gd` in a sandboxed or restricted-filesystem environment fails `SaveManager: missing & corrupt file fallback` and `SaveManager: round-trip, best_hearts max & reset` (`10/12 tests passed, 2 failed`), logging `ERROR: Failed to open log file for writing: user://logs/godot.log` and `WARNING: SaveManager: failed to save 'user://test_save_2_1.cfg' (err=12)`.
- Files: `tools/run_tests.gd` (lines 6, 334–424), `src/autoload/save_manager.gd` (lines 84–103)
- Trigger: `TEST_SAVE_PATH = "user://test_save_2_1.cfg"` resolves outside the repository (`app_userdata/ArrowEscape/`), which fails with `ERR_CANT_OPEN` (`12`) when `%APPDATA%` / OS user-data directories are non-writable.
- Workaround: Pass `--user-data-dir` (or allow writes to `%APPDATA%\Godot\`) when invoking Godot, or allow `tools/run_tests.gd` to accept a `--save-path` override inside a temporary directory.

**Missing Android `VIBRATE` Permission in Export Preset (`permissions/vibrate=false`):**
- Symptoms: `GameController._vibrate()` (`src/features/game/game_controller.gd` lines 363–365) calls `Input.vibrate_handheld(15)` on escape and `Input.vibrate_handheld(45)` on blocked taps, but `export_presets.cfg` line 215 sets `permissions/vibrate=false`, and `android/build/src/release/AndroidManifest.xml` contains no `android.permission.VIBRATE` declaration.
- Files: `export_presets.cfg` (line 215), `src/features/game/game_controller.gd` (lines 363–365)
- Trigger: Exporting an Android `.aab`/`.apk` using `preset.0` and tapping pieces on a physical Android device with haptics enabled.
- Workaround: None until `permissions/vibrate=true` is enabled in `export_presets.cfg` and verified on device.

## Security Considerations

**Signing Credentials & Binary Exclusion Hygiene:**
- Risk: Release keystores (`E:\Keys\rocket_ruin_release.keystore`), `export_credentials.cfg`, and built `.aab`/`.apk` artifacts must never enter version control or AI context. `ArrowEscape.apk` and `ArrowEscape.apk.idsig` currently sit in the repo root (gitignored via `*.apk` / `*.apk.idsig` in `.gitignore`).
- Files: `.gitignore`, `export_presets.cfg`
- Current mitigation: `export_presets.cfg` contains no keystore passwords; `.gitignore` excludes `builds/`, `*.aab`, `*.apk`, `*.apk.idsig`, `*.keystore`, `*.jks`, `.godot/`, and `/android/`.
- Recommendations: Remove stale root `ArrowEscape.apk` / `ArrowEscape.apk.idsig` artifacts and keep `builds/` as the sole output target; deduplicate `.gitignore`.

**Pending Google Play Privacy Policy URL (`P-001`):**
- Risk: While `v1.0.x`–`v1.1.0` is offline with zero analytics/ad/billing SDKs (`ADR-012`), Google Play listing compliance still tracks `P-001` (Privacy Policy hosting URL) as unresolved.
- Files: `docs/DECISIONS.md` (line 278)
- Current mitigation: `ADR-012` prohibits adding Firebase, AdMob, or Billing SDKs without explicit approval and Data Safety updates; `export_presets.cfg` disables `internet`, `access_network_state`, and `user_data_backup/allow`.
- Recommendations: Publish the static Privacy Policy HTML URL (`P-001`) before Production Access submission.

## Performance Bottlenecks

**Full-Grid Redraw on `HeartsView` Loss Animation (`src/features/game/hearts_view.gd`):**
- Problem: `HeartsView._update_loss_anim()` calls `queue_redraw()` every frame over `GameConfig.HEART_LOSS_DURATION` (`0.24s`), re-evaluating `28`-vertex heart polygons (`HEART_SAMPLES = 28`) via `draw_colored_polygon` and `draw_polyline` for all `_max_hearts` slots.
- Files: `src/features/game/hearts_view.gd` (lines 78–146)
- Cause: Single-control `_draw()` redraws static hearts alongside the animating heart.
- Improvement path: Impact is negligible at `3` hearts, but if `max_hearts` ever scales significantly, cache static polygons or animate only the lost heart node.

**Headless Procedural WAV Generation on Startup (`src/autoload/audio_manager.gd`):**
- Problem: `AudioManager._build_streams()` generates 5 PCM `AudioStreamWAV` buffers synchronously in GDScript loops on `_ready()` (`MIX_RATE = 22050`, up to ~0.40s total audio = ~8,800 samples).
- Files: `src/autoload/audio_manager.gd` (lines 152–224)
- Cause: Pure-GDScript sample synthesis (`sin()` loops) instead of pre-baked `.wav` assets in `assets/audio/`.
- Improvement path: Acceptable for 5 short UI/puzzle SFX (~10–20 ms startup cost), though moving to pre-rendered `.wav`/`.ogg` assets or background generation should be considered if longer music/ambient clips are added.

## Fragile Areas

**Android Safe-Area, Edge-to-Edge, and Back-Navigation Behavior (`ADR-010` Pending Physical Validation):**
- Files: `src/features/game/game_controller.gd` (lines 94–99, 270–288, 308–360), `src/features/board/board_view.gd` (lines 68–102), `export_presets.cfg` (lines 38–39, 64–65)
- Why fragile: `ADR-010` is explicitly marked *"pending validation on physical Android hardware"* (`docs/DECISIONS.md` line 182). `export_presets.cfg` sets `screen/immersive_mode=true` and `screen/edge_to_edge=false` with blank `min_sdk`/`target_sdk`, while Android 15/16 enforces edge-to-edge behavior on modern target SDKs. Additionally, `GameController._apply_safe_area()` only runs in `_ready()`, `_load_level()`, and `get_viewport().size_changed` — changes to display cutout/system bar insets without a viewport size change are not re-polled, and `NOTIFICATION_WM_GO_BACK_REQUEST` has not been tested against Android predictive back gestures on physical devices.
- Safe modification: Keep `BoardView.compute_safe_insets()` pure and covered by `tools/run_tests.gd`, and validate on physical Android hardware (notch/cutout, gesture bar, predictive Back) before shipping `.aab` updates.
- Test coverage: `BoardView.compute_safe_insets()` is unit-tested with synthetic `Rect2i` values in `tools/run_tests.gd` (lines 426–456), but `GameController._apply_safe_area()`, `%TopBar`/`%BottomBar` offsets, and `_notification()` Back handling have zero automated tests.

**Async `await` Delays During Level Clear and Game Over (`src/features/game/game_controller.gd`):**
- Files: `src/features/game/game_controller.gd` (lines 211–236)
- Why fragile: `_handle_level_cleared()` and `_handle_game_over()` transition state to `LEVEL_CLEARED` / `GAME_OVER` and `await get_tree().create_timer(...).timeout` before calling `_show_popup()`. While input is locked during those states and guards check `is_inside_tree() and _state != ...`, scene teardown or external `_load_level()` invocations during the delay rely strictly on `_state` checks to prevent stale popups or `AudioManager` cues.
- Safe modification: Preserve the `_state` guard after every `await` and ensure any future overlay/level-select trigger checks `_state == GameState.READY` before interrupting.
- Test coverage: Untested in `tools/run_tests.gd`.

**Unfiltered `all_resources` Export & `BoardView` Particle Lifecycle:**
- Files: `export_presets.cfg` (line 11), `src/features/board/board_view.gd` (lines 43–49), `src/features/arrow/arrow_view.gd` (lines 216–244)
- Why fragile: `ArrowView._spawn_escape_sparks()` attaches `CPUParticles2D` nodes to `get_parent()` (`BoardView`) rather than `ArrowView`, requiring `BoardView.clear_board()` to explicitly free both `ArrowView` and `CPUParticles2D` children. Separately, `export_filter="all_resources"` bundles everything not ignored by `.gdignore` (including legacy `main.tscn` and `icon.svg`).
- Safe modification: Keep `BoardView.clear_board()` freeing `CPUParticles2D` alongside `ArrowView`, and guard `tools/.gdignore` against deletion.
- Test coverage: `BoardView.clear_board()` and `CPUParticles2D` spawning are covered by `_test_ui_styles_and_sparks()` (`tools/run_tests.gd` lines 681–707).

## Scaling Limits

**Static JSON Progression Cap (`data/levels/`):**
- Current capacity: `20` levels (`data/levels/level_001.json`–`level_020.json`, max `8×8`).
- Limit: `LevelLoader.get_max_level()` (`src/core/level_loader.gd` lines 9–13) stops at the first missing sequential index (`20`), triggering `GameConfig.TEXT_ALL_CLEARED` in `GameController._load_level()` (`src/features/game/game_controller.gd` lines 148–156).
- Scaling path: Either implement `src/core/level_generator.gd` per `ADR-014` (capped at `9×9`) or extend `tools/generate_levels.py` per `ADR-007` once the ADR conflict is resolved.

**Sequential `LevelLoader.get_max_level()` File Probing:**
- Current capacity: Loops `FileAccess.file_exists()` from `1` up to `N` (`20` iterations today).
- Limit: Linear `O(N)` `res://` file-existence checks on startup (`GameController._ready()`); if static JSONs scaled to hundreds/thousands of levels inside an Android `.aab`, startup probing would degrade proportionally.
- Scaling path: Superseded if `ADR-014` runtime generation lands, or replace with a constant/manifest count if static packs remain.

**Hardcoded `arm64-v8a`-Only Android Architecture (`export_presets.cfg`):**
- Current capacity: `architectures/arm64-v8a=true`, `armeabi-v7a=false` (`export_presets.cfg` lines 41–42).
- Limit: Excludes legacy 32-bit-only Android devices (`P-006`).
- Scaling path: Enable `armeabi-v7a` only if Closed Testing device feedback shows demand (trade-off: larger `.aab` binary).

## Dependencies at Risk

**Godot 4.8 `GL Compatibility` + Gradle Android Template (`project.godot`, `export_presets.cfg`):**
- Risk: Uses Godot 4.8 (`config/features=PackedStringArray("4.8", "GL Compatibility")`) with `gradle_build/use_gradle_build=true` and blank `min_sdk`/`target_sdk`, relying on the installed export template defaults (`android/build/`).
- Impact: Google Play target SDK policy updates or Android 15/16 edge-to-edge defaults can alter safe-area/system-bar behavior without code changes.
- Migration plan: Pin/verify `gradle_build/target_sdk` against current Google Play requirements and run Play Console Pre-launch reports on physical/cloud devices before Production submission.

## Missing Critical Features

**In-Game Settings UI & Accessibility Toggle Controls (`SaveManager` Exposed Without UI):**
- Problem: `SaveManager` (`src/autoload/save_manager.gd`) and `AudioManager` / `HeartsView` / `ArrowView` already implement `sound_enabled`, `haptics_enabled`, `reduced_motion`, and `reset_progress()`, but `src/features/game/main.tscn` and `GameController` have no Settings modal or UI buttons to toggle them or reset progress. Players are locked into default settings (`sound=true`, `haptics=true`, `reduced_motion=false`).
- Blocks: Player accessibility control (Reduced Motion), audio muting, haptics disabling, and progress reset (`Phase 2.4` / `Phase 3` Settings modal).

**Level Select & Replay Navigation (`src/features/level_select/` Absent):**
- Problem: `SaveManager` records `highest_unlocked_level` and per-level `best_hearts`, but no Level Select UI exists; players can only play `current_level` sequentially or replay from Level 1 after clearing Level 20.
- Blocks: Replaying earlier levels to earn 3-heart mastery badges (`docs/GAME_DESIGN.md` §6, §12).

**Runtime Procedural Level Generator (`src/core/level_generator.gd` Absent Despite `ADR-014`):**
- Problem: Unstaged `docs/DECISIONS.md` (`ADR-014`) designates `src/core/level_generator.gd` as the Phase 2 level source, but the script does not exist yet.
- Blocks: Progression beyond Level 20 without expanding static JSON packs.

## Test Coverage Gaps

**Zero Automated `GameController` / `main.tscn` Integration Tests:**
- What's not tested: Instantiating `src/features/game/main.tscn` and exercising `GameController` state transitions (`INITIALIZING -> LOADING_LEVEL -> READY -> LEVEL_CLEARED -> GAME_OVER <-> OVERLAY_OPEN`), Restart/Hint button callbacks, `SaveManager` startup level clamping, `_apply_safe_area()` HUD offset calculations, and `NOTIFICATION_WM_GO_BACK_REQUEST` Quit popup handling.
- Files: `src/features/game/game_controller.gd`, `src/features/game/main.tscn`, `tools/run_tests.gd`
- Risk: Regressions in HUD layout, input locking during `await` delays, or Android Back handling will not be caught by `tools/run_tests.gd`.
- Priority: High

**No Physical Android Device / Play Console Pre-Launch Verification Recorded:**
- What's not tested: On-device safe-area insets on notched/edge-to-edge Android 15/16 screens, physical `Input.vibrate_handheld()` behavior (currently blocked by `permissions/vibrate=false`), multi-touch & `TAP_TOLERANCE_CELLS = 0.65` ergonomics on `8×8`/`9×9` touchscreens, and 60 FPS audio/particle performance under `arm64-v8a` release builds.
- Files: `export_presets.cfg`, `src/features/game/game_controller.gd`, `src/features/board/board_view.gd`, `src/autoload/audio_manager.gd`
- Risk: Layout overlap, silent haptic failure, or device-specific crashes on Closed Testing hardware.
- Priority: High

---

*Concerns audit: 2026-12-23*
