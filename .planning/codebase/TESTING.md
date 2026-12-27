</Coding Conventions>
<Testing Patterns>
**Analysis Date:** 2026-12-23

## Test Framework & Tooling

**Headless GDScript Runner:**
- Godot 4.8 `SceneTree` script: `tools/run_tests.gd` (`extends SceneTree`).
- No third-party Godot test plugin (e.g., GUT or gdUnit4) is installed; `tools/run_tests.gd` implements a self-contained assertion and test runner.
- Isolated from Godot editor imports and exported `.aab` bundles via `tools/.gdignore`.

**Offline Level Verification (Python 3.10):**
- `tools/generate_levels.py` generates `data/levels/level_001.json` through `data/levels/level_020.json` and enforces `verify_solvable(w, h, arrows)` on every level.

**Run Commands (PowerShell 5.1 — run on separate lines, never chain with `&&`):**
```powershell
# 1. Godot static parse & strict-typing warning check
godot --headless --quit --check-only

# 2. Headless unit & regression suite (12 test suites)
godot --headless --script tools/run_tests.gd

# 3. Level generator & deterministic solvability verification (when levels or generator change)
python .\tools\generate_levels.py

# 4. Repo hygiene check (confirm zero leaked binaries/credentials)
git status
git diff --stat
```

*Environment note:* `python.exe` (`C:\Program Files\Python310\python.exe`) is available on `PATH`; `godot` was not found on default `PATH` in this shell, so invoke the local Godot 4.8 executable path (or add it to `PATH`) when running headless Godot commands.

## Test File Organization

**Location & Isolation:**
- Headless GDScript test suite: `tools/run_tests.gd` (single file extending `SceneTree`).
- Level generator & solvability check: `tools/generate_levels.py`.
- Both live under `tools/`, which contains an empty `tools/.gdignore` file so test scripts and temporary helpers are never imported as game resources or packaged into Android builds.
- Temporary save files created by tests use `TEST_SAVE_PATH = "user://test_save_2_1.cfg"` (`tools/run_tests.gd:6`) and are deleted via `_cleanup_test_save()` (`tools/run_tests.gd:710-713`) before and after test execution so real player progress (`user://save.cfg`) is never modified.

## Headless `SceneTree` Suite (`tools/run_tests.gd`)

**Execution Lifecycle:**
- `_initialize()` defers `_run_all_tests()` via `call_deferred("_run_all_tests")` (`tools/run_tests.gd:21-22`).
- `_run_all_tests()` invokes 12 `_run_test(...)` cases sequentially, cleans up `TEST_SAVE_PATH`, awaits one `process_frame`, prints a summary (`=== Summary: %d/%d tests passed (%d assertions, %d failed) ===`), and calls `quit(0 if _tests_failed == 0 else 1)`.

**Zero-Assertion Safety Guard:**
- `_run_test(test_name: String, test_fn: Callable)` records `_assertions` before invoking `test_fn.call()` and marks the test failed if zero assertions executed (`tools/run_tests.gd:51-65`), catching silent runtime aborts inside a test function.

**Assertion Helpers (`tools/run_tests.gd:67-93`):**
- `_assert_true(condition: bool, message: String)`
- `_assert_eq_int(actual: int, expected: int, message: String)`
- `_assert_eq_bool(actual: bool, expected: bool, message: String)`
- `_assert_eq_float(actual: float, expected: float, message: String, eps: float = 0.001)`

**Covered Test Cases (12 suites in `tools/run_tests.gd:28-39`):**
1. **`_test_board_state_four_directions`:** Verifies `BoardState.can_arrow_escape()`, `try_remove_arrow()`, `has_arrow()`, and `is_cleared()` across `Vector2i.RIGHT`, `LEFT`, `DOWN`, `UP`.
2. **`_test_board_state_blocked_and_clear`:** Verifies blocked ray denial, occupancy cleanup once blocker escapes, and unknown ID (`-999`) safety.
3. **`_test_board_state_hint_empty_and_deterministic`:** Verifies `BoardState.get_hint_arrow_id()` returns `BoardState.EMPTY_CELL` (`-1`) on unloaded, empty, deadlocked, and cleared boards, and selects the lowest escapable arrow ID when inserted out of order.
4. **`_test_board_state_hint_solves_all_levels`:** Walks every shipped level (`1..max_level`) solely via `get_hint_arrow_id()` -> `can_arrow_escape()` -> `try_remove_arrow()` until `is_cleared()`.
5. **`_test_level_loader_all_levels`:** Scans `res://data/levels` via `DirAccess`, checks sequential continuity (`max_level == json_files.size()`, `>= 20`), validates dimensions (`>= 5`), hearts (`>= 1`), unique IDs, cardinal directions, `>= 2` orthogonally adjacent (`manhattan == 1`) in-bounds non-overlapping cells, and simulates full solvability via `BoardState`.
6. **`_test_save_manager_fallbacks`:** Instantiates `SaveManagerScript.new(TEST_SAVE_PATH)` without entering the scene tree, verifies defaults on missing files and fallback recovery on corrupt `ConfigFile` syntax.
7. **`_test_save_manager_round_trip`:** Verifies `record_level_clear()` (`best_hearts` retains maximum across lower replays), `set_current_level()`, `set_sound_enabled()`, `set_haptics_enabled()`, `set_reduced_motion()`, disk round-trip reload, and `reset_progress()` (resets progress while preserving user settings).
8. **`_test_safe_area_conversion`:** Verifies `BoardView.compute_safe_insets()` desktop monitor-bounds fallback (`0.0`), mobile cutout/gesture-bar viewport scaling (`Vector4(0, 64, 0, 48)`), and headless zero-rect handling.
9. **`_test_board_view_touch_guard_and_ergonomics`:** Mounts `BoardView` onto `root`, builds an `8×8` board, and tests exact-cell priority (`_pick_arrow_at`), near-miss tolerance within `TAP_TOLERANCE_CELLS = 0.65`, empty-cell miss (`-1`), `show_hint` / `clear_hint` with both `reduced_motion` modes, secondary simultaneous `InputEventScreenTouch` rejection, `InputEvent.DEVICE_ID_EMULATION` rejection, release-order lock preservation, and `set_input_enabled(false)`.
10. **`_test_audio_manager`:** Mounts `AudioManagerScript` with an injected `SaveManager` test instance, verifying `get_pool_size() == 6`, streak pitch increments (`1.0 -> 1.06 -> 1.12 -> ... -> 1.36` cap), resets via `play_blocked()`, `reset_streak()`, and `set_last_escape_age_ms_for_test(1900)`, and mute suppression (`is_any_playing() == false`).
11. **`_test_hearts_view`:** Tests `HeartsView.set_hearts()` clamping before entering the tree, active/lost tracking, and `animate_loss` under `reduced_motion` `false` and `true`.
12. **`_test_ui_styles_and_sparks`:** Verifies `UIStyles.create_popup_panel_style()` tokens (`SURFACE_PANEL`, corner radius `16`), 5-state button stylebox overrides (`normal`, `hover`, `pressed`, `disabled`, `focus`), and `CPUParticles2D` escape spark spawning when `reduced_motion=false` (`1` child) vs suppression when `reduced_motion=true` (`0` children).

## Dependency Injection & Mocking Patterns

The codebase avoids mocking frameworks in favor of lightweight constructor/setter injection and `SceneTree`-safe fallbacks:

- **Preloading Autoload Scripts:** `tools/run_tests.gd:3-4` preloads `SaveManagerScript` and `AudioManagerScript` directly so multiple isolated instances can be created and freed per test without relying on `/root/` autoloads:
  ```gdscript
  const SaveManagerScript = preload("res://src/autoload/save_manager.gd")
  const AudioManagerScript = preload("res://src/autoload/audio_manager.gd")
  ```
- **Injectable Save Path:** `SaveManager._init(p_save_path: String = DEFAULT_SAVE_PATH)` (`src/autoload/save_manager.gd:22`) accepts a temporary test path (`user://test_save_2_1.cfg`).
- **Test-Only Hooks on Production Nodes:**
  - `AudioManager.set_save_manager_for_test(mgr: Node)` (`src/autoload/audio_manager.gd:107`) and `HeartsView.set_save_manager_for_test(mgr: Node)` (`src/features/game/hearts_view.gd:161`) inject a temporary `SaveManager` instance without mounting it as `/root/SaveManager`.
  - `AudioManager.set_last_escape_age_ms_for_test(age_ms: int)` (`src/autoload/audio_manager.gd:102`) simulates streak timeout expiration deterministically without sleeping `1.8 s` in tests.
  - `ArrowView.play_escape(max_travel: float, p_reduced_motion_override: int = -1)` (`src/features/arrow/arrow_view.gd:92`) and `BoardView.play_arrow_escape(..., reduced_motion_override: int = -1)` (`src/features/board/board_view.gd:151`) accept explicit `-1 / 0 / 1` overrides for headless verification of `CPUParticles2D` spawning.
- **Node Teardown:** Tests that add nodes to `root` explicitly clean up (`clear_board()`, `root.remove_child(...)`, `.free()` or `.queue_free()`) and remove `TEST_SAVE_PATH` to prevent orphan node warnings.

## Offline Level Generation & Solvability Verification (`tools/generate_levels.py`)

Whenever level data (`data/levels/`) or generator rules change, run `python .\tools\generate_levels.py`:

- **Algorithm:** Reverse placement (`build_candidate` + `generate_level`) places pieces whose forward `escape_ray()` does not intersect already-occupied cells, scoring candidates by `block_score * 3 + len(cells)` to build interlocking chains up to `target_fill = int(w * h * 0.78)`.
- **Mandatory Verification:** `verify_solvable(w: int, h: int, arrows: list[dict]) -> tuple[bool, int]` (`tools/generate_levels.py:67-89`) iteratively peels unobstructed pieces until empty; `generate_level()` raises `RuntimeError` if `verify_solvable()` returns `False`.
- **Determinism:** Each level uses a fixed seed (`seed = 1000 + lvl`, `tools/generate_levels.py:162`) across 4 grid tiers (`5×5` for 1–3, `6×6` for 4–8, `7×7` for 9–14, `8×8` for 15–20) and prints per-level diagnostics (`Level NNN | WxH | arrows=.. | fill=.. | open_at_start=..`).
- **Dual Enforcement:** Solvability is verified both at generation time in Python (`verify_solvable`) and at test time in Godot (`_test_level_loader_all_levels` and `_test_board_state_hint_solves_all_levels` in `tools/run_tests.gd`).

## Coverage & Test Scope

**Requirements:**
- No numeric line-coverage tool is configured; `AGENTS.md` §13 and `docs/TECHNICAL_ARCHITECTURE.md` §16 require passing `--check-only`, `tools/run_tests.gd`, `tools/generate_levels.py` (when levels change), and `git status` / `git diff --stat` before reporting task completion.

**Test Types:**
- **Static Parse & Type Check:** `godot --headless --quit --check-only` validates all scripts and `project.godot` debug type warnings.
- **Unit & Component Integration Tests:** `tools/run_tests.gd` covers `src/core/`, `src/autoload/`, `src/features/board/`, `src/features/arrow/`, `src/features/game/hearts_view.gd`, `src/features/ui/ui_styles.gd`, and `data/levels/`.
- **Scene/Controller Gaps:** `GameController` (`src/features/game/game_controller.gd`) and `src/features/game/main.tscn` lifecycle flows (Android `NOTIFICATION_WM_GO_BACK_REQUEST`, `await` timer delays, `Input.vibrate_handheld`, live viewport resizing) are verified through desktop preview (`F5`) and manual Android device testing rather than automated scene tests.

## Manual Physical Android Check Checklist

Per `AGENTS.md` §13, `docs/TECHNICAL_ARCHITECTURE.md` §16, and `docs/DECISIONS.md` (`ADR-010`), verify on physical Android (`arm64-v8a`) hardware before Play Store releases:

1. **Safe Area & Aspect Ratios:** Verify `%TopBar`, `%BottomBar`, and centered `BoardRoot` clear camera cutouts, notches, status bars, and Android 15/16 bottom gesture navigation bars without clipping or overlapping playable cells.
2. **Persistence Across Force-Close:** Complete a level, force-close the app, and relaunch to confirm `user://save.cfg` resumes the saved level and retains settings.
3. **Android Back Navigation:** Press Android Back in `READY` state (opens `%QuitPopup` and locks board input), press Back again or tap Cancel (dismisses `%QuitPopup` back to `READY`), and confirm Back is ignored during `LEVEL_CLEARED` / `GAME_OVER` transition delays.
4. **Touch Ergonomics & Multi-Touch:** Test rapid thumb tapping and simultaneous two-finger touches on `8×8` grids (Levels 15–20) to confirm `TAP_TOLERANCE_CELLS = 0.65` accuracy and zero double-deducted hearts.
5. **Audio, Haptics & 60 FPS Polish:** Verify escape streak pitch ramping, mute toggle, haptic pulses (`15 ms` / `45 ms`), `HeartsView` loss animation, and `CPUParticles2D` sparks stay smooth at 60 FPS.
6. **Play Console Pre-Launch Report:** Confirm zero crashes, ANRs, or layout issues in Google Play Console Pre-launch reports before promoting builds.

---

*Testing analysis: 2026-12-23*
