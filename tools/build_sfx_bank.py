#!/usr/bin/env python3
"""Rebuild `resource/audio/sfx_bank.tres` from `asset/audio/sfx/<cue>/*.wav`.

Run after adding or removing sound files:

    python3 tools/build_sfx_bank.py

The bank exists because an exported build cannot list `res://`: imported audio
lives under `.godot/imported/` with hashed names, so `DirAccess` finds nothing.
A generated resource is export-safe and keeps every cue's variants together.
"""
from __future__ import annotations

import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "asset", "audio", "sfx")
BANK_PATH = os.path.join(ROOT, "resource", "audio", "sfx_bank.tres")
SCRIPT_PATH = "res://script/common/audio/sfx_bank.gd"
AUDIO_EXTENSIONS = (".wav", ".ogg", ".mp3")


def main() -> int:
    if not os.path.isdir(SFX_DIR):
        print(f"no sound folder at {SFX_DIR}", file=sys.stderr)
        return 1

    cues: dict[str, list[str]] = {}
    for cue in sorted(os.listdir(SFX_DIR)):
        cue_dir = os.path.join(SFX_DIR, cue)
        if not os.path.isdir(cue_dir):
            continue
        files = sorted(
            name for name in os.listdir(cue_dir)
            if name.lower().endswith(AUDIO_EXTENSIONS)
        )
        if files:
            cues[cue] = [f"res://asset/audio/sfx/{cue}/{name}" for name in files]

    if not cues:
        print("no cues found", file=sys.stderr)
        return 1

    resources: list[str] = []
    ids: dict[str, str] = {}
    counter = 0
    for paths in cues.values():
        for path in paths:
            counter += 1
            resource_id = f"{counter}_sfx"
            ids[path] = resource_id
            resources.append(f'[ext_resource type="AudioStream" path="{path}" id="{resource_id}"]')

    lines = [
        f'[gd_resource type="Resource" script_class="SfxBank" load_steps={len(resources) + 1} format=3]',
        "",
        '[ext_resource type="Script" path="res://script/common/audio/sfx_bank.gd" id="1_bank"]',
    ]
    lines += resources
    lines += ["", "[resource]", 'script = ExtResource("1_bank")', "cues = {"]
    for cue, paths in cues.items():
        joined = ", ".join(f'ExtResource("{ids[path]}")' for path in paths)
        lines.append(f'\t&"{cue}": [{joined}],')
    lines += ["}", ""]

    os.makedirs(os.path.dirname(BANK_PATH), exist_ok=True)
    with open(BANK_PATH, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines))

    total = sum(len(paths) for paths in cues.values())
    print(f"wrote {BANK_PATH}: {len(cues)} cues, {total} streams")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
