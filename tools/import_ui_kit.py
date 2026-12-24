#!/usr/bin/env python3
"""Fits the Two Worlds UI kit to the game's 480x270 screen.

Usage: python3 tools/import_ui_kit.py <unpacked kit folder>     (needs Pillow)

Frames are cut down to small stretchable pieces: the corners stay as drawn and
the middle is sampled, so no line is blurred. The kit's panels have a
see-through band at the top; it is flattened onto the kit's navy here.
"""
import sys
from pathlib import Path
from PIL import Image

NAVY = (18, 29, 51)
OUT = Path(__file__).resolve().parent.parent / "assets"

# output name: (source, trim rows/cols from every edge, left/right keep, top keep, bottom keep, final height or None)
FRAMES = {
    "panel_menu": ("panels/panel_ornate_primary.png", (0, 5), 18, 26, 14, None),
    "panel_dialogue": ("panels/panel_dialogue_box.png", (0, 5), 18, 26, 14, None),
    "panel_card": ("panels/panel_party_card.png", (0, 5), 14, 26, 12, None),
    "frame_portrait": ("panels/panel_portrait_frame.png", (0, 5), 12, 12, 12, None),
    "frame_minimap": ("panels/panel_minimap_frame.png", (0, 5), 14, 14, 14, None),
    "name_tag": ("panels/panel_nameplate.png", (0, 5), 14, 7, 7, 24),
    "message_bar": ("panels/panel_enemy_label.png", (0, 5), 14, 7, 7, 24),
    "location_tag": ("panels/panel_location_banner.png", (0, 5), 14, 7, 7, 28),
    "map_plaque": ("panels/panel_map_plaque.png", (), 10, 5, 5, 20),
    "button": ("buttons/button_normal.png", (), 8, 4, 4, 22),
    "button_selected": ("buttons/button_active_teal.png", (), 8, 4, 4, 22),
    "button_disabled": ("buttons/button_disabled.png", (), 8, 4, 4, 22),
    "bar_frame": ("bars/bar_hp_bg.png", (), 5, 3, 3, 8),
    "boss_frame": ("bars/bar_boss_hp_bg.png", (), 5, 3, 3, 12),
}
SEE_THROUGH = {"frame_portrait", "frame_minimap", "bar_frame", "boss_frame"}
FILLS = {  # output name: (source, final height)
    "bar_hp": ("bars/bar_hp_fill.png", 4),
    "bar_mp": ("bars/bar_mp_fill.png", 4),
    "bar_boss": ("bars/bar_boss_hp_fill.png", 8),
    "bar_exp": ("bars/bar_exp_fill.png", 4),
}
AS_IS = {
    **{f"icon_{n}": f"icons/icon_{n}.png" for n in (
        "party items equipment skills journal map system lantern boss_crest heart droplet coin".split())},
    "icon_location": "icons/icon_pin.png",
    "button_a": "buttons/prompt_btn_a.png",
    "cursor": "indicators/cursor_arrow_gold.png",
    "node_active": "indicators/map_node_active.png",
    "node_locked": "indicators/map_node_locked.png",
    "node_open": "indicators/map_node_unlocked.png",
}
HALVED = {
    "cursor_small": "indicators/cursor_arrow_gold.png",
    "arrow_next": "indicators/continue_triangle_gold.png",
}


def flatten(img):
    """Puts see-through pixels inside the outline onto solid navy (some kit
    panels also have a fully clear row under the shine)."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                k = a / 255
                px[x, y] = tuple(round(c * k + n * (1 - k)) for c, n in zip((r, g, b), NAVY)) + (255,)
            elif a == 0 and min(x, y, out.width - 1 - x, out.height - 1 - y) >= 4:
                px[x, y] = NAVY + (255,)
    return out


def take(img, cols, rows):
    out = Image.new("RGBA", (len(cols), len(rows)))
    src, dst = img.load(), out.load()
    for j, y in enumerate(rows):
        for i, x in enumerate(cols):
            dst[i, j] = src[x, y]
    return out


def spread(first, last, count):
    """count whole numbers spaced evenly from first to last."""
    if count <= 1:
        return [(first + last) // 2] * count
    return [round(first + (last - first) * i / (count - 1)) for i in range(count)]


def lines(size, trim, start, end, middle):
    keep = [i for i in range(size) if i not in trim and size - 1 - i not in trim]
    head, tail = keep[:start], keep[len(keep) - end:]
    return head + spread(head[-1] + 1, tail[0] - 1, middle) + tail


def frame(img, name, trim, side, top, bottom, height):
    if name not in SEE_THROUGH:
        img = flatten(img)
    cols = lines(img.width, trim, side, side, 8)
    rows = lines(img.height, trim, top, bottom, 8 if height is None else height - top - bottom)
    return take(img, cols, rows)


def halve(img):
    """Half size without grey fringes: a pixel is kept if half its block is solid."""
    img = img.crop((0, 0, img.width + img.width % 2, img.height + img.height % 2))
    out = Image.new("RGBA", (img.width // 2, img.height // 2))
    for y in range(out.height):
        for x in range(out.width):
            block = [img.getpixel((x * 2 + i, y * 2 + j)) for j in (0, 1) for i in (0, 1)]
            solid = [p for p in block if p[3] > 127]
            if len(solid) >= 2:
                out.putpixel((x, y), max(solid, key=solid.count))
    return out


def shrink(img, size, colors=64):
    """Smooth painting to crisp pixels: shrink, limit the colours, harden the edge."""
    small = img.resize(size, Image.LANCZOS)
    alpha = small.getchannel("A").point(lambda a: 255 if a > 110 else 0)
    flat = small.convert("RGB").quantize(colors, dither=Image.Dither.NONE).convert("RGBA")
    flat.putalpha(alpha)
    return flat


def main(kit):
    for folder in ("ui", "portraits", "busts", "scenes"):
        (OUT / folder).mkdir(parents=True, exist_ok=True)
    load = lambda p: Image.open(kit / p).convert("RGBA")
    for name, (src, *spec) in FRAMES.items():
        frame(load(src), name, *spec).save(OUT / "ui" / f"{name}.png")
    for name, (src, height) in FILLS.items():
        img = flatten(load(src))
        take(img, spread(20, 27, 8), spread(0, img.height - 1, height)).save(OUT / "ui" / f"{name}.png")
    for name, src in AS_IS.items():
        load(src).save(OUT / "ui" / f"{name}.png")
    for name, src in HALVED.items():
        halve(load(src)).save(OUT / "ui" / f"{name}.png")

    logo = load("hero_art/title_logo.png")
    logo = logo.crop(logo.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox())
    shrink(logo, (260, round(logo.height * 260 / logo.width)), 96).save(OUT / "ui" / "logo.png")
    shrink(load("hero_art/map_malaya_1963.png"), (480, 270), 160).convert("RGB").save(OUT / "scenes" / "world_map.png")
    for who, src in {"reno": "reno", "lumi": "lumi", "nenek": "nenek_rimba"}.items():
        art = load(f"hero_art/portrait_{src}.png")
        shrink(art, (160, 160), 96).save(OUT / "busts" / f"{who}.png")
        head = shrink(art.crop((32, 16, 224, 208)), (64, 64))
        back = Image.new("RGBA", (64, 64), (36, 80, 106, 255))
        back.alpha_composite(head)
        back.convert("RGB").save(OUT / "portraits" / f"{who}.png")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not (Path(sys.argv[1]) / "ui_manifest.json").exists():
        sys.exit(__doc__)
    main(Path(sys.argv[1]))
