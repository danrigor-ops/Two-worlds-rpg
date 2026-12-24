#!/usr/bin/env python3
"""The Gemini prompt set for Two Worlds. This file is the source; run it to rebuild
docs/art/prompts.json (used by the copy page) and docs/art/GEMINI_PROMPTS.md.

    python3 tools/art_prompts.py

Every prompt is complete on its own. File names match what tools/import_art.py reads.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

STYLE = (
    "Style: rich, colourful 16-bit era RPG pixel art, like the attached mockup. Square, equal-sized pixels with crisp "
    "edges, no blur and no photo texture. A clean dark outline around each subject. Lively shading with three or "
    "four shades per material, saturated jewel colours, warm golden light against violet and teal shadows. Cute "
    "proportions and big expressive eyes. A warm, whimsical storybook mood: Malaysia in the 1960s, where small spirits live "
    "alongside people."
)
NOTEXT = "No text, letters, numbers, logos, flags or watermark anywhere."
CLEAR = (
    "Background: fully transparent, a real transparent PNG and not a drawn checkerboard. No ground, no cast "
    "shadow and no scenery."
)

TURN = (
    "Layout: one square image divided into an invisible 2 by 2 grid. Draw the same character four times at the "
    "same size, full body, standing still, centred in each quarter with clear space all round. "
    "Top left: front view, facing the viewer. Top right: side view, facing the LEFT edge of the image. "
    "Bottom left: side view, facing the RIGHT edge of the image. Bottom right: back view. "
    "Clothes, colours and proportions are identical in all four. Proportions: a big head about one third "
    "of the height, short body, simple hands, big eyes. Each figure must still read when shrunk to "
    "32 by 40 pixels, so use a few bold shapes and no tiny details. Anything the character carries is held close to the "
    "body, so that every figure is clearly taller than it is wide."
)
BATTLE = (
    "Layout: one square image with one full-body figure filling most of it, feet near the bottom. The figure "
    "is in a lively ready-for-battle pose, seen from the side at a slight angle, facing the {d} edge of the "
    "image. It must still read when shrunk to {n} by {n} pixels, so use a clear silhouette and bold shapes."
)
PORTRAIT = (
    "Layout: a slightly wide image, 5:4, showing the character from the waist up, centred, turned a little to the "
    "right, with a lively expression, like the talking portraits in the mockup. The whole head and hair fit inside the "
    "image with a little space above, and the body runs off the bottom edge. It must still read when shrunk to 192 by "
    "160 pixels, so keep the face large, clear and bold."
)
PROP = (
    "Layout: one square image with this single object centred and filling most of it, seen from the front and "
    "slightly above. It must still read when shrunk to 32 by 40 pixels, so use one bold silhouette."
)
BACKDROP = (
    "Layout: landscape, 16:9. This is an empty battle background, so there are no people, creatures or "
    "animals and no menus. Scenery fills only the top 40 percent. Below that is one wide, open, flat floor seen from "
    "slightly above, where the fighters will stand. Keep the floor calm and low in contrast, so that characters and "
    "numbers stay readable in front of it. The bottom third is plain ground, because menus cover it. "
    "Keep anything important away from the left and right edges."
)
SCENE = (
    "Layout: landscape, 16:9, one full illustration with a clear focal point that still reads on a small, low-resolution "
    "game screen. Large shapes, strong light and dark areas. No menus or buttons. Keep anything important away from the edges."
)
RENO = ("Reno, a cheerful, daring small forest-spirit boy with spiky dark brown hair, small green leaves tucked in it, "
        "round brass goggles with blue lenses pushed up on his forehead, warm tan skin, a flowing bright red scarf, a "
        "leaf-green sleeveless tunic, a brown belt with a pouch, brown shorts, brown wrist wraps and boots")
LUMI = ("Lumi, a calm, gentle small spirit girl with very long, flowing dark violet hair, a large white flower with an orange "
        "centre in it, fair skin, violet eyes, a white knee-length dress with long loose sleeves and a sky-blue waist sash "
        "with long trailing ends, barefoot and floating slightly, with a thin glowing blue outline of light")
ELIAS = ("Elias, a lanky teenage radio spirit (not human) with pale grey-blue skin, dark hair with a thin metal "
         "aerial sticking up as a cowlick, a wood-brown waistcoat with a round speaker grille on the chest and "
         "glowing amber dial buttons")
MARIS = ("Maris, a kind young adult forest spirit with pale green skin, leafy bright green hair tangled with pink "
         "flowers, and a long leaf-green dress with petal sleeves")
TARO = ("Taro, a cheeky paper-lantern spirit: his head is a round, glowing cream paper lantern with a painted grin and an "
        "orange tassel on top, and he wears a red waistcoat with gold trim and dark trousers, with thin quick arms")
GALEN = ("Galen, a huge, gentle, ancient boulder spirit: a rounded grey-brown stone body, short thick stone legs, "
         "two soft mossy green eyes, moss on his shoulders and a cloak of green ferns")
KEEPER = ("the Keeper of Silence, a tired, thin spirit who looks like a man in his thirties, with tidy dark hair, tired eyes, "
          "a long plain grey coat buttoned to the neck and black ink stains on his fingers")
CONDUCTOR = ("the Forgotten Conductor, a very tall, thin spirit in a faded navy railway uniform and cap with a blank "
             "badge; in place of a head he has a brass lantern glowing soft yellow")
RINGMASTER = ("the Ringmaster of Maybe, a tall carnival spirit with a pale face, curled moustache, tall black top hat, "
              "long red tailcoat with gold buttons, dark indigo trousers and a striped cane")

prompts = []
_catalog = json.loads((ROOT / "content/asset_manifest.json").read_text())


# Colours taken from the mockup, for the characters it shows. The rest use the game's own colours.
MOCKUP_COLOURS = {
    "reno": ["#2B1F1A", "#E8A56A", "#4C8A2E", "#D8302A", "#8A5A2B"],
    "lumi": ["#3B2A63", "#F8D9BE", "#F4F2FA", "#5AA8E8", "#FFFFFF"],
    "nenek": ["#E9E6EE", "#D08F5E", "#8A5530", "#C98F4A", "#5A3420"],
    "leafling": ["#4F9A2E", "#A9D64B", "#FBE9C6", "#2F6B2A"],
    "thornkeeper": ["#6B4526", "#A8763E", "#3E2A1C", "#F2E03A", "#5FA83A"],
}


def _palette(cid):
    if cid in MOCKUP_COLOURS:
        return "Keep close to these colours: " + ", ".join(MOCKUP_COLOURS[cid]) + "."
    ph = _catalog["assets"][_catalog["characters"][cid]]["placeholder"]
    seen = []
    for k in ("hair", "skin", "body", "accent", "legs"):
        if ph[k] not in seen:
            seen.append(ph[k])
    return "Keep close to these colours: " + ", ".join(c.upper() for c in seen) + "."


def add(pid, kind, title, part, subject, layout, clear=True, palette="", ref="style", out="", note="", names=None,
        notext=True, names_char=""):
    char = names_char or pid.split("_", 1)[1]
    refs = {
        "style": "The attached mockup shows the look to match: pixel size, outline, colour and light. Do not copy its layout, menus or text.",
        "mock": "This character appears in the attached pictures. Match the design, face, clothes and colours shown there. Do not copy the mockup's layout, menus or text.",
        "self": "The attached pictures show the game's look and this exact character. Keep the face, clothes and colours the same.",
        "duo": "The attached mockup shows the game's look, with Reno (the boy with goggles) and Lumi (the girl with the white flower), and the portraits show their faces. Keep both characters exactly as they are there. Do not copy its layout, menus or text.",
        "ui": "The attached mockup shows the menus to match. Keep the same frame shape, colours and line weight.",
    }
    parts = [subject, palette, layout, STYLE if kind != "Menus and UI" else UI_STYLE,
             NOTEXT if notext else "", CLEAR if clear else "", refs[ref]]
    attach = ["mockup.png"]
    if ref == "duo":
        attach += [KIT_PORTRAITS["reno"], KIT_PORTRAITS["lumi"]]
    if ref == "mock" and char in KIT_PORTRAITS:
        attach.append(KIT_PORTRAITS[char])
    if ref == "self":
        attach.append(("prop_" if char in PROP_FACES else "char_") + char + ".png")
    if pid.startswith("bust_"):
        attach.append(KIT_PORTRAITS["reno"])
        parts[-1] += " The portrait of the boy with goggles only shows how finely to paint a face. Do not copy him."
    prompts.append({"id": pid, "file": pid + ".png", "kind": kind, "title": title, "part": part,
                    "prompt": "\n\n".join(p for p in parts if p), "makes": out, "note": note,
                    "attach": attach, "names": names or []})


KIT_PORTRAITS = {"reno": "portrait_reno.png", "lumi": "portrait_lumi.png", "nenek": "portrait_nenek_rimba.png"}
PROP_FACES = {"old_kettle", "clockkeeper", "index", "mr_slot", "old_pole"}

# 0. Menus and UI. Dennis's own UI kit (24 December 2026) covers panels, buttons, bars, icons, logo
# and world map, so only the pieces it lacks are here. ---------------------------------------------------------------------
UI_STYLE = (
    "Style: crisp pixel-art game menus in the attached mockup's style. Deep navy panels (#14203F) with a thin cream line "
    "(#F4ECD2) and a muted gold line (#C9A05A) around them, stepped pixel corners with small gold corner ornaments, and glowing teal "
    "(#1E8C8C) for whatever is selected. Square, equal-sized pixels, no blur, no drop shadow, no glass or plastic shine."
)
UI_GRID = ("Every piece is centred in its own cell with clear space all round it, never touching its neighbours. "
           "No grid lines and no labels.")
BLANK = "Every piece is completely empty of words, because the game writes its own text on top."

UI = [
 ("ui_status_icons", "Status and effect icons", 4, 3, "a landscape 4:3 image", [
  ("status_slow", "blue snail shell"), ("status_soaked", "three blue water drops"),
  ("status_fog", "grey-violet cloud covering a small eye"), ("status_poison", "purple bubble with a drip"),
  ("status_shielded", "glowing pink flower-shaped shield"), ("status_down", "grey swirl of dizzy stars"),
  ("fx_hit", "white and gold impact burst"), ("fx_magic", "blue-white spark burst"),
  ("fx_heal", "green and pink petals rising with sparkles"), ("fx_leaf", "single bright green leaf in motion"),
  ("fx_level_up", "gold star with small wings"), ("status_guard", "small round wooden shield with a gold rim")],
  "Each icon must still read when shrunk to 16 by 16 pixels, so use one bold shape each.", True),
]
for uid, title, cols, rows, shape, cells, extra, icons in UI:
    listing = "\n".join(f"Row {r + 1}: " + "; ".join(f"({c + 1}) {cells[r * cols + c][1]}" for c in range(cols)) + "." for r in range(rows))
    add(uid, "Menus and UI", title, "Menus and UI",
        f"A sheet of {len(cells)} separate pieces of a game's menus: {shape} divided into an invisible grid of {rows} rows of {cols} equal cells.\n{listing}",
        f"Layout: {UI_GRID} {extra}" + ("" if icons else " " + BLANK), ref="ui", out=f"{len(cells)} files in assets/ui/",
        names=[c[0] for c in cells], note="Count the pieces before you save it. If one is missing or out of order, ask for it again.")

add("ui_words", "Menus and UI", "Battle words", "Menus and UI",
    'Four separate battle call-outs, one per row, centred. Row 1: "PERFECT!" in bright yellow. Row 2: "GOOD!" in bright green. '
    'Row 3: "MISS" in pale grey-blue. Row 4: "VICTORY!" in gold. Bold, slanted, playful pixel capitals with a thick dark outline. '
    "Spell each word exactly as written.",
    "Layout: one square image, four equal rows with clear space between them.", ref="ui", notext=False, out="4 files in assets/ui/",
    names=["word_perfect", "word_good", "word_miss", "word_victory"])

# 1. Heroes --------------------------------------------------------------------
HEROES = [("reno", RENO, "Prologue", "leaping forward with one hand trailing a curling green root"),
          ("lumi", LUMI, "Prologue", "hovering with one hand raised and a small spark of blue-white light above her palm"),
          ("elias", ELIAS, "Chapter 3", "leaning forward with crackling golden static between his hands"),
          ("maris", MARIS, "Chapter 5", "holding a curling whip of flowering vine, petals drifting round her"),
          ("taro", TARO, "Chapter 6", "balanced on one foot, juggling three wooden clubs"),
          ("galen", GALEN, "Chapter 7", "braced low and wide with both stone fists raised like a shield")]
for cid, desc, part, pose in HEROES:
    n = cid.capitalize()
    hold = "Draft only until the Chapter 7 cultural check is done." if cid == "galen" else ""
    add("char_" + cid, "Characters", n, part, f"A character sheet of {desc}.", TURN, palette=_palette(cid),
        ref="mock" if cid in MOCKUP_COLOURS else "style", out=f"assets/characters/{cid}.png", note=hold)
    add("battle_" + cid, "Battle poses", n + " in battle", part, f"{desc[0].upper()}{desc[1:]}, {pose}.",
        BATTLE.format(d="LEFT", n=96), palette=_palette(cid), ref="self", out=f"assets/battle/{cid}.png", note=hold)
    if cid not in KIT_PORTRAITS:
        add("bust_" + cid, "Dialogue pictures", n + " for dialogue", part, f"A waist-up dialogue picture of {desc}.", PORTRAIT,
        palette=_palette(cid), ref="self", out=f"assets/busts/{cid}.png and assets/portraits/{cid}.png", note=hold)

# 2. People and spirits on the map ----------------------------------------------
HUMAN = " An ordinary working person of 1963, drawn with warmth and dignity, never as a caricature."
CAST = [
 # id, title, part, description, human
 ("nenek", "Nenek Rimba", "Prologue", "Nenek Rimba, a small, wise old forest-spirit grandmother with silver-white hair in a loose bun, a warm, wrinkled brown face, a brown wrap blouse and long skirt with a faint golden leaf pattern, and a gnarled root walking stick", 0),
 ("bobo", "Bobo", "Prologue", "Bobo, a round, jolly merchant spirit like a plump brown civet standing upright, with an orange vest, a blue neckerchief and a huge bulging backpack", 0),
 ("basket_woman", "Woman with a basket", "Chapter 1", "a village woman in a plain blue long blouse and skirt, carrying a big woven basket on one arm", 1),
 ("kopitiam_owner", "Kopitiam owner", "Chapter 1", "a coffee-shop owner in a cream short-sleeved shirt and dark trousers with a small towel over one shoulder", 1),
 ("encik_lim", "Encik Lim", "Chapter 1", "Encik Lim, an elderly sundry-shop keeper with grey hair, round glasses, a pale buttoned shirt and dark trousers", 1),
 ("rambutan_man", "Man with rambutans", "Chapter 1", "a sturdy man in a faded red shirt holding one basket heaped with red rambutans against his chest with both arms", 1),
 ("passenger_a", "Passenger with a small bag", "Chapter 1", "a man in a green short-sleeved shirt and brown trousers holding a small brown bag", 1),
 ("passenger_b", "Passenger with a parasol", "Chapter 1", "an older woman with silver hair and a soft purple blouse and skirt, holding a folded parasol", 1),
 ("fisherman", "Fisherman", "Chapter 1", "a sun-browned fisherman in a faded blue shirt, rolled trousers and a wide straw hat", 1),
 ("pak_darus", "Pak Darus", "Chapter 1", "Pak Darus, a kindly, harried stationmaster in a white uniform shirt, navy trousers and a navy peaked cap", 1),
 ("ticket_clerk", "Ticket clerk", "Chapter 1", "a neat young railway ticket clerk in a pale blue-grey shirt with a navy tie", 1),
 ("repairer", "Bicycle repairer", "Chapter 1", "a bicycle repairer in a blue work shirt with oil-smudged hands, holding a spanner", 1),
 ("teacher", "Schoolteacher", "Chapter 1", "a dreamy young schoolteacher in a pale blue blouse and long navy skirt, hugging a stack of books", 1),
 ("grandmother", "Grandmother", "Chapter 1", "a grandmother with silver hair and a purple shawl, knitting tiny yellow baby booties", 1),
 ("cloth_man", "Man with a parcel of cloth", "Chapter 1", "a man in a green shirt holding a parcel of folded patterned cloth in red and gold", 1),
 ("porter", "Station porter", "Chapter 1", "a railway porter in a dark navy jacket with brass buttons and a flat cap, holding a small suitcase", 1),
 ("conductor", "The Conductor", "Chapter 1", CONDUCTOR, 0),
 ("fisher_friend", "Fisherman's friend", "Chapter 2", "a middle-aged fisherman in a tan shirt and brown trousers with a coil of rope over his shoulder", 1),
 ("kilat", "Kilat", "Chapter 2", "Kilat, a small, quick kingfisher spirit standing upright like a tiny messenger, with deep blue feathers, an orange chest, a long dark beak and red feet", 0),
 ("kilau", "Kilau", "Chapter 2", "Kilau, a small, bright kingfisher spirit standing upright like a tiny messenger, with teal feathers, a golden-orange chest, a long dark beak and red feet", 0),
 ("pak_lumpur", "Pak Lumpur", "Chapter 2", "Pak Lumpur, an absent-minded old mudskipper spirit standing on his front fins, brown and speckled, with bulging friendly eyes and a small green reed hat", 0),
 ("mak_siput", "Mak Siput", "Chapter 2", "Mak Siput, a motherly snail spirit with a cream body and a big caramel spiral shell hung with tiny pots for sale", 0),
 ("river_spirit", "River spirit", "Chapter 2", "a small, round river spirit with a fish tail, smooth pale blue skin, white fin ears and a shy smile", 0),
 ("nenek_arus", "Nenek Arus", "Chapter 2", "Nenek Arus, a tall, graceful old river spirit made of rippling reflections, with flowing pale blue hair, green reeds woven through it and a long robe of blue water that fades at the hem", 0),
 ("printer", "Printer", "Chapter 3", "a town printer in a slate blue shirt and a black ink-stained apron", 1),
 ("trader", "Paper trader", "Chapter 3", "a paper trader in a rust-brown jacket carrying a roll of paper under one arm", 1),
 ("repairman", "Radio repairman", "Chapter 3", "a grey-haired radio repairman in a dull green shirt with a screwdriver in his chest pocket", 1),
 ("photographer", "Photographer", "Chapter 3", "a photographer in a plum-coloured dress with a boxy 1960s camera hanging at the chest", 1),
 ("nameless_spirit", "Nameless spirit", "Chapter 3", "a soft lavender-grey spirit shaped like a small hooded figure, with a blank paper name tag on its chest and puzzled round eyes, a little see-through", 0),
 ("mak_kertas", "Mak Kertas", "Chapter 3", "Mak Kertas, a cheerful shopkeeper spirit made of folded cream paper with crisp fold lines, a red paper flower in her hair and a paper apron", 0),
 ("tapper", "Rubber tapper", "Chapter 4", "a rubber tapper in a long-sleeved brown shirt with a headscarf, a small lamp on the forehead and a metal collecting pail", 1),
 ("tapper_b", "Second rubber tapper", "Chapter 4", "a rubber tapper in a blue-grey shirt and dark trousers with a cloth cap and a small curved tapping knife at the belt", 1),
 ("titis", "Titis", "Chapter 4", "Titis, a tiny, shy spirit shaped like a single drop of milky white tree sap, with two big dark eyes, little stubby arms and a pale blue shine", 0),
 ("bee_spirit", "Bee spirit", "Chapter 5", "a fuzzy, polite, round bee spirit in gold and dark brown stripes with small clear wings", 0),
 ("hawker", "Satay hawker", "Chapter 6", "a night-market satay hawker in a cream singlet and a red apron, holding a palm-leaf fan", 1),
 ("family", "A mother at the market", "Chapter 6", "a mother in a blue dress holding a small child's hand, the child holding a yellow paper pinwheel", 1),
 ("ticket_taker", "Ticket-taker", "Chapter 6", "a stern little carnival spirit whose face is a round cream clock-like dial, in a plum uniform with gold trim and a hole punch in hand", 0),
 ("carnival_vendor", "Sweets vendor", "Chapter 6", "a carnival sweets-vendor spirit with a body like a round red-and-cream striped sweet tin, a gold lid for a hat and a tray of toffee apples", 0),
 ("ringmaster", "The Ringmaster", "Chapter 6", RINGMASTER, 0),
 ("farmer", "Highland farmer", "Chapter 7", "a vegetable farmer in a green work shirt and a plain straw hat, holding a basket of cabbages", 1),
 ("surveyor", "Road surveyor", "Chapter 7", "a road surveyor in a cream shirt, long khaki trousers and a red cap, holding a rolled map", 1),
 ("stationmaster", "New stationmaster", "Chapter 8", "a stationmaster in a smart navy uniform and cap with gold buttons, holding a small brass bell", 1),
 ("moon_girl", "Girl who saw the moon", "Chapter 8", "a small girl in a pink dress with short dark hair, looking up in wonder", 1),
 ("watchman", "Night watchman", "Chapter 8", "a sleepy night watchman in an olive uniform with a torch in his hand", 1),
 ("keeper", "The Keeper of Silence", "Chapter 8", KEEPER, 0),
 ("maya_echo", "Echo of Maya", "Chapter 10", "Maya, a brave young railway worker of 1951 in a navy work jacket with a brass badge and a railway lantern in one hand, with a kind smile and a faint golden glow", 0),
 ("seri_echo", "Echo of Seri", "Chapter 10", "Seri, a graceful adult guardian spirit made of soft white and pale blue light, with long shining hair, a flowing robe and a small gold star at the forehead", 0),
 ("keeper_ep", "The Oathkeeper", "Epilogue", "a thin man-shaped spirit with tidy dark hair, a gentle, relieved smile and a clean blue coat with a small gold badge, holding a handful of tickets; he is " + KEEPER.split(", a tired")[0] + " after he has found peace", 0),
]
for cid, title, part, desc, human in CAST:
    note = "Draft only until the Chapter 7 cultural check is done." if cid in ("farmer", "surveyor") else ""
    add("char_" + cid, "Characters", title, part, f"A character sheet of {desc}." + (HUMAN if human else ""), TURN,
        palette=_palette(cid), ref="mock" if cid in MOCKUP_COLOURS else "style", out=f"assets/characters/{cid}.png", note=note)

FACES = {"bobo": "a wide salesman's smile", "conductor": "lonely, the flame inside the lantern low",
         "nenek_arus": "gentle and fading", "titis": "shy, peeking up", "ringmaster": "a grand, slightly nervous grin",
         "keeper": "weary and closed", "maya_echo": "brave and kind", "seri_echo": "calm and loving", "keeper_ep": "relieved, smiling a little"}
_cast = {c[0]: c for c in CAST}
for cid, mood in FACES.items():
    _, title, part, desc, _h = _cast[cid]
    add("bust_" + cid, "Dialogue pictures", title + " for dialogue", part, f"A waist-up dialogue picture of {desc}. Expression: {mood}.",
        PORTRAIT, palette=_palette(cid), ref="self", out=f"assets/busts/{cid}.png and assets/portraits/{cid}.png")

# 3. Object spirits and things on the map -----------------------------------------
THINGS = [
 ("old_kettle", "Old Kettle", "Chapter 1", "Old Kettle, a battered grey tin kettle spirit with one eye open, one eye shut, a bent spout like a nose and a knowing half-smile", 1),
 ("clockkeeper", "The Clockkeeper", "Chapter 1", "the Clockkeeper, a big round wooden station clock spirit with a cream dial for a face, plain tick marks, brass hands shaped like a moustache and patient eyes", 1),
 ("index", "Index", "Chapter 9", "Index, a prim librarian spirit shaped like a small wooden card-catalogue cabinet, with little brass-handled drawers, cream cards poking out, round spectacles and thin arms", 1),
 ("mr_slot", "Mr Slot", "Chapter 1", "Mr Slot, a cheerful red pillar post box spirit whose letter slot is a smiling mouth, with two friendly eyes above it", 0),
 ("old_pole", "Old Pole", "Chapter 2", "Old Pole, an ancient wooden jetty post spirit with a wrinkled face in the wood grain, a rope for a scarf and a tuft of river weed on top", 0),
 ("postcard_marker", "Dropped postcard", "Chapter 1", "a cream postcard with a small red stamp, lying at an angle with a tiny sparkle", 0),
 ("slip_marker", "Glowing slip", "Chapter 1", "a narrow slip of pale teal light, like a ticket made of glow, floating with two small sparkles", 0),
 ("veil_boat", "The Veil boat", "Chapter 2", "a long, quiet, dark violet wooden boat with a glowing gold lantern at each end and nobody aboard", 0),
 ("lost_thing", "Lost thing", "Chapter 2", "a golden four-pointed sparkle over a small half-buried bundle, marking something lost", 0),
 ("paper_barge", "Paper barge", "Chapter 2", "a flat brown river barge stacked high with cream paper bales tied with string", 0),
 ("radio_glow", "Elias's radio", "Chapter 3", "an old wooden valve radio with a round cloth speaker and a warm amber glowing dial", 0),
 ("lorry", "Estate lorry", "Chapter 3", "a small, rounded dark green 1950s estate lorry with a wooden cargo bed and yellow headlamps, seen from the front at an angle", 0),
 ("ghost_train", "Ghost Train", "Chapter 6", "a fairground ghost-train car with no wheels, floating, indigo and gold, with a friendly painted ghost face and a swinging lantern", 0),
 ("caravan", "Carnival caravan", "Chapter 6", "a painted wooden carnival wagon in red and plum with a curved roof, gold trim and a small lit window", 0),
 ("lantern_post", "Lantern Path post", "Chapter 7", "a dark wooden post with one round paper lantern glowing warm moonlight gold", 0),
 ("world_tear", "Tear between worlds", "Chapter 8", "a tall, jagged tear hanging in the air like ripped paper, bright white-violet inside with gold edges and drifting sparks", 0),
 ("hidden_page", "Maya's hidden page", "Chapter 9", "one old cream page, softly glowing, folded once, with a small red ribbon and only soft wavy lines where the writing would be", 0),
 ("crossing_door", "Golden door", "Chapter 9", "a tall arched door made of warm gold light, slightly open, with white light spilling out", 0),
 ("dawn_train", "First train of tomorrow", "Chapter 10", "the front of a small red-and-cream railcar made partly of golden morning light, with round friendly headlamps and a blank sign panel", 0),
]
for cid, title, part, desc, face in THINGS:
    add("prop_" + cid, "Objects", title, part, f"{desc[0].upper()}{desc[1:]}.", PROP, palette=_palette(cid),
        out=f"assets/characters/{cid}.png")
    if face:
        add("bust_" + cid, "Dialogue pictures", title + " for dialogue", part,
            f"A waist-up dialogue picture of {desc}.", PORTRAIT, palette=_palette(cid),
            ref="self", out=f"assets/busts/{cid}.png and assets/portraits/{cid}.png")

# 4. Enemies and bosses --------------------------------------------------------------
FOES = [
 ("leafling", "Leafling", "Prologue", "a Leafling, a round little ball of overlapping bright green leaves with a cream face, big worried eyes, rosy cheeks and two leaf ears", 0),
 ("thornkeeper", "Thornkeeper", "Prologue", "the Thornkeeper, a towering ancient tree guardian of cracked brown bark, with fierce glowing yellow eyes, a beard of green leaves, broken branches for horns and huge fists wrapped in vines", 1),
 ("ticket_moth", "Ticket Moth", "Chapter 1", "a mischievous moth with wings made of torn cream paper tickets with small punched holes, and a fuzzy brown body", 0),
 ("dust_bundle", "Dust Bundle", "Chapter 1", "a grumpy rolling ball of grey-brown dust, string and paper scraps with two pale eyes", 0),
 ("signal_flicker", "Signal Flicker", "Chapter 1", "a wispy spirit living in a small black railway signal lamp, with one red light, one green light and thin spark arms", 0),
 ("paper_moth_monarch", "Paper Moth Monarch", "Chapter 1", "the Paper Moth Monarch, a huge, haughty moth queen with wide layered wings made of chewed cream tickets, a gold crown-like crest, a dark violet furry body and red eye spots on the wings", 1),
 ("memory_moth", "Memory Moth", "Chapter 1", "a pale lavender ghostly moth with soft teal glowing wing edges, carrying a faint slip of light", 0),
 ("fog_porter", "Fog Porter", "Chapter 1", "a hunched railway porter made only of blue-grey fog, with a flat cap, no face except two dim gold eyes, lifting a heavy trunk", 0),
 ("lost_luggage", "Lost Luggage", "Chapter 1", "a cross old brown leather suitcase creature, its lid open like a mouth with brass-clasp teeth and a sock for a tongue", 1),
 ("conductor", "The Forgotten Conductor", "Chapter 1", CONDUCTOR + ", swinging a ticket punch in one long arm while violet mist curls round his coat", 1),
 ("driftnet_tangle", "Driftnet Tangle", "Chapter 2", "a crawling tangle of old fishing net, cork floats, river weed and driftwood with two eyes shining from inside", 0),
 ("silt_wisp", "Silt Wisp", "Chapter 2", "a floating swirl of brown river mud with a flame-like shape, pale blue water drops and sly eyes", 0),
 ("rust_crab", "Rust Crab", "Chapter 2", "a stout crab made of rusty orange-red metal scrap, with one oversized pincer like a pair of pliers", 0),
 ("barnacle_bell", "Barnacle Bell", "Chapter 2", "the Barnacle Bell, a great green-bronze bell crusted with cream barnacles, with an anxious face on its side and a swinging clapper for a tongue, dripping water", 1),
 ("undertow", "The Undertow", "Chapter 2", "the Undertow, a huge dark blue whirlpool creature knotted from river water, fishing nets, lost sandals, letters and a bicycle wheel, with two sad pale eyes and grasping water arms", 1),
 ("ink_blot", "Ink Blot", "Chapter 3", "a bouncing splash of black ink with violet highlights, one wide eye and dripping edges", 0),
 ("typeset_beetle", "Typeset Beetle", "Chapter 3", "a heavy beetle whose shell is built of grey metal printing blocks with blank faces, with brass legs", 0),
 ("blank_clerk", "The Blank Clerk", "Chapter 3", "the Blank Clerk, a tall, stiff office spirit made of white paper sheets, with a completely blank face, black ink hands and tie, holding a giant rubber stamp and an open empty ledger", 1),
 ("latex_lurker", "Latex Lurker", "Chapter 4", "a slow, gooey cream-white blob of tree latex dripping from a small collecting cup it wears as a hat", 0),
 ("grove_shade", "Grove Shade", "Chapter 4", "a thin, dark green shadow shaped like a leaning sapling, with pale green eyes and long twig fingers", 0),
 ("fear_shadow", "The Fear-Shadow", "Chapter 4", "the Fear-Shadow, a looming night-black shape like a giant bent tree and a cloak in one, with violet edges, wide hollow violet eyes and branch-like hands, spooky but not gory", 1),
 ("thorn_sprite", "Thorn Sprite", "Chapter 5", "a prickly little dark green bramble sprite with red thorn spikes for hair and a cheeky scowl", 0),
 ("pollen_puff", "Pollen Puff", "Chapter 5", "a drowsy, round, fluffy yellow pollen ball with half-closed eyes and small pink petals floating round it", 0),
 ("forgetting_bloom", "The Forgetting Bloom", "Chapter 5", "the Forgetting Bloom, a giant invented purple flower with heavy layered petals, a pale sleepy face in the centre, thick coiling vines and drifting cream pollen", 1),
 ("funhouse_double", "Funhouse Double", "Chapter 6", "a wobbly, stretched mirror reflection of a small child-shaped figure, made only of pale silver-blue glass with a crooked copied smile", 0),
 ("balloon_imp", "Balloon Imp", "Chapter 6", "a naughty red balloon imp with tiny horns, a tied-knot tail, a cream string and a puffed-up grin", 0),
 ("ringmaster", "The Ringmaster of Maybe", "Chapter 6", RINGMASTER + ", twirling his cane as confetti and playing-card shapes burst around him", 1),
 ("mist_wisp", "Mist Wisp", "Chapter 7", "a small curl of cold white mist with pale blue shading and calm, narrow eyes", 0),
 ("stone_silencer", "Stone Silencer", "Chapter 7", "a squat pillar of violet-grey stone with no mouth, one stone finger raised as if to say hush, and deep indigo cracks", 0),
 ("hush", "The Hush", "Chapter 7", "the Hush, a huge heavy cloud of dark indigo silence like a thick folded blanket, with pale blue-grey rings of frozen sound around it and two dim eyes", 1),
 ("tear_sprite", "Tear Sprite", "Chapter 8", "a jagged little violet sprite like a torn scrap of night sky, with white glowing edges and a crackling grin", 0),
 ("riptide_wraith", "Riptide Wraith", "Chapter 8", "the Riptide Wraith, a tall wraith of dark blue river water with white foam hair, wearing lost sandals, a fishing hat and a school bag", 1),
 ("lantern_glutton", "Lantern Glutton", "Chapter 8", "the Lantern Glutton, an enormous, round, greedy red paper-lantern spirit with an open mouth full of smaller glowing lanterns and tiny grabbing hands", 1),
 ("echo_1951", "Echo of 1951", "Chapter 8", "the Echo of 1951, a ghostly figure of grey smoke, rain and steam in the outline of an old locomotive front, with one pale round headlamp for an eye", 1),
 ("keeper", "The Keeper of Silence", "Chapter 9", KEEPER + ", one inky hand raised, loose blank pages and ribbons of black ink circling him", 1),
 ("erased_page", "Erased Page", "Chapter 9", "a fluttering sheet of old white paper with torn corners, faint grey rubbed-out smudges and two empty holes for eyes", 0),
 ("ink_wraith", "Ink Wraith", "Chapter 9", "a lean, black, dripping ink spirit with a hood shape, long smeared arms and dull violet eyes", 0),
 ("silence_shard", "Silence Shard", "Chapter 10", "a floating sharp crystal of dark indigo glass with pale blue-white edges and one closed eye inside", 0),
 ("great_silence", "The Great Silence", "Chapter 10", "the Great Silence, a colossal near-black shape like a tall wave and a grey coat with nobody inside, with drifting blank pages, faint blue-grey rings and one enormous pale closed eye", 1),
]
for cid, title, part, desc, boss in FOES:
    both = cid in _cast
    n = 160 if boss else 96
    pid = ("battle_" if both else "enemy_") + cid
    out = f"assets/battle/{cid}.png" + ("" if both else f" and assets/characters/{cid}.png")
    add(pid, "Bosses" if boss else "Enemies", title, part, f"A game {'boss' if boss else 'enemy'}: {desc}.",
        BATTLE.format(d="RIGHT", n=n), palette=_palette(cid), ref="self" if both else "mock" if cid in MOCKUP_COLOURS else "style", out=out)

# 5. Map tiles ----------------------------------------------------------------------
TILES = [
 ("tiles_1", "Forest home tiles", "Prologue", [
  ("grass", "short green grass"), ("path", "sandy dirt path"), ("flowers", "green grass with small yellow flowers"),
  ("tree", "one round leafy green tree on grass"), ("water", "calm blue water with light ripples"),
  ("house", "warm brown wooden plank wall"), ("door", "dark wooden door with a brass knob"), ("sign", "small wooden signpost, blank, on grass"),
  ("root", "thick purple-brown giant tree root with a gold glint"), ("exit", "sandy path with a green leafy arrow pointing up"),
  ("stall", "red-and-cream striped market awning"), ("crate", "wooden crate"),
  ("dark_grass", "deep blue night grass"), ("root_wall", "wall of tangled dark violet roots"),
  ("glowcap", "deep blue night grass with small glowing teal mushrooms"), ("stone", "flat pale stepping stone in blue water")]),
 ("tiles_2", "Roots, rooms and village tiles", "Prologue", [
  ("pit", "black drop with a worn gold-painted edge"), ("bridge", "woven brown root bridge over black"),
  ("echo_marker", "standing stone with a glowing blue spiral on night grass"), ("moss_marker", "standing stone covered in green moss on night grass"),
  ("bridge_post", "broken wooden bridge post at the edge of black"), ("gate", "gate of woven violet roots with a gold keyhole"),
  ("floor", "light brown wooden floorboards"), ("wall", "dark brown timber wall"),
  ("bed", "small bed with a red blanket and cream pillow"), ("table", "wooden table top"),
  ("rug", "blue woven rug with a gold edge"), ("laterite", "red-orange earth road"),
  ("shophouse", "cream shophouse wall with a small red-tiled roof edge and shutter"), ("fence", "cream picket fence on grass"),
  ("jetty", "weathered grey-brown jetty planks"), ("veil", "shimmering violet and teal curtain of light")]),
 ("tiles_3", "Station and shop tiles", "Chapter 1", [
  ("tile_floor", "cream and pale grey checked floor tiles"), ("counter", "dark wooden shop counter"),
  ("shelf", "wooden shelf of jars and tins"), ("coins", "scattered silver and copper coins on cream floor tiles"),
  ("desk", "wooden desk with papers and an ink pad"), ("goods_crate", "large slatted goods crate with rope"),
  ("lever", "iron railway lever with a red handle, leaning left"), ("lever_on", "the same iron lever with a green handle, leaning right"),
  ("rail", "railway track running left to right on brown gravel"), ("signboard", "hanging dark wooden shop sign with a gold frame, blank"),
  ("nest", "moth nest of chewed cream paper"), ("bus", "green country-bus side panel with a cream stripe"),
  ("bus_door", "green folding bus door with dark glass"), ("bus_seat", "brown leather bench seat with a red cushion"),
  ("trunk", "brown travelling trunk with brass corners"), ("platform", "pale stone railway platform with a cream edge line")]),
 ("tiles_4", "Veil and river tiles", "Chapter 1", [
  ("roof", "violet-grey train-carriage roof panels"), ("veil_sky", "deep violet night sky with a few stars"),
  ("halt", "violet-grey stone platform slabs"), ("mud", "wet brown mud"),
  ("log", "floating brown log in blue water"), ("tide_post", "carved brown tide post with wave notches"),
  ("mangrove", "dark green mangrove tree with arching roots"), ("crate_float", "wooden crate top floating in blue water"),
  ("pillar", "tall barnacled wooden jetty pillar"), ("bell_floor", "wet blue-green stone floor"),
  ("riverbed", "dim blue-grey sandy riverbed"), ("deep", "very dark blue deep water"),
  ("mast", "grey metal radio mast base with a gold light"), ("photo", "framed faded photograph on a wooden wall"),
  ("lantern_street", "violet night street stones with warm gold lantern light"), ("spill", "glowing pale blue spirit water flooding a street")]),
 ("tiles_5", "Grove, garden, carnival and highland tiles", "Chapter 4", [
  ("rubber_tree", "slim rubber tree with a pale spiral cut and a small cup"), ("shadow_tree", "black and violet frightened shadow tree"),
  ("estate_path", "brown packed-earth estate track"), ("dead_vine", "tangle of dry brown vines"),
  ("vine_bridge", "bridge of fresh green vines over water"), ("blossom", "one large closed pink blossom on grass"),
  ("mirror", "tall silver-blue funhouse mirror"), ("mirror_shown", "the same mirror frame open as a glowing violet doorway"),
  ("carnival_floor", "plum and gold checked carnival boards"), ("tent", "red-and-cream striped tent canvas"),
  ("mist", "thick white mist"), ("moss", "soft green moss"),
  ("pitcher", "green pitcher plant with a pink rim on moss"), ("silent_stone", "smooth violet-grey standing stone with one dark line"),
  ("rubble", "broken grey stone rubble"), ("oath_stone", "tall pale grey standing stone with a glowing gold circle")]),
 ("tiles_6", "Archive and crossing tiles", "Chapter 7", [
  ("rock", "rough grey-brown cliff rock"), ("archive_floor", "dark violet polished floor tiles"),
  ("archive_shelf", "tall brown bookshelf packed with cream files"), ("archive_gate", "closed violet metal gate with a gold keyhole"),
  ("gate_open", "dark violet floor with the gold frame of an open gate"), ("memory_page", "reading desk with one glowing cream page"),
  ("void", "near-black empty space with faint violet specks"), ("lantern_bridge", "warm wooden bridge planks with gold light at the edges"),
  ("lantern_dark", "unlit grey-violet lantern on a post"), ("lantern_lit", "the same lantern lit bright gold"),
  ("silence_wall", "wall of dark indigo glass with pale blue lines"), ("crossing_floor", "gold and cream checked stone floor")]),
]
for pid, title, part, cells in TILES:
    rows = len(cells) // 4
    listing = "\n".join(f"Row {r + 1}: " + "; ".join(f"({c + 1}) {cells[r * 4 + c][1]}" for c in range(4)) + "." for r in range(rows))
    shape = "a square image" if rows == 4 else "a landscape 4:3 image"
    add(pid, "Map tiles", title, part,
        f"A sheet of {len(cells)} map tiles for a top-down pixel RPG: {shape} cut exactly into {rows} rows of 4 equal square cells.\n{listing}",
        "Layout: every cell is one complete square tile seen from above, filled right to its edges. No gaps, no grid lines, "
        "no frames and no labels between cells. Ground, water, wall and floor cells are one even texture from edge to edge: the same "
        "brightness at the edges as in the middle, with no darker border, no tufts, plants or banks round the sides, and nothing "
        "that stands out, because each one repeats hundreds of times side by side. Objects fill their cell almost to its edges, "
        "with only a sliver of ground showing. Each tile must still read when shrunk to 16 by 16 pixels, so use very few, very large shapes. "
        "All tiles share the same light, scale and palette.", clear=False,
        out=f"{len(cells) + (1 if pid == 'tiles_5' else 0)} files in assets/tiles/", names=[c[0] for c in cells],
        note="Count the cells before you save it. If one is missing or out of order, ask for it again.")

# 6. Battle backgrounds ----------------------------------------------------------------
BACK = [
 ("forest", "Spirit forest", "Prologue", "A glade among giant purple-brown tree roots at dusk, with soft teal glowing mushrooms, and short grass underfoot"),
 ("station", "Goods shed and rail yard", "Chapter 1", "A 1960s Malaysian railway yard in late afternoon, with a timber goods shed, a signal post and stacked crates behind, and red-brown gravel underfoot"),
 ("veil_train", "Veil train", "Chapter 1", "Inside an old third-class railway carriage at night, with wooden benches and windows showing a violet starry sky, and worn floorboards underfoot"),
 ("river", "River and mangroves", "Chapter 2", "A moonlit mangrove riverbank, with arching roots, dark water and tiny snail-shell lanterns on far stilt houses, and damp sand underfoot"),
 ("veil_town", "Kencana-in-the-Veil", "Chapter 3", "A quiet violet twin of a 1960s shophouse street, with blank shop signs, a radio mast and paper sheets drifting, and pale stone slabs underfoot"),
 ("rubber_grove", "Rubber grove at midnight", "Chapter 4", "Neat rows of slim rubber trees at midnight, each with a small collecting cup, with blue moonlight, and dark leaf litter underfoot"),
 ("flowers", "Thousand Flowers", "Chapter 5", "An ancient forest garden with banks of giant flowers in pink, gold and violet, some drooping, and soft grass underfoot"),
 ("carnival", "Midnight carnival", "Chapter 6", "A midnight carnival, with red-and-cream tents, strings of coloured bulbs and a ferris wheel, and plum-and-gold boards underfoot"),
 ("mountains", "Cloud Range", "Chapter 7", "An invented misty mountain cloud forest, with mossy trees, ferns, pitcher plants and pale peaks above a sea of cloud, and bare rock and moss underfoot. No buildings, carvings or cultural motifs"),
 ("lantern_moon", "Lantern Moon night", "Chapter 8", "A 1960s shophouse street under a huge golden full moon, with paper lanterns, glowing violet tears in the sky, and wet violet street stones underfoot"),
 ("archive", "The Archive", "Chapter 9", "A vast, quiet library between worlds, with brown shelves of cream files rising out of sight into violet dark, and a polished dark violet floor underfoot"),
 ("crossing", "The First Crossing", "Chapter 10", "A bridge plaza of warm wood and gold light floating in a near-black void, with rows of lanterns and a far gold doorway, and gold-and-cream stone underfoot"),
]
for bid, title, part, desc in BACK:
    add("backdrop_" + bid, "Battle backgrounds", title, part, desc + ".", BACKDROP, clear=False, out=f"assets/backdrops/{bid}.png",
        note="Draft only until the Chapter 7 cultural check is done." if bid == "mountains" else "")

# 7. Story pictures ----------------------------------------------------------------------
R, L = RENO, LUMI
SCENES = [
 ("team_spirit_cyclone", "Spirit Cyclone", "Prologue", "Reno and Lumi leap together inside a huge spiral of green wind, blue light and flying leaves, both shouting with joy, like the Spirit Cyclone picture in the mockup but with no words"),
 ("team_guardian_bloom", "Guardian Bloom", "Chapter 1", "Reno and Lumi stand back to back, hands raised, inside a giant glowing pink and gold flower that closes round them like a shield"),
 ("team_promise_renewed", "Promise Renewed", "Chapter 10", "Reno holds up an old brass railway token and Lumi holds up a ball of white light, their hands joined, as gold light and hundreds of small lanterns burst out of the dark behind them"),
 ("title", "Title screen", "Prologue", "The title picture from the attached mockup, without its logo, menu or words. Reno and Lumi are large at the lower left, waist up: Reno grins with one fist raised and Lumi floats beside him with her hair streaming. Behind them is a jungle village of wooden tree houses and rope bridges at sunset, with a violet and orange sky. The top left is calm sky, left clear for the logo, and the right third is darker forest, left clear for the menu"),
 ("chapter_01", "The Last Train to Bandar Senja", "Chapter 1", "Reno and Lumi stand on the roof of an old steam train speeding under a violet, starry sky. Reno holds the trailing end of Lumi's sash, thrilled, while Lumi floats ahead"),
 ("chapter_02", "Whispers Along the River", "Chapter 2", "Reno and Lumi ride a long, dark boat with a gold lantern at each end, on a moonlit river between mangroves, nobody rowing"),
 ("chapter_03", "The Town That Forgot Its Name", "Chapter 3", "Reno and Lumi stand in a 1960s riverside trading street of shophouses where every signboard is blank, while blank sheets of paper blow past"),
 ("chapter_04", "The Rubber Grove at Midnight", "Chapter 4", "Reno and Lumi kneel in a moonlit rubber grove beside a tiny, shy, white sap-drop spirit, sheltered by the light of one lantern while long shadows lean in"),
 ("chapter_05", "A Thousand Flowers, One Promise", "Chapter 5", "Reno and Lumi walk a narrow path through flowers taller than they are, in pink, gold and violet, with sunbeams falling and petals drifting"),
 ("chapter_06", "The Midnight Carnival", "Chapter 6", "Reno and Lumi stand in silhouette at the entrance of a glowing midnight carnival, with striped tents, a ferris wheel and floating paper lanterns"),
 ("chapter_07", "The Guardian of the Eastern Mountains", "Chapter 7", "Reno and Lumi, very small, look up at a giant sleeping boulder covered in ferns and moss with two green eyes just opening, in an invented misty cloud forest. No buildings, carvings or cultural motifs"),
 ("chapter_08", "The Night the Worlds Touched", "Chapter 8", "Reno and Lumi stand on a shophouse rooftop under an enormous golden moon, while three glowing violet-white tears open in the sky above the town"),
 ("chapter_09", "The Keeper of Forgotten Years", "Chapter 9", "Reno and Lumi stand tiny between endless towering shelves of files, facing a distant thin figure in a grey coat at a lamplit desk"),
 ("chapter_10", "Where Two Worlds Meet", "Chapter 10", "Reno and Lumi walk hand in hand across a long bridge of gold lanterns over a black void, towards a bright doorway in the middle"),
 ("epilogue", "The First Train of Tomorrow", "Epilogue", "Reno and Lumi lean out of the window of a red-and-cream railcar at sunrise, waving, as it leaves a small 1960s Malaysian station decorated with flowers"),
]
for sid, title, part, desc in SCENES:
    who = f" Reno is {R.split(', ', 1)[1]}. Lumi is {L.split(', ', 1)[1]}."
    add("scene_" + sid, "Story pictures", title, part, desc + "." + who, SCENE, clear=False, ref="duo", out=f"assets/scenes/{sid}.png",
        note="Draft only until the Chapter 7 cultural check is done." if sid == "chapter_07" else "")

# 7b. Whole painted maps -------------------------------------------------------------------
MAPS = {
 "KA-01": "the village square of a hidden forest-spirit village at golden dusk: a huge ancient tree at the top, right of centre, with a wide leafy crown, a thick brown trunk, spreading roots, and lanterns in its branches; four wooden houses with golden thatched roofs, their doors on the lower side; three market stalls with red and white striped awnings; a round cobbled plaza with small grass patches; sandy paths; and a wooden jetty over a pond at the bottom right",
 "KA-02": "the cosy inside of a small tree-root cottage: wooden floor, a bed with a red blanket, a table and a woven rug, lit by a warm lantern",
 "KA-04": "a small forest market of striped awnings, crates of fruit and hanging lanterns among big trees",
 "KA-05": "a quiet hollow under giant glowing roots with a still pool, where the village elder lives",
 "KA-06": "a sunny forest training glade with flower patches and a small pond",
 "KA-07": "a dark, solemn clearing in front of a wall of ancient tangled roots, violet with faint gold light",
 "KA-08": "a deep blue underground cavern of giant roots, glowing mushrooms, thin waterfalls and black drops",
 "SM-01": "a warm riverside Malaysian village in the 1960s in morning sun: a red-earth road, timber and plaster shophouses, coconut palms and picket fences",
 "SM-02": "a riverside market lane and wooden fishing jetty in a 1960s village, with stalls and moored sampans",
 "SM-03": "the inside of a 1960s Malaysian coffee shop: patterned floor tiles, marble-topped round tables, bentwood chairs, a wooden counter and shelves of cups and tins",
 "SM-04": "the inside of a tiny 1960s sundry shop: shelves of jars and tins, sacks of rice and a wooden counter",
 "SM-05": "a red-earth country road with a simple wooden bus shelter, palms and long grass, and a green 1960s country bus parked where the plan shows it",
 "TR-01": "the inside of a 1960s country bus from above: wooden floor, brown leather bench seats and a luggage rack of sacks and baskets",
 "BS-01": "the forecourt of a small colonial-era railway station in a 1960s town: cream walls, red-tiled roofs, red earth and flower beds, in late afternoon light",
 "BS-02": "the inside of a 1960s station hall: cream and grey floor tiles, a ticket counter, wooden benches, a stationmaster's desk",
 "BS-03": "the dusty inside of a timber railway goods shed with tall shelves and shafts of light",
 "BS-04": "a street of 1960s shophouses with covered walkways, wooden shutters and blank coloured signboards",
 "BS-05": "a railway yard of rusty tracks, sleepers, signal posts and brown gravel, fenced, at dusk",
 "BS-06": "a small station platform beside a railway track at dusk, with lamps, benches and a tiled roof edge",
 "VT-01": "the inside of an old wooden third-class railway carriage from above, with bench seats and violet light at the windows",
 "VT-02": "the inside of an old railway dining car from above, with small tables, brown seats, a serving counter and violet light at the windows",
 "VT-03": "the long roof of an old train from above, violet-grey panels, with a starry violet sky streaming past on both sides",
 "VT-04": "the inside of an old railway luggage van from above, with trunks and suitcases stacked along the walls",
 "VT-05": "the inside of an old guard's van from above, with a small desk, trunks and brass lamps, eerie violet light",
 "VT-06": "a lonely ghost railway platform of violet stone floating in a starry violet sky",
 "RV-01": "a wooden river landing at night with a long pier, a small boathouse and moonlit water",
 "RV-02": "a mangrove swamp at night, with arching roots, muddy banks and dark water",
 "RV-03": "a village of river spirits on stilts: driftwood houses, reed roofs, snail-shell lanterns and plank walkways over dark water",
 "RV-04": "a half-sunken old ferry jetty, with broken decks, barnacled pillars and a flooded stone bell house",
 "RV-05": "a dreamlike dry riverbed deep under a river, with blue light, drifting bubbles and scattered lost things at the edges",
 "RV-06": "a still, hidden river pool ringed with mangroves and flowers, reflecting the stars",
 "BK-01": "a busy 1960s river wharf in front of a row of shophouses, with paper bales, planks and blank signboards",
 "BK-02": "the inside of a 1960s radio repair shop: shelves of old valve radios, spools of wire and a workbench",
 "BK-03": "the inside of a 1960s photo studio: a painted backdrop, a big desk, a rug and framed photographs",
 "BK-04": "the violet spirit twin of a 1960s shophouse town, quiet and half-faded, with pale stone streets under a starry sky",
 "BK-05": "a grand, silent records hall with tall shelves of blank ledgers and a cream and grey tiled floor",
 "GT-01": "an estate road at night between rows of slim rubber trees, with a small wooden workers' house",
 "GT-02": "a rubber grove at midnight, neat rows of slim trees with collecting cups, blue moonlight and long shadows",
 "GT-03": "a clearing beside an old timber smokehouse at night, ringed by rubber trees, with a soft pale glow",
 "SB-01": "an old forest trail half swallowed by flowers and dry brown vines",
 "SB-02": "an ancient garden of a thousand giant flowers in pink, gold and violet, crossed by a clear stream",
 "SB-03": "a round clearing at the heart of a flower forest, where the petals are wilting to violet and grey",
 "PM-01": "a magical midnight night market and carnival: striped tents, strings of coloured bulbs, plum and gold boards underfoot, dark trees around",
 "PM-02": "a maze-like hall of tall silver-blue funhouse mirrors with a plum and gold checked floor",
 "PM-03": "a ghost-train ride platform with painted boards, a track and paper bats, playful and not scary",
 "PM-04": "the inside of a big circus tent: a round ring, empty seats at the edges and one spotlight",
 "EH-01": "invented green mountain foothills with vegetable terraces, pine-like trees and cool pale mist at the edges",
 "EH-02": "an invented mossy cloud forest, every branch and stone thick with green moss and ferns",
 "EH-03": "a rocky mountain pass between two natural cliffs, with grass and small ferns",
 "EH-04": "a bare mountain summit above a sea of cloud, with a path to one tall plain standing stone, under a huge moon",
 "LM-01": "a 1960s station street at night under a huge golden moon, with violet stones, paper lanterns and shophouses",
 "LM-02": "a 1960s shophouse street at night, flooded with glowing pale blue spirit water, with paper boats at the doorsteps",
 "LM-03": "a night market street under a golden moon, with stalls half faded into violet light",
 "LM-04": "a rainy railway platform at night in 1951, seen like an old memory in blue-grey and violet",
 "AR-01": "a vast library between worlds, with dark violet polished floors and tall brown shelves of cream files that fade into darkness",
 "AR-02": "a hushed reading room in a library between worlds, with reading desks lit by small gold lamps",
 "AR-03": "a lonely office at the end of an endless library, with one big desk under a lamp and shelves all round",
 "FC-01": "a warm wooden bridge crossing a black void, edged with small gold lights",
 "FC-02": "a round plaza of gold and cream stone floating in a black void, glowing at its centre",
 "EP-01": "a cheerful small railway station platform on a bright 1960s morning, with pots of flowers, benches and a railway track",
}
MAP_PART = {"KA": "Prologue", "SM": "Chapter 1", "TR": "Chapter 1", "BS": "Chapter 1", "VT": "Chapter 1", "RV": "Chapter 2",
            "BK": "Chapter 3", "GT": "Chapter 4", "SB": "Chapter 5", "PM": "Chapter 6", "EH": "Chapter 7", "LM": "Chapter 8",
            "AR": "Chapter 9", "FC": "Chapter 10", "EP": "Epilogue"}


def canvas(w, h):
    """The Gemini shape that needs the least empty border round a map of w by h tiles."""
    best = min(((1, 1), (4, 3), (16, 9)), key=lambda r: max(r[0] / r[1] / (w / h), (w / h) / (r[0] / r[1])))
    return f"{best[0]}:{best[1]}"


MAP_LAYOUT = (
    "Layout: one complete game map seen from above at a slight angle, like the village in the attached mockup, in a {shape} image "
    "with exactly the same framing as the attached floor plan.{bands} The plan is exact: every wall, path, door, tree, building, "
    "stretch of water and open space stays in the same place and at the same size, right to the edges. Paint over the plain blocks to turn them into "
    "one beautiful, continuous place. Open ground on the plan stays open and clearly walkable. Extra plants and details belong on the "
    "blocked areas, along the outer edge and against walls. A few may stand on wide open grass, but never on a path, in front of a door "
    "or in a narrow gap. Paths keep their full width all the way to the edge of the picture. Blocked areas "
    "look clearly blocked. No people, creatures, menus, arrows or grid lines."
)
for mid, desc in MAPS.items():
    mp = json.loads((ROOT / f"content/maps/{mid}.json").read_text())
    shape = canvas(mp["width"], mp["height"])
    a, b = (int(v) for v in shape.split(":"))
    exact = mp["width"] * b == mp["height"] * a
    layout = MAP_LAYOUT.format(shape=shape, bands="" if exact else " The solid black bands on the plan are not part of the map: keep them solid black and the same size.")
    notes = []
    if mid.startswith("EH"):
        notes.append("Draft only until the Chapter 7 cultural check is done.")
        desc += ". No carvings, houses or cultural motifs"
    if mid in ("RV-02", "RV-04"):
        notes.append("Wait on this one: the tide changes the ground while you play, so it needs its own plan.")
    add("map_" + mid, "Painted maps", mp["name"], MAP_PART[mid[:2]], f"A painted map of {desc}.", layout, clear=False,
        ref="style", out=f"assets/maps/{mid}.png", note=" ".join(notes))
    prompts[-1]["attach"].append(f"plan_{mid}.png")
    prompts[-1]["canvas"] = shape
    prompts[-1]["size"] = f"{mp['width'] * 16} x {mp['height'] * 16}"

# 8. Item icons -----------------------------------------------------------------------------
ICONS = [
 ("icons_1", "Prologue and early Chapter 1 items", "Prologue", [
  ("item_railway_token", "round old brass railway token with a simple wheel emblem"), ("item_lantern", "dusty brass lantern"),
  ("item_dewdrop_candy", "blue dewdrop-shaped candy in a twist wrapper"), ("item_gate_key", "old mossy iron key"),
  ("item_guardian_seed", "large purple seed with a gold glow"), ("item_bobo_parcel", "brown-paper parcel with a nibbled corner"),
  ("item_kaya_toast", "two slices of kaya toast with green jam"), ("item_moonleaf_bun", "round white bun on a green leaf"),
  ("item_starfruit_dumpling", "yellow star-shaped dumpling"), ("item_firefly_tea", "glass of tea glowing yellow"),
  ("item_postcard", "cream postcard with a red stamp"), ("item_label_fragments", "three torn scraps of a blue paper label")]),
 ("icons_2", "Station and train items", "Chapter 1", [
  ("item_parcel_a", "square brown parcel with red string"), ("item_parcel_b", "brown parcel with green string and a chewed corner"),
  ("item_parcel_c", "long brown parcel with blue string"), ("item_veil_ticket", "two cream tickets with a violet tick mark"),
  ("item_blank_punched_ticket", "blank cream ticket with one round hole"), ("item_slip_chalk", "narrow slip of glowing teal light"),
  ("item_conductors_whistle", "brass whistle on a cord"), ("equip_moth_wing_charm", "charm shaped like a papery moth wing"),
  ("equip_brass_lantern_hook", "curled brass hook"), ("item_carnival_stub", "torn red-and-gold ticket stub"),
  ("item_archive_ticket", "old violet-grey ticket with a gold edge"), ("item_clerks_ledger", "black ledger book with a small leaf stamp on the cover")]),
 ("icons_3", "River, town and food items", "Chapter 2", [
  ("item_river_rice_cake", "rice cake wrapped in a green leaf"), ("item_lotus_tea", "cup of pale pink lotus tea"),
  ("item_tide_verse_1", "small scroll with a blue wave symbol"), ("item_tide_pearl", "glowing blue-white pearl"),
  ("equip_bell_clapper", "heavy bronze bell clapper with a barnacle"), ("item_lost_toy_boat", "little wooden toy boat with a paper sail"),
  ("item_lost_bell", "rusty round bicycle bell"), ("item_lost_ring", "thin gold ring"),
  ("item_coconut_jelly", "coconut half filled with white jelly"), ("item_chrysanthemum_tea", "glass of pale gold tea with a yellow flower"),
  ("item_glass_valve", "glass radio valve with an amber glow"), ("equip_crystal_earpiece", "small earpiece with a clear blue crystal")]),
 ("icons_4", "Later items", "Chapter 4", [
  ("equip_sap_drop_charm", "clear cream sap drop on a cord"), ("equip_petal_brooch", "round brooch of pressed pink petals"),
  ("equip_jugglers_ribbon", "looped red and gold ribbon"), ("item_toffee_apple", "shiny red toffee apple on a stick"),
  ("item_sugarcane_juice", "tall glass of pale green sugarcane juice"), ("equip_moss_mantle", "small folded green moss cape"),
  ("item_cloud_honey", "honey jar with a white cloud-shaped lid"), ("item_oath_rubbing", "sheet of paper with a grey charcoal circle rubbing"),
  ("equip_lantern_charm", "crescent of golden moon on a cord"), ("equip_oathkeeper_pin", "small round gold and blue badge pin"),
  ("item_mayas_page", "folded old cream page with a red ribbon"), ("item_renewed_promise", "open scroll glowing gold with two small handprints, one green and one blue")]),
]
for pid, title, part, cells in ICONS:
    listing = "\n".join(f"Row {r + 1}: " + "; ".join(f"({c + 1}) {cells[r * 4 + c][1]}" for c in range(4)) + "." for r in range(3))
    add(pid, "Item icons", title, part,
        f"A sheet of 12 item icons for a pixel RPG: a landscape 4:3 image divided into an invisible grid of 3 rows of 4 equal square cells.\n{listing}",
        "Layout: one object centred in each cell with clear space all round it, never touching its neighbours. No grid lines, frames or labels. "
        "Each icon must still read when shrunk to 16 by 16 pixels, so use one bold shape each.",
        out=f"files in assets/icons/", names=[c[0] for c in cells],
        note="Count the icons before you save it. If one is missing or out of order, ask for it again.")

# One picture that serves several IDs.
ALIASES = {
    "tiles": {"mirror_false": "mirror"},   # must look identical: finding the false mirrors is the puzzle
    "icons": {"item_slip_laugh": "item_slip_chalk", "item_slip_cloth": "item_slip_chalk",
              "item_tide_verse_2": "item_tide_verse_1", "item_tide_verse_3": "item_tide_verse_1",
              "item_oneway_ticket": "item_carnival_stub"},
}
BOSSES = [f[0] for f in FOES if f[4]]
PARTS = ["Menus and UI", "Prologue"] + [f"Chapter {i}" for i in range(1, 11)] + ["Epilogue"]
KINDS = ["Menus and UI", "Characters", "Battle poses", "Dialogue pictures", "Enemies", "Bosses", "Objects", "Painted maps", "Map tiles",
         "Battle backgrounds", "Story pictures", "Item icons"]
prompts.sort(key=lambda p: (PARTS.index(p["part"]), KINDS.index(p["kind"])))

# The order to make things in: the parts a player meets first, then the rest of the story, then the painted maps.
PHASES = ["Prologue and menus", "Chapter 1 people", "Chapter 1 enemies and places", "Chapters 2 and 3", "Chapters 4 to 6",
          "Chapters 8 to 10 and the ending", "Maps, Prologue and Chapter 1", "Maps, Chapters 2 to 6",
          "Maps, Chapters 8 to 10 and the ending", "On hold"]


def phase_of(p):
    """1 to 10. Phase 10 waits: Chapter 7 for its cultural check, and the two tide maps for their own plan."""
    part, kind = p["part"], p["kind"]
    if p["id"] == "tiles_6":        # listed under Chapter 7, but it is archive and crossing tiles
        return 6
    if part == "Chapter 7" or p["id"] in ("map_RV-02", "map_RV-04"):
        return 10
    chapter = {"Menus and UI": 0, "Prologue": 0, "Epilogue": 11}.get(part) if not part.startswith("Chapter") else int(part.split()[1])
    if kind == "Painted maps":
        return 7 if chapter <= 1 else 8 if chapter <= 6 else 9
    if chapter == 0:
        return 1
    if chapter == 1:
        return 2 if kind in ("Characters", "Dialogue pictures", "Objects", "Battle poses") else 3
    return 4 if chapter <= 3 else 5 if chapter <= 6 else 6


# In a phase, characters come first because poses and dialogue pictures are made from them. Menus come after the cast.
ORDER = KINDS[1:7] + ["Battle backgrounds", "Story pictures", "Item icons", "Menus and UI", "Map tiles", "Painted maps"]
for p in prompts:
    p["phase"] = phase_of(p)
BUSTS = {p["id"][5:] for p in prompts if p["id"].startswith("bust_")}


def make_order(p):
    if p["phase"] == 10:            # already in chapter order
        return 0
    if p["kind"] == "Objects" and p["id"][5:] in BUSTS:     # a talking object is drawn before its dialogue picture
        return 0
    return ORDER.index(p["kind"])


prompts.sort(key=lambda p: (p["phase"], make_order(p)))


def main():
    out = ROOT / "docs/art"
    (out / "prompts.json").write_text(json.dumps(
        {"phases": PHASES, "parts": PARTS, "kinds": KINDS, "bosses": BOSSES, "aliases": ALIASES, "prompts": prompts}, indent=1, ensure_ascii=False) + "\n")
    md = ["# Gemini art prompts for Two Worlds", "",
          "Generated by `tools/art_prompts.py`. Edit that file, not this one. How to use the set: `docs/art/README.md`.", ""]
    for n, phase in enumerate(PHASES, 1):
        md += [f"## Phase {n}: {phase}", ""]
        for p in (p for p in prompts if p["phase"] == n):
            md += [f"### {p['title']} ({p['part']}, {p['kind'].lower()})", "", f"Save as `{p['file']}`. Attach: " +
                   (", ".join(f"`{a}`" for a in p["attach"]) or "nothing") + "." + (f" {p['note']}" if p["note"] else ""), "",
                   "```text", p["prompt"], "```", ""]
    (out / "GEMINI_PROMPTS.md").write_text("\n".join(md))
    print(len(prompts), "prompts")


if __name__ == "__main__":
    main()
