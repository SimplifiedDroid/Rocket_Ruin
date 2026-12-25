# Document Ingestion & Conflict Synthesis

**Ingested Sources:**
1. `AGENTS.md` — Classified as **SPEC / RULES** (project contract, strict GDScript 2.0 standards, layer boundaries, workflow)
2. `docs/DECISIONS.md` — Classified as **ADR** (architectural & product decision log, `ADR-001`–`ADR-014`)
3. `docs/GAME_DESIGN.md` — Classified as **PRD** (gameplay loop, visual tokens, difficulty, progression, acceptance criteria)
4. `docs/TECHNICAL_ARCHITECTURE.md` — Classified as **SPEC** (scene composition, core APIs, state machine, testing strategy)
5. User Phase 2 Onboarding Directive (2026-12-23) — Explicit user instruction (highest precedence)

**Precedence Applied:** `Explicit User Instruction > ADR > SPEC > PRD > DOC`

---

## 1. Auto-Resolved Conflicts

| ID | Conflict | Sources | Resolution |
| :--- | :--- | :--- | :--- |
| `CONF-01` | Offline JSON level packs (`data/levels/level_%03d.json`, `tools/generate_levels.py`, `ADR-007`) vs. deterministic runtime procedural level generation (`src/core/level_generator.gd`) | `ADR-007`, `AGENTS.md` (§3, §8, §9, §14), `GAME_DESIGN.md` (§7.1, §13) vs. User Directive | **Resolved via `ADR-014`:** Recorded `ADR-014` superseding `ADR-007`. Runtime generator `src/core/level_generator.gd` (pure `RefCounted`, seeded RNG, `BoardState` solvability check, capped at `9×9`) replaces static JSON packs in Phase 2. Updated `AGENTS.md`, `GAME_DESIGN.md`, `TECHNICAL_ARCHITECTURE.md`, and `DECISIONS.md`. |
| `CONF-02` | Fixed 100-level progression tier grid (`Sub-Phase 2.4`) vs. infinite/paginated Level Select | `AGENTS.md` (§15), `GAME_DESIGN.md` (§7.3, §12) vs. User Directive | **Resolved:** Updated Phase 3 (`LevelSelect`) and `GAME_DESIGN.md` §7.3 to use infinite/paginated progression backed by `LevelGenerator` (`ADR-014`), keeping `9×9` as the maximum grid dimension cap. |
| `CONF-03` | Milestone Phase Numbering (`Sub-Phase 2.3–2.5` 3-step numbering vs. remaining 4-phase roadmap) | `AGENTS.md` (§15) vs. User Directive | **Resolved:** Restructured `AGENTS.md` §15 Milestone 2 into the requested 4 phases: Phase 1 (Theme/Audio/Hearts), Phase 2 (Runtime `LevelGenerator`), Phase 3 (Infinite/Paginated Level Select & Settings), Phase 4 (Pre-launch QA Cleanup & `v1.1.0` Readiness). |

---

## 2. Competing Variants / Repository State Notes

| ID | Observation | Details | Recommended Action |
| :--- | :--- | :--- | :--- |
| `VAR-01` | Git branch & staging alignment vs. stated `main` baseline | User prompt treats Sub-Phases 2.1 and 2.2 as complete on `main` and Phase 1 (2.3) as the first remaining phase. In Git: `main` (`46b4b63`) has 2.1 committed; `feat/phase-2-2-gameplay-aids` (`36e5d5a`) has 2.2 committed; `feat/phase-2-3-theme-audio` (`47aa2e8`) has 2.3 committed; and `main`'s working tree currently has 2.2 + 2.3 changes staged in the index. | Verify Phase 1 (`2.3`) tests pass and commit/cleanly align `main` before starting Phase 2 (`src/core/level_generator.gd`). |

---

## 3. Unresolved Blockers

**None.** Zero `LOCKED-vs-LOCKED` contradictions block Phase 1 or Phase 2 planning/execution.

*(Open product decisions `P-001`, `P-002`, `P-004`, `P-005`, `P-006`, `P-007` in `docs/DECISIONS.md` remain intentionally deferred to Phases 2–4.)*
