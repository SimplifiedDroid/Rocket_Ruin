# Rocket Ruin — Remaining Phase 2 Roadmap (`v1.0.2` → `v1.1.0`)

**Baseline Completed:**
- `v1.0.0` core gameplay loop, 3-heart retry flow, launcher icons, and `#0D192B` boot splash
- **Sub-Phase 2.1:** `SaveManager` (`user://save.cfg`), `GameState` machine, dynamic safe-area padding, Android Back `%QuitPopup`, `tools/run_tests.gd`
- **Sub-Phase 2.2:** `BoardState.get_hint_arrow_id()`, `ArrowView` pulsing/reduced-motion hint, `%BottomBar` (`Restart` + `Hint`), multi-touch & emulated-mouse guard, `TAP_TOLERANCE_CELLS = 0.65`

**Mandatory Verification Gate (Every Phase):**
```powershell
godot --headless --path . --script tools/run_tests.gd
```
*(Must exit with code `0` and zero failed tests.)*

---

## Phase 1: Audio, Vector Hearts & Rocket Ruin Theme (`v1.0.2`)
- **Goal:** Deliver cohesive Rocket Ruin dark ancient-ruin presentation, procedural pooled audio SFX, and custom vector hearts at locked 60 FPS.
- **Requirements:** `AUD-01`, `AUD-02`, `AUD-03`, `AUD-04`, `HRT-01`, `HRT-02`, `THM-01`, `THM-02`, `THM-03`, `THM-04`, `VER-01`
- **Key Deliverables:**
  - `src/autoload/audio_manager.gd` + `project.godot` autoload (`6` `AudioStreamPlayer` pool, procedural 16-bit mono WAVs, `1.0 → 1.36` streak pitch ramp, `1.8 s` auto-reset, `SaveManager.sound_enabled` respect)
  - `src/features/game/hearts_view.gd` (`_draw()` vector hearts replacing `%HeartsLabel`, clamped counts, active/lost styling, reduced-motion loss tween)
  - `src/features/ui/ui_styles.gd` + `src/core/game_config.gd` Rocket Ruin tokens (`#0D192B`, `#16243A`, `#1B2B44`, `#42DFFF`, `#2B9E98`/`#E0713C`/`#F2B84B`/`#8E74C9`/`#4CAF6E`, `#E55353`, `#F3F6FC`)
  - `BoardView` rounded stone backing + rune dots, `ArrowView` rocket-nose polish + `CPUParticles2D` escape sparks
  - `tools/run_tests.gd` coverage for `AudioManager`, `HeartsView`, `UIStyles`, and escape sparks
- **Current Repo Note:** Implemented on `feat/phase-2-3-theme-audio` (`47aa2e8`) and staged in the current `main` index; confirm commit hygiene and run `tools/run_tests.gd`.

---

## Phase 2: Deterministic Runtime Procedural Level Generator (`ADR-014`)
- **Goal:** Replace static/offline JSON level files (`ADR-007`) with a pure `RefCounted` deterministic procedural level generator in `src/core/level_generator.gd` capped at `9×9`.
- **Requirements:** `GEN-01`, `GEN-02`, `GEN-03`, `GEN-04`, `GEN-05`, `GEN-06`, `VER-01`
- **Key Deliverables:**
  - `src/core/level_generator.gd` (pure `RefCounted`, zero `Node`/`SceneTree`/`Input`/`DisplayServer` deps)
  - Seeded `RandomNumberGenerator` per level number (`generate_level(level_number: int) -> LevelData`), reverse placement, progressive sizing capped strictly at `9×9`, mandatory `BoardState` solvability check (NO hardcoded or pre-generated JSON levels)
  - Update `GameController` to load levels via `LevelGenerator` (infinite progression; no "All Levels Cleared" finite wall)
  - Record `ADR-014` superseding `ADR-007` *(already recorded in `docs/DECISIONS.md`)*
  - Expand `tools/run_tests.gd` to test determinism, bounds/cap `<= 9×9`, non-overlap/adjacency, and `BoardState` solvability across 150+ generated levels

---

## Phase 3: Infinite/Paginated Level Select & Settings Modal
- **Goal:** Enable effortless navigation across infinite procedural levels with 3-heart mastery badges and full user control over Sound, Haptics, Reduced Motion, and Reset Progress.
- **Requirements:** `NAV-01`, `NAV-02`, `NAV-03`, `SET-01`, `SET-02`, `SET-03`, `VER-01`
- **Key Deliverables:**
  - Top HUD triggers for Level Select and Settings (`>= 48dp` targets, safe-area compliant)
  - `src/features/level_select/` paginated Level Select overlay (page navigation across infinite levels, unlocked state via `SaveManager.highest_unlocked_level`, 3-heart mastery badges via `SaveManager.get_best_hearts()`)
  - Settings modal (`Sound`, `Haptics`, `Reduced Motion` persisted via `SaveManager`, plus two-step confirmed `Reset Progress`)
  - Explicit `GameState.OVERLAY_OPEN` and Android Back dismissal integration + `tools/run_tests.gd` tests for pagination math & settings persistence

---

## Phase 4: Pre-Launch QA Cleanup & Play Store `v1.1.0` Readiness
- **Goal:** Finalize codebase cleanliness, regression QA, Play Console compliance, and release readiness for `v1.1.0` Production Access.
- **Requirements:** `QA-01`, `QA-02`, `QA-03`, `REL-01`, `VER-01`
- **Key Deliverables:**
  - Remove legacy root `main.tscn` after confirming zero references
  - Full headless static check (`--check-only`), `--import`, `--quit`, and `tools/run_tests.gd` pass (exit `0`)
  - Resolve pending release decisions (`P-001` Privacy Policy URL, `P-005` offline vs. Firebase, `P-006` ABI check), audit Play Console Pre-launch report, refresh store screenshots, and prepare `v1.1.0` (Code `4`) release checklist
