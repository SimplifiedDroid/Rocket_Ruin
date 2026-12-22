"""Automates ArrowEscape Godot 4.8 folder structure, scene migration, and guardrails.

Run from the Godot project root (where project.godot lives) with Godot CLOSED:
    python setup_project.py
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

DIRECTORIES = [
    "assets/audio/music",
    "assets/audio/sfx",
    "assets/fonts",
    "assets/textures",
    "assets/themes",
    "data/levels",
    "src/autoload",
    "src/core",
    "src/features/arrow",
    "src/features/board",
    "src/features/game",
    "src/ui/hud",
    "src/ui/popups",
    "tools",
]

GITIGNORE_CONTENT = """# Godot 4+ caches & Android build artifacts
.godot/
android/build/

# Signing keys & exported builds
*.keystore
*.jks
*.apk
*.aab

# Python tooling cache
__pycache__/
*.pyc
"""

UNIQUE_NODE_NAMES = [
    "BoardRoot",
    "LevelLabel",
    "HeartsLabel",
    "ResultPopup",
    "StatusLabel",
    "ActionButton",
]

# Godot 4 warning levels: 0 = Ignore, 1 = Warn, 2 = Error
GDSCRIPT_WARNINGS = {
    "gdscript/warnings/untyped_declaration": "1",
    "gdscript/warnings/inferred_declaration": "1",
    "gdscript/warnings/unsafe_property_access": "1",
    "gdscript/warnings/unsafe_method_access": "1",
}

LEGACY_EMPTY_DIRS = ["scenes", "scripts", "levels"]


def create_directories(root: Path) -> None:
    for rel in DIRECTORIES:
        (root / rel).mkdir(parents=True, exist_ok=True)
    print(f"[OK] Ensured {len(DIRECTORIES)} standard project directories.")


def write_hygiene_files(root: Path) -> None:
    gdignore = root / "tools" / ".gdignore"
    if not gdignore.exists():
        gdignore.write_text("", encoding="utf-8", newline="\n")
        print("[OK] Created tools/.gdignore (excludes dev tools from Godot/APK).")
    else:
        print("[SKIP] tools/.gdignore already exists.")

    gitignore = root / ".gitignore"
    if not gitignore.exists():
        gitignore.write_text(GITIGNORE_CONTENT, encoding="utf-8", newline="\n")
        print("[OK] Created .gitignore.")
    else:
        print("[SKIP] .gitignore already exists (left untouched).")


def move_main_scene(root: Path) -> tuple[Path | None, bool]:
    old_scene = root / "scenes" / "main.tscn"
    new_scene = root / "src" / "features" / "game" / "main.tscn"
    moved = False

    if old_scene.exists() and not new_scene.exists():
        shutil.move(str(old_scene), str(new_scene))
        moved = True
        print("[OK] Moved scenes/main.tscn -> src/features/game/main.tscn")

        old_uid = root / "scenes" / "main.tscn.uid"
        new_uid = root / "src" / "features" / "game" / "main.tscn.uid"
        if old_uid.exists() and not new_uid.exists():
            shutil.move(str(old_uid), str(new_uid))
            print("[OK] Moved scenes/main.tscn.uid alongside main.tscn")
    elif new_scene.exists():
        print("[SKIP] src/features/game/main.tscn already in place.")
    else:
        print("[WARN] Neither scenes/main.tscn nor src/features/game/main.tscn was found.")
        return None, False

    if moved:
        uid_cache = root / ".godot" / "uid_cache.bin"
        if uid_cache.exists():
            uid_cache.unlink()
            print("[OK] Cleared .godot/uid_cache.bin so Godot cleanly re-indexes moved UIDs.")

    return new_scene, moved


def enable_unique_names(scene_path: Path) -> None:
    lines = scene_path.read_text(encoding="utf-8").splitlines()
    node_header_re = re.compile(r'^\[node\s+name="([^"]+)"')
    target_set = set(UNIQUE_NODE_NAMES)
    found: set[str] = set()

    out: list[str] = []
    i = 0
    while i < len(lines):
        line = lines[i]
        match = node_header_re.match(line)
        if not match or match.group(1) not in target_set:
            out.append(line)
            i += 1
            continue

        node_name = match.group(1)
        found.add(node_name)

        # Collect the entire [node ...] block until the next section header
        block = [line]
        i += 1
        while i < len(lines) and not lines[i].startswith("["):
            block.append(lines[i])
            i += 1

        has_unique = False
        for idx in range(1, len(block)):
            if block[idx].strip().startswith("unique_name_in_owner"):
                block[idx] = "unique_name_in_owner = true"
                has_unique = True
                break

        if not has_unique:
            block.insert(1, "unique_name_in_owner = true")

        out.extend(block)

    scene_path.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(f"[OK] Enabled unique_name_in_owner on {len(found)}/{len(UNIQUE_NODE_NAMES)} nodes in main.tscn.")

    missing = [name for name in UNIQUE_NODE_NAMES if name not in found]
    if missing:
        print(f"[WARN] Nodes not found in main.tscn (check spelling): {', '.join(missing)}")


def update_project_godot(root: Path) -> None:
    proj_file = root / "project.godot"
    content = proj_file.read_text(encoding="utf-8")

    # 1. Update direct path reference to main.tscn if present
    updated_path = content.replace(
        "res://scenes/main.tscn",
        "res://src/features/game/main.tscn",
    )
    if updated_path != content:
        content = updated_path
        print("[OK] Updated main_scene path inside project.godot.")

    # 2. Inject/update GDScript static-typing warnings under [debug]
    lines = content.splitlines()
    debug_start: int | None = None
    debug_end = len(lines)

    for idx, line in enumerate(lines):
        stripped = line.strip()
        if stripped == "[debug]":
            debug_start = idx
        elif debug_start is not None and stripped.startswith("[") and stripped.endswith("]"):
            debug_end = idx
            break

    if debug_start is None:
        if lines and lines[-1].strip() != "":
            lines.append("")
        lines.append("[debug]")
        lines.append("")
        for key, val in GDSCRIPT_WARNINGS.items():
            lines.append(f"{key}={val}")
    else:
        section = lines[debug_start + 1 : debug_end]
        remaining = dict(GDSCRIPT_WARNINGS)

        for idx, line in enumerate(section):
            for key in list(remaining.keys()):
                if re.match(rf"^\s*{re.escape(key)}\s*=", line):
                    section[idx] = f"{key}={remaining.pop(key)}"
                    break

        if remaining:
            # Insert before trailing blank lines of [debug]
            insert_at = len(section)
            while insert_at > 0 and section[insert_at - 1].strip() == "":
                insert_at -= 1
            for key, val in remaining.items():
                section.insert(insert_at, f"{key}={val}")
                insert_at += 1

        lines = lines[: debug_start + 1] + section + lines[debug_end:]

    proj_file.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print("[OK] Enabled GDScript strict typing & unsafe-access warnings in project.godot.")


def cleanup_legacy_dirs(root: Path) -> None:
    for rel in LEGACY_EMPTY_DIRS:
        folder = root / rel
        if not folder.exists() or not folder.is_dir():
            continue
        if any(folder.iterdir()):
            print(f"[SKIP] Legacy folder '{rel}/' is not empty; left untouched.")
        else:
            folder.rmdir()
            print(f"[OK] Removed empty legacy folder '{rel}/'.")


def main() -> int:
    root = Path.cwd()
    if not (root / "project.godot").exists():
        print("[ERROR] project.godot not found in current directory.")
        print("        cd into your ArrowEscape project root and run this script again.")
        return 1

    print(f"Setting up Godot project at: {root}\n")
    create_directories(root)
    write_hygiene_files(root)
    scene_path, _ = move_main_scene(root)
    if scene_path is not None:
        enable_unique_names(scene_path)
    update_project_godot(root)
    cleanup_legacy_dirs(root)

    print("\nDone! Reopen ArrowEscape in Godot 4.8 and press F5 to verify.")
    print("Tip: Move setup_project.py into tools/ or delete it once verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())