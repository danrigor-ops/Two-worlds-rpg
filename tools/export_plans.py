#!/usr/bin/env python3
"""Draws a plain floor plan of every map, to attach to the painted-map prompts.

    python3 tools/export_plans.py      writes docs/art/plans/plan_<MAP>.png

Things the game moves or removes during play (crates, levers, gates, mist and so on) are left out,
because the game draws those on top of the painting. Black bands fill the picture out to a shape
Gemini can make; tools/import_art.py cuts them off again.
"""
import json
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
T = 32
MOVING = {"goods_crate", "lever", "lever_on", "gate", "archive_gate", "gate_open", "silent_stone", "mist", "shadow_tree",
          "dead_vine", "lantern_dark", "lantern_lit", "silence_wall", "nest", "coins", "blossom", "mirror_shown"}


def grid(mp, tiles):
    rows = [[mp["legend"][c] for c in row] for row in mp["rows"]]
    ground = Counter(t for r in rows for t in r if not tiles[t]["solid"] and t not in MOVING | {"door", "exit", "pit", "veil"})
    h, w = len(rows), len(rows[0])
    out = [r[:] for r in rows]
    for y in range(h):
        for x in range(w):
            if rows[y][x] == "mirror_false":      # the puzzle is that they look the same
                out[y][x] = "mirror"
            elif rows[y][x] in MOVING:
                near = Counter(rows[j][i] for j in range(max(0, y - 2), min(h, y + 3)) for i in range(max(0, x - 2), min(w, x + 3))
                               if rows[j][i] in ground)
                out[y][x] = (near or ground).most_common(1)[0][0]
    return out


def draw(mp, tiles, shape):
    g = grid(mp, tiles)
    w, h = mp["width"] * T, mp["height"] * T
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y, row in enumerate(g):
        for x, name in enumerate(row):
            t, a, b = tiles[name], x * T, y * T
            d.rectangle((a, b, a + T - 1, b + T - 1), fill=t["color"])
            if t["pattern"] == "tree":
                d.rectangle((a, b, a + T - 1, b + T - 1), fill=t["accent"])
                d.ellipse((a + 2, b + 2, a + T - 3, b + T - 3), fill=t["color"])
            elif t["pattern"] == "thatch":      # roofs: lines along the straw
                for i in range(4, T, 8):
                    d.line((a, b + i, a + T - 1, b + i), fill=t["accent"], width=2)
            elif t["pattern"] == "canopy":      # one mass of leaves
                d.arc((a + 4, b + 8, a + T - 5, b + T + 4), 180, 360, fill=t["accent"], width=3)
            elif t["pattern"] in ("bark", "great_root"):
                for i in (8, 20):
                    d.line((a + i, b, a + i, b + T - 1), fill=t["accent"], width=3)
            elif t["pattern"] == "awning":
                for i in (0, 16):
                    d.rectangle((a + i, b, a + i + 7, b + T - 1), fill=t["accent"])
            elif name in ("door", "house_door"):
                d.rectangle((a + 6, b + 3, a + T - 7, b + T - 1), fill=t["accent"])
            elif t["solid"] and t["pattern"] != "water":
                d.rectangle((a + 5, b + 5, a + T - 6, b + T - 6), outline=t["accent"], width=3)
    a, b = (int(v) for v in shape.split(":"))
    W, H = max(w, round(h * a / b)), max(h, round(w * b / a))
    out = Image.new("RGB", (W, H))
    out.paste(img, ((W - w) // 2, (H - h) // 2))
    return out


def main():
    tiles = json.loads((ROOT / "content/tiles.json").read_text())["tiles"]
    out = ROOT / "docs/art/plans"
    out.mkdir(parents=True, exist_ok=True)
    maps = [p for p in json.loads((ROOT / "docs/art/prompts.json").read_text())["prompts"] if p["id"].startswith("map_")]
    for p in maps:
        mid = p["id"][4:]
        mp = json.loads((ROOT / f"content/maps/{mid}.json").read_text())
        draw(mp, tiles, p["canvas"]).quantize(64).save(out / f"plan_{mid}.png")
    print(len(maps), "floor plans")


if __name__ == "__main__":
    main()
