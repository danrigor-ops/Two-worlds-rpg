#!/usr/bin/env python3
"""Draws walking and running frames from a hero's standing picture.

    python3 tools/walk_frames.py            Reno and Lumi
    python3 tools/walk_frames.py reno       only one

Reads assets/characters/<id>.png (four 32x40 frames: down, left, right, up) and
writes <id>_walk.png and <id>_run.png beside it, 128 pixels wide with one row
per step. The standing picture isn't changed. Run it again after replacing that
picture. If the new one stands differently, adjust the boxes in HEROES.

How it works: the dark outline is taken off, the legs, arms and loose parts
(scarf, hair, ribbon) are moved separately, and the outline is drawn again
around the result. Needs Pillow and numpy.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

FOLDER = Path(__file__).resolve().parent.parent / "assets" / "characters"
W, H, STEPS = 32, 40, 8
OUTLINE = (26, 20, 32, 255)

# Boxes are (left, top, right, bottom) in one 32x40 frame, right and bottom not included.
# "side" boxes are for the frame that faces left. The one facing right is mirrored.
HEROES = {
    "reno": {
        "front": {"legs": [(9, 29, 15, 37), (16, 29, 23, 37)], "arms": [(7, 20, 11, 29), (21, 20, 24, 29)]},
        "back": {"legs": [(9, 29, 15, 37), (16, 29, 22, 37)], "arms": [(7, 20, 10, 29), (20, 20, 24, 29)]},
        "side": {"hip": 29, "near": (15, 29, 19, 37), "far": (11, 29, 15, 37), "centre": 13, "toe": 2,
                 "arm": (17, 20, 20, 29), "behind_arm": 14, "loose": [(20, 16, 26, 28)]},
        "walk": {"stride": 3, "lift": 2, "arm": 2, "bob": 1, "lean": 0, "trail": 1},
        "run": {"stride": 5, "lift": 4, "arm": 4, "bob": 1, "lean": 2, "trail": 3},
    },
    "lumi": {
        "front": {"legs": [(12, 32, 15, 37), (16, 32, 19, 37)], "arms": [(6, 24, 9, 27), (23, 24, 25, 27)]},
        "back": {"legs": [(12, 32, 15, 37), (16, 32, 19, 37)], "arms": [(6, 24, 9, 27), (22, 24, 25, 27)]},
        "side": {"hip": 31, "near": (13, 32, 16, 37), "far": (12, 32, 15, 37), "centre": 12, "toe": 1,
                 "arm": (14, 21, 18, 28), "behind_arm": 10, "loose": [(17, 10, 28, 25), (18, 25, 26, 32)]},
        "walk": {"stride": 3, "lift": 1, "arm": 1, "bob": 1, "lean": 0, "trail": 1},
        "run": {"stride": 4, "lift": 3, "arm": 3, "bob": 1, "lean": 2, "trail": 3},
    },
}


def rnd(v):
    return math.floor(v + 0.5)


def unlined(frame):
    out = frame.copy()
    out[(frame == OUTLINE).all(axis=2)] = 0
    return out


def outlined(fill):
    solid = fill[..., 3] > 0
    edge = np.zeros_like(solid)
    edge[1:] |= solid[:-1]
    edge[:-1] |= solid[1:]
    edge[:, 1:] |= solid[:, :-1]
    edge[:, :-1] |= solid[:, 1:]
    out = fill.copy()
    out[edge & ~solid] = OUTLINE
    return out


def put(canvas, x, y, colour):
    if colour[3] and 0 <= x < W and 0 <= y < H:
        canvas[y, x] = colour


def cut(canvas, box):
    """Takes a part out of the canvas and returns its pixels as (x, y, colour)."""
    x0, y0, x1, y1 = box
    part = [(x, y, canvas[y, x].copy()) for y in range(y0, y1) for x in range(x0, x1) if canvas[y, x, 3]]
    canvas[y0:y1, x0:x1] = 0
    return part


def shade(colour, by):
    return np.array([int(c * by) for c in colour[:3]] + [colour[3]], dtype=np.uint8)


def mended(fill, bottom):
    """Closes one-pixel cracks left where moved parts meet."""
    out = fill.copy()
    for y in range(1, bottom):
        for x in range(1, W - 1):
            if not fill[y, x, 3]:
                for a, b in ((fill[y, x - 1], fill[y, x + 1]), (fill[y - 1, x], fill[y + 1, x])):
                    if a[3] and b[3]:
                        out[y, x] = shade(a, 0.9)
                        break
    return out


def facing_frame(still, spec, move, phase):
    """Walking towards or away from the camera: feet lift in turn and arms swing against them."""
    src, out = unlined(still), np.zeros_like(still)
    legs = [cut(src, b) for b in spec["legs"]]
    arms = [cut(src, b) for b in spec["arms"]]
    s = math.sin(phase)
    bob = rnd(move["bob"] * (1 - abs(s)))
    for part, lift in zip(legs, (max(0.0, s), max(0.0, -s))):
        up = rnd(lift * move["lift"])
        top = min(y for _, y, _ in part)
        for x, y, c in part:
            if y - up >= top - 2:
                put(out, x, y - up, shade(c, 0.82) if up else c)
    # The hand on the lifted leg's side goes back (lower), the other comes up.
    for part, k in zip(arms, (-s, s)):
        up = rnd(max(0.0, k) * min(2, move["arm"]))
        for x, y, c in part:
            put(out, x, y + bob - up, c)
    ys, xs = np.nonzero(src[..., 3])
    ground = spec["legs"][0][3]
    for y, x in zip(ys, xs):
        if y + bob < ground:
            put(out, x, y + bob, src[y, x])
    return outlined(out)


def side_leg(src, box, centre, move, phase, toe, dim):
    """One leg seen from the side, swung about the hip. Returns pixels to draw."""
    x0, y0, x1, y1 = box
    length = y1 - y0
    reach = -math.cos(phase) * move["stride"]            # below zero is forward (left)
    lift = max(0.0, -math.sin(phase)) * move["lift"]     # off the ground while it swings forward
    rows = max(3, length - rnd(lift))
    knee = -lift * 0.6
    shift = centre - (x0 + x1 - 1) / 2
    pixels = []
    for r in range(rows):
        t = (r + 1) / rows
        dx = reach * t + knee * math.sin(math.pi * t)
        sy = y0 + min(length - 1, rnd(r * (length - 1) / max(1, rows - 1)))
        while not src[sy, x0:x1, 3].any():               # nothing here but outline
            sy -= 1
        solid = [x for x in range(x0, x1) if src[sy, x, 3]]
        for x in range(x0 - (r >= rows - toe), x1):      # the toe sticks out one pixel in front
            from_x = min(solid, key=lambda k: abs(k - x))
            pixels.append((rnd(x + shift + dx), y0 + r, shade(src[sy, from_x], dim)))
    return pixels


def side_frame(still, spec, move, phase):
    """Facing left: legs scissor, the near arm swings against the near leg, loose parts trail."""
    src, out = unlined(still), np.zeros_like(still)
    hip = spec["hip"]
    near = side_leg(src, spec["near"], spec["centre"] + 1, move, phase, spec["toe"], 1.0)
    far = side_leg(src, spec["far"], spec["centre"], move, phase + math.pi, spec["toe"], 0.7)
    top = min(spec["near"][1], spec["far"][1])
    loose = [cut(src, b) for b in spec["loose"]]
    src[top:] = 0
    ax0, ay0, ax1, ay1 = spec["arm"]
    arm = cut(src, spec["arm"])
    for y in range(ay0, ay1):                            # fill the body in behind the arm
        for x in range(ax0, ax1):
            src[y, x] = shade(src[y, spec["behind_arm"]], 0.85)

    bob = rnd(move["bob"] * (1 - abs(math.sin(phase))))
    foot = spec["near"][3]

    def lean(y):
        return -rnd(move["lean"] * max(0, hip - y) / hip)

    for x, y, c in far:
        put(out, x, y, c)
    wave = math.sin(phase * 2)
    for part in loose:
        px = min(p[0] for p in part)
        span = max(1, max(p[0] for p in part) - px)
        py = min(p[1] for p in part)
        tall = max(1, max(p[1] for p in part) - py)
        for x, y, c in part:
            t = max((x - px) / span * 0.6, 0) + (y - py) / tall * 0.4
            dy = -rnd(t * (move["trail"] - 1 + 0.8 * wave))
            dx = rnd((y - py) / tall * (move["trail"] - 1) * 0.8)
            for extra in (0, -1) if dx else (0,):        # no gaps where rows slide apart
                put(out, x + dx + extra + lean(y), y + dy + bob, c)
    for x, y, c in near:
        put(out, x, y, c)
    ys, xs = np.nonzero(src[..., 3])
    for y, x in zip(ys, xs):
        if y < foot:
            put(out, x + lean(y), y + bob, src[y, x])
    swing = math.cos(phase) * move["arm"]                # against the near leg
    for x, y, c in arm:
        t = (y - ay0) / max(1, ay1 - 1 - ay0)
        dx = rnd(swing * t)
        dy = -rnd(abs(swing) * t * 0.5)
        put(out, x + dx + lean(y), y + dy + bob, c)
    return outlined(mended(out, hip))


def sheet(still, hero, gait):
    frames = [still[:, i * W:(i + 1) * W] for i in range(4)]
    move = hero[gait]
    out = np.zeros((H * STEPS, W * 4, 4), dtype=np.uint8)
    for step in range(STEPS):
        phase = math.tau * step / STEPS
        row = [
            facing_frame(frames[0], hero["front"], move, phase),
            side_frame(frames[1], hero["side"], move, phase),
            side_frame(frames[2][:, ::-1], hero["side"], move, phase)[:, ::-1],
            facing_frame(frames[3], hero["back"], move, phase),
        ]
        out[step * H:(step + 1) * H] = np.concatenate(row, axis=1)
    return Image.fromarray(out)


def main():
    names = sys.argv[1:] or list(HEROES)
    for name in names:
        if name not in HEROES:
            sys.exit(f"{name} has no entry in HEROES. Known: {', '.join(HEROES)}")
        still = np.array(Image.open(FOLDER / f"{name}.png").convert("RGBA"))[:H]
        for gait in ("walk", "run"):
            path = FOLDER / f"{name}_{gait}.png"
            sheet(still, HEROES[name], gait).save(path)
            print("wrote", path.relative_to(FOLDER.parent.parent))


if __name__ == "__main__":
    main()
