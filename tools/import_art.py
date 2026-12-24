#!/usr/bin/env python3
"""Turns the big pictures from Gemini (art_raw/) into the small files the game loads (assets/).

    python3 tools/import_art.py                 every picture in art_raw/
    python3 tools/import_art.py char_reno       only these
    python3 tools/import_art.py --preview x.png also save an enlarged sheet of the results

Needs Python 3 and Pillow (pip install pillow). Pictures may have a real transparent background or one
flat colour, such as magenta. File names and sheet order come from docs/art/prompts.json.
Fixes for single pictures go in art_raw/fixes.json, for example:
    {"char_reno": {"swap_sides": true}, "char_bobo": {"mirror": "left"}, "enemy_leafling": {"flip": true}}
swap_sides: Gemini drew the left and right views the wrong way round.
mirror: use only this side view ("left" or "right") and mirror it for the other.
flip: the picture faces the wrong way.
head: where the middle of the face is in a dialogue picture, from 0 (left) to 1, for the small portrait. Or three
    numbers: that, the top of the square as a part of the height, and its size as a part of the height.
scale: how much of the frame an object fills, from 0 to 1. For small things lying on the ground.
Tile sheets take four more, by tile name:
crop: the part of the cell to use, as left, top, right, bottom from 0 to 1. For objects drawn with ground around them.
blend: melt the edges into each other, so a tile repeats without a grid. For open ground and water.
even: take out slow light and dark patches, which show up as spots or stripes when a tile repeats.
skip: leave this tile out, so the game keeps its own.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
RAW, OUT = ROOT / "art_raw", ROOT / "assets"

FRAME = (32, 40)          # one map frame; feet stand at FEET_Y
FEET_Y = 38
BATTLE, BOSS = 96, 160
# Too big for a character frame. The small picture is still made, for when this one is missing.
BIG_PROPS = {"lorry": (96, 80), "veil_boat": (96, 96), "paper_barge": (80, 80)}
BUST, HEAD = (192, 160), 64
SCREEN = (480, 270)
TILE = ICON = 16
HEAD_BACK = (36, 80, 106)      # as in the UI kit portraits
WORD = (160, 40)
KIT_BUSTS = {"reno", "lumi", "nenek"}      # these came with the UI kit


class ArtError(Exception):
    pass


def cut_out(img):
    """Returns RGBA with the background removed."""
    img = img.convert("RGBA")
    if img.getchannel("A").getextrema()[0] < 32:
        return img
    w, h = img.size
    rgb = img.convert("RGB")
    edge = [rgb.getpixel((x, y)) for x in range(0, w, max(1, w // 64)) for y in (0, h - 1)]
    edge += [rgb.getpixel((x, y)) for y in range(0, h, max(1, h // 64)) for x in (0, w - 1)]
    back = tuple(sorted(c[i] for c in edge)[len(edge) // 2] for i in range(3))
    far = [c for c in edge if max(abs(a - b) for a, b in zip(c, back)) > 48]
    if len(far) > len(edge) * 0.25:
        raise ArtError("the background is neither transparent nor one flat colour (a drawn checkerboard looks like this)")
    diff = ImageChops.difference(rgb, Image.new("RGB", img.size, back))
    r, g, b = diff.split()
    near = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 255 if v <= 70 else 0)
    if back[0] > 180 and back[2] > 180 and back[1] < 90:
        hole = near           # magenta is never part of the art, so clear it inside shapes too
    else:                     # any other colour: clear only what touches the edge
        hole = ImageOps.expand(near, 1, 255)
        ImageDraw.floodfill(hole, (0, 0), 128)
        hole = hole.crop((1, 1, w + 1, h + 1)).point(lambda v: 255 if v == 128 else 0)
    img.putalpha(ImageOps.invert(hole))
    return img


def box(img):
    return img.getchannel("A").point(lambda v: 255 if v > 96 else 0).getbbox()


def trimmed(img, what="picture"):
    b = box(img)
    if not b:
        raise ArtError(f"{what} is empty")
    return img.crop(b)


def flatten(rgb, colours):
    """Cuts a small picture to a few colours, without losing small bright spots such as eyes and buckles."""
    return rgb.quantize(colours, method=Image.Quantize.MAXCOVERAGE, kmeans=8, dither=Image.Dither.NONE).convert("RGB")


def shrink(img, size, colours=32, outline=False):
    """Area-averaged resize with hard edges and a small palette, so it reads as pixel art."""
    size = (max(1, round(size[0])), max(1, round(size[1])))
    small = img.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")
    alpha = small.getchannel("A").point(lambda v: 255 if v >= 110 else 0)
    rgb = small.convert("RGB")
    if colours:
        rgb = flatten(rgb, colours)
    rgb.putalpha(alpha)
    clean = Image.new("RGBA", size, (0, 0, 0, 0))
    clean.paste(rgb, (0, 0), alpha)
    if not outline:
        return clean
    big = Image.new("RGBA", (size[0] + 2, size[1] + 2), (0, 0, 0, 0))
    mask = Image.new("L", big.size, 0)
    for d in ((0, 1), (2, 1), (1, 0), (1, 2)):
        mask.paste(255, d, alpha)
    big.paste((26, 20, 32, 255), (0, 0), mask)
    big.paste(clean, (1, 1), alpha)
    return big


def fit(img, w, h, **kw):
    pad = 2 if kw.get("outline") else 0
    k = min((w - pad) / img.width, (h - pad) / img.height)
    return shrink(img, (img.width * k, img.height * k), **kw)


def lift(img, by=1.18):
    """Brightens a picture that shrinks a lot: thin dark outlines blend into it and make it murky."""
    alpha = img.getchannel("A")
    rgb = ImageEnhance.Color(img.convert("RGB").point([round(255 * (v / 255) ** (1 / by)) for v in range(256)] * 3)).enhance(1.12)
    rgb.putalpha(alpha)
    return rgb


def stand(img, canvas, feet):
    out = Image.new("RGBA", canvas, (0, 0, 0, 0))
    out.paste(img, ((canvas[0] - img.width) // 2, feet - img.height), img)
    return out


def cells(img, cols, rows):
    w, h = img.width / cols, img.height / rows
    return [img.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h))) for r in range(rows) for c in range(cols)]


def cover(img, size):
    return ImageOps.fit(img.convert("RGB"), size, Image.Resampling.BOX)


def unframed(img):
    """Takes a symbol out of the framed navy box Gemini sometimes draws round it."""
    a = img.getchannel("A").point(lambda v: 255 if v > 200 else 0)
    if a.histogram()[255] < 0.85 * img.width * img.height:
        return img                        # no box, just the symbol
    x, y = round(img.width * 0.14), round(img.height * 0.14)
    inner = img.crop((x, y, img.width - x, img.height - y)).convert("RGB")
    back = inner.getpixel((2, 2))
    r, g, b = ImageChops.difference(inner, Image.new("RGB", inner.size, back)).split()
    diff = ImageChops.lighter(ImageChops.lighter(r, g), b)
    inner.putalpha(diff.point(lambda v: 0 if v < 28 else min(255, (v - 28) * 5)))
    return trimmed(inner)


def evened(img):
    """The same brightness all over: the fine detail, on the picture's average colour."""
    slow = img.filter(ImageFilter.GaussianBlur(img.width / 5))
    mean = img.resize((1, 1), Image.Resampling.BOX).getpixel((0, 0))
    detail = ImageChops.subtract(img, slow, scale=1, offset=128)
    return ImageChops.add(detail, Image.new("RGB", img.size, mean), scale=1, offset=-128)


def seamless(img, by=0.2):
    """Fades the right and bottom edges into the left and top ones, so copies join without a line."""
    for turn in (Image.Transpose.TRANSPOSE, Image.Transpose.TRANSPOSE):     # across, then down
        n = round(img.width * by)
        keep = img.width - n
        out = img.crop((0, 0, keep, img.height))
        fade = Image.linear_gradient("L").transpose(Image.Transpose.ROTATE_90).resize((n, img.height))
        out.paste(Image.composite(img.crop((0, 0, n, img.height)), img.crop((keep, 0, img.width, img.height)), fade), (0, 0))
        img = out.transpose(turn)
    return img


def frames(views, scale=1):
    """Four views (down, left, right, up) at one shared scale, in a row."""
    k = min((FRAME[0] - 2) / max(v.width for v in views), (FEET_Y - 2) / max(v.height for v in views)) * scale
    sheet = Image.new("RGBA", (FRAME[0] * 4, FRAME[1]), (0, 0, 0, 0))
    for i, v in enumerate(views):
        sheet.paste(stand(shrink(lift(v), (v.width * k, v.height * k), colours=40, outline=True), FRAME, FEET_Y), (i * FRAME[0], 0))
    return sheet


def face(art, mid, y, side):
    """A square cut from a bigger picture, for the small portrait."""
    head = Image.new("RGBA", (side, side), HEAD_BACK + (255,))
    head.alpha_composite(art.crop((mid - side // 2, y, mid - side // 2 + side, y + side)))
    return head.convert("RGB").resize((HEAD, HEAD), Image.Resampling.BOX)


def convert(prompt, img, fix, bosses, aliases, busts):
    """Yields (path under assets/, image)."""
    pid = prompt["id"]
    group, name = pid.split("_", 1)
    if fix.get("flip"):
        img = ImageOps.mirror(img)
    if group == "char":
        down, left, right, up = [trimmed(c, f"view {i + 1} of 4") for i, c in enumerate(cells(cut_out(img), 2, 2))]
        if fix.get("swap_sides"):
            left, right = right, left
        if fix.get("mirror") == "left":
            right = ImageOps.mirror(left)
        elif fix.get("mirror") == "right":
            left = ImageOps.mirror(right)
        yield f"characters/{name}.png", frames([down, left, right, up])
        if name not in busts:             # nobody drew a dialogue picture, so use the head from the front view
            side = round(down.height * 0.56)
            b = box(down.crop((0, 0, down.width, round(down.height * 0.3))))
            yield f"portraits/{name}.png", face(down, (b[0] + b[2]) // 2, -round(side * 0.04), side)
    elif group in ("battle", "enemy", "prop"):
        art = trimmed(cut_out(img))
        if group != "prop":
            n = BOSS if name in bosses else BATTLE
            yield f"battle/{name}.png", stand(fit(art, n, n, colours=80), (n, n), n)
        if group != "battle":
            left = art if group == "prop" else ImageOps.mirror(art)   # enemies are drawn facing right
            yield f"characters/{name}.png", frames([left, left, art, left], fix.get("scale", 1))
        if group == "prop" and name in BIG_PROPS:
            w, h = BIG_PROPS[name]
            yield f"props/{name}.png", stand(fit(lift(art), w, h, colours=64), (w, h), h)
    elif group == "bust":
        art = trimmed(cut_out(img))
        yield f"busts/{name}.png", stand(fit(art, *BUST, colours=96), BUST, BUST[1])
        head = fix.get("head")
        at, start, part = head if isinstance(head, list) else (head, 0, 0.62)
        side = round(art.height * part)
        top = art.crop((0, 0, art.width, round(art.height * 0.4)))
        b = box(top)
        mid = round(at * art.width) if at is not None else (b[0] + b[2]) // 2
        y = round(start * art.height)
        yield f"portraits/{name}.png", face(art, mid, y, side)
    elif group in ("backdrop", "scene"):
        yield f"{group}s/{name}.png", cover(img, SCREEN)
    elif group == "map":
        w, h = (int(v) for v in prompt["size"].split(" x "))
        a, b = (int(v) for v in prompt["canvas"].split(":"))
        if abs(img.width / img.height - a / b) > 0.04 * a / b:
            raise ArtError(f"the shape is wrong: it should be {prompt['canvas']} like its floor plan, or walls will not line up")
        k = min(img.width / w, img.height / h)          # drops the plan's black bands
        x, y = (img.width - w * k) / 2, (img.height - h * k) / 2
        yield f"maps/{name}.png", img.convert("RGB").resize((w, h), Image.Resampling.BOX, box=(x, y, x + w * k, y + h * k))
    elif group == "tiles":
        names = prompt["names"]
        for n, c in zip(names, cells(img.convert("RGB"), 4, len(names) // 4)):
            if n in fix.get("skip", []):
                continue
            x0, y0, x1, y1 = fix.get("crop", {}).get(n, (0.02, 0.02, 0.98, 0.98))     # drops a sliver of any neighbour
            tile = c.crop((round(x0 * c.width), round(y0 * c.height), round(x1 * c.width), round(y1 * c.height)))
            if n in fix.get("even", []):
                tile = evened(tile)
            if n in fix.get("blend", []):
                tile = seamless(tile)
            tile = tile.resize((TILE, TILE), Image.Resampling.BOX)
            for out in [n] + [a for a, src in aliases["tiles"].items() if src == n]:
                yield f"tiles/{out}.png", tile
    elif group == "icons":
        for n, c in zip(prompt["names"], cells(cut_out(img), 4, 3)):
            icon = fit(trimmed(c, n), ICON, ICON, colours=24, outline=True)
            icon = stand(icon, (ICON, ICON), ICON - (ICON - icon.height) // 2)
            for out in [n] + [a for a, src in aliases["icons"].items() if src == n]:
                yield f"icons/{out}.png", icon
    elif group == "ui":                  # call-out words in four rows, or a 4 by 3 sheet of icons
        words = len(prompt["names"]) == 4
        for n, c in zip(prompt["names"], cells(cut_out(img), *((1, 4) if words else (4, 3)))):
            art = trimmed(c, n) if words else unframed(trimmed(c, n))
            icon = fit(art, *WORD) if words else fit(art, ICON, ICON, colours=24)
            yield f"ui/{n}.png", icon if words else stand(icon, (ICON, ICON), ICON - (ICON - icon.height) // 2)


def run(only=(), raw=RAW, out=OUT):
    data = json.loads((ROOT / "docs/art/prompts.json").read_text())
    known = {p["id"]: p for p in data["prompts"]}
    fixes = json.loads((raw / "fixes.json").read_text()) if (raw / "fixes.json").exists() else {}
    busts = {n[5:] for n in known if n.startswith("bust_")} | KIT_BUSTS
    made, problems = [], []
    for name in only:
        if name not in known:
            problems.append(f"{name}: not a name in the prompt set")
    files = sorted(f for f in raw.iterdir() if f.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp"))
    for f in files:
        if only and f.stem not in only:
            continue
        if f.stem not in known:
            if not only:
                problems.append(f"{f.name}: not a name in the prompt set, skipped")
            continue
        try:
            results = list(convert(known[f.stem], Image.open(f), fixes.get(f.stem, {}), data["bosses"], data["aliases"], busts))
        except ArtError as e:
            problems.append(f"{f.name}: {e}")
            continue
        for path, img in results:
            (out / path).parent.mkdir(parents=True, exist_ok=True)
            img.save(out / path)
            made.append(out / path)
        print(f"{f.name}: {len(results)} file{'s' if len(results) != 1 else ''}")
    return made, problems


def preview(paths, target, zoom=3, width=1500):
    x = y = row = 8
    sheet = Image.new("RGB", (width, 8000), (90, 120, 90))
    for p in paths:
        im = Image.open(p).convert("RGBA")
        im = im.resize((im.width * zoom, im.height * zoom), Image.Resampling.NEAREST) if im.width < 200 else im
        if x + im.width > width:
            x, y, row = 8, y + row + 8, 0
        sheet.paste(im, (x, y), im)
        x, row = x + im.width + 8, max(row, im.height)
    sheet.crop((0, 0, width, min(8000, y + row + 8))).save(target)


def main(args):
    target = None
    if "--preview" in args:
        i = args.index("--preview")
        target = args[i + 1]
        del args[i:i + 2]
    made, problems = run(args)
    if target and made:
        preview(made, target)
    print(f"{len(made)} game files written to assets/")
    for p in problems:
        print("PROBLEM", p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
