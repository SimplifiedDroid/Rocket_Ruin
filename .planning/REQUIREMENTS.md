# Rocket Ruin — Phase 2 Remaining Milestone Requirements

> **Verification Gate (All Phases):** `godot --headless --path . --script tools/run_tests.gd` must exit `0` with zero failures.

---

## Phase 1 — Audio, Vector Hearts & Rocket Ruin Theme (`v1.0.2`)
- **AUD-01:** `AudioManager` (`src/autoload/audio_manager.gd`) registered as an autoload in `project.godot` with a fixed pool of `6` `AudioStreamPlayer` nodes.
- **AUD-02:** Procedural 16-bit mono `22050 Hz` `AudioStreamWAV` synthesis for escape, blocked, level clear, game over, and UI click cues (zero missing binary dependencies).
- **AUD-03:** Escape streak pitch ramping (`1.0`, `+0.06` per consecutive escape, capped at `1.36`), resetting on `play_blocked()`, `play_game_over()`, `reset_streak()`, or `> 1.8 s` gap.
- **AUD-04:** Playback respects `SaveManager.sound_enabled`.
- **HRT-01:** Custom `_draw()` vector `HeartsView` (`Control`) replaces OEM-inconsistent `♥` text glyphs, clamping `current`/`max_hearts` and differentiating active (`#E55353`) vs. lost (`#16243A`/`#2B3E5C`) states.
- **HRT-02:** Heart loss plays scale-pop recoil tween unless `SaveManager.reduced_motion` is `true`.
- **THM-01:** Centralize Rocket Ruin design tokens in `src/core/game_config.gd` (`#0D192B`, `#16243A`, `#1B2B44`, `#42DFFF`, `#2B9E98`/`#E0713C`/`#F2B84B`/`#8E74C9`/`#4CAF6E`, `#E55353`, `#F3F6FC`).
- **THM-02:** Rounded `StyleBoxFlat` popup cards (`%ResultCard`, `%QuitCard`) and 5-state styled buttons via `src/features/ui/ui_styles.gd`.
- **THM-03:** Rounded `#1B2B44` stone board backing, restrained `#42DFFF` rune dots, and rocket-nose piece polish.
- **THM-04:** Lightweight one-shot `CPUParticles2D` escape sparks (`12` particles, `0.35 s` lifetime, auto-freed, skipped when `reduced_motion` is `true`).

---

## Phase 2 — Deterministic Runtime Procedural Level Generator (`ADR-014`)
- **GEN-01:** Create `src/core/level_generator.gd` as 100% pure `RefCounted` logic (zero `Node`, `SceneTree`, `Input`, `DisplayServer`, or audio deps).
- **GEN-02:** Generate levels deterministically from a per-level seed (`RandomNumberGenerator`) with zero hardcoded layouts and zero pre-generated JSON level dependencies.
- **GEN-03:** Guarantee deterministic solvability for every generated `LevelData` using `BoardState` verification before returning.
- **GEN-04:** Scale grid dimensions progressively from `5×5` up to a strict cap of `9×9` (`width <= 9`, `height <= 9`) with balanced piece length, density, and dependency chains.
- **GEN-05:** Wire `GameController` (and startup clamping / infinite advancement) to `LevelGenerator`, retiring static JSON level dependency (`ADR-014` superseding `ADR-007`).
- **GEN-06:** Expand `tools/run_tests.gd` to verify determinism across repeated calls, `<= 9×9` grid cap, valid orthogonal pieces, and `BoardState` solvability across wide level ranges (e.g., levels `1`–`150+`).

---

## Phase 3 — Infinite/Paginated Level Select & Settings Modal
- **NAV-01:** Add Level Select and Settings triggers in `%TopBar` with `>= 48dp`-equivalent touch targets and safe-area alignment.
- **NAV-02:** Build `src/features/level_select/` infinite/paginated Level Select overlay (e.g., paged 20- or 25-level slices with Prev/Next page navigation and jump to current page) showing unlocked vs. locked states from `SaveManager.highest_unlocked_level`.
- **NAV-03:** Display 3-heart mastery badges (`SaveManager.get_best_hearts(level)`) per cleared level and allow replaying any unlocked level cleanly without corrupting `highest_unlocked_level`.
- **SET-01:** Build Settings modal with persisted toggles for **Sound** (`SaveManager.set_sound_enabled`), **Haptics** (`SaveManager.set_haptics_enabled`), and **Reduced Motion** (`SaveManager.set_reduced_motion`).
- **SET-02:** Include **Reset Progress** with explicit two-step confirmation (`SaveManager.reset_progress()`) that reloads Level 1 cleanly while keeping Settings intact.
- **SET-03:** Ensure `GameController` transitions (`OVERLAY_OPEN`), Android Back dismissal (`NOTIFICATION_WM_GO_BACK_REQUEST`), and `UIStyles` theme cohesion apply to both modals.

---

## Phase 4 — Pre-Launch QA Cleanup & Play Store `v1.1.0` Readiness
- **QA-01:** Confirm zero references to legacy root `main.tscn` and delete root `main.tscn` (and any obsolete `data/levels/` / loader code if retired per `ADR-014`).
- **QA-02:** Pass full static parse checks (`--check-only`), `--import`, `--quit`, and expanded `tools/run_tests.gd` regression suite (exit `0`) with zero memory/node leaks.
- **QA-03:** Audit Google Play Console Pre-launch report, finalize `P-005` (offline vs. Firebase decision) and `P-001` (Privacy Policy URL if needed), and update `export_presets.cfg` version bump only when approved for release build (`v1.1.0`, Code `4`).
- **REL-01:** Refresh Play Store screenshots reflecting Rocket Ruin dark theme, vector hearts, BottomBar, and Level Select/Settings, and verify physical Android checklist ahead of Production Access submission.

---

## Cross-Cutting Gate
- **VER-01:** Every phase concludes with `godot --headless --path . --script tools/run_tests.gd` exiting `0` and `git status` / `git diff --stat` clean of binaries/secrets.
