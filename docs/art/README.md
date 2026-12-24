# Making the art

The look to match is `mockup.png`, plus Dennis's UI kit from 24 December 2026 (panels, buttons, bars, icons, logo, world map, and portraits of Reno, Lumi and Nenek Rimba). The prompts here cover everything the kit doesn't.

The prompts are in ten phases, in the order to make them. Phase 10 is on hold. `python3 tools/make_prompt_zips.py <output folder> <folder with portrait_*.png>` packs one zip per phase.

1. Pick a prompt from `GEMINI_PROMPTS.md`. Attach the pictures it lists. `portrait_*.png` files come from the UI kit, and `plan_*.png` files are in `plans/`.
2. Save the result in full size under the name shown, in `art_raw/`. Use a transparent background or flat magenta.
3. Run `python3 tools/import_art.py` (needs `pip install pillow`). It cuts out, slices, shrinks and writes the game files to `assets/`. Add `--preview sheet.png` to see them together. Problems are listed at the end.
4. Put corrections for a single picture, such as swapped side views or a tile that needs cropping, in `art_raw/fixes.json`. The options are at the top of the script.

The full-size pictures aren't kept in the repository, because the whole set would be several hundred megabytes. They are in the project files under `art/raw/`.

## Files the import script writes

| Files | Size | Notes |
|---|---|---|
| `characters/<id>.png` | 128x40 | Four 32x40 views: down, left, right, up |
| `props/<id>.png` | 96x80 lorry, 96x96 Veil boat, 80x80 paper barge | One picture of something too big for a character frame |
| `battle/<id>.png` | 96x96, bosses 160x160 | Heroes face left, enemies face right |
| `busts/<id>.png` | 192x160 | Transparent, for dialogue |
| `portraits/<id>.png` | 64x64 | Head cut from the dialogue picture, or from the front view of people who don't have one |
| `maps/<MAP>.png` | 16 px per map tile | Painted over the floor plan |
| `tiles/<name>.png` | 16x16 | Names from `content/tiles.json` |
| `backdrops/<id>.png`, `scenes/<id>.png` | 480x270 | |
| `icons/<item_id>.png` | 16x16 | |
| `ui/status_*.png`, `ui/fx_*.png`, `ui/word_*.png` | 16x16, words up to 160x40 | What the UI kit lacks |

Battle backgrounds by map prefix: KA forest, BS station, VT veil_train, RV river, BK veil_town, GT rubber_grove, SB flowers, PM carnival, EH mountains, LM lantern_moon, AR archive, FC crossing.

## Changing things

- Edit prompts in `tools/art_prompts.py` and run it. It rebuilds `prompts.json` and `GEMINI_PROMPTS.md`.
- If a map layout changes, run `python3 tools/export_plans.py` again before anyone paints that map.
- RV-02 and RV-04 change with the tide, so they stay tile-based for now.
- Chapter 7 art (Galen, the highlands, the farmer and the surveyor) is a draft until the cultural check in the Chapter 7 design doc is done.
