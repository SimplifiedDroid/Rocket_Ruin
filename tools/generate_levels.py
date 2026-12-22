# Offline reverse-placement level generator for ArrowEscape.
# Generates verified solvable levels into data/levels/level_001.json ... level_020.json.

from __future__ import annotations

import json
import random
from pathlib import Path

DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]


def escape_ray(head: tuple[int, int], d: tuple[int, int], w: int, h: int) -> set[tuple[int, int]]:
    ray: set[tuple[int, int]] = set()
    x, y = head[0] + d[0], head[1] + d[1]
    while 0 <= x < w and 0 <= y < h:
        ray.add((x, y))
        x += d[0]
        y += d[1]
    return ray


def build_candidate(
    w: int, h: int, occupied: set[tuple[int, int]], max_len: int, rng: random.Random
) -> tuple[list[tuple[int, int]], tuple[int, int], set[tuple[int, int]]] | None:
    head = (rng.randrange(w), rng.randrange(h))
    if head in occupied:
        return None

    d = rng.choice(DIRS)
    ray = escape_ray(head, d, w, h)
    if ray & occupied:
        return None

    neck = (head[0] - d[0], head[1] - d[1])
    if not (0 <= neck[0] < w and 0 <= neck[1] < h) or neck in occupied:
        return None

    walk = [head, neck]
    target_len = rng.randint(2, max_len)
    for _ in range(target_len - 2):
        curr = walk[-1]
        prev = walk[-2]
        blocked = occupied | ray | set(walk)

        options = [
            (curr[0] + ox, curr[1] + oy)
            for ox, oy in DIRS
            if 0 <= curr[0] + ox < w
            and 0 <= curr[1] + oy < h
            and (curr[0] + ox, curr[1] + oy) not in blocked
        ]
        if not options:
            break

        straight = (curr[0] + (curr[0] - prev[0]), curr[1] + (curr[1] - prev[1]))
        if straight in options and rng.random() < 0.55:
            nxt = straight
        else:
            nxt = rng.choice(options)
        walk.append(nxt)

    walk.reverse()
    return walk, d, ray


def verify_solvable(w: int, h: int, arrows: list[dict]) -> tuple[bool, int]:
    remaining = list(arrows)
    occ = {tuple(c) for a in remaining for c in a["cells"]}
    initial_free = 0
    first_pass = True

    while remaining:
        removable = []
        for a in remaining:
            head = tuple(a["cells"][-1])
            d = tuple(a["dir"])
            if not (escape_ray(head, d, w, h) & occ):
                removable.append(a)
        if first_pass:
            initial_free = len(removable)
            first_pass = False
        if not removable:
            return False, initial_free
        for a in removable:
            remaining.remove(a)
            for c in a["cells"]:
                occ.discard(tuple(c))
    return True, initial_free


def generate_level(level_num: int, w: int, h: int, max_len: int, seed: int) -> dict:
    rng = random.Random(seed)
    occupied: set[tuple[int, int]] = set()
    existing_rays: list[set[tuple[int, int]]] = []
    arrows: list[dict] = []

    target_fill = int(w * h * 0.78)
    stall = 0

    while len(occupied) < target_fill and stall < 60:
        best = None
        best_score = -1

        for _ in range(25):
            cand = build_candidate(w, h, occupied, max_len, rng)
            if cand is None:
                continue
            cells, d, ray = cand
            cell_set = set(cells)
            block_score = sum(1 for r in existing_rays if cell_set & r)
            score = block_score * 3 + len(cells)
            if score > best_score:
                best_score = score
                best = (cells, d, ray)

        if best is None:
            stall += 1
            continue

        stall = 0
        cells, d, ray = best
        arrows.append({
            "id": len(arrows),
            "dir": [d[0], d[1]],
            "cells": [[x, y] for x, y in cells],
        })
        occupied.update(cells)
        existing_rays.append(ray)

    ok, free_start = verify_solvable(w, h, arrows)
    if not ok:
        raise RuntimeError(f"Level {level_num} failed solvability check")

    print(
        f"  Level {level_num:03d} | {w}x{h} | arrows={len(arrows):2d} "
        f"| fill={len(occupied):2d}/{w * h:2d} | open_at_start={free_start}"
    )
    return {
        "level": level_num,
        "width": w,
        "height": h,
        "hearts": 3,
        "arrows": arrows,
    }


def generate_all(project_root: Path, count: int = 20) -> None:
    out_dir = project_root / "data" / "levels"
    out_dir.mkdir(parents=True, exist_ok=True)

    for lvl in range(1, count + 1):
        if lvl <= 3:
            w, h, max_len = 5, 5, 3
        elif lvl <= 8:
            w, h, max_len = 6, 6, 4
        elif lvl <= 14:
            w, h, max_len = 7, 7, 5
        else:
            w, h, max_len = 8, 8, 6

        data = generate_level(lvl, w, h, max_len, seed=1000 + lvl)
        (out_dir / f"level_{lvl:03d}.json").write_text(
            json.dumps(data, indent=2) + "\n", encoding="utf-8", newline="\n"
        )


def main() -> None:
    project_root = Path(__file__).resolve().parent.parent
    generate_all(project_root, count=20)


if __name__ == "__main__":
    main()
