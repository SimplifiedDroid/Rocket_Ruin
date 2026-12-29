# ROCKET RUIN — Game Design Document

> **Document status:** Active product design baseline (`v1.0.0` + Sub-Phases 2.1–2.3 implemented; Sub-Phases 2.4–2.5 planned)  
> **Last updated:** 2026-12-23  
> **Primary audience:** Product owner, game designer, Godot developer, AI coding agents

---

## 1. Product Overview

| Item | Direction |
| :--- | :--- |
| Title | **Rocket Ruin** |
| Tagline | **Puzzle Escape — Clear the path. Launch the ruins.** |
| Package ID | `com.aryabytes.rocketruin` *(locked on Google Play)* |
| Genre | Directional grid-escape logic puzzle |
| Primary Platform | Android (`arm64-v8a`) |
| Primary Orientation | Portrait |
| Engine & Language | Godot 4.8 — strictly typed GDScript 2.0 |
| Art Direction | Stylized 2D/2.5D ancient stone ruins with glowing rune grids and vibrant, high-contrast pieces |
| Difficulty Philosophy | Relaxing, readable, progressively challenging |
| Monetization Direction | 100% free & offline in `v1.x`; optional hybrid (rewarded ads / premium) deferred until approved |

### One-Sentence Pitch
Rocket Ruin is a crisp, relaxing portrait puzzle game where players untangle crowded ancient-ruin grids by tapping directional pieces in the right order so each one can launch cleanly off the board.

### Product Promise
1. **Readable deduction:** Spotting an unobstructed escape ray and sequencing dependencies cleanly across the grid.
2. **Tactile launch feel:** Every valid tap triggers an immediate, fluid path-following launch with crisp haptic and audio feedback.

---

## 2. Design Pillars

### 2.1 Unambiguous Cause and Effect
Every piece communicates its exact head position and cardinal direction at a glance. Players never have to guess why a tap succeeded or bumped.

### 2.2 Deterministic Solvability
Every shipped level in `data/levels/` is generated via reverse placement and verified by an offline solver before release. Deadlocked or impossible starting boards are never shipped.

### 2.3 Relaxed Experimentation
There is no countdown timer, no energy gate, and no forced ad lockout. The 3-heart system rewards thoughtful taps rather than blind spamming, while hitting 0 hearts provides an instant, free **Retry**.

### 2.4 Tactile Mobile Responsiveness
Valid taps can be chained rapidly without sluggish lockouts, while blocked taps give brief, unmistakable red bump + haptic feedback.

### 2.5 Mobile-First Clarity
Designed for one-handed portrait Android play across tall (`20:9`–`21:9`), standard, and tablet aspect ratios, respecting notches, camera cutouts, and gesture navigation bars.

---

## 3. Core Screen Composition
- **Home Screen (`HomeView`):** Boots cleanly into **Rocket Ruin** with a top-right **Settings** gear button (opening the Sound/Vibration modal) and three primary mode cards: **Infinite** (shows current saved level), **Shapes (10×10)** (opens the scrollable Shape Picker with a prominent full-width Random Shapes card, then 6 fixed-shape cards), and **Grids** (5 fixed difficulty presets `9×9`–`64×64` plus validated `Custom` `5–64` width/height play).
### 3.1 Portrait Gameplay Layout
Includes `%TopBar` (**Home** button + `Level N` / `<Shape Name> #N` / `Random · <Silhouette> #N` / `W×H #N` + vector `HeartsView`), centered `%BoardRoot` (a unified rectangular backing and faint grid dots; Shapes boards use a white paper canvas with monochrome ink arrows, while Infinite/Grids retain the dark board and five-tier arrow colors), and thumb-friendly `%BottomBar` (**Restart** + **Hint**).
- **Top HUD Bar:** Level indicator (`Level N`), 3 heart indicators, and (Phase 3+) **Level Select** and **Settings** triggers—dynamically inset below `DisplayServer.get_display_safe_area()`.
- **Center Board Area (`BoardRoot`):** Centered square `N × N` grid scaled dynamically to available width/height so `5×5` through `9×9` boards never clip or overlap the HUD.
- **Bottom Action Bar (Sub-Phase 2.2+):** Compact, thumb-friendly **Restart** and **Hint** buttons positioned cleanly above Android bottom gesture insets.
- **Modal Overlays:** Styled `ResultPopup` (Level Cleared / Out of Hearts / All Levels Cleared), Android Back Quit/Pause confirmation (Sub-Phase 2.1), Settings modal, and infinite/paginated Level Select grid (Phase 3).

### 3.2 Shared HUD Rules
Keep the HUD uncluttered and scannable:
- Always visible: current level number and remaining hearts.
- Never place interactive controls on top of active grid cells.
- All touch buttons must meet comfortable mobile hit-target sizes (`>= 48dp` equivalent).

---

## 4. Core Gameplay Loop

1. The game loads the player's current level (`SaveManager` in Sub-Phase 2.1+; via `LevelLoader` in `v1.0.0`, switching to `LevelGenerator` in Phase 2 per `ADR-014`).
2. The player studies the `N × N` grid and identifies a piece whose forward path to the board edge is unobstructed.
3. The player taps a piece on the board.
4. `BoardState` checks every cell along the straight ray from `head + direction` to the board boundary.
5. **If blocked:** The piece stays in place, flashes red (`ERROR_COLOR`), plays a short bump-out/bump-back tween, triggers heart-loss haptic feedback (`45 ms`), plays a soft thud SFX (Sub-Phase 2.3), and deducts 1 heart.
   - If hearts reach `0`, board input locks and the **Out of Hearts** popup offers an instant **Retry**.
6. **If clear:** `BoardState` removes the piece immediately, `BoardView` animates the piece sliding smoothly along its cell track off the board (with zero haptic buzz; vibration triggers only on heart loss), and plays a pitch-ramping escape SFX (Sub-Phase 2.3).
   - Because occupancy updates immediately, fast players can chain taps on newly freed pieces without waiting for off-screen travel to finish.
7. When all pieces are cleared (`BoardState.is_cleared()`), progress and best hearts are saved (`SaveManager`), board input locks briefly for the clear beat, and the **Level Cleared** popup advances the player to the next level.

---

## 5. Directional Escape Rules

### 5.1 Piece Definition
Each piece (`ArrowData`) defines:
- `id`: Unique integer ID within the level.
- `dir`: Cardinal escape vector (`[1,0]`, `[-1,0]`, `[0,1]`, or `[0,-1]`).
- `cells`: Ordered list of 2 or more orthogonally adjacent grid coordinates (`[[x, y], ...]`) from tail to head, where `cells[-1]` is the head.

### 5.2 Escape Eligibility
A piece can escape if and only if every grid cell starting at `head + dir` and stepping by `dir` until leaving `[0, width) × [0, height)` is empty in `BoardState`.

### 5.3 Blocked Attempt
- Does not remove the piece or alter board occupancy.
- Ignores repeated taps on the same piece while its bump animation is active (`is_busy == true`).
- Deducts 1 heart; reaching `0` hearts triggers **Out of Hearts** with instant free **Retry**.

### 5.4 Multi-Touch & Tap Forgiveness
- Exact cell taps always match the occupying piece first.
- Near-miss taps fall back to nearest-segment distance within `TAP_TOLERANCE_CELLS` (`0.65`, tuned in Sub-Phase 2.2 for `8×8`/`9×9` grids—providing a `0.15`-cell forgiveness margin beyond exact cell edges without intruding on empty-cell centers).
- Simultaneous multi-finger touches are guarded so accidental palm/second-finger taps cannot double-trigger blocked penalties.

---

## 6. Hearts, Hints, Restart & Settings

### Hearts & "Perfect Clear" Mastery
- Every level starts with `3` hearts (configurable per level JSON).
- Clearing a level with all `3` hearts intact earns a **Perfect (3-Heart)** badge recorded in `SaveManager` and displayed in Level Select (Sub-Phase 2.4).
- Losing all 3 hearts triggers a zero-wait **Retry**—never an ad gate or cooldown timer.

### Hint (Sub-Phase 2.2)
- Queries `BoardState.get_hint_arrow_id()` for a guaranteed-escapable piece.
- Highlights that piece with a clear, non-destructive pulsing glow (`ArrowView`) until tapped or dismissed.
- Hints do **not** deduct hearts and do **not** penalize progression.

### Restart (Sub-Phase 2.2)
- Immediately reloads the current level cleanly with full hearts and fresh board state, cancelling any active animations safely.

### Settings (Home Screen Modal)
Accessible from the Home screen gear button, backed directly by `SaveManager`:
- **Sound** toggle (`SaveManager.sound_enabled` → `AudioManager`).
- **Vibration** toggle (`SaveManager.haptics_enabled` — gates heart-loss vibration).

---

## 7. Level Structure & Progression

### 7.1 Deterministic Runtime Procedural Levels (`ADR-014` & `ADR-017`)
Starting in Phase 2 of the remaining Phase 2 roadmap, levels are generated deterministically at runtime by `src/core/level_generator.gd` using a seeded RNG per level number, Head-First Reverse-Growth serpentine maze walks (Warnsdorff tightness + hairpin turns + dependency blocking), and verified solvable via `BoardState` before play (superseding the `v1.0.0` offline JSON files in `data/levels/` per `ADR-014`). No hardcoded or pre-generated JSON level files are required.

### 7.1.1 Procedural Arrow-Length Mix
Generated boards use five explicit arrow-length tiers: **Very Short** (`2–3` cells), **Short** (`4–6`), **Medium** (`7–12`), **Long** (`13–22`, up to `30` on `32×32`–`64×64` grids), and **Very Long** (`23–36`, up to `60` on `32×32`–`64×64` grids). Every arrow receives a seeded target length before its reverse-growth walk and stops at that target; remaining open cells never extend it beyond its assigned tier.

- `5×5`–`6×6` onboarding boards always include Short and Medium arrows, may include Very Short pins, and never include Long or Very Long arrows.
- `7×7`–`8×8` boards guarantee Short and Medium arrows, with seeded optional Very Short and `0–2` Long arrows; they have no Very Long arrows.
- `9×9` boards and `10×10` shape silhouettes guarantee Short and Medium arrows and may seed up to two Long arrows and one Very Long hero snake. The per-hero limit is `28%` of active cells, so on a full `9×9` board (81 cells) the `23`-cell Very Long minimum cannot fit under that cap; those boards correctly use Long as their largest tier.
- `16×16`–`64×64` grids keep Short and Medium arrows as the majority, with seeded optional Very Long heroes and an area-scaled Long quota. A single hero is capped at `15%` of active cells.
- Across every size, Long + Very Long arrows are limited to `42%` of active cells during placement; retries reject any candidate exceeding `50%`. Filling leftover pockets uses only `2–5`-cell Very Short or Short arrows. Seeds vary the optional quotas and the weighted bulk mix (about `40%` Medium, `45%` Short, `15%` Very Short), while minimum Short/Medium counts are enforced on every accepted board.

### 7.2 Historical Baseline (`v1.0.0` — 20 Offline JSON Levels)
| Levels | Grid Size | Max Piece Length | Purpose |
| :--- | :--- | :--- | :--- |
| 001 – 003 | `5×5` | 3 | Onboarding & immediate pattern recognition |
| 004 – 008 | `6×6` | 4 | Introducing interlocking paths |
| 009 – 014 | `7×7` | 5 | Multi-step dependency chains |
| 015 – 020 | `8×8` | 6 | Dense boards & careful sequencing |

### 7.3 Current Progression (`InfiniteProgression`, `10×10` Shapes, and `9×9`–`64×64` Grids)
- **Infinite Mode (`InfiniteProgression`):** Currently capped at `MAX_LEVEL = 200` (expandable from that single constant), scaling across 5 tiers (`1–3` `5×5`, `4–8` `6×6`, `9–15` `7×7`, `16–25` `8×8`, `26–200` `9×9`). Clearing Level `200` shows a `"More Levels Coming Soon"` cap banner and routes back to the map.
  - Levels `1–3` (**Onboarding**): `5×5`
  - Levels `4–8` (**Warmup**): `6×6`
  - Levels `9–15` (**Standard**): `7×7`
  - Levels `16–25` (**Challenging**): `8×8`
  - Levels `26+` (**Master / Endless**): `9×9` with progressive density/seed variation (`9999+`)
  - Any unlocked level (`1..highest_level_reached`) can be replayed via the Home **Levels** modal without regressing `highest_level_reached`.
- **Shapes (`10×10`) Mode:** 6 curated zero-orphan ruin silhouettes (`Heart`, `Rocket`, `Diamond`, `Cross`, `Ring`, `Hourglass`), playable continuously via per-shape puzzle indices (`#1`, `#2`, ...) under **Void = Open Air** rules (empty cutouts/notches are transparent open air; pieces on opposite lobes block until cleared), displaying per-shape clear badges (`Cleared ×N`). Like Random Shapes, these masked boards use the deterministic Border-First → Interior Fill generation phases.
- **Random Shapes Mode:** The Shapes page offers 10 vector-rasterized silhouettes (`Star`, `Heart`, `Crown`, `Sword`, `Lightning`, `Rocket`, `Shield`, `Rook`, `Knight`, `Cat`) at `30×30`–`36×36`. Polygon and implicit-curve geometry is sampled at normalized cell centers and cached per session; pruning removes only isolated zero-neighbor pixels, preserving one-neighbor sharp tips. The Knight is a left-facing Staunton profile with a concave throat and four-row detached pedestal; the Rook also has a four-row pedestal, while the Cat's eye voids are mirrored elliptical cutouts. Each win selects a different silhouette for the next board; Restart regenerates the same one, while a shared `random` clear count tracks wins independently of Infinite progression. Masked generation uses a deterministic two-phase peel: it first builds escape-valid arrows entirely within the 8-connected silhouette border, prioritizing true one-neighbor tips, then fills remaining border pockets and interior cells with the existing tiered placement and pocket-fill passes. Global occupancy bitmasks still validate every escape ray against all remaining active cells in either phase. The generator targets at least 93% active-cell fill for Random Shapes and at least 92% final border-cell coverage while preserving exact placement-order solvability. Masked Shapes boards use a white paper canvas, subtle slate dots, and uniform dark-ink arrows; hints use cobalt and blocked feedback uses crimson for contrast. Masked boards frame the active bounding box with one cell of breathing room, and arrows alone define the silhouette, including disconnected pedestals. Void cells remain open air for rays and cannot be tapped.
- **Shapes Difficulties (`Easy`, `Hard`, `Extreme`, `God`):** Launching **Shapes** or tapping **Next** randomly selects a non-repeating silhouette and one of 4 resolution-scaled difficulties defined in `GameConfig.get_shape_difficulty_spec()` (`Easy` `0.75×`, `Hard` `1.00×`, `Extreme` `1.35×`, `God` `1.70×`, clamped to `20–62` cells per axis). Restart replays the current silhouette and difficulty.
- **Story Mode (`StoryProgression` & `StoryChamberView`):** Features a hollow center containment chamber cycling across 3 modular events (`FLOOD_RESCUE`, `CORE_MELTDOWN`, `AIRLOCK_SEAL`), with chamber-safe arrow generation (zero arrows pointing into or across the chamber), hazard progression with clear-relief and mistake-penalty pacing, and `SaveManager` persistence (`story_level_reached`, `story_clears`).
- **Hint & Retry Asset Economy (`EconomyConfig`, `MonetizationService`, `AssetStoreModal`):** Players start with `5` Hints and `5` Retries, earn more via wins (`+1/+1` on Story and first-clear Infinite, difficulty-scaled on Shapes), and see live balances on the HUD. Future rewarded ads and IAP packs sit behind `ADS_ENABLED = false` and `IAP_ENABLED = false`.
- **Global Themes (`ThemePalette`):** Supports **All Black** (`"black"`, `#000000`) and **All White** (`"white"`, `#FFFFFF`) persisted via `SaveManager.app_theme`, with WCAG-verified contrast ratios across all text, CTAs, monochrome arrows, and 5-tier Infinite colors.
| Tier | Levels | Grid Size | Max Piece Length | Difficulty Focus |
| :--- | :--- | :--- | :--- | :--- |
| Tier 1 — Ruins Gate | 001 – 010 | `5×5` | 3 | Clean onboarding, forgiving open starts |
| Tier 2 — Stone Courtyard | 011 – 030 | `6×6` | 4 | Layered blocking & turns |
| Tier 3 — Sunken Vault | 031 – 060 | `7×7` | 5 | Tighter open starts, chain unlocks |
| Tier 4 — Sky Spire | 061 – 085 | `8×8` | 6 | Dense grids with long winding pieces |
| Tier 5 — Ancient Core | 086+ (Infinite) | `9×9` (Cap) | 6–7 | Expert sequencing on capped `9×9` boards via paginated Level Select |

---

## 8. Future Modes & Post-`v1.1.0` Ideas
Explicitly out of scope until Phase 2 (`v1.1.0`) reaches Production on Google Play:
- **Daily Challenge:** One deterministic seeded puzzle per calendar day.
- **Zen Mode:** Optional heartless infinite-experimentation toggle.
- **Special Tiles:** Fixed stone blockers, locked gates, or directional switches.
- **Cosmetic Themes:** Unlockable ruin palettes and piece styles.
- **Cloud Saves / Leaderboards:** Optional Firebase or Play Games Services integration.

---

## 9. Visual & Audio Direction

### 9.1 Art Direction Evolution
- **`v1.0.0` (Base Build):** Minimalist vector lines (`Line2D` + `Polygon2D` heads) on a clean backdrop, paired with finished Rocket Ruin launcher icons (`icon_512.png`), feature graphic, and `#0D192B` boot splash.
- **`v1.0.2` (Sub-Phase 2.3 Theme Pass — Implemented):** Full cohesion with the Rocket Ruin brand—dark night-slate background (`#0D192B`), rounded ancient-stone board surface (`#1B2B44` with `#2B4060` border), glowing cyan rune grid dots (`#42DFFF`), and matte five-tier arrow colors and sparks on Infinite/Grids. Shapes use a white canvas with uniform dark ink, cobalt hints, crimson blocked feedback, and matching monochrome previews. Custom `_draw()` vector `HeartsView` replaces system-font `♥` glyphs; rounded `StyleBoxFlat` popup cards (`#16243A`) and 5-state styled buttons (`UIStyles`) complete the HUD theme. Launch sparks use `12` particles with a `0.35 s` lifetime and are skipped under `reduced_motion`.

### 9.2 Target Design Tokens (Sub-Phase 2.3+)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| Deep Night Sky | `#0D192B` | Boot splash & outer backdrop |
| Ruin Panel Surface | `#16243A` | Top/bottom bars, popup cards, Settings modal |
| Board Surface | `#1B2B44` | Rounded board backing container |
| Rune Glow Cyan | `#42DFFF` | Grid rune dots |
| Very Short (2–3 cells) | `#74B3CE` | Calm sky blue; easiest tier |
| Short (4–6 cells) | `#76BA8E` | Soft sage green; safe/go |
| Medium (7–12 cells) | `#DEC06E` | Warm ochre; mild caution |
| Long (13–22 cells) | `#DF8B4D` | Burnt terracotta; warning/hard |
| Very Long (23+ cells) | `#E06366` | Matte crimson; danger/hardest |
| Blocked Flash | `#FFE4E4` → `#FF3B3B` → tier color | Brief high-contrast impact peak, red warning, then smooth return |
| Hint Highlight | `#F8FAFC` | Near-white guaranteed-escape highlight |
| Primary Text | `#F3F6FC` | HUD labels, titles, buttons |

Blocked taps begin at the pale impact peak, blend into the blocked red, then return to the arrow's tier color. With `SaveManager.reduced_motion`, the same single smooth color pulse runs without bump movement or strobing.

Shapes and Random Shapes use procedural length quotas based on active cells, but render every arrow in uniform `#1A202C` ink on a `#FAFAFA` canvas. Infinite and Grids remain on the dark `#1B2B44` board with the five-tier matte palette and tier-colored sparks. Large-arrow budgets and tier minimums are calculated from active silhouette cells rather than the full rectangular canvas. Every disconnected active island must receive arrows, and cross-island rays pass through void gaps while still respecting blockers on other islands. Arrow tracks use a thin `0.22 × cell_size` stroke, a `0.24 × cell_size` square-capped tail extension aligned to the original first grid step, and a crisp triangular head; simplified shaft polylines stay axis-aligned, with the head pullback clamped within the neck-to-head segment and filled square joins keeping fine lines continuous through 90° turns.

### 9.3 Audio & Haptics
- **Escape Whoosh/Pop:** Soft tonal pop whose pitch steps up cleanly on consecutive successful clears (streak feel), resetting on blocked tap or idle pause.
- **Blocked Thud:** Short, muted low-end tap—informative, never jarring.
- **Level Clear Chime:** Brief, warm ascending chord.
- **UI Click:** Crisp tactile tick for Restart, Hint, and modal buttons.
- **Haptics (Heart-Loss-Only Policy):** Zero vibration on valid escapes; triggers `45 ms` (`HAPTIC_BLOCKED_MS`) **only** when the player loses a heart on a blocked tap (respects `SaveManager.haptics_enabled`).

---

## 10. Monetization & Privacy Direction
- **`v1.0.x` – `v1.1.0`:** 100% free, offline, zero ads, zero user data collected or shared.
- **Future Optional Hybrid Model (Approval Required):** Free core levels; optional rewarded ads for extra cosmetics/challenges or a one-time supporter upgrade.
- **Non-Negotiable Rules:** Never interrupt active puzzles with ads, never force interstitials after every level, and never add any ad/analytics/billing SDK without explicit approval and a matching Google Play Data Safety + Privacy Policy update.

---

## 11. Accessibility & Usability
- Piece direction is always conveyed by geometry (pointed head + track path), never by color alone.
- Piece palette colors maintain strong luminance contrast against the board surface.
- Sound, Haptics, and Reduced Motion toggles are user-controlled and persisted.
- Hearts use consistent custom-drawn/vector graphics rather than OEM-dependent Unicode symbols.
- Touch targets and safe-area margins adapt dynamically across Android devices.

---

## 12. Phase 2 Acceptance Criteria (`v1.1.0` Production Release)
1. Player progress, highest unlocked level, best hearts, and settings persist reliably across app restarts via `user://save.cfg`.
2. HUD and bottom controls clear camera cutouts, notches, and gesture navigation bars on physical Android phones.
3. Android Back button opens a clean Quit/Overlay dismissal flow rather than force-closing mid-level.
4. Hint always highlights a valid escapable piece; Restart cleanly resets the level.
5. Multi-touch taps never double-deduct hearts or corrupt board state.
6. Audio SFX (with streak pitch ramping), vector hearts, styled popup cards, and the Rocket Ruin visual theme run at a stable 60 FPS on Android.
7. Deterministic runtime level generation (`src/core/level_generator.gd`, capped at `9×9`) guarantees solvability and powers infinite/paginated Level Select (`ADR-014`).
8. Zero GDScript parse errors, zero Pre-launch report crashes on Google Play Console, and clean Git repository hygiene.

---

## 13. Out of Scope for Phase 2
- Online accounts, leaderboards, or multiplayer.
- Ad networks, in-app purchases, or cosmetic shops.
- 3D physics engines or landscape split-screen modes.
- Static pre-generated or hardcoded JSON level packs once `src/core/level_generator.gd` (`ADR-014`) lands.

---

## 14. Open Questions to Validate During Playtesting
1. Should **Undo** be added alongside Restart, or does instant 3-heart Retry keep the loop cleaner?
2. Should `tools/generate_levels.py` cap `open_at_start` strictly (`<= 3`) on Levels 50–100 for deeper sequencing challenge?
3. Should Firebase Crashlytics/Analytics be deferred until *after* Production Access is approved (to keep Data Safety friction at zero during review)?
4. Should `armeabi-v7a` be enabled alongside `arm64-v8a` for older 32-bit Android phones, or stay `arm64-v8a`-only to keep bundle size lean?

---

## 15. Source-of-Truth Rule
- `AGENTS.md` defines AI agent rules, guardrails, and workflow.
- `docs/GAME_DESIGN.md` defines player experience, mechanics, and progression.
- `docs/TECHNICAL_ARCHITECTURE.md` defines code boundaries, scenes, data schemas, and verification.
- `docs/DECISIONS.md` records accepted decisions, rationale, and open items.

If code and this document diverge, do not silently change a product rule—flag the conflict, follow the latest explicit user instruction, and update the affected docs together.

## First-Level Interactive Tutorial & JIT Tips
- **4×4 Tutorial Micro-Board (`TutorialScript`):** Intercepts first-time players on their first level launch (`Infinite`, `Shapes`, or `Story`) when `SaveManager.tutorial_completed == false`. Walks through 4 guided arrows (`[1, 3, 2, 4]`) with a non-destructive blocked-tap demonstration on Step 2, zero heart loss, zero economy spend, and a top-right **Skip** button.
- **Returning-Player Migration:** Existing saves with `highest_level_reached > 1`, `story_clears > 0`, or `get_shape_clear_count("random") > 0` automatically migrate to `tutorial_completed = true`.
- **Replay Tutorial:** Available in the Home **Settings** modal without affecting progression or economy balances.
- **JIT Tips:** Story mode pauses the hazard timer on first launch with a dismissible intro banner (`story_intro_seen`). Large Shapes (`max(w, h) >= 40`) show a one-time auto-fading `"Pinch to zoom · Drag to pan"` toast (`zoom_tip_seen`).

## Infinite Level 1 Tutorial Unification & 3-Tab Bottom Navigation Bar
- **Infinite Level 1 = 4×4 Tutorial Board:** Infinite Level `1` permanently uses the handcrafted 4-arrow `4×4` board (`[1, 3, 2, 4]`). Guided tutorial overlays run **only** on the first clear (until `tutorial_completed = true` or **Skip** is tapped); subsequent replays load the same `4×4` board with normal Infinite gameplay and no tutorial overlay. Shapes and Story no longer trigger the 4×4 tutorial.
- **3-Tab Bottom Navigation Bar (`BottomNavBar`):**
  - Left: **Cards** (`GameConfig.BOTTOM_TAB_LEFT_TITLE`), unlocked at Infinite **Lv 50**.
  - Middle: **Home** (`GameConfig.BOTTOM_TAB_CENTER_TITLE`), always unlocked and default.
  - Right: **Challenges** (`GameConfig.BOTTOM_TAB_RIGHT_TITLE`), unlocked at Infinite **Lv 30**.
  - Hidden on **Infinite Map** and during active gameplay. Pressing Android Back on an unlocked Cards/Challenges tab returns to **Home**.
