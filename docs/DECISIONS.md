# ROCKET RUIN — Architecture and Product Decision Log

> **Document status:** Baseline decision register (`v1.0.0` + Sub-Phases 2.1–2.3 implemented)  
> **Last updated:** 2026-12-23  
> **Purpose:** Preserve important product and technical decisions so future prompts, AI agents, and releases remain aligned.

---

## How to Use This Document

- Record every decision that affects gameplay, architecture, data formats, privacy/monetization, or Play Store release constraints.
- Never silently reverse an **Accepted** decision in code or documentation.
- When a decision changes, add a new ADR that supersedes the old one; preserve the original entry for history.
- An explicit user instruction takes precedence over older entries—record the update here in the same task.

### Status Values
- **Accepted:** Established project direction currently in force.
- **Proposed:** Recommended direction awaiting user approval or validation.
- **Pending validation:** Selected for implementation but must be verified on physical Android hardware before finalizing.
- **Superseded:** Replaced by a later ADR (retained for history).

---

## ADR-001 — Brand Identity & Locked Android Package ID

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
The game title is **Rocket Ruin** (rebranded from the initial `ArrowEscape` prototype) with the locked Android package ID **`com.aryabytes.rocketruin`** and GitHub repository **`SimplifiedDroid/Rocket_Ruin`**.

### Rationale
Aligns the app identity with the chosen domain and Play Store listing before the first `.aab` upload permanently locks the package ID.

### Consequences
- Never modify `com.aryabytes.rocketruin` in `export_presets.cfg`.
- All new store graphics, UI titles, and documentation use **Rocket Ruin** (existing local folder path `E:\Projects\ArrowEscape\arrow-escape` remains unchanged to avoid breaking tooling/Git paths).

---

## ADR-002 — Portrait Single-Board Directional Escape Layout

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Rocket Ruin uses a **portrait** single-board layout centered on screen, with a compact Top HUD bar and a thumb-reachable Bottom Action bar (Sub-Phase 2.2+).

### Rationale
Portrait orientation enables effortless one-handed mobile play and maximizes readability for square `5×5` through `9×9` puzzle grids.

### Consequences
- Layout sizing must dynamically adapt to tall Android aspect ratios (`20:9`, `21:9`) and tablets.
- Do not switch the game to landscape or split-screen modes without an explicit product pivot.

---

## ADR-003 — Multi-Cell Directional Pieces & Pure Ray-Escape Rules

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Each piece occupies 2 or more orthogonally connected grid cells (`cells: Array[Vector2i]`) with a cardinal direction (`direction: Vector2i`). Escape legality is determined strictly by whether the straight ray from `head + direction` to the board edge is empty.

### Rationale
Pure deterministic line-of-sight rules make puzzles readable without tutorials and guarantee fast, exact solvability verification.

### Consequences
- Do not introduce drag-to-move, aiming, or physics-based collisions into core escape validation.
- Fast players may chain taps on newly freed pieces immediately because `BoardState` clears occupancy on tap commit.

---

## ADR-004 — 3-Heart Challenge System with Instant Free Retry

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Each level provides `3` hearts (configurable in level JSON). Blocked taps deduct 1 heart; losing all hearts opens an **Out of Hearts** prompt with an immediate, unlimited, free **Retry**. There is no countdown timer and no energy wait-gate.

### Rationale
Prevents mindless tap-spamming while preserving a relaxing, zero-frustration puzzle loop.

### Consequences
- Blocked attempts must clearly signal why a heart was lost (red bump + haptic + audio thud).
- Clearing a level with `3/3` hearts becomes the "Perfect Clear" mastery badge in Sub-Phase 2.4.

---

## ADR-005 — Godot 4.8 & Strictly Typed GDScript 2.0

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
The game is built in **Godot 4.8** using strictly typed **GDScript 2.0** (explicit types on all variables, parameters, iterators, return types, and typed collections, tab-indented).

### Rationale
Catches type mismatches early during static analysis, improves runtime performance on mobile, and gives AI coding agents clear, enforceable contracts.

### Consequences
- AI agents must target Godot 4.8 APIs and run headless parse checks (`godot --headless --quit --check-only`) when available.
- Never upgrade engine major/minor version or switch scripting languages without approval.

---

## ADR-006 — Strict Layered Architecture (`core` / `autoload` / `features` / `tools`)

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Code is partitioned into four strict layers:
1. `src/core/` — pure `RefCounted` logic with zero `Node`/UI/`Input` dependencies.
2. `src/autoload/` — thin IO/platform singletons (`SaveManager`, `AudioManager`).
3. `src/features/` — scenes, rendering, tweens, and input wiring.
4. `tools/` — offline Python generators and headless GDScript tests, isolated from Godot imports via `tools/.gdignore`.

### Rationale
Enables headless unit testing of puzzle logic, prevents UI animation state from corrupting game rules, and keeps development scripts out of release `.aab` builds.

### Consequences
- Puzzle rules and hint logic must live in `src/core/board_state.gd`, never in `BoardView` or `GameController`.
- `tools/.gdignore` must never be deleted.

---

## ADR-007 — JSON Level Format & Offline Reverse-Placement Generator

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Levels are stored as `data/levels/level_%03d.json` and generated offline by `tools/generate_levels.py` using seeded reverse placement followed by mandatory `verify_solvable()` validation.

### Rationale
JSON is already working in `v1.0.0`, is trivial to generate/verify in Python, diffs cleanly in Git, and avoids runtime generation complexity on mobile.

### Consequences
- Do not introduce a competing `.tres` level format.
- Scaling from 20 to 100 levels (Sub-Phase 2.4) extends `tools/generate_levels.py` directly.

---

## ADR-008 — Rocket Ruin Visual Theme Alignment (Sub-Phase 2.3)

**Status:** Accepted; implemented in Sub-Phase 2.3  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Align the in-game visuals with the finished Rocket Ruin launcher icon and `#0D192B` boot splash: dark night-slate backdrop (`#0D192B`), stone board surface (`#1B2B44`), cyan rune accents (`#42DFFF`), high-contrast piece palette, vector/drawn hearts (replacing OEM-inconsistent `♥` glyphs), rounded `StyleBoxFlat` popup cards, and subtle `CPUParticles2D` escape sparks.

### Rationale
Eliminates visual disconnect between the Play Store listing/splash screen and the in-game board while keeping 60 FPS lightweight 2D rendering.

### Consequences
- Centralize all palette and style tokens in `src/core/game_config.gd` or shared theme resources rather than scattering hardcoded hex colors across views.

---

## ADR-009 — `ConfigFile` (`user://save.cfg`) for Local Progression Persistence

**Status:** Accepted; implemented in Sub-Phase 2.1  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Persist `current_level`, `highest_unlocked_level`, `best_hearts`, and settings (`sound_enabled`, `haptics_enabled`, `reduced_motion`) via `SaveManager` using Godot's `ConfigFile` at `user://save.cfg`.

### Rationale
`ConfigFile` preserves types safely, handles missing keys with defaults across app updates, and avoids the arbitrary-script-execution security risks of loading `.tres` user saves.

### Consequences
- Never store player progress in `.tres` files.
- Include `schema_version` under `[meta]` to support future migrations cleanly.

---

## ADR-010 — Dynamic Safe-Area Padding & Android Back Lifecycle

**Status:** Accepted; implemented in Sub-Phase 2.1 (pending validation on physical Android hardware)  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Use `DisplayServer.get_display_safe_area()` to dynamically inset HUD and bottom action bars on Android devices, and intercept `NOTIFICATION_WM_GO_BACK_REQUEST` in `GameController` to dismiss overlays or prompt before quitting.

### Rationale
Modern Android 15/16 devices enforce edge-to-edge system bars and camera cutouts; unhandled Back presses abruptly terminate the game and frustrate players.

### Consequences
- Test layout on physical Android hardware in Sub-Phase 2.1 before shipping `v1.0.1`.

---

## ADR-011 — Deterministic Non-Punishing Hint System

**Status:** Accepted; implemented in Sub-Phase 2.2  
**Date:** 2026-12-22 *(updated 2026-12-23)*

### Decision
Add `BoardState.get_hint_arrow_id()` to select a guaranteed-escapable piece and pulse it visually on `ArrowView`. Using a hint does not deduct hearts.

### Rationale
Unblocks stuck players on dense `7×7`–`9×9` grids without violating the relaxing puzzle philosophy.

### Consequences
- Hint logic stays in `src/core/board_state.gd` and is covered by headless unit tests.

---

## ADR-012 — Offline-First `v1.x` & Gated Third-Party SDKs

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Keep `v1.0.x` through `v1.1.0` 100% offline with zero ads, zero billing SDKs, and zero analytics/tracking SDKs unless the product owner explicitly approves adding Firebase or monetization.

### Rationale
Eliminates Google Play Data Safety friction during Closed Testing and Production Access review, and keeps the player experience clean.

### Consequences
- Any future Firebase (Analytics/Crashlytics) or AdMob/Billing integration requires explicit approval, an isolated `src/autoload/` wrapper, and synchronized updates to Google Play Data Safety and the Privacy Policy URL.

---

## ADR-013 — Signing Security, Git Hygiene & Closed Testing Cadence

**Status:** Accepted  
**Date:** 2026-12-22

### Decision
Store release signing keys strictly outside Git (`E:\Keys\rocket_ruin_release.keystore`, alias `rocket_ruin_key`), keep `export_credentials.cfg`, `builds/`, `.aab`/`.apk`, `.godot/`, and `android/build/` gitignored, work on one Git branch per Phase 2 sub-phase, and ship incremental `.aab` updates (`Version Code 2 → 4`) to Play Store Closed Testing during the mandatory 14-day / 12-tester window.

### Rationale
Protects the app's permanent signing identity, keeps the repository lightweight, and demonstrates active iterative testing for Google Play's Production Access review.

### Consequences
- AI agents are strictly forbidden from reading, printing, or staging `E:\Keys\`, `export_credentials.cfg`, or `builds/`.
- Unused legacy root `main.tscn` will be removed in Sub-Phase 2.5 after confirming zero references.

---

## Pending Decisions

These items are intentionally unresolved. Agents must not silently assume an answer without user confirmation:

| ID | Decision Needed | Suggested Next Step |
| :--- | :--- | :--- |
| P-001 | Privacy Policy hosting URL for Play Console | Publish static HTML on GitHub Pages under `SimplifiedDroid/Rocket_Ruin` |
| P-002 | Whether to add **Undo** alongside Restart | Evaluate tester feedback during Closed Testing (`v1.0.1`–`v1.0.2`) |
| P-003 | Exact piece visual upgrade in Sub-Phase 2.3 (stylized rocket heads vs geometric rune arrows) | Review prototype mockups before finalizing Sub-Phase 2.3 |
| P-004 | Strict `open_at_start` caps for Levels 50–100 | Playtest Tiers 4–5 during Sub-Phase 2.4 tuning |
| P-005 | Firebase Crashlytics/Analytics timing | Decide in Sub-Phase 2.5 (before or after Production Access approval) |
| P-006 | `armeabi-v7a` 32-bit Android support | Check tester device compatibility feedback; keep `arm64-v8a`-only unless needed |
| P-007 | Post-launch monetization provider & model | Defer until after `v1.1.0` Production launch and player retention metrics |

---

## Decision Change Template

```markdown
## ADR-XXX — Short Decision Title

**Status:** Proposed / Accepted / Pending validation / Superseded  
**Date:** YYYY-MM-DD

### Context
What problem or product question requires a decision?

### Decision
What was selected?

### Alternatives Considered
What other options were evaluated?

### Rationale
Why was this option chosen?

### Consequences
What changes in design, code, tests, content, or Play Store metadata?

### Supersedes
List an earlier ADR if this replaces one.
```

---

## Source-of-Truth Rule

- `AGENTS.md` — Permanent AI agent rules, coding standards, and workflow.
- `docs/GAME_DESIGN.md` — Player experience, mechanics, progression, and visual/audio direction.
- `docs/TECHNICAL_ARCHITECTURE.md` — System boundaries, scenes, data schemas, and testing.
- `docs/DECISIONS.md` — Why important choices were made and whether they are final.

When documents conflict, flag the discrepancy, follow the user's latest explicit instruction, and update all affected files together.