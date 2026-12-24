#!/usr/bin/env python3
"""Packs the Gemini prompts into one zip per phase, for working from a phone or computer.

    python3 tools/make_prompt_zips.py <output folder> <folder with portrait_*.png from the UI kit>

Each prompt gets a numbered folder holding prompt.txt (only the prompt, so it can be copied whole) and the
pictures to attach. Run tools/art_prompts.py and tools/export_plans.py first.
"""
import io
import json
import re
import sys
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "docs/art"

INTRO = """TWO WORLDS ART, PHASE {n} OF {total}: {name}
{count} pictures to make

HOW TO USE THIS
1. Open the folders in number order.
2. In Gemini, attach every picture in the folder.
3. Open prompt.txt, select all, copy it and paste it into Gemini.
4. If the folder has a note.txt, read it first.
5. Download the best result in full size.
6. Send the pictures in the project chat, a batch at a time.

Naming: each folder's name shows the file name to use. If renaming is
awkward, skip it and say which folder number each picture is for.
"""
MAPS = ("Before you start, ask in the project chat if these floor plans are\nstill current. A painted map has to match its plan exactly, and some\n"
        "layouts may still be reworked.")
EXTRA = {
    1: "Make Reno and Lumi first and send those two before the rest, so the\nstyle can be checked in the game.",
    7: MAPS, 8: MAPS, 9: MAPS,
    10: "ON HOLD. Please don't make these yet. The Chapter 7 pictures wait for\nthe cultural check, and the two river maps change with the tide, so\nthey need their own plan first.",
}


def text(s):
    return s.replace("\n", "\r\n").encode("ascii")      # plain ASCII reads the same in every phone's preview


def build(n, name, prompts, total, out, portraits, files):
    mock = io.BytesIO()
    Image.open(ART / "mockup.png").convert("RGB").save(mock, "JPEG", quality=88, subsampling=0)
    top = f"Phase {n:02d} - {name.replace(',', '')}"
    listing, target = [], out / f"{top}.zip"
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
        for i, p in enumerate(prompts, 1):
            title = re.sub(r"[^A-Za-z0-9 '-]", "", p["title"]).strip()
            folder = f"{top}/{i:02d} {p['id']} - {title}"
            z.writestr(f"{folder}/prompt.txt", text(p["prompt"]))
            earlier = []
            for a in p["attach"]:
                if a == "mockup.png":
                    z.writestr(f"{folder}/mockup.jpg", mock.getvalue(), zipfile.ZIP_STORED)
                elif a.startswith("plan_"):
                    z.write(ART / "plans" / a, f"{folder}/{a}")
                elif a.startswith("portrait_"):
                    z.write(portraits / a, f"{folder}/{a}")
                else:
                    where = files[a]
                    earlier.append(f"Also attach the picture you made for {a[:-4]}\n(phase {where[0]}, folder {where[1]:02d}).")
            notes = earlier + ([p["note"]] if p["note"] else [])
            if notes:
                z.writestr(f"{folder}/note.txt", text("\n\n".join(notes) + "\n"))
            listing.append(f"{i:02d}  {p['title']}\n    save as {p['file']}" + (f"\n    needs your {', '.join(a for a in p['attach'] if a in files)}" if earlier else ""))
        extra = EXTRA.get(n, "")
        z.writestr(f"{top}/00 START HERE.txt", text(
            INTRO.format(n=n, total=total, name=name, count=len(prompts)) + (f"\n{extra}\n" if extra else "") + "\nTHE LIST\n\n" + "\n".join(listing) + "\n"))
    print(f"{target.name}: {len(prompts)} prompts, {target.stat().st_size / 1e6:.1f} MB")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    out, portraits = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    data = json.loads((ART / "prompts.json").read_text())
    groups = [[p for p in data["prompts"] if p["phase"] == n] for n in range(1, len(data["phases"]) + 1)]
    files = {p["file"]: (n, i) for n, g in enumerate(groups, 1) for i, p in enumerate(g, 1)}
    for n, (name, g) in enumerate(zip(data["phases"], groups), 1):
        build(n, name, g, len(groups), out, portraits, files)


if __name__ == "__main__":
    main()
