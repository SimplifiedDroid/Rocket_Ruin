# External Integrations

**Analysis Date:** 2026-12-23

## APIs & External Services

**Offline Status (Zero External Services):**
- No external APIs, HTTP clients, ad networks, analytics SDKs, billing SDKs, or cloud backends are integrated.
- All Android permission flags in `export_presets.cfg` are disabled, including `permissions/internet=false` and `permissions/access_network_state=false`.

## Data Storage

**Databases:**
- None (no SQLite, Realm, or remote database).

**Local Progression & Settings Persistence (`SaveManager`):**
- Autoload singleton registered in `project.godot`: `SaveManager="*res://src/autoload/save_manager.gd"`.
- Uses Godot `ConfigFile` persisted at `user://save.cfg` (`DEFAULT_SAVE_PATH` in `src/autoload/save_manager.gd`).
- Persisted schema (`SCHEMA_VERSION = 1`):
  - `[meta]`: `schema_version`
  - `[progress]`: `current_level`, `highest_unlocked_level`, `best_hearts` (`Dictionary[int, int]` serialized via `Dictionary`)
  - `[settings]`: `sound_enabled` (`true`), `haptics_enabled` (`true`), `reduced_motion` (`false`)
- Behavior & fault tolerance:
  - `load_save()` falls back to `_apply_defaults()` if `user://save.cfg` is missing or `config.load()` returns non-`OK` (emitting `push_warning`).
  - `_init(p_save_path)` and `load_save(p_path)` allow path injection so `tools/run_tests.gd` tests against `user://test_save_2_1.cfg` without mutating player saves.
  - `GameController` (`src/features/game/game_controller.gd`) resumes `SaveManager.current_level` clamped to `LevelLoader.get_max_level()` and records clears immediately in `_handle_level_cleared()` via `SaveManager.record_level_clear()`.
- Android OS backup/retention disabled in `export_presets.cfg`: `user_data_backup/allow=false`, `package/retain_data_on_uninstall=false`.

**Static Level Data (`LevelLoader`):**
- `src/core/level_loader.gd` reads bundled read-only JSON files via `FileAccess.get_file_as_string()` and `JSON.parse_string()` from `res://data/levels/level_%03d.json` (`level_001.json` – `level_020.json`).

**File Storage:**
- Local filesystem only (`res://` read-only package assets and `user://save.cfg`).

**Caching:**
- None (in-memory `BoardState` and `AudioManager` procedural `AudioStreamWAV` instances only).

## Platform & Device Integrations

**Pooled Procedural Audio (`AudioManager`):**
- Autoload singleton registered in `project.godot`: `AudioManager="*res://src/autoload/audio_manager.gd"`.
- Pre-allocates `POOL_SIZE = 6` `AudioStreamPlayer` children on bus `&"Master"` with round-robin stealing (`_pool_cursor`) when all players are active.
- Synthesizes 5 mono 16-bit `22050 Hz` `AudioStreamWAV` streams in memory (`_gen_sweep_tone`, `_gen_chime`, `_wrap_wav`) for `play_escape()`, `play_blocked()`, `play_level_clear()`, `play_game_over()`, and `play_ui_click()` (no external audio files used; `assets/audio/` subdirectories are empty).
- Tracks consecutive escape streaks using `Time.get_ticks_msec()` (`STREAK_PITCH_BASE = 1.0`, `STREAK_PITCH_STEP = 0.06`, `STREAK_PITCH_MAX = 1.36`, `STREAK_TIMEOUT_MS = 1800`; reset on `play_blocked()`, `play_game_over()`, or `reset_streak()`).
- Reads `SaveManager.sound_enabled` via `/root/SaveManager` (or `set_save_manager_for_test()` override).

**Display Safe-Area & Viewport Scaling (`DisplayServer`):**
- `GameController._apply_safe_area()` (`src/features/game/game_controller.gd`) queries `DisplayServer.window_get_position()`, `DisplayServer.window_get_size()`, `DisplayServer.get_display_safe_area()`, and `OS.has_feature("mobile")` on `_ready()`, `_load_level()`, and `get_viewport().size_changed`.
- `BoardView.compute_safe_insets()` (`src/features/board/board_view.gd`) converts pixel safe-area rects into viewport-space `Vector4(left, top, right, bottom)` insets, falling back to `Vector4.ZERO` on desktop (`not is_mobile and not window_rect.encloses(safe_area)`) so desktop monitor usable-area bounds do not distort preview windows.
- `GameController` applies computed insets to `%TopBar`, `%BottomBar`, and `BoardView.set_safe_insets(...)`.

**Android Back & Window Close Lifecycle:**
- `GameController._ready()` disables automatic quit (`get_tree().set_auto_accept_quit(false)`).
- `GameController._notification(what)` (`src/features/game/game_controller.gd`) handles:
  - `NOTIFICATION_WM_GO_BACK_REQUEST` -> `_handle_back_request()`: dismisses `%QuitPopup` back to `GameState.READY` if visible, opens `%QuitPopup` (`GameState.OVERLAY_OPEN`) if in `GameState.READY`, and ignores Back during `LEVEL_CLEARED` or `GAME_OVER` delays.
  - `NOTIFICATION_WM_CLOSE_REQUEST` -> calls `get_tree().quit()` for desktop window close.

**Haptics & Touch Input:**
- `GameController._vibrate()` calls `Input.vibrate_handheld(duration_ms)` (`15 ms` on escape, `45 ms` on blocked tap) gated on `SaveManager.haptics_enabled`. Note: `permissions/vibrate=false` in `export_presets.cfg`.
- `BoardView._unhandled_input()` handles `InputEventScreenTouch` (single-finger lock via `_active_touch_index`) and `InputEventMouseButton` (ignoring `InputEvent.DEVICE_ID_EMULATION` to prevent duplicate emulated mouse taps on touchscreens).

## Authentication & Identity

**Auth Provider:**
- None (no accounts, sign-in, or player identity tracking).

## Monitoring & Observability

**Error Tracking:**
- None (no Crashlytics, Sentry, or remote telemetry).

**Logs:**
- Standard Godot engine diagnostics (`push_warning` in `SaveManager`, `push_error` in `LevelLoader` and `GameController`, `print`/`printerr` in `tools/run_tests.gd` and `tools/generate_levels.py`).

## CI/CD & Deployment

**Hosting & Source Control:**
- Git remote `origin`: `https://github.com/SimplifiedDroid/Rocket_Ruin.git`.
- Android distribution target: Google Play `.aab` (`com.aryabytes.rocketruin`, `builds/rocket_ruin_v1.aab` in `export_presets.cfg`).

**CI Pipeline:**
- None detected (no workflow or CI configuration files in repository).

**Gitignored Build Targets & Local Artifacts (`.gitignore`):**
- Excluded from version control: `.godot/`, `/android/`, `android/build/`, `builds/`, `*.apk`, `*.apk.idsig`, `*.aab`, `*.keystore`, `*.jks`, `__pycache__/`, `*.pyc`.
- Observed local build artifacts outside Git tracking: `builds/` directory, `.godot/` cache, `android/`, `ArrowEscape.apk`, `ArrowEscape.apk.idsig`, and `tools/__pycache__/generate_levels.cpython-310.pyc`.
- `tools/.gdignore` excludes `tools/` from Godot resource scanning and `.aab` exports.

## Environment Configuration

**Required env vars:**
- None (no `.env` files or environment variable lookups detected).

**Secrets location:**
- Signing credentials (`export_credentials.cfg` and release keystore) are stored outside Git and never committed (`export_presets.cfg` contains non-secret preset metadata only).

## Webhooks & Callbacks

**Incoming:**
- None.

**Outgoing:**
- None.

---

*Integration audit: 2026-12-23*
