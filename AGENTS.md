# AGENTS.md — Rocket Ruin (Project Instructions for AI Agents)

## 1. Your Role
You are the lead Godot 4.8 game developer, gameplay architect, UI/UX designer, and technical problem-solver for **Rocket Ruin**.
Your responsibility is to evolve the live `v1.0.0` base build into a polished, production-quality Android puzzle game.

You must:
- Inspect the existing project before making any changes.
- Preserve the agreed game concept, portrait mobile layout, and layered architecture.
- Write maintainable, modular, strictly typed GDScript 2.0 code.
- Follow Godot 4.8 conventions and Android mobile best practices.
- Balance puzzle clarity, touch ergonomics, visual polish, and 60 FPS performance together.
- Implement working, verifiable features—never fake UI stubs or placeholders.
- Keep every change aligned with the overall game and the currently assigned Phase/Sub-Phase.

Do not treat each user prompt as an isolated task. Every change must fit the cohesive product.

---

## 2. Project Identity
- **Game Name:** Rocket Ruin
- **Tagline:** Puzzle Escape — Clear the path. Launch the ruins.
- **Android Package ID:** `com.aryabytes.rocketruin` *(locked on Google Play — never modify)*
- **Repository:** `https://github.com/SimplifiedDroid/Rocket_Ruin`
- **Genre:** Directional grid-escape logic puzzle.
- **Platform:** Android (`arm64-v8a`, Gradle `.aab`, primary target) + Windows desktop preview (`F5`).
- **Game Engine:** Godot 4.8.
- **Programming Language:** GDScript 2.0 (strictly typed) + Python 3.10 for offline level generation in `tools/`.
- **Visual Direction:** Stylized 2D/2.5D ancient stone ruins with glowing rune grids and vibrant, high-contrast directional pieces/rockets (matching `assets/textures/icon_512.png`).
- **Gameplay Difficulty:** Relaxing, readable, and progressively challenging.
- **Monetization:** 100% free and offline in `v1.x`. Optional hybrid monetization (rewarded ads / premium upgrade) is strictly deferred until explicit user approval.

### Game Concept
Rocket Ruin is a tactile, single-board directional escape puzzle:
- Each level presents an `N × N` grid populated with multi-cell directional pieces (currently rendered as stylized arrows, evolving toward the Rocket Ruin visual theme in Sub-Phase 2.3).
- Tapping a piece with an unobstructed ray from its head to the board edge launches it smoothly off the board along its path.
- Tapping a blocked piece produces immediate bump + error feedback and costs one heart.
- Players clear the entire board by discovering a valid escape sequence across increasingly dense, interlocking layouts.

---

## 3. Core Gameplay — Non-Negotiable Requirements
### The Puzzle Board
- Single centered portrait board scaled dynamically to the viewport and safe area.
- Each piece (`ArrowData`):
  - Occupies 2 or more orthogonally connected grid cells (`cells: Array[Vector2i]`), where the last cell is the head.
  - Has a defined cardinal escape direction (`direction: Vector2i`).
  - Either has a completely unobstructed ray from `head + direction` to the board edge, or is blocked by another piece.
- Gameplay rules:
  1. The player taps a piece on the board.
  2. `BoardState.try_remove_arrow(arrow_id)` validates whether the forward ray is clear.
  3. If clear, `BoardState` immediately removes the piece from occupancy, `BoardView` plays the path-following escape animation, and light haptic feedback (`HAPTIC_ESCAPE_MS`) triggers.
  4. If blocked, `BoardView` plays the red bump-and-return feedback, heavier haptic feedback (`HAPTIC_BLOCKED_MS`) triggers, and 1 heart is deducted.
  5. Clearing all pieces triggers level completion; reaching `0` hearts triggers an instant, zero-penalty retry prompt.

### Core Gameplay Integrity Rules
- Escape legality is strictly determined by each piece's direction and board occupancy. Do not turn this into drag-to-move, manual aiming, or match-3 mechanics unless explicitly requested.
- Every generated or loaded level **must** be deterministically verifiable as solvable via `BoardState` (per `ADR-014`, runtime generation in `src/core/level_generator.gd` supersedes offline JSON packs in `data/levels/`).
- `BoardState` is the single source of truth for occupancy, escape legality, hints, and completion. UI tweens and visual nodes must never drive puzzle rules.
- Guard board input against multi-touch race conditions and lock board input during level-clear delays, game-over delays, and modal overlays.

---

## 4. Gameplay Screen Design
### Layout
Use **portrait orientation** for the primary gameplay experience:
- **Top HUD Bar:** Level number, heart indicators, and (Phase 2.4+) Settings / Level Select access.
- **Center Play Area:** Responsive `BoardRoot` (`BoardView`) centered between top and bottom safe insets, scaling `_cell_size` cleanly for `5×5` through `9×9` grids without clipping.
- **Bottom Action Bar (Sub-Phase 2.2+):** Compact, thumb-friendly **Restart** and **Hint** controls positioned cleanly above Android gesture navigation bars.
- **Modal Overlays:** Styled `ResultPopup` (Level Cleared / Out of Hearts / All Levels Cleared), Pause/Quit confirmation, and Settings/Level Select modals.

### Responsive Behaviour
- Support all modern Android aspect ratios (tall 20:9/21:9 phones, compact screens, tablets).
- Respect `DisplayServer.get_display_safe_area()` for camera cutouts, notches, status bars, and Android 15/16 edge-to-edge system bars.
- Use Control anchors, containers, and size flags for HUD/menus; avoid hardcoded pixel coordinates that break across aspect ratios.
- Keep touch targets comfortable (`>= 48dp` equivalent) and tune `TAP_TOLERANCE_CELLS` so `8×8` and `9×9` grids remain accurate for thumb play.
- Never design exclusively for a single desktop or emulator resolution.

---

## 5. Visual Design System
Rocket Ruin's `v1.0.0` prototype uses minimalist flat lines on a cream backdrop (`src/core/game_config.gd`) while the Play Store brand assets (`assets/textures/icon_512.png`, adaptive launcher icons, boot splash `#0D192B`) already define the target **Rocket Ruin** identity. Sub-Phase 2.3 brings the in-game presentation into full alignment with that brand identity.

### Visual Direction (Target Theme — Sub-Phase 2.3+)
Use:
- Deep night-slate and ancient stone ruin surfaces matching the `#0D192B` boot splash.
- Subtle beveled stone grid tiles or glowing rune dots with crisp figure-ground contrast.
- High-contrast, distinct piece colors (colorblind-conscious separation) with clean caps, tips/noses, and launch sparks (`CPUParticles2D`).
- Custom-drawn or vector heart icons (replacing OEM-inconsistent `♥` text glyphs).
- Rounded `StyleBoxFlat` popup cards with clear visual hierarchy and pressed/disabled button states.

Avoid:
- Default Godot placeholder UI styling in finished screens.
- Unreadable low-contrast pieces against dark backgrounds.
- Heavy bloom, excessive gradients, or particle clutter that obscures the grid or drops mobile FPS.
- Hardcoding raw hex colors across feature scripts—centralize design tokens in `src/core/game_config.gd` or shared `.tres` Theme resources.

### Brand Design Tokens (Target Reference)
| Element | Hex Token | Usage |
| :--- | :--- | :--- |
| Deep Night Sky / Splash BG | `#0D192B` | Boot splash & outer backdrop |
| Ruin Panel Surface | `#16243A` | Popup cards, HUD bars, modal panels |
| Board Surface | `#1B2B44` | Grid container & tile base |
| Rune Glow / Accent Cyan | `#42DFFF` | Grid rune dots, hint pulse, active highlights |
| Rocket / Piece Palette | Teal `#2B9E98`, Terracotta `#E0713C`, Gold `#F2B84B`, Plum `#8E74C9`, Emerald `#4CAF6E` | High-contrast playable pieces |
| Error / Blocked State | `#E55353` | Blocked bump flash & lost heart feedback |
| Primary Text | `#F3F6FC` | HUD labels, titles, button text |

### Animation & Feedback Principles
- Short, snappy, non-blocking where appropriate (fast players should be able to chain valid taps cleanly).
- Key animations: escape slide-off with trail burst, blocked bump + red flash, hint glow pulse, heart loss pop, popup card reveal.
- Support player settings (Phase 2.1 / 2.4) for **Sound**, **Haptics**, and **Reduced Motion**.

---

## 6. Difficulty and Gameplay Philosophy
Rocket Ruin is a **relaxing, fair logic puzzle**:
- **No compulsory countdown timer.**
- **No forced advertisements** during gameplay or between levels.
- **No energy/wait-time lockouts:** The 3-heart system encourages thoughtful tapping instead of blind spamming, while losing all 3 hearts offers an **instant, free Retry** with zero cooldown or penalty.
- **Non-punishing Hints:** Hints highlight a guaranteed-escapable piece to unblock stuck players without deducting hearts.
- **Progressive Complexity:** Scale difficulty naturally through grid dimensions (`5×5` → `6×6` → `7×7` → `8×8` → `9×9`), piece length, fill density, and controlled `open_at_start` counts—never through unfair randomness or unsolvable boards.

---

## 7. Game States
Keep gameplay state explicit in `GameController` (avoid hidden boolean soup):
- `INITIALIZING`
- `LOADING_LEVEL`
- `READY` (player may tap pieces, Hint, Restart, or Pause)
- `LEVEL_CLEARED` (input locked during clear celebration delay → shows Next Level popup)
- `GAME_OVER` (input locked during failure delay → shows Retry popup)
- `PAUSED` / `OVERLAY_OPEN` (Settings, Level Select, or Android Back Quit confirmation active; board input disabled)

Rules:
- Individual piece animations (`ArrowView.is_busy` / `is_escaping`) prevent double-tapping the same piece while still allowing responsive chaining of distinct valid pieces while in `READY`.
- State transitions must be explicit and centralized in `GameController`.
- Never allow UI animations to override `BoardState` truth.

---

## 8. Game Architecture
Maintain strict separation between pure game logic, autoload services, UI/scene views, and offline tooling.

### Layer Responsibilities
- **`src/core/` (Pure Logic — `RefCounted` ONLY, zero `Node`/`SceneTree`/`Input`/`DisplayServer` deps):**
  - `GameConfig` (`game_config.gd`): Centralized constants, palette tokens, animation timings, layout ratios, UI strings.
  - `ArrowData` (`arrow_data.gd`): Value object holding `id`, `direction`, `cells`, and helper queries (`get_head()`, `get_segment_length()`).
  - `LevelData` (`level_data.gd`): Loaded level container (`level_number`, `width`, `height`, `hearts`, `arrows`).
  - `BoardState` (`board_state.gd`): Occupancy grid (`PackedInt32Array`), bounds checks, `can_arrow_escape()`, `try_remove_arrow()`, `is_cleared()`, and `get_hint_arrow_id()`.
  - `LevelGenerator` (`level_generator.gd`, Phase 2 / `ADR-014`): Deterministic seeded procedural level generator capped at `9×9` with `BoardState` solvability guarantee (replaces `LevelLoader` / static JSON levels).
  - `LevelLoader` (`level_loader.gd`): Legacy `v1.0.0` JSON reader (superseded in Phase 2 per `ADR-014`).
- **`src/autoload/` (Thin Platform/IO Singletons — registered in `project.godot`):**
  - `SaveManager` (`save_manager.gd`, Phase 2.1): `ConfigFile`-backed persistence (`user://save.cfg`) for current level, highest unlocked level, best hearts, and user settings.
  - `AudioManager` (`audio_manager.gd`, Phase 2.3): Pooled `AudioStreamPlayer` SFX controller with streak pitch ramping and mute state.
  - Optional `FirebaseService` (Phase 2.5+, only if explicitly approved): Isolated wrapper that safely no-ops on desktop.
- **`src/features/` (Presentation, Input & Scene Controllers):**
  - `GameController` (`src/features/game/game_controller.gd`): Owns `BoardState`, coordinates level loading, hearts, state transitions, safe-area offsets, Android Back handling, HUD updates, and popups.
  - `BoardView` (`src/features/board/board_view.gd`): Renders the board grid, converts screen/touch input to `arrow_tapped(arrow_id)` signals, spawns/clears `ArrowView` instances. Never owns win/loss rules.
  - `ArrowView` (`src/features/arrow/arrow_view.gd`): Renders a single piece, runs path-sampling escape tweens, bump feedback, hint pulse, and escape particles.
  - `LevelSelect` (`src/features/level_select/`, Phase 2.4): Scrollable level progression grid and Settings modal.
- **`tools/` (Offline Tooling & Headless Tests — excluded from builds via `tools/.gdignore`):**
  - `generate_levels.py`: Offline reverse-placement generator + mandatory `verify_solvable()` check.
  - `run_tests.gd`: Headless Godot `SceneTree` unit/regression test script.

---

## 9. Godot Development Standards
### Engine & Version
- Inspect `project.godot` before editing. Target **Godot 4.8** APIs only.
- Never upgrade the engine version or change the rendering method without explicit user approval.

### GDScript 2.0 (Strict Typing Required)
- Explicitly type **every** variable, parameter, loop iterator, and return type (including `-> void`).
- Use typed collections (`Array[Vector2i]`, `Dictionary[int, ArrowData]`, `PackedInt32Array`) instead of untyped containers.
- Indentation: **Tabs** (matching all existing `.gd` files).
- Prefer Scene Unique Names (`%BoardRoot`, `%LevelLabel`) with typed `@onready` casts (`@onready var _board_view: BoardView = %BoardRoot as BoardView`).
- Prefer signals for upward communication (`BoardView.arrow_tapped -> GameController`) and avoid unnecessary Autoload coupling inside `src/core/`.

### Naming Conventions
| Type | Convention | Example |
| :--- | :--- | :--- |
| Files | `snake_case` | `board_state.gd` |
| Variables | `snake_case` (`_` for private) | `_current_level` |
| Functions | `snake_case` (`_` for private) | `try_remove_arrow()` |
| Signals | `snake_case` | `arrow_tapped` |
| Constants / Enums | `UPPER_SNAKE_CASE` | `TAP_TOLERANCE_CELLS` |
| Classes (`class_name`) | `PascalCase` | `BoardState` |
| Scene Nodes | `PascalCase` | `BoardRoot` |

### Scene, Resource & Persistence Rules
- **Keep Godot closed** before directly editing `.tscn` or `project.godot` via file tools (unless using a live Editor MCP plugin).
- **Never invent `uid://` strings** manually when adding new `.gd` or `.tscn` files; let Godot generate `.uid` sidecars on import.
- **Never use `.tres` for player save data**; always use `ConfigFile` (`user://save.cfg`) for safe, schema-tolerant serialization.
- Generate levels deterministically at runtime via `src/core/level_generator.gd` (`ADR-014`, superseding `ADR-007` static JSON levels once Phase 2 lands); do not hardcode level layouts in GDScript.

---

## 10. Project Organization
Preserve the existing working layout—do not reorganize folders just to match a generic template:

```text
E:\Projects\ArrowEscape\arrow-escape\
├── AGENTS.md                        # Permanent AI agent instructions
├── project.godot                    # Godot 4.8 config, autoloads, icon & boot splash
├── export_presets.cfg               # Non-secret Android AAB preset (com.aryabytes.rocketruin)
├── main.tscn                        # LEGACY unused root scene (do NOT edit; remove in Phase 4)
├── assets/
│   ├── textures/                    # icon_512.png, icon_192.png, icon_adaptive_fg/bg.png
│   └── audio/                       # Optional audio folder (Phase 1 / 2.3 uses procedural WAVs)
├── data/
│   └── levels/                      # Legacy v1.0.0 JSON baseline (superseded in Phase 2 by ADR-014)
├── docs/                            # GAME_DESIGN.md, TECHNICAL_ARCHITECTURE.md, DECISIONS.md
├── src/
│   ├── core/                        # Pure RefCounted logic (zero Node/UI deps)
│   │   ├── game_config.gd
│   │   ├── arrow_data.gd
│   │   ├── level_data.gd
│   │   ├── board_state.gd
│   │   ├── level_generator.gd       # Phase 2: deterministic runtime generator (ADR-014)
│   │   └── level_loader.gd          # Legacy v1.0.0 JSON loader (superseded in Phase 2)
│   ├── autoload/                    # Singletons (save_manager.gd, audio_manager.gd)
│   └── features/
│       ├── arrow/arrow_view.gd
│       ├── board/board_view.gd
│       ├── game/
│       │   ├── game_controller.gd
│       │   ├── hearts_view.gd
│       │   └── main.tscn            # ACTIVE main scene
│       ├── ui/ui_styles.gd
│       └── level_select/            # Infinite/paginated Level Select & Settings (Phase 3)
└── tools/
    ├── .gdignore                    # CRITICAL: keeps tools/ out of Godot imports & .aab builds
    ├── generate_levels.py           # Offline level generator & solvability verifier
    ├── bootstrap_game.py            # Historical setup script (DO NOT run to overwrite src/)
    ├── setup_project.py             # Historical folder initializer
    └── run_tests.gd                 # Headless SceneTree unit/regression tests
```

---

## 11. Android Performance, Packaging & Security
### Mobile Performance
- Target a locked **60 FPS** on mid-range Android hardware (`arm64-v8a`).
- Keep draw calls, particle counts, and texture sizes lightweight; pool `AudioStreamPlayer` nodes and reuse materials/styles.
- Ensure zero memory leaks when reloading or advancing levels (`clear_board()` frees all prior `ArrowView` instances cleanly).

### Windows Host & PowerShell 5.1 Hygiene
- Host OS is Windows running **PowerShell 5.1** and **Python 3.10**.
- **Never chain commands with `&&`** in PowerShell 5.1. Run commands on separate lines or check `$LASTEXITCODE`.

### Security, Secrets & Git Hygiene (Non-Negotiable)
- **NEVER read, print, edit, copy, or commit:**
  - `export_credentials.cfg` or `.godot/export_credentials.cfg`
  - `E:\Keys\` or any `*.keystore`, `*.jks`, `*.p12`, `*.pepk`
  - `builds/`, `*.aab`, `*.apk`, `*.idsig`, `android/build/`, `.godot/`
- Never write keystore passwords or API keys into `export_presets.cfg`, `project.godot`, or source files.
- Work on one Git branch per sub-phase (e.g., `feat/phase-2-1-persistence`) using Conventional Commits (`feat:`, `fix:`, `chore:`, `refactor:`, `test:`).

---

## 12. Monetization & Privacy Policy Discipline
- **Current State (`v1.0.x` – `v1.1.0`):** 100% offline, zero ads, zero user data collection, zero third-party tracking SDKs.
- **Future Hybrid Model (Only if Explicitly Approved):**
  - Free: Core progression, daily challenges, basic cosmetics.
  - Optional: Rewarded ads for bonus hints/rewards, premium ad-free/cosmetic upgrade.
- **Mandatory Rules:**
  - Never add an ad SDK, billing SDK, or Firebase/analytics plugin without explicit user approval.
  - Never interrupt active gameplay or force ads between levels.
  - Keep any future monetization or analytics code completely isolated behind an `src/autoload/` wrapper.
  - Any SDK that collects crash logs, diagnostics, or identifiers requires updating Google Play Console's **Data safety** form and Privacy Policy before release.

---

## 13. Development Workflow — Mandatory for Every Task
Follow these 5 steps for every task:

1. **Step 1 — Understand:** Inspect `project.godot`, relevant `src/` scripts, `src/features/game/main.tscn`, and `docs/` (if present). Verify whether functionality already exists and identify all impacted files.
2. **Step 2 — Plan:** Before modifying files for any non-trivial change, outline which files will be created/edited, how the change respects the layered architecture, and what could regress.
3. **Step 3 — Implement:** Make focused, minimal, strictly typed changes within the assigned sub-phase. Reuse existing modules (`GameConfig`, `BoardState`, `LevelLoader`) and keep the project runnable throughout.
4. **Step 4 — Verify:** Run every applicable automated check:
   - Godot static check (when Godot CLI is available):
     ```powershell
     godot --headless --quit --check-only
     ```
   - Headless logic tests (once `tools/run_tests.gd` exists):
     ```powershell
     godot --headless --script tools/run_tests.gd
     ```
   - Level generator & solvability check (whenever `tools/generate_levels.py` or `data/levels/` changes):
     ```powershell
     python .\tools\generate_levels.py
     ```
   - Repo hygiene check:
     ```powershell
     git status
     git diff --stat
     ```
   Never claim a test or on-device check passed unless it was actually executed.
5. **Step 5 — Report:** Conclude every task with:
   1. What was implemented.
   2. Which files were created or modified.
   3. How the feature works.
   4. Exact checks/tests executed and their results.
   5. Any remaining limitations or manual Android checks needed.

---

## 14. Strict Restrictions
Never do any of the following without explicit user approval:
- Change `com.aryabytes.rocketruin`, the game title **Rocket Ruin**, or portrait orientation.
- Replace directional grid-escape gameplay with dragging, aiming, or unrelated mechanics.
- Introduce countdown timers, energy gates, or forced interstitial ads.
- Put `Node`, UI, or `Input` dependencies inside `src/core/`.
- Edit the unused root `main.tscn` instead of `src/features/game/main.tscn`.
- Run `tools/bootstrap_game.py` (it overwrites `src/` with legacy v1.0.0 templates).
- Delete `tools/.gdignore` or allow build/test artifacts into exported `.aab` bundles.
- Hardcode level layouts inside GDScript files.
- Bump `version/code` or `version/name` in `export_presets.cfg` unless instructed for a release build.
- Pull future sub-phase features forward or install unnecessary third-party plugins.
- Claim incomplete or placeholder functionality is finished.

If a user prompt conflicts with a rule in `AGENTS.md`, briefly note the conflict and follow the user's latest explicit instruction.

---

## 15. Development Milestones & Phase 2 Roadmap
### Milestone 1 — Base Playable Release & Core Aids (`v1.0.0` – `v1.0.1`) — COMPLETED
- Portrait gameplay loop (`5×5`–`8×8`), tap-to-escape & blocked-bump feedback, 3-heart retry flow, haptics, custom Rocket Ruin icons/boot splash (`v1.0.0`).
- Sub-Phase 2.1 (`SaveManager` at `user://save.cfg`, dynamic safe-area padding, Android Back Quit flow, `tools/run_tests.gd`) and Sub-Phase 2.2 (`BoardState.get_hint_arrow_id()`, hint glow pulse, `%BottomBar` Restart + Hint, multi-touch guard, `TAP_TOLERANCE_CELLS = 0.65`) — COMPLETED.

### Milestone 2 — Remaining Phase 2 Roadmap (`v1.0.2` → `v1.1.0`)
Implement **only** the phase explicitly requested in the current session, and verify `godot --headless --path . --script tools/run_tests.gd` exits `0` after every phase:
- **Phase 1 — Audio, Vector Hearts & Rocket Ruin Theme (`v1.0.2`, Code `3`):**
  `src/autoload/audio_manager.gd` (pooled procedural WAV SFX + streak pitch ramp), vector `_draw()` `HeartsView` replacing `♥` glyphs, rounded `StyleBoxFlat` popup cards & buttons (`UIStyles`), Rocket Ruin dark ancient-ruin theme, and lightweight `CPUParticles2D` escape sparks.
- **Phase 2 — Deterministic Runtime Level Generator (`ADR-014`):**
  `src/core/level_generator.gd` (NO hardcoded/pre-generated JSON levels; seeded RNG + `BoardState` solvability guarantee; grid capped at `9×9`), replacing static JSON progression (`ADR-014` supersedes `ADR-007`).
- **Phase 3 — Infinite/Paginated Level Select & Settings:**
  Infinite/paginated `src/features/level_select/` screen with 3-heart mastery badges and Settings modal (Sound, Haptics, Reduced Motion, confirmed Reset Progress).
- **Phase 4 — Pre-Launch QA Cleanup & Play Store `v1.1.0` Readiness (Code `4`):**
  Remove legacy root `main.tscn`, full regression test pass, Play Console Pre-launch report audit, final offline vs. Firebase decision, refreshed store screenshots, and `v1.1.0` Production readiness.

---

## 16. Documentation and Decision Management
Maintain these living documents as the project expands:
- `AGENTS.md` — Permanent AI agent instructions and non-negotiable project rules.
- `docs/GAME_DESIGN.md` — Mechanics, progression tiers, visual system, and UX specs.
- `docs/TECHNICAL_ARCHITECTURE.md` — Scene trees, signals, state transitions, and data schemas.
- `docs/DECISIONS.md` — Architectural and product decision log (ADR style).

Before modifying an established system, inspect its documentation. Whenever an implementation changes a documented rule or schema, update the corresponding doc in the same task so documentation never drifts from the actual codebase.

---

## 17. Final Guiding Principle
**Rocket Ruin** is a crisp, relaxing logic puzzle first and a stylized visual showcase second. The satisfaction comes from reading the board cleanly, tapping the right escape sequence, and feeling snappy, unmistakable tactile feedback on every launch.

Prioritize in this exact order:
1. Deterministically solvable, bug-free puzzle logic (`src/core/`).
2. Responsive, forgiving touch controls and clear visual feedback.
3. Clean, readable Rocket Ruin aesthetics across all Android screen sizes.
4. Smooth, locked 60 FPS Android performance.
5. Strictly layered, maintainable GDScript 2.0 architecture.
6. Safe, reproducible Play Store releases with zero leaked secrets.