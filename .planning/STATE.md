# Rocket Ruin — Project State

**Last Updated:** 2026-12-23
**Active Milestone:** Phase 2 — Mobile Polish, Infinite Progression & `v1.1.0` Production Readiness
**Active Branch:** `main` *(HEAD at `46b4b63` with Phase 2.2 + Phase 2.3/Phase 1 changes staged in working index; also committed on `feat/phase-2-3-theme-audio` `47aa2e8`)*

## Phase Progress
| Phase | Scope | Status | Verification Gate |
| :--- | :--- | :--- | :--- |
| Baseline (`2.1` & `2.2`) | `SaveManager`, safe-area, Back `%QuitPopup`, `run_tests.gd`, `get_hint_arrow_id()`, `%BottomBar`, multi-touch guard | Complete (2.1 on `main`, 2.2 on `feat/phase-2-2-gameplay-aids` & staged) | `tools/run_tests.gd` passes |
| **Phase 1** *(Sub-Phase 2.3)* | `AudioManager`, `HeartsView`, `UIStyles`, Rocket Ruin dark theme, `CPUParticles2D` sparks | Implemented in working tree / `feat/phase-2-3-theme-audio` (`47aa2e8`); verify & finalize commit on `main` | `godot --headless --path . --script tools/run_tests.gd` |
| **Phase 2** | `src/core/level_generator.gd` (deterministic runtime generator, `<= 9×9`, `ADR-014` superseding `ADR-007`) | Pending planning & implementation (`ADR-014` recorded) | `godot --headless --path . --script tools/run_tests.gd` |
| **Phase 3** | Infinite/paginated Level Select (3-heart badges) + Settings modal | Pending | `godot --headless --path . --script tools/run_tests.gd` |
| **Phase 4** | Pre-launch QA cleanup (remove root `main.tscn`, regression QA, `v1.1.0` Play Store readiness) | Pending | `godot --headless --path . --script tools/run_tests.gd` |

## Active Decisions & Architecture Memory
- `ADR-014` (2026-12-23) **supersedes `ADR-007`**: level loading transitions from pre-generated JSON packs (`data/levels/`) to deterministic runtime procedural generation in `src/core/level_generator.gd` capped at `9×9`.
- `export_presets.cfg` has an unstaged modification (`builds/` untracked/gitignored); never modify signing configs or credentials (`E:\Keys\`, `export_credentials.cfg`).
- Headless Godot tests on Windows inside sandbox require writable `APPDATA` for `user://` (`user://test_save_2_1.cfg`).
