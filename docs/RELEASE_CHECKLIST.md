# Rocket Ruin — Play Store Release Checklist

> **Package ID:** `com.aryabytes.rocketruin` *(locked — never modify)*  
> **Engine:** Godot 4.8 (`arm64-v8a` Android Gradle `.aab`)  
> **Host Shell:** Windows PowerShell 5.1 *(never chain commands with `&&`)*

---

## 1. Automated Pre-Release Verification (PowerShell 5.1)

Run every command from `E:\Projects\ArrowEscape\arrow-escape`:

```powershell
godot --headless --import --path .
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

godot --headless --quit --path .
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

godot --headless --path . --script tools/run_tests.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
```

Optional focused suites:

```powershell
godot --headless --path . --script tools/run_algo_tests.gd
godot --headless --path . --script tools/run_goal3_tests.gd
```

Check `src/core/` purity (zero `Node`, `SceneTree`, `Input`, `DisplayServer`, or audio references) and repository hygiene:

```powershell
Test-Path "tools\.gdignore"
git status -s
git diff --stat
```

---

## 2. Manual Android & Desktop QA Checks

- **Home & Navigation:**
  - Verify Home boots cleanly onto `#0D192B` matching the boot splash with **Infinite**, **Levels**, **Shapes (10×10)**, **Grids**, and the top-right **Settings** gear button.
  - Open **Settings**, toggle **Sound** and **Vibration**, verify dynamic version footer (`Rocket Ruin v...`), close via **Close** and Android **Back**.
- **Audio & Heart-Loss-Only Vibration:**
  - Confirm valid escapes play pitch-ramping audio with **zero** vibration.
  - Confirm blocked taps deduct 1 heart, flash red, play thud SFX, and vibrate **only** when **Vibration** is enabled.
  - Confirm muting **Sound** in Settings silences all SFX immediately without restart.
- **Modes & Large-Board Ergonomics (`16×16`–`64×64`):**
  - Open **Levels**, replay an earlier unlocked level, and confirm `highest_level_reached` does not regress.
  - Open **Shapes (10×10)** and verify Void = Open Air cross-lobe blocking and `Cleared ×N` badges.
  - Open **Grids**, test presets (`9×9`–`64×64`) and invalid/valid **Custom** (`5–64`) inputs.
  - On `32×32` / `64×64`, verify non-blocking `"Generating..."` overlay, Android Back cancellation mid-generation, pinch-to-zoom, single-finger drag-to-pan, `%ResetViewButton`, and zero accidental heart loss during pinch/drag.
- **Safe Area & Lifecycle:**
  - Check top notch/cutout clearance and bottom Android 15/16 gesture-bar clearance on physical portrait phones.
  - Pause/background the app mid-session and confirm `SaveManager` flushes cleanly without data loss.

---

## 3. AAB Export & Play Console Gate

- Confirm `tools/.gdignore` is intact so `tools/` test scripts stay excluded from `.aab` bundles.
- Confirm `export_credentials.cfg`, `E:\Keys\`, `*.keystore`, and `builds/` are **never** staged or committed to Git.
- Verify `version/code` and `version/name` in `export_presets.cfg` and `application/config/version` in `project.godot` match the target release before exporting the signed `.aab` in Godot.
- Review Google Play Console Pre-launch Report for zero crashes/ANRs and verify Data Safety remains accurate (`v1.x` offline, zero tracking SDKs).
