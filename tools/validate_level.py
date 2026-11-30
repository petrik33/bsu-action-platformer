#!/usr/bin/env python3
"""Mechanical sanity checks for LDtk platformer levels.

The agent cannot playtest, so it must prove a level is *structurally* playable before claiming
success: the exit is reachable from the spawn with the game's actual jump metrics, the outer
shell is sealed (nothing can fall into the void), nothing is buried in rock, and entity counts
match the difficulty budget.

Usage:
    python tools/validate_level.py                       # all levels in source/levels/project.ldtk
    python tools/validate_level.py --level level_01 --ascii
    python tools/validate_level.py --json                # machine-readable report

Exit code 1 on errors, 0 otherwise (warnings do not fail the run).

Numbers come from script/hero.gd: jump_speed 350, gravity 900, max_speed 400, double jump.
Update the constants below if those change.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import deque
from pathlib import Path

# --- game metrics (script/hero.gd) ------------------------------------------------------------
TILE = 16
JUMP_SPEED = 350.0
GRAVITY = 900.0
RUN_SPEED = 400.0

AIR_TIME = 2 * JUMP_SPEED / GRAVITY
JUMP_HEIGHT = JUMP_SPEED**2 / (2 * GRAVITY)
FLAT_REACH = RUN_SPEED * AIR_TIME / TILE          # ~19.4 tiles at full speed
UP_REACH = 3                                       # climbable in one jump
DROP_REACH = 14                                    # how far a fall may go

ENEMY_BUDGET = {1: 3, 2: 5, 3: 7, 4: 9, 5: 12}
MIN_LEVEL_TILES = (40, 20)
MAX_LEVEL_TILES = (400, 120)
SOLID = 1


class Report:
    def __init__(self, level: str) -> None:
        self.level = level
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, msg: str) -> None:
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)

    def as_dict(self) -> dict:
        return {"level": self.level, "errors": self.errors, "warnings": self.warnings}


def load_project(path: Path) -> dict:
    with path.open(encoding="utf-8") as fh:
        return json.load(fh)


def decode_fields(instances: list[dict]) -> dict:
    return {f["__identifier"]: f.get("__value") for f in instances}


def layer_of(level: dict, kind: str) -> list[dict]:
    return [li for li in level.get("layerInstances", []) if li.get("__type") == kind]


class Grid:
    def __init__(self, width: int, height: int, csv: list[int]) -> None:
        self.w = width
        self.h = height
        self.cells = [csv[y * width : (y + 1) * width] for y in range(height)]

    def solid(self, x: int, y: int) -> bool:
        if x < 0 or y < 0 or x >= self.w or y >= self.h:
            return True          # outside the level counts as wall
        return self.cells[y][x] == SOLID

    def standable(self, x: int, y: int) -> bool:
        if self.solid(x, y):
            return False
        return y + 1 >= self.h or self.solid(x, y + 1)

    def headroom(self, x: int, y: int, needed: int = 3) -> bool:
        return all(not self.solid(x, y - i) for i in range(1, needed + 1))


def reachable(grid: Grid, start: tuple[int, int]) -> set[tuple[int, int]]:
    """BFS over standing positions using the measured single-jump arc."""
    seen: set[tuple[int, int]] = {start}
    queue: deque[tuple[int, int]] = deque([(start[0], start[1])])
    max_dx = int(FLAT_REACH)

    while queue:
        x, y = queue.popleft()
        for dx in range(-max_dx, max_dx + 1):
            if dx == 0:
                continue
            for dy in range(-UP_REACH, DROP_REACH + 1):
                tx, ty = x + dx, y + dy
                if not (0 <= tx < grid.w and 0 <= ty < grid.h):
                    continue
                if not grid.standable(tx, ty):
                    continue
                if not _arc_clear(grid, x, y, tx, ty):
                    continue
                key = (tx, ty)
                if key in seen:
                    continue
                seen.add(key)
                queue.append((tx, ty))
    return seen


def _sample_arc(x0: int, y0: int, x1: int, y1: int) -> list[tuple[int, int]]:
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    return [
        (round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps))
        for i in range(steps + 1)
    ]


def _arc_clear(grid: Grid, x0: int, y0: int, x1: int, y1: int) -> bool:
    for (x, y) in _sample_arc(x0, y0, x1, y1):
        if grid.solid(x, y):
            return False
        if (x, y) != (x1, y1) and grid.solid(x, y - 1):
            return False
    return True


def shell_openings(grid: Grid) -> list[tuple[int, int]]:
    """Cells on the outer ring that are not solid: each one is a hole into the void."""
    holes: list[tuple[int, int]] = []
    for x in range(grid.w):
        if not grid.solid(x, 0):
            holes.append((x, 0))
        if not grid.solid(x, grid.h - 1):
            holes.append((x, grid.h - 1))
    for y in range(1, grid.h - 1):
        if not grid.solid(0, y):
            holes.append((0, y))
        if not grid.solid(grid.w - 1, y):
            holes.append((grid.w - 1, y))
    return holes


def check_level(level: dict) -> Report:
    report = Report(level["identifier"])
    int_layers = layer_of(level, "IntGrid")
    if not int_layers:
        report.error("no IntGrid layer")
        return report
    li = int_layers[0]
    csv = [int(v) for v in li.get("intGridCsv", [])]
    unknown = sorted({v for v in csv if v not in (0, SOLID)})
    if unknown:
        report.error(f"IntGrid has unsupported values {unknown}; only 1 = solid is defined")
        return report
    grid = Grid(int(li["__cWid"]), int(li["__cHei"]), csv)

    fields = decode_fields(level.get("fieldInstances", []))
    difficulty = min(max(int(fields.get("difficulty", 1) or 1), 1), 5)

    entities: list[dict] = []
    for layer in layer_of(level, "Entities"):
        entities.extend(layer.get("entityInstances", []))

    def by_kind(kind: str) -> list[dict]:
        return [e for e in entities if e.get("__identifier") == kind]

    spawns, exits, enemies = by_kind("PlayerSpawn"), by_kind("Exit"), by_kind("Enemy")
    if len(spawns) != 1:
        report.error(f"expected exactly 1 PlayerSpawn, found {len(spawns)}")
    if len(exits) != 1:
        report.error(f"expected exactly 1 Exit, found {len(exits)}")
    budget = ENEMY_BUDGET[difficulty]
    if len(enemies) > budget:
        report.warn(f"{len(enemies)} enemies for difficulty {difficulty} (budget {budget})")

    allowed = {"PlayerSpawn", "Exit", "Enemy"}
    for entity in entities:
        kind = entity.get("__identifier")
        gx, gy = entity.get("__grid", [0, 0])
        if kind not in allowed:
            report.warn(f"entity '{kind}' is not part of the schema and is ignored by the importer")
        if grid.solid(gx, gy):
            report.error(f"{kind} at ({gx}, {gy}) is embedded in solid tiles")

    tw, th = level["pxWid"] // TILE, level["pxHei"] // TILE
    if tw < MIN_LEVEL_TILES[0] or th < MIN_LEVEL_TILES[1]:
        report.warn(f"level is {tw}x{th} tiles (smaller than {MIN_LEVEL_TILES[0]}x{MIN_LEVEL_TILES[1]})")
    if tw > MAX_LEVEL_TILES[0] or th > MAX_LEVEL_TILES[1]:
        report.warn(f"level is {tw}x{th} tiles (larger than {MAX_LEVEL_TILES[0]}x{MAX_LEVEL_TILES[1]})")

    holes = shell_openings(grid)
    if holes:
        preview = ", ".join(f"({x}, {y})" for x, y in holes[:6])
        more = "" if len(holes) <= 6 else f" and {len(holes) - 6} more"
        report.error(f"{len(holes)} opening(s) in the outer shell: {preview}{more}")

    if not spawns or not exits:
        return report

    sx, sy = spawns[0]["__grid"]
    ex, ey = exits[0]["__grid"]
    start = (sx, sy)
    if not grid.standable(sx, sy):
        for drop in range(1, DROP_REACH + 1):
            if grid.standable(sx, sy + drop):
                start = (sx, sy + drop)
                break
        else:
            report.error(f"spawn at ({sx}, {sy}) has no ground within {DROP_REACH} tiles")
            return report
    if not grid.headroom(start[0], start[1]):
        report.warn(f"spawn at {start} has less than 3 tiles of headroom")

    seen = reachable(grid, start)
    exit_cell = (ex, ey)
    if exit_cell not in seen:
        for drop in range(1, 4):
            if (ex, ey + drop) in seen:
                exit_cell = (ex, ey + drop)
                break
    if exit_cell not in seen:
        report.error(f"exit at ({ex}, {ey}) is NOT reachable from spawn at {start}")

    return report


def render_ascii(level: dict) -> str:
    li = layer_of(level, "IntGrid")[0]
    g = Grid(int(li["__cWid"]), int(li["__cHei"]), [int(v) for v in li.get("intGridCsv", [])])
    ents = {}
    for layer in layer_of(level, "Entities"):
        for e in layer.get("entityInstances", []):
            gx, gy = e["__grid"]
            ents[(gx, gy)] = {"PlayerSpawn": "@", "Exit": "X", "Enemy": "E"}.get(e["__identifier"], "?")
    rows = []
    for y in range(g.h):
        row = []
        for x in range(g.w):
            if (x, y) in ents:
                row.append(ents[(x, y)])
            else:
                row.append("#" if g.cells[y][x] == SOLID else ".")
        rows.append("".join(row).rstrip())
    return "\n".join(rows)


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", nargs="?", default=str(root / "source/levels/project.ldtk"))
    parser.add_argument("--level", help="only validate this level identifier")
    parser.add_argument("--ascii", action="store_true", help="print the collision grid")
    parser.add_argument("--json", action="store_true", help="machine-readable output")
    args = parser.parse_args()

    data = load_project(Path(args.project))
    levels = data.get("levels", [])
    if args.level:
        levels = [lv for lv in levels if lv["identifier"] == args.level]
        if not levels:
            print(f"no level named {args.level}", file=sys.stderr)
            return 2

    reports = [check_level(lv) for lv in levels]
    if args.json:
        print(json.dumps([r.as_dict() for r in reports], indent=2))
    else:
        for report in reports:
            status = "FAIL" if report.errors else ("warn" if report.warnings else "ok")
            print(f"[{status}] {report.level}")
            for err in report.errors:
                print(f"  ERROR  {err}")
            for warn in report.warnings:
                print(f"  warn   {warn}")
            if args.ascii:
                level = next(lv for lv in levels if lv["identifier"] == report.level)
                print(render_ascii(level))

    return 1 if any(r.errors for r in reports) else 0


if __name__ == "__main__":
    sys.exit(main())
