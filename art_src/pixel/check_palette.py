#!/usr/bin/env python3
"""Check the retro colour rules (plan A, 2026-12-15).

Limits (opaque colours per file):
  characters, enemies, field walkers, mystic sheets: 16
  bosses (file name starts with boss_):              24
  fx strips:                                          8
  tiles, props, painted maps (field_paint):          48
No semi-transparent pixels in assets/pixel (alpha must be 0 or 255).
Painted maps may keep soft alpha only in *_glow.png.

Usage: python3 art_src/pixel/check_palette.py [--all]
  Prints failing files; --all prints every file. Exit code 1 if any fail.
"""
import os
import sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets")


def limit_for(rel):
    name = os.path.basename(rel)
    if rel.startswith("field_paint/"):
        return 48
    if rel.startswith("pixel/fx/"):
        return 8
    if rel.startswith(("pixel/tiles/", "pixel/props/")):
        return 48
    if name.startswith("boss_") or name.endswith("_bg.png"):
        return 24
    return 16


def check(path, rel):
    im = Image.open(path).convert("RGBA")
    cols = set()
    soft = 0
    for r, g, b, a in im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata():
        if a == 0:
            continue
        if a != 255:
            soft += 1
        cols.add((r, g, b))
    lim = limit_for(rel)
    errs = []
    if len(cols) > lim and not rel.endswith("_glow.png"):
        errs.append("%d colours > %d" % (len(cols), lim))
    if soft and not rel.endswith("_glow.png"):
        errs.append("%d semi-transparent px" % soft)
    return len(cols), lim, errs


def main():
    show_all = "--all" in sys.argv
    bad = 0
    total = 0
    for sub in ("pixel", "field_paint"):
        base = os.path.join(ROOT, sub)
        for dp, _, fs in os.walk(base):
            for f in sorted(fs):
                if not f.endswith(".png") or f.endswith("_walk.png"):
                    continue
                path = os.path.join(dp, f)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                n, lim, errs = check(path, rel)
                total += 1
                if errs:
                    bad += 1
                if errs or show_all:
                    print("%-4s %-48s %3d/%d %s" % ("NG" if errs else "ok", rel, n, lim, "; ".join(errs)))
    print("checked %d files, %d over the rules" % (total, bad))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
