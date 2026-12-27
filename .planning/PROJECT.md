# Rocket Ruin — Project Context

## Overview
- **Title:** Rocket Ruin *(rebranded from `ArrowEscape` prototype; `ADR-001`)*
- **Tagline:** Puzzle Escape — Clear the path. Launch the ruins.
- **Package ID:** `com.aryabytes.rocketruin` *(locked on Google Play — never modify)*
- **Repository:** `https://github.com/SimplifiedDroid/Rocket_Ruin`
- **Platform:** Android (`arm64-v8a`, Gradle `.aab` primary target) + Windows desktop preview (`F5`)
- **Engine & Language:** Godot 4.8 (`GL Compatibility`), strictly typed GDScript 2.0 (tabs, typed collections, zero warnings) + Python 3.10 legacy offline tooling in `tools/`

## Core Concept & Non-Negotiables
Rocket Ruin is a relaxing, single-board portrait directional grid-escape puzzle:
- Multi-cell orthogonally connected pieces (`ArrowData`) each occupy 2+ cells with a cardinal escape direction (`cells[-1]` is the head).
- Tapping an unobstructed piece immediately removes it from `BoardState` occupancy and animates a smooth path-following escape launch; blocked taps bump red, trigger haptic/audio feedback, and deduct 1 of 3 hearts (`0` hearts triggers an instant, zero-penalty Retry).
- No countdown timers, no energy gates, and no forced ads or tracking SDKs in `v1.x` (`ADR-012`).
- Strict 4-layer architecture (`ADR-006`):
  1. `src/core/` — Pure `RefCounted` logic (zero `Node`, `SceneTree`, `Input`, `DisplayServer`, or audio dependencies).
  2. `src/autoload/` — Thin platform/IO singletons (`SaveManager`, `AudioManager`).
  3. `src/features/` — Scenes, rendering, tweens, HUD, and input wiring (`main.tscn` under `src/features/game/`).
  4. `tools/` — Headless test runner (`tools/run_tests.gd`) and legacy scripts isolated via `tools/.gdignore`.

## Completed Baseline (`v1.0.0` + Sub-Phases 2.1–2.2)
- Core playable loop, 3-heart retry flow, launcher icons, and `#0D192B` boot splash (`v1.0.0`).
- **Sub-Phase 2.1:** `SaveManager` (`ConfigFile` at `user://save.cfg`), `GameState` machine, dynamic `DisplayServer.get_display_safe_area()` HUD/board layout, Android Back (`%QuitPopup`), and `tools/run_tests.gd`.
- **Sub-Phase 2.2:** `BoardState.get_hint_arrow_id()`, `ArrowView` pulsing/reduced-motion hint highlight, `%BottomBar` (`%RestartButton`, `%HintButton`), multi-touch & emulated-mouse guard (`_active_touch_index`), and `TAP_TOLERANCE_CELLS = 0.65`.

## Strategic Direction (`ADR-014`)
Remaining Phase 2 work transitions Rocket Ruin from finite pre-generated JSON levels (`ADR-007`) to a deterministic runtime procedural level generator (`src/core/level_generator.gd`, capped at `9×9`, `ADR-014`) powering infinite/paginated Level Select progression before `v1.1.0` Google Play Production submission.
