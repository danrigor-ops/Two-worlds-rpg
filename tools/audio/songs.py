"""Every tune in the game. One function per track; the name is the file name.

The main theme (THEME_A, THEME_B) comes back all through the game: on the title
screen, softly in the story scenes, in minor under the Lantern Moon and in the
last battle, and brightly in the epilogue. All tunes are original.
"""
from score import Song

THEME_A = ("G4:1 C5:1 E5:1.5 D5:.5 | C5:1.5 B4:.5 A4:2 | A4:1 C5:1 F5:1.5 E5:.5 | D5:3 r:1 |"
           "G4:1 C5:1 E5:1.5 G5:.5 | A5:1.5 G5:.5 E5:2 | F5:1 E5:.5 D5:.5 B4:1 D5:1 | C5:3 r:1")
CHORDS_A = "C | Am | F | G | C | Am | Dm,G | C"
THEME_B = ("A5:1.5 G5:.5 F5:1 C5:1 | G5:1.5 F5:.5 D5:2 | G5:1 E5:1 B4:1 E5:1 | C5:3 B4:.5 C5:.5 |"
           "A5:1.5 G5:.5 F5:1 A5:1 | G5:1 D5:1 B4:1 G5:1 | E5:2 D5:1 C5:1 | D5:3 r:1")
CHORDS_B = "F | G | Em | Am | F | G | C | G"
# The same theme in minor.
DARK_A = ("G4:1 C5:1 Eb5:1.5 D5:.5 | C5:1.5 Bb4:.5 Ab4:2 | Ab4:1 C5:1 F5:1.5 Eb5:.5 | D5:3 r:1 |"
          "G4:1 C5:1 Eb5:1.5 G5:.5 | Ab5:1.5 G5:.5 Eb5:2 | F5:1 Eb5:.5 D5:.5 B4:1 D5:1 | C5:3 r:1")
DARK_CHORDS_A = "Cm | Ab | Fm | G | Cm | Ab | Fm,G | Cm"
DARK_B = ("Ab5:1.5 G5:.5 F5:1 C5:1 | G5:1.5 F5:.5 D5:2 | G5:1 Eb5:1 Bb4:1 Eb5:1 | C5:3 Bb4:.5 C5:.5 |"
          "Ab5:1.5 G5:.5 F5:1 Ab5:1 | G5:1 D5:1 B4:1 G5:1 | Eb5:2 D5:1 C5:1 | D5:3 r:1")
DARK_CHORDS_B = "Fm | Bb | Eb | Ab | Fm | G | Cm | G"


def _keroncong(s, bar, chords, busy=True):
    """The gently rolling band behind a keroncong song: two small guitars trading
    offbeats, a plucked cello that never quite sits still, and a walking bass."""
    s.comp("cuk", bar, chords, "..x...x...x...x." if not busy else "..x..ox...x..ox.", 54, 0.2, 74, 0.015, 3)
    s.arp("cak", bar, chords, ["0212 0212 0212 0212".replace(" ", ""), "0213021302130212"], 40, 0.2, 69)
    s.arp("cellopluck", bar, chords, ["0..1.2.10..2.1..", "0..2.1.20.12.1.."], 62, 0.4, 48)
    s.bass("bass", bar, chords, ["R.......5.....5.", "R.......5...3..."], 78, 1.4, 33)


def title():
    s = Song(84, key=2, reverb=0.6, seed=11)
    s.add("flute", "flute", 92, 52, 70).add("violin", "violin", 78, 80, 70).add("cuk", "nylon", 66, 30, 40)
    s.add("cak", "nylon", 56, 98, 40).add("cellopluck", "pizz", 78, 72, 40).add("bass", "bass", 92, 64, 25)
    s.add("strings", "slowstrings", 58, 64, 80).add("celesta", "celesta", 60, 44, 80)
    for bar, ch in ((0, CHORDS_A), (8, CHORDS_B), (16, CHORDS_A)):
        _keroncong(s, bar, ch, bar > 0)
    s.melody("flute", 0, THEME_A, 86, chords=CHORDS_A)
    s.melody("violin", 8, THEME_B, 84, chords=CHORDS_B)
    s.melody("celesta", 8, "r:4 | r:2 G5:.5 B5:.5 D6:1 | r:4 | r:2 E5:.5 A5:.5 C6:1 | r:4 | r:2 G5:.5 B5:.5 D6:1 | r:4 | r:1 G5:1 B5:1 D6:1", 58)
    s.melody("flute", 16, THEME_A, 88, chords=CHORDS_A)
    s.melody("violin", 16, "E5:4 | C5:4 | C5:4 | B4:4 | E5:4 | C5:2 A4:2 | A4:2 G4:2 | G4:3 r:1", 58, legato=1.0)
    s.pads("strings", 8, CHORDS_B, 50, 60, 3)
    s.pads("strings", 16, CHORDS_A, 54, 60, 3)
    return s


def village():
    """Kampung Akar: a joget, the quick three-against-two dance of the Malay stage."""
    s = Song(124, key=0, reverb=0.4, seed=12)
    s.add("accordion", "accordion", 80, 50, 45).add("violin", "violin", 80, 82, 50).add("guitar", "nylon", 74, 96, 35)
    s.add("bass", "bass", 92).add("marimba", "marimba", 70, 34, 45).drumkit(78)
    a = ("D5:2t B4:t D5:2t G5:t B5:1 A5:2t G5:t | A5:2t G5:t E5:2t D5:t B4:2 | C5:2t E5:t G5:2t E5:t C5:1 E5:1 | D5:2t F#5:t A5:2t F#5:t D5:2 |"
         "D5:2t B4:t D5:2t G5:t B5:1 A5:2t G5:t | G5:2t E5:t B4:2t E5:t G5:2 | C5:2t B4:t A4:2t C5:t F#5:1 A5:1 | G5:3 r:1")
    ca = "G | G | C | D | G | Em | Am,D | G"
    b = ("E5:1 G5:2t E5:t B5:2 | D5:1 F#5:2t D5:t B4:2 | C5:2t D5:t E5:2t G5:t E5:1 C5:1 | B4:1 D5:1 G5:2 |"
         "A4:2t C5:t E5:2t C5:t A5:2 | F#5:2t A5:t D5:2t F#5:t A5:2 | G5:2t E5:t C5:2t E5:t G5:1 E5:1 | D5:1 E5:1 F#5:1 A5:1")
    cb = "Em | Bm | C | G | Am | D | C | D"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca)):
        s.comp("guitar", bar, ch, "x..o.xx..o.x", 62, 0.25, 62, 0.02, 3)
        s.bass("bass", bar, ch, ["R.....5..5..", "R.....5..3.."], 84, 0.8, 34)
        s.drums(bar, 8, loconga="X.....x..x..", hibongo="..xo.x..xo.x", lobongo="...x.....x..", tamb="o..o..o..o..", tri="x...........")
    s.melody("accordion", 0, a, 84, 0, 0.8, ca, 60)
    s.melody("violin", 8, a, 84, 0, 0.85, ca)
    s.melody("marimba", 8, "r:4 | r:2 D5:2t G5:t B5:1 | r:4 | r:2 A4:2t D5:t F#5:1 | r:4 | r:2 B4:2t E5:t G5:1 | r:4 | r:1 G4:2t B4:t D5:2t G5:t B5:1", 70)
    s.melody("violin", 16, b, 86, 0, 0.9, cb)
    s.pads("accordion", 16, cb, 46, 62, 3)
    s.melody("accordion", 24, a, 86, 0, 0.8, ca, 58)
    s.melody("marimba", 24, a, 60, 0, 0.8)
    return s


def town():
    """Sungai Melor: a 1960s dance-band cha-cha drifting out of the kopitiam."""
    s = Song(116, reverb=0.35, seed=13)
    s.add("clarinet", "clarinet", 88, 54, 45).add("vibes", "vibes", 82, 84, 55).add("guitar", "nylon", 74, 36, 30)
    s.add("bass", "bass", 96).add("trumpet", "mutetrumpet", 66, 74, 50).add("piano", "piano", 62, 46, 35).drumkit(72)
    a = ("C5:.5 A4:.5 C5:.5 F5:1 E5:.5 D5:1 | F5:.5 D5:.5 A4:1 C5:2 | D5:.5 Bb4:.5 D5:.5 G5:1 F5:.5 D5:1 | E5:1 G5:1 C5:2 |"
         "C5:.5 A4:.5 C5:.5 F5:1 G5:.5 A5:1 | F5:1 D5:1 A5:2 | Bb5:.5 A5:.5 G5:1 E5:.5 D5:.5 C5:1 | F5:2.5 r:1.5")
    ca = "F | Dm7 | Gm7 | C7 | F | Dm7 | Gm7,C7 | F"
    b = ("D5:1 F5:.5 Bb5:1.5 A5:1 | G5:1 E5:.5 C5:1.5 E5:1 | G5:1 E5:.5 C5:1.5 A4:1 | D5:1 F5:1 A5:2 |"
         "Bb5:1 A5:.5 F5:1.5 D5:1 | C5:1 E5:.5 G5:1.5 Bb5:1 | A5:1.5 G5:.5 F5:1 C5:1 | E5:1 D5:1 C5:1 r:1")
    cb = "Bb | C7 | Am7 | Dm | Bb | C7 | F | C7"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca)):
        s.comp("guitar", bar, ch, "..x..x..x...x.x.", 56, 0.22, 62, 0.01)
        s.bass("bass", bar, ch, ["R.....5.5.....3.", "R.....5.5.....R."], 86, 0.7, 33)
        s.drums(bar, 8, bell="x...o...x...o...", conga="....x.......x...", hiconga="..............xx", loconga="......x.........",
                shaker="o.x.o.x.o.x.o.x.", guiro="x...o.o.x...o.o.")
    s.melody("clarinet", 0, a, 84, 0, 0.88, ca)
    s.melody("vibes", 8, a, 80, 0, 1.0, ca, 54)
    s.melody("trumpet", 8, "r:4 | r:3 F5:.5 A5:.5 | r:4 | r:2 E5:.5 G5:.5 Bb5:1 | r:4 | r:3 F5:.5 D5:.5 | r:4 | r:2 A5:.5 C6:.5 F5:1", 66, 0, 0.6)
    s.melody("clarinet", 16, b, 86, 0, 0.92, cb)
    s.comp("piano", 16, cb, "....x.......x.x.", 50, 0.3, 66)
    s.melody("clarinet", 24, a, 86, 0, 0.88, ca)
    s.melody("vibes", 24, a, 62, 0, 1.0)
    s.comp("piano", 24, ca, "....x.......x.x.", 48, 0.3, 66)
    return s


def station():
    """Bandar Senja Station: soft brushes like a train idling, and a wistful accordion."""
    s = Song(92, swing=0.12, reverb=0.45, seed=14)
    s.add("accordion", "accordion", 76, 52, 55).add("piano", "piano", 74, 70, 45).add("guitar", "steel", 60, 34, 35)
    s.add("bass", "bass", 92).add("violin", "violin", 70, 86, 60).drumkit(66, 30, 40)
    a = ("F5:1.5 D5:.5 Bb4:1 D5:1 | G5:2 D5:1 Bb4:1 | C5:.5 Eb5:.5 G5:1 Bb5:1 G5:1 | F5:3 r:1 |"
         "F5:1.5 D5:.5 F5:1 Bb5:1 | A5:.5 G5:1.5 D5:2 | Eb5:1 C5:1 A4:1 C5:1 | Bb4:3 r:1")
    ca = "Bb | Gm | Eb | F7 | Bb | Gm | Cm,F7 | Bb"
    b = ("G5:1.5 F5:.5 Eb5:1 G5:1 | F5:1 D5:1 Bb4:2 | Eb5:1.5 D5:.5 C5:1 Eb5:1 | D5:3 r:1 |"
         "G5:1 Bb5:1 G5:1 Eb5:1 | F5:1 Bb5:1 D5:2 | E5:1.5 G5:.5 C5:1 E5:1 | F5:1 Eb5:1 C5:1 A4:1")
    cb = "Eb | Bb/D | Cm | Gm | Eb | Bb | C7 | F7"
    for bar, ch in ((0, ca), (8, cb), (16, ca)):
        s.comp("guitar", bar, ch, "o.x.o.x.", 54, 0.3, 60, 0.02)
        s.bass("bass", bar, ch, ["R.5.", "R.53"], 82, 0.95, 34)
        s.drums(bar, 8, kick="x...o...", snare="oox.oox.", hat=".o.o.o.o")
    s.melody("accordion", 0, a, 80, 0, 0.95, ca)
    s.melody("piano", 8, b, 80, 0, 0.95, cb, 50)
    s.pads("accordion", 8, cb, 38, 60, 3)
    s.melody("accordion", 16, a, 82, 0, 0.95, ca)
    s.melody("violin", 16, "D5:4 | D5:2 Bb4:2 | G4:2 Bb4:2 | A4:4 | D5:2 F5:2 | D5:4 | G4:2 A4:2 | D5:3 r:1", 58, 0, 1.0)
    return s


def veil_train():
    """The Veil train: wheels clicking over rail joints under a tune half remembered."""
    s = Song(126, reverb=0.6, seed=15)
    s.add("vibes", "vibes", 84, 50, 75).add("celesta", "celesta", 74, 82, 80).add("bass", "contrabass", 96, 64, 30)
    s.add("pizz", "pizz", 74, 36, 50).add("strings", "slowstrings", 66, 64, 80).add("clarinet", "clarinet", 74, 72, 70).drumkit(70, 45, 40)
    a = ("E5:1.5 A5:1.5 B5:1 | C6:2 B5:1 A5:1 | A5:1.5 F5:1.5 C5:1 | B4:1 E5:1 G#5:2 |"
         "E5:1.5 A5:1.5 B5:1 | D6:2 C6:1 A5:1 | B5:1.5 G#5:1.5 E5:1 | A5:3 r:1")
    ca = "Am | Am | F | E7 | Am | Dm | E7 | Am"
    b = ("F5:1.5 D5:1.5 A4:1 | E5:2 C5:1 A4:1 | D5:1.5 F5:1.5 Bb5:1 | G#5:2 B5:2 |"
         "A5:1.5 F5:1.5 D5:1 | C5:1.5 F5:1.5 A5:1 | G#5:1 B5:1 D6:1 B5:1 | E5:3 r:1")
    cb = "Dm | Am | Bb | E7 | Dm | F | E7 | E7"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca)):
        s.bass("bass", bar, ch, "R..R..5.", 82, 0.5, 33)
        s.comp("pizz", bar, ch, "..x..x..", 58, 0.3, 57, 0, 3)
        s.drums(bar, 8, snare="xo..xo..xo..xo..", rim="..o...o...o...o.", kick="x.......x.......", shaker="o.o.o.o.o.o.o.o.")
    s.melody("vibes", 0, a, 76, 0, 1.0, ca)
    s.melody("celesta", 8, a, 78, 0, 1.0, ca)
    s.pads("strings", 8, ca, 46, 57, 3)
    s.melody("clarinet", 16, b, 78, 0, 0.98, cb)
    s.pads("strings", 16, cb, 52, 57, 3)
    s.melody("vibes", 24, a, 78, 0, 1.0, ca, 50)
    s.melody("celesta", 24, a, 60, 1, 1.0)
    return s


def river():
    s = Song(84, 3, reverb=0.75, seed=16)
    s.add("flute", "flute", 88, 54, 85).add("harp", "harp", 88, 78, 70).add("cello", "cello", 74, 44, 70)
    s.add("strings", "slowstrings", 56, 64, 85).add("glock", "celesta", 56, 92, 90)
    a = ("A5:2 F5:1 | D5:2 F5:1 | A5:1 C6:1 A5:1 | G5:3 | Bb5:2 G5:1 | F5:2 D5:1 | F5:1 G5:1 D5:1 | E5:3 |"
         "A5:2 F5:1 | D5:2 F5:1 | A5:1 C6:1 F6:1 | E6:3 | D6:1 Bb5:1 G5:1 | E5:1 A5:1 C#5:1 | D5:3 | r:3")
    ca = "Dm | Bb | F | C | Gm | Dm | Bb | A | Dm | Bb | F | C | Gm | A | Dm | Dm"
    b = "C6:2 A5:1 | G5:2 E5:1 | Bb5:1 A5:1 G5:1 | F5:3 | D5:1 F5:1 Bb5:1 | A5:2 F5:1 | G5:1 F5:1 D5:1 | E5:3"
    cb = "F | C | Gm | Dm | Bb | F | Gm | A"
    end, cend = " | ".join(a.split("|")[8:]), " | ".join(ca.split("|")[8:])
    for bar, ch in ((0, ca), (16, cb), (24, cend)):
        s.arp("harp", bar, ch, ["012343", "013542"], 58, 1.6, 52)
        s.bass("cello", bar, ch, "R..", 58, 2.9, 36)
    s.melody("flute", 0, a, 78, 0, 1.0, ca)
    s.melody("cello", 16, b, 78, -1, 1.0, cb)
    s.melody("glock", 16, "r:3 | r:1 C6:1 G5:1 | r:3 | r:1 A5:1 D6:1 | r:3 | r:1 C6:1 F6:1 | r:3 | r:1 A5:1 E6:1", 54)
    s.melody("flute", 24, end, 82, 0, 1.0, cend)
    s.pads("strings", 8, cend, 42, 60, 3)
    s.pads("strings", 16, cb, 46, 60, 3)
    s.pads("strings", 24, cend, 50, 60, 3)
    return s


def forest():
    s = Song(96, reverb=0.65, seed=17)
    s.add("pan", "panflute", 84, 56, 75).add("marimba", "marimba", 84, 40, 50).add("kalimba", "kalimba", 88, 88, 60)
    s.add("bass", "bass", 84, 64, 35).add("strings", "slowstrings", 56, 64, 85).add("ocarina", "ocarina", 66, 76, 80).drumkit(62, 60)
    a = ("A4:.5 C5:.5 E5:1 D5:.5 E5:.5 G5:1 | F#5:1.5 E5:.5 D5:2 | E5:.5 G5:.5 A5:1 G5:.5 E5:.5 C5:1 | D5:3 r:1 |"
         "E5:.5 G5:.5 C6:1 B5:.5 G5:.5 E5:1 | F#5:1 A5:1 D5:2 | G5:1 E5:.5 D5:.5 B4:2 | A4:3 r:1")
    ca = "Am7 | D | Am7 | G | C | D | Em | Am"
    b = "G5:3 E5:1 | D5:3 B4:1 | C5:1 E5:1 A5:2 | G5:3 r:1 | A5:3 F5:1 | G5:2 E5:2 | F#5:1 D5:1 A5:2 | B5:3 r:1"
    cb = "C | G | Am | Em | F | C | D | Em"
    for bar, ch in ((0, "Am7 | D | Am7 | D"), (4, ca), (12, cb), (20, ca)):
        n = len(ch.split("|"))
        s.arp("marimba", bar, ch, ["0.2.1.3.2.1.2.1.", "0.2.3.1.2.4.2.1."], 58, 0.4, 57)
        s.arp("kalimba", bar, ch, ["..4...5.....3...", "......4...5....."], 60, 0.8, 60)
        s.bass("bass", bar, ch, "R.....5.R.......", 70, 1.0, 33)
        s.drums(bar, n, loconga="x.......o.......", hibongo="......o.....o.oo", shaker="o...o...o...o...", wood="..........o.....")
    s.melody("pan", 4, a, 80, 0, 0.95, ca)
    s.melody("ocarina", 12, b, 76, 0, 1.0, cb)
    s.pads("strings", 12, cb, 48, 60, 3)
    s.melody("pan", 20, a, 82, 0, 0.95, ca)
    s.pads("strings", 20, ca, 40, 60, 3)
    return s


def kencana():
    """Bandar Kencana: swing off an old radio set."""
    s = Song(112, swing=0.16, reverb=0.35, seed=18)
    s.add("clarinet", "clarinet", 88, 54, 45).add("piano", "piano", 74, 80, 35).add("bass", "bass", 98)
    s.add("trumpet", "mutetrumpet", 80, 74, 50).add("vibes", "vibes", 66, 38, 50).drumkit(70, 30, 40)
    a = ("Bb4:.5 Eb5:.5 G5:1 r:.5 F5:.5 G5:1 | E5:1.5 G5:.5 Bb5:2 | Ab5:.5 F5:.5 C5:1 r:.5 Eb5:.5 F5:1 | D5:1.5 F5:.5 Ab5:2 |"
         "Bb4:.5 Eb5:.5 G5:1 r:.5 Bb5:.5 C6:1 | Bb5:1.5 G5:.5 E5:2 | F5:.5 Ab5:.5 C5:1 D5:.5 F5:.5 Bb4:1 | Eb5:2.5 r:1.5")
    ca = "Eb6 | C7 | Fm7 | Bb7 | Eb6 | C7 | Fm7,Bb7 | Eb6"
    b = ("B4:1 D5:1 F5:1.5 D5:.5 | G5:3 r:1 | E5:1 G5:1 Bb5:1.5 G5:.5 | C5:3 r:1 |"
         "A4:1 C5:1 Eb5:1.5 C5:.5 | F5:3 r:1 | D5:.5 F5:.5 Ab5:1 F5:.5 D5:.5 C5:1 | Bb4:2 r:2")
    cb = "G7 | G7 | C7 | C7 | F7 | F7 | Bb7 | Bb7"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca)):
        s.bass("bass", bar, ch, ["R353", "R575", "R357", "8753"], 84, 0.9, 32)
        s.comp("piano", bar, ch, ["..x....x", ".x....x."], 54, 0.3, 62)
        s.drums(bar, 8, ride="x.xxx.xx", pedal="..x...x.", snare="...o...o", kick="o...o...")
    s.melody("clarinet", 0, a, 84, 0, 0.9, ca)
    s.melody("trumpet", 8, a, 82, 0, 0.85, ca)
    s.melody("clarinet", 16, b, 86, 0, 0.95, cb)
    s.comp("vibes", 16, cb, "x.......", 50, 3.5, 66)
    s.melody("clarinet", 24, a, 86, 0, 0.9, ca)
    s.melody("trumpet", 24, a, 54, -1, 0.85)
    return s


def veil():
    """Beyond the Veil: slow, floating, no beat."""
    s = Song(60, reverb=0.95, seed=19)
    s.add("celesta", "celesta", 84, 56, 95).add("harp", "harp", 74, 84, 80).add("pad", "pad", 70, 64, 80)
    s.add("choir", "choirpad", 56, 64, 90).add("cello", "cello", 60, 44, 80)
    m = ("E5:1 B5:1 G5:2 | F#5:1 A5:1 D5:2 | D5:1 A5:1 F#5:2 | B5:3 r:1 |"
         "C6:1 G5:1 E5:2 | E5:1 C5:1 A5:2 | G5:2 B5:2 | F#5:4")
    c = "Cmaj7 | D | Bm7 | Em | Am7 | Fmaj7 | Cmaj7 | D"
    for bar in (0, 8):
        s.pads("pad", bar, c, 58, 57)
        s.bass("cello", bar, c, "R", 50, 3.9, 36)
        s.arp("harp", bar, c, ["0.1.2.3.", "3.2.4.1."], 42, 1.8, 60)
    s.melody("celesta", 0, m, 70, 0, 1.2, c)
    s.pads("choir", 8, c, 52, 64, 3)
    s.melody("celesta", 8, m, 66, 0, 1.2)
    s.melody("celesta", 8, "r:2.5 E6:1.5 | r:2.5 D6:1.5 | r:2.5 A5:1.5 | r:2.5 G6:1.5 | r:2.5 E6:1.5 | r:2.5 C6:1.5 | r:2.5 G6:1.5 | r:4", 44)
    return s


def grove():
    """The rubber grove at midnight: careful footsteps and a lonely cor anglais."""
    s = Song(72, reverb=0.7, seed=20)
    s.add("cor", "corang", 84, 56, 75).add("pizz", "pizz", 84, 40, 60).add("box", "musicbox", 66, 90, 85)
    s.add("strings", "tremolo", 48, 64, 80).add("bass", "contrabass", 84, 64, 50).add("clarinet", "clarinet", 66, 80, 75).drumkit(56, 80)
    a = "B4:1.5 E5:.5 G5:2 | F#5:.5 E5:1.5 C5:2 | A4:1 C5:1 E5:1.5 D5:.5 | D#5:3 r:1 | B4:1.5 E5:.5 B5:2 | A5:.5 G5:1.5 D5:2 | C5:1 F5:1 A5:1.5 F5:.5 | F#5:2 D#5:2"
    ca = "Em | C | Am | B7 | Em | G | F | B7"
    b = "C5:1 E5:1 A5:2 | G5:1.5 F#5:.5 E5:2 | E5:1 G5:1 C6:2 | B5:3 r:1 | A5:1.5 E5:.5 C5:2 | B4:1.5 G5:.5 E5:2 | D#5:1 F#5:1 A5:1 F#5:1 | E5:3 r:1"
    cb = "Am | Em | C | G | Am | Em | B7 | Em"
    for bar, ch in ((0, ca), (8, cb)):
        s.arp("pizz", bar, ch, ["0...2...1...2...", "0...2...3..12..."], 60, 0.4, 52)
        s.bass("bass", bar, ch, "R...", 66, 3.6, 33)
        s.pads("strings", bar, ch, 44, 60, 3)
        s.arp("box", bar, ch, ["......4.........", "..........5.4..."], 50, 1.5, 66)
        s.drums(bar, 8, wood="........o.......", shaker=["............o.o.", "................"])
    s.melody("cor", 0, a, 80, 0, 1.0, ca)
    s.melody("clarinet", 8, b, 78, 0, 1.0, cb)
    return s


def carnival():
    """Pasar Malam Impian: a fairground waltz that turns a little too fast."""
    s = Song(176, 3, reverb=0.45, seed=21)
    s.add("organ", "calliope", 62, 54, 50).add("accordion", "accordion", 78, 80, 45).add("tuba", "tuba", 88, 60, 30)
    s.add("glock", "glock", 62, 92, 60).add("clarinet", "clarinet", 80, 42, 45).add("chords", "accordion", 56, 40, 35).drumkit(68)
    a = ("D5:1 G5:1 Bb5:1 | A5:1 G5:1 D5:1 | F#5:1 A5:1 C6:1 | Bb5:1 A5:1 F#5:1 | D5:1 F#5:1 A5:1 | C6:2 A5:1 | Bb5:2 G5:1 | D5:2 r:1 |"
         "D5:1 G5:1 Bb5:1 | B5:1 D6:1 F5:1 | Eb5:1 G5:1 C6:1 | Eb6:2 C6:1 | D6:1 Bb5:1 G5:1 | F#5:1 A5:1 D5:1 | G5:3 | r:3")
    ca = "Gm | Gm | D7 | D7 | D7 | D7 | Gm | Gm | Gm | G7 | Cm | Cm | Gm | D7 | Gm | Gm"
    b = ("F5:2 D5:1 | Bb4:1 D5:1 F5:1 | A5:2 F5:1 | C5:1 Eb5:1 F5:1 | A5:1 G5:1 F5:1 | Eb5:1 C5:1 A4:1 | Bb4:2 D5:1 | F5:3 |"
         "G5:2 Eb5:1 | Bb4:1 Eb5:1 G5:1 | F5:2 D5:1 | B4:1 D5:1 G5:1 | Eb5:1 G5:1 C6:1 | A5:1 F#5:1 D5:1 | C5:1 D5:1 F#5:1 | A5:3")
    cb = "Bb | Bb | F7 | F7 | F7 | F7 | Bb | Bb | Eb | Eb | Bb | G7 | Cm | D7 | D7 | D7"
    for bar, ch in ((0, ca), (16, ca), (32, cb), (48, ca)):
        s.bass("tuba", bar, ch, ["R..", "5.."], 80, 0.8, 34)
        s.comp("chords", bar, ch, ".xx", 52, 0.4, 62, 0, 3)
        s.drums(bar, 16, kick="x..", snare=".oo", tri=["x..", "..."], crash=["o.."] + ["..."] * 15)
    s.melody("clarinet", 0, a, 82, 0, 0.75, ca)
    s.melody("organ", 16, a, 80, 0, 0.75, ca)
    s.melody("glock", 16, a, 56, 0, 0.75)
    s.melody("accordion", 32, b, 84, 0, 0.9, cb)
    s.melody("organ", 48, a, 80, 0, 0.75, ca)
    s.melody("clarinet", 48, a, 78, 0, 0.75)
    s.melody("glock", 48, a, 54, 0, 0.75)
    return s


def mountain():
    """Banjaran Awan: open sky, slow drums, a far-off horn. Kept free of any real
    people's music on purpose, like the fictional highlands themselves."""
    s = Song(76, reverb=0.85, seed=22)
    s.add("flute", "recorder", 84, 58, 90).add("guitar", "nylon", 84, 38, 60).add("horn", "horn", 78, 84, 90)
    s.add("strings", "slowstrings", 64, 64, 85).add("low", "contrabass", 80, 64, 60).add("taiko", "taiko", 70, 64, 80)
    a = "D5:2 A5:2 | G5:1.5 E5:.5 C5:2 | B4:1 D5:1 G5:2 | F#5:3 r:1 | F#5:1 D5:1 B5:2 | G5:1 E5:1 C5:2 | D5:1 G5:1 B5:1.5 A5:.5 | A5:3 r:1"
    ca = "D | C | G | D | Bm | C | G | A"
    b = "B5:2 D6:1 B5:1 | A5:3 F#5:1 | G5:1 E5:1 B4:2 | D5:3 r:1 | E5:1 G5:1 C6:2 | B5:2 G5:2 | A5:1 E5:1 C#5:1 E5:1 | D5:4"
    cb = "G | D | Em | Bm | C | G | A | D"
    for bar, ch in ((0, "D | C | G | D"), (4, ca), (12, cb)):
        n = len(ch.split("|"))
        s.arp("guitar", bar, ch, ["0..1.2.30..2.1..", "0..2.1.40..1.2.."], 62, 1.6, 52)
        s.bass("low", bar, ch, "R...", 62, 3.8, 33)
        for i in range(n):
            s.note("taiko", (bar + i) * 4, 1, 43, 66)
            s.note("taiko", (bar + i) * 4 + 2.5, 1, 48, 46)
    s.melody("flute", 4, a, 80, 0, 1.0, ca)
    s.pads("strings", 4, ca, 44, 60, 3)
    s.melody("horn", 12, b, 74, -1, 1.0, cb)
    s.melody("flute", 12, "r:4 | r:2 D6:1 A5:1 | r:4 | r:2 F#5:1 B5:1 | r:4 | r:2 D6:1 B5:1 | r:4 | r:2 F#5:1 A5:1", 62)
    s.pads("strings", 12, cb, 52, 60, 3)
    return s


def lantern_moon():
    """The night the worlds touched: the main theme in minor, hurrying."""
    s = Song(104, key=-3, reverb=0.6, seed=23)
    s.add("violin", "violin", 84, 56, 70).add("harp", "harp", 80, 84, 60).add("strings", "strings", 62, 64, 75)
    s.add("bass", "contrabass", 90, 64, 35).add("celesta", "celesta", 70, 40, 85).add("horn", "horn", 72, 76, 75).drumkit(64, 55)
    for bar, ch in ((0, DARK_CHORDS_A), (8, DARK_CHORDS_B), (16, DARK_CHORDS_A)):
        s.arp("harp", bar, ch, ["0123212301232123", "0132313201323132"], 52, 0.5, 60)
        s.bass("bass", bar, ch, "R..R..5.", 76, 0.7, 36)
        s.pads("strings", bar, ch, 50, 58, 3)
        s.drums(bar, 8, loconga="x..o..x.o.......", shaker="o.o.x.o.o.o.x.o.", tri="............o...")
    s.melody("celesta", 0, DARK_A, 80, 0, 1.0, DARK_CHORDS_A)
    s.melody("violin", 0, DARK_A, 56, 0, 1.0)
    s.melody("horn", 8, DARK_B, 74, -1, 1.0, DARK_CHORDS_B)
    s.melody("violin", 16, DARK_A, 86, 0, 1.0, DARK_CHORDS_A)
    s.melody("celesta", 16, DARK_A, 56, 1, 1.0)
    return s


def archive():
    """The Archive: a music box and a clock that both run slightly behind."""
    s = Song(92, 3, reverb=0.8, seed=24)
    s.add("box", "musicbox", 88, 58, 85).add("strings", "slowstrings", 62, 64, 85).add("cello", "cello", 74, 44, 70)
    s.add("harp", "harp", 68, 88, 75).add("oboe", "oboe", 70, 74, 80).drumkit(50, 85)
    a = "G5:1 Eb5:1 C5:1 | C5:1 Eb5:1 Ab5:1 | F5:2 Ab5:1 | G5:3 | C6:1 G5:1 Eb5:1 | Ab5:1 Eb5:1 C5:1 | B4:1 D5:1 G5:1 | C5:3"
    ca = "Cm | Ab | Fm | G | Cm | Ab | G | Cm"
    b = "Bb5:2 G5:1 | F5:2 D5:1 | Ab5:1 F5:1 C5:1 | Eb5:3 | C5:1 Eb5:1 Ab5:1 | G5:2 Eb5:1 | D5:1 F5:1 B4:1 | D5:3"
    cb = "Eb | Bb | Fm | Cm | Ab | Eb | G7 | G"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca)):
        s.bass("cello", bar, ch, "R..", 58, 2.9, 36)
        s.drums(bar, 8, wood="o....." , lowood="...o..")
        if bar:
            s.pads("strings", bar, ch, 46, 60, 3)
            s.arp("harp", bar, ch, "..1.2.", 46, 1.2, 60)
    s.melody("box", 0, a, 82, 0, 1.2, ca)
    s.melody("box", 8, a, 74, 0, 1.2, ca)
    s.melody("oboe", 8, "r:3 | r:3 | C5:3 | B4:3 | r:3 | r:3 | D5:3 | Eb5:3", 60)
    s.melody("oboe", 16, b, 80, 0, 1.0, cb)
    s.melody("box", 24, a, 82, 0, 1.2, ca)
    return s


def crossing():
    """The First Crossing: the theme, slow and wide, before the end."""
    s = Song(72, key=-1, reverb=0.9, seed=25)
    s.add("choir", "choir", 70, 64, 90).add("strings", "slowstrings", 76, 64, 85).add("harp", "harp", 80, 86, 70)
    s.add("horn", "horn", 78, 44, 85).add("low", "contrabass", 84, 64, 60).add("bells", "bells", 54, 74, 95).add("flute", "flute", 78, 56, 85)
    for bar, ch in ((0, CHORDS_A), (8, CHORDS_B)):
        s.arp("harp", bar, ch, ["0.1.2.3.4.3.2.1.", "0.2.1.3.4.2.3.1."], 54, 1.2, 55)
        s.bass("low", bar, ch, "R...", 66, 3.9, 33)
        s.pads("strings", bar, ch, 58, 60, 3)
        s.pads("choir", bar, ch, 46, 66, 3)
        s.bass("bells", bar, ch, ["R...", "...."], 46, 3.0, 60)
    s.melody("flute", 0, THEME_A, 78, 0, 1.0, CHORDS_A)
    s.melody("horn", 8, THEME_B, 82, -1, 1.0, CHORDS_B)
    s.melody("flute", 8, THEME_B, 60, 0, 1.0)
    return s


def epilogue():
    """Morning, and a train home: the theme with its sleeves rolled up."""
    s = Song(108, key=5, reverb=0.5, seed=26)
    s.add("violin", "violin", 82, 54, 60).add("accordion", "accordion", 74, 82, 50).add("cuk", "nylon", 74, 34, 35)
    s.add("cak", "nylon", 60, 98, 35).add("cellopluck", "pizz", 78, 70, 40).add("bass", "bass", 94)
    s.add("flute", "flute", 82, 60, 60).add("strings", "strings", 54, 64, 70).add("glock", "glock", 48, 90, 70).drumkit(66, 35, 40)
    for bar, ch in ((0, CHORDS_A), (8, CHORDS_A), (16, CHORDS_B), (24, CHORDS_A)):
        _keroncong(s, bar, ch)
        s.drums(bar, 8, snare="o.x.o.x.o.x.o.xo", kick="x.......x.......", tamb="....x.......x...")
    s.melody("flute", 0, THEME_A, 84, 0, 0.92, CHORDS_A)
    s.melody("accordion", 8, THEME_A, 84, 0, 0.92, CHORDS_A, 58)
    s.melody("violin", 16, THEME_B, 86, 0, 0.95, CHORDS_B)
    s.pads("strings", 16, CHORDS_B, 50, 60, 3)
    s.melody("violin", 24, THEME_A, 86, 0, 0.95, CHORDS_A)
    s.melody("flute", 24, THEME_A, 72, 0, 0.92)
    s.melody("glock", 24, THEME_A, 46, 0, 0.92)
    s.pads("strings", 24, CHORDS_A, 50, 60, 3)
    return s


def tender():
    """Story scenes: the theme on one guitar, then a cello."""
    s = Song(66, key=0, reverb=0.8, seed=27)
    s.add("guitar", "nylon", 90, 56, 60).add("low", "nylon", 78, 72, 55).add("cello", "cello", 78, 46, 75).add("strings", "slowstrings", 54, 64, 85)
    s.arp("low", 0, CHORDS_A, ["0.1.2.1.", "0.2.1.2."], 52, 1.4, 50)
    s.arp("low", 8, CHORDS_B, ["0.1.2.1.", "0.2.1.2."], 54, 1.4, 50)
    s.melody("guitar", 0, THEME_A, 78, 0, 1.2, CHORDS_A)
    s.melody("cello", 8, THEME_B, 78, -1, 1.0, CHORDS_B)
    s.pads("strings", 8, CHORDS_B, 44, 62, 3)
    return s


def battle():
    s = Song(152, reverb=0.35, seed=28)
    s.add("accordion", "accordion", 82, 52, 40).add("violin", "violin", 88, 78, 45).add("guitar", "steel", 74, 34, 25)
    s.add("bass", "bass", 100, 64, 20).add("strings", "strings", 60, 64, 50).add("trumpet", "trumpet", 70, 70, 45).drumkit(92, 25)
    a = ("A4:.5 C5:.5 E5:.5 A5:1 G5:.5 E5:1 | D5:.5 E5:.5 C5:1 A4:2 | F5:.5 A5:.5 C6:.5 A5:1 F5:.5 C5:1 | D5:.5 G5:.5 B5:1 D5:2 |"
         "A4:.5 C5:.5 E5:.5 A5:1 B5:.5 C6:1 | B5:.5 A5:.5 E5:1 A5:2 | A5:.5 G5:.5 F5:1 G5:.5 A5:.5 B5:1 | A5:3 r:1")
    ca = "Am | Am | F | G | Am | Am | F,G | Am"
    b = ("F5:1 D5:.5 F5:.5 A5:2 | E5:1 C5:.5 E5:.5 A5:2 | G#5:1 E5:.5 G#5:.5 B5:2 | C6:1 B5:.5 A5:.5 E5:2 |"
         "D6:1 A5:.5 F5:.5 D5:2 | C6:1 A5:.5 E5:.5 C5:2 | A5:1 C6:1 F5:2 | G#5:1 B5:1 E5:2")
    cb = "Dm | Am | E7 | Am | Dm | Am | F | E7"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca), (32, cb)):
        s.comp("guitar", bar, ch, "x.ox.ox.x.ox.oxx", 62, 0.18, 60, 0.01, 3)
        s.bass("bass", bar, ch, ["R.R5R.5R", "R.R5R.35"], 92, 0.45, 33)
        s.drums(bar, 8, kick="X.....x.X.x.....", snare=["....X.......X...", "....X.......X.xx"], hibongo="..xo..xo..xo..xo", loconga="x..x..x.x..x..x.",
                hat="x.x.x.x.x.x.x.x.", crash=["X..............."] + ["................"] * 7)
    s.melody("accordion", 0, a, 92, 0, 0.8, ca, 66)
    s.melody("violin", 8, a, 94, 0, 0.85, ca)
    s.pads("strings", 8, ca, 52, 60, 3)
    s.melody("violin", 16, b, 94, 0, 0.9, cb)
    s.pads("strings", 16, cb, 56, 60, 3)
    s.melody("accordion", 24, a, 92, 0, 0.8, ca, 66)
    s.melody("violin", 24, a, 80, 0, 0.85)
    s.melody("trumpet", 32, b, 82, 0, 0.8, cb)
    s.melody("violin", 32, b, 72, 0, 0.9)
    s.pads("strings", 32, cb, 58, 60, 3)
    return s


def _war_drums(s, bar, bars):
    s.drums(bar, bars, tomlo="X..x..x.X..x..xx", tommid="..x..x....x..x..", kick="X...x...X...x...", snare="....X.......X...",
            hat="x.x.x.x.x.x.x.x.", crash=["X..............."] + ["................"] * (bars - 1))


def boss():
    s = Song(162, reverb=0.45, seed=29)
    s.add("brass", "brass", 82, 60, 50).add("violin", "strings", 84, 76, 55).add("chug", "strings", 72, 44, 35)
    s.add("bass", "contrabass", 100, 64, 25).add("choir", "choir", 66, 64, 70).add("accordion", "accordion", 74, 50, 45).drumkit(94, 35)
    a = ("D5:1.5 F5:.5 A5:2 | G#5:.5 A5:1.5 D5:2 | Bb5:1.5 A5:.5 F5:2 | E5:1 G5:1 C6:2 |"
         "D6:1.5 A5:.5 F5:2 | E5:.5 F5:1.5 D5:2 | G5:1 Bb5:1 Eb6:2 | C#6:2 A5:2")
    ca = "Dm | Dm | Bb | C | Dm | Dm | Eb | A7"
    b = "Bb5:3 A5:.5 G5:.5 | A5:3 F5:1 | G5:1 E5:1 C#5:2 | D5:1 F5:1 A5:2 | D6:3 Bb5:1 | F5:1 Bb5:1 D6:2 | Eb6:1 D6:1 Bb5:1 G5:1 | A5:4"
    cb = "Gm | Dm | A7 | Dm | Gm | Bb | Eb | A7"
    for bar, ch in ((0, ca), (8, ca), (16, cb), (24, ca), (32, cb)):
        s.comp("chug", bar, ch, "X.xxX.xxX.xxX.xx", 62, 0.2, 53, 0, 3)
        s.bass("bass", bar, ch, "R.RRR.R5", 94, 0.4, 33)
        _war_drums(s, bar, 8)
    s.melody("brass", 0, a, 88, 0, 0.85, ca)
    s.melody("violin", 8, a, 92, 0, 0.95, ca, 70)
    s.melody("accordion", 8, a, 78, 0, 0.8)
    s.melody("violin", 16, b, 90, 0, 1.0, cb)
    s.pads("choir", 16, cb, 70, 62, 3)
    s.melody("brass", 24, a, 90, 0, 0.85, ca)
    s.melody("violin", 24, a, 80, 0, 0.95)
    s.melody("brass", 32, b, 86, 0, 0.95, cb)
    s.melody("violin", 32, b, 82, 0, 1.0)
    s.pads("choir", 32, cb, 76, 62, 3)
    return s


def final_boss():
    """The last battle: the main theme in minor, and then, for one verse, in major."""
    s = Song(150, reverb=0.55, seed=30)
    s.add("brass", "brass", 82, 60, 55).add("violin", "strings", 86, 76, 60).add("chug", "strings", 70, 44, 35)
    s.add("bass", "contrabass", 100, 64, 25).add("choir", "choir", 74, 64, 75).add("bells", "bells", 60, 84, 80)
    s.add("horn", "horn", 80, 48, 60).drumkit(94, 40)
    for bar, ch in ((0, DARK_CHORDS_A), (8, DARK_CHORDS_A), (16, DARK_CHORDS_B), (24, CHORDS_A), (32, DARK_CHORDS_B)):
        s.comp("chug", bar, ch, "X.xxX.xxX.xxX.xx", 60, 0.2, 53, 0, 3)
        s.bass("bass", bar, ch, "R.RRR.R5", 92, 0.4, 36)
        s.bass("bells", bar, ch, ["R...", "....", "....", "...."], 70, 3.0, 60)
        _war_drums(s, bar, 8)
    s.melody("brass", 0, DARK_A, 90, 0, 0.9, DARK_CHORDS_A)
    s.melody("violin", 8, DARK_A, 92, 0, 1.0, DARK_CHORDS_A, 70)
    s.pads("choir", 8, DARK_CHORDS_A, 66, 62, 3)
    s.melody("horn", 16, DARK_B, 90, -1, 1.0, DARK_CHORDS_B)
    s.melody("violin", 16, DARK_B, 80, 0, 1.0)
    s.pads("choir", 16, DARK_CHORDS_B, 72, 62, 3)
    s.melody("brass", 24, THEME_A, 88, 0, 0.95, CHORDS_A)
    s.melody("violin", 24, THEME_A, 86, 0, 1.0)
    s.pads("choir", 24, CHORDS_A, 78, 62, 3)
    s.melody("brass", 32, DARK_B, 88, 0, 0.95, DARK_CHORDS_B)
    s.melody("violin", 32, DARK_B, 80, 0, 1.0)
    s.pads("choir", 32, DARK_CHORDS_B, 76, 62, 3)
    return s


# -- Short pieces that play once ------------------------------------------------

def victory():
    s = Song(138, reverb=0.45, loop=False, seed=31)
    s.add("accordion", "accordion", 84, 54, 45).add("trumpet", "trumpet", 72, 74, 50).add("guitar", "nylon", 80, 36).add("bass", "bass", 98).drumkit(84)
    m = "G5:.5 G5:.5 C6:1 B5:.5 C6:.5 D6:1 | E6:1.5 D6:.5 C6:2 | C6:4"
    c = "C,G | Am,F | C"
    s.melody("accordion", 0, m, 92, 0, 0.85, c, 70)
    s.melody("trumpet", 0, m, 78, -1, 0.8)
    s.comp("guitar", 0, "C,G | Am,F", "x.xxx.xx", 70, 0.3, 62, 0.02)
    s.comp("guitar", 2, "C", "X...", 74, 3.0, 62, 0.05)
    s.bass("bass", 0, "C,G | Am,F", "R5R5", 90, 0.8, 34)
    s.bass("bass", 2, "C", "R...", 92, 3.0, 34)
    s.drums(0, 2, hibongo="x.xxx.xxx.xxx.xx", loconga="x...x...x...x...", snare="....x.......x...")
    s.drums(2, 1, crash="x...", kick="X...")
    return s


def defeat():
    s = Song(76, reverb=0.7, loop=False, seed=32)
    s.add("clarinet", "clarinet", 86, 56, 70).add("strings", "slowstrings", 66, 64, 80).add("bass", "contrabass", 84)
    s.melody("clarinet", 0, "E5:1 D5:1 C5:1 B4:1 | A4:4", 76, 0, 1.0, "Am,E | Am")
    s.pads("strings", 0, "Am,E | Am", 54, 57, 3)
    s.bass("bass", 0, "Am,E | Am", ["R.R.", "R..."], 70, 1.9, 33)
    return s


def chapter_end():
    """Between chapters: the first half of the theme, then a pause for breath."""
    s = Song(80, key=2, reverb=0.8, loop=False, seed=33)
    s.add("violin", "violin", 82, 56, 75).add("harp", "harp", 84, 84, 70).add("strings", "slowstrings", 70, 64, 85)
    s.add("glock", "celesta", 64, 40, 85).add("low", "contrabass", 82, 64, 50)
    s.melody("violin", 0, THEME_A, 82, 0, 1.0, CHORDS_A)
    s.arp("harp", 0, CHORDS_A, ["0.1.2.3.4.3.2.1.", "0.2.1.3.4.2.3.1."], 54, 1.2, 55)
    s.pads("strings", 0, CHORDS_A, 56, 60, 3)
    s.bass("low", 0, CHORDS_A, "R...", 64, 3.8, 33)
    s.melody("glock", 4, "r:4 | r:4 | r:4 | r:1 E5:1 G5:1 C6:1", 60)
    return s


SONGS = [title, village, town, station, veil_train, river, forest, kencana, veil, grove, carnival, mountain,
         lantern_moon, archive, crossing, epilogue, tender, battle, boss, final_boss, victory, defeat, chapter_end]
