"""A tiny music notation: write tunes as text, get MIDI, render with FluidSynth.

Melody text:  "E5:1.5 D5:.5 | C5:2 r:2"   note:beats, r is a rest, bars split by |
              a t after the number means triplet thirds: 2t = two thirds of a beat
Chord text:   "C | Am | Dm,G | C/E"       one entry per bar, a comma splits the bar
Patterns:     one string per bar; its length sets the grid (16 = sixteenths in 4/4,
              12 = triplets). x is a hit, X an accent, o a soft hit, . is silence.
"""
import random
import re
import struct
import subprocess

RATE = 44100
PPQ = 480
LEAD = 70
SOUNDFONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"

PROGRAMS = dict(
    piano=0, celesta=8, glock=9, musicbox=10, vibes=11, marimba=12, xylophone=13, bells=14,
    accordion=21, nylon=24, steel=25, bass=32, violin=40, viola=41, cello=42, contrabass=43,
    tremolo=44, pizz=45, harp=46, timpani=47, strings=48, slowstrings=49, choir=52, oohs=53,
    trumpet=56, trombone=57, tuba=58, mutetrumpet=59, horn=60, brass=61, oboe=68, corang=69,
    bassoon=70, clarinet=71, piccolo=72, flute=73, recorder=74, panflute=75, ocarina=79,
    calliope=82, pad=89, choirpad=91, kalimba=108, taiko=116)

DRUMS = dict(
    kick=36, snare=38, rim=37, hat=42, pedal=44, openhat=46, crash=49, ride=51, tamb=54, bell=56,
    hibongo=60, lobongo=61, conga=62, hiconga=63, loconga=64, shaker=70, cabasa=69, claves=75,
    wood=76, lowood=77, tri=81, mutetri=80, tomlo=41, tommid=45, tomhi=48, guiro=73, clap=39)

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUALITY = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
    "6": (0, 4, 7, 9), "dim": (0, 3, 6), "sus4": (0, 5, 7), "add9": (0, 4, 7, 14)}


def pitch(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    if not m:
        raise ValueError("bad note %r" % name)
    return STEPS[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def length(text):
    if text.endswith("t"):
        return float(text[:-1] or 1) / 3.0
    return float(text)


def chord(text):
    """-> (bass pitch class, [intervals from root], root pitch class)"""
    main, _, low = text.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", main)
    root = pitch(m[1] + "4") % 12
    return (pitch(low + "4") % 12 if low else root), QUALITY[m[2]], root


class Song:
    def __init__(self, tempo, beats=4, swing=0.0, key=0, seed=1, reverb=0.5, loop=True):
        self.tempo, self.beats, self.swing, self.key = tempo, beats, swing, key
        self.loop, self.reverb = loop, reverb
        self.events = []      # (channel, start beat, beats, pitch, velocity)
        self.lead = set()     # which events carry the tune (build.py balances them)
        self.tracks = {}      # name -> channel
        self.setup = []       # (channel, program, volume, pan, reverb send)
        self.bars = 0
        self.kit = 0
        self.checks = []      # melody notes against chords, for check_harmony
        self.rng = random.Random(seed)

    # -- instruments --
    def add(self, name, program, vol=90, pan=64, rev=50):
        ch = len(self.tracks)
        ch += ch >= 9         # channel 10 is drums
        assert ch < 16, "too many instruments"
        self.tracks[name] = ch
        self.setup.append((ch, PROGRAMS[program], vol, pan, rev))
        return self

    def drumkit(self, vol=90, rev=35, kit=0):
        """kit 40 is the brush kit, 0 the standard one."""
        self.tracks["drums"] = 9
        self.setup.append((9, kit, vol, 64, rev))
        return self

    def _swing(self, beat):
        frac = beat % 1.0
        return beat + self.swing if abs(frac - 0.5) < 1e-6 else beat

    def note(self, track, beat, dur, p, vel, loose=0.008):
        start = max(0.0, self._swing(beat) + self.rng.uniform(-loose, loose))
        vel = max(1, min(127, round(vel + self.rng.uniform(-5, 5))))
        self.events.append((self.tracks[track], start, max(0.05, dur), p, vel))

    # -- parts. bar is where the part starts --
    def melody(self, track, bar, text, vel=92, octave=0, legato=0.95, chords=None, harmony=None):
        """harmony: also play the nearest chord tone below each long note, this quiet.
        Anything at LEAD velocity or louder counts as the tune, not backing."""
        first = len(self.events)
        for i, part in enumerate(text.split("|")):
            at = 0.0
            here = self._bar_chords(chords, i) if chords else None
            for word in part.split():
                name, _, dur = word.partition(":")
                d = length(dur)
                if name != "r":
                    p = pitch(name) + 12 * octave + self.key
                    beat = (bar + i) * self.beats + at
                    accent = 6 if at == 0 else 0
                    self.note(track, beat, d * legato, p, vel + accent)
                    if here:
                        c = here[min(len(here) - 1, int(at / self.beats * len(here)))]
                        self.checks.append((bar + i + 1, at, d, name, c))
                        if harmony and d >= 1.0:
                            tones = {(chord(c)[2] + q + self.key) % 12 for q in chord(c)[1][:3]}
                            low = next(p - k for k in range(3, 10) if (p - k) % 12 in tones)
                            self.note(track, beat, d * legato, low, harmony)
                at += d
            if abs(at - self.beats) > 0.01:
                raise ValueError("bar %d of %r is %.2f beats, not %g: %s" % (i + 1, track, at, self.beats, part))
        if vel >= LEAD:
            self.lead.update(range(first, len(self.events)))
        self.bars = max(self.bars, bar + len(text.split("|")))

    def _bar_chords(self, chords, i):
        bars = [b.strip() for b in chords.split("|")]
        return [c.strip() for c in bars[i % len(bars)].split(",")]

    def _grid(self, chords, bar, pattern):
        """Every hit of a pattern (or a list of patterns, used in turn) over the chords."""
        pats = [pattern] if isinstance(pattern, str) else pattern
        for i in range(len(chords.split("|"))):
            pat = pats[i % len(pats)].replace(" ", "")
            here = self._bar_chords(chords, i)
            step = self.beats / len(pat)
            for j, ch in enumerate(pat):
                if ch != ".":
                    yield (bar + i) * self.beats + j * step, ch, here[int(j / len(pat) * len(here))]
        self.bars = max(self.bars, bar + len(chords.split("|")))

    def comp(self, track, bar, chords, pattern, vel=64, dur=0.4, center=60, strum=0.0, voices=4):
        """Block chords. strum spreads the notes by that many beats."""
        for beat, ch, c in self._grid(chords, bar, pattern):
            _, tones, root = chord(c)
            v = vel + {"X": 14, "o": -14}.get(ch, 0)
            for k, p in enumerate(self.voicing(root, tones[:voices], center)):
                self.note(track, beat + k * strum, dur, p, v, 0.004)

    def voicing(self, root, tones, center):
        """Each chord tone in the octave around center, so chords move smoothly."""
        return sorted(center - 6 + (root + t + self.key - (center - 6)) % 12 for t in tones)

    def arp(self, track, bar, chords, pattern, vel=60, dur=0.9, center=60):
        """Broken chords. Digits count up through the chord tones, past the octave."""
        for beat, ch, c in self._grid(chords, bar, pattern):
            _, tones, root = chord(c)
            v = self.voicing(root, tones[:4], center)
            k = int(ch)
            self.note(track, beat, dur, v[k % len(v)] + 12 * (k // len(v)), vel)

    def bass(self, track, bar, chords, pattern, vel=84, dur=0.9, low=36):
        """R the bass note, 3 5 7 chord tones, 8 the octave."""
        for beat, ch, c in self._grid(chords, bar, pattern):
            lowest, tones, root = chord(c)
            pc = {"R": lowest, "8": lowest, "3": root + tones[1], "5": root + tones[2],
                  "7": root + tones[-1]}[ch] + self.key
            p = low + (pc - low) % 12
            self.note(track, beat, dur, p + (12 if ch == "8" else 0), vel + (6 if ch == "R" else 0))

    def pads(self, track, bar, chords, vel=55, center=60, voices=4):
        """Held chords, one per chord symbol."""
        for i in range(len(chords.split("|"))):
            here = self._bar_chords(chords, i)
            d = self.beats / len(here)
            for j, c in enumerate(here):
                _, tones, root = chord(c)
                for p in self.voicing(root, tones[:voices], center):
                    self.note(track, (bar + i) * self.beats + j * d, d * 1.02, p, vel, 0.0)
        self.bars = max(self.bars, bar + len(chords.split("|")))

    def drums(self, bar, bars, **patterns):
        """drums(0, 8, kick="x...", snare=[bar one, bar two])"""
        for name, pattern in patterns.items():
            pats = [pattern] if isinstance(pattern, str) else pattern
            for i in range(bars):
                pat = pats[i % len(pats)].replace(" ", "")
                for j, ch in enumerate(pat):
                    if ch != ".":
                        self.note("drums", (bar + i) * self.beats + j * self.beats / len(pat), 0.2,
                                  DRUMS[name], {"X": 104, "x": 78, "o": 46}[ch], 0.006)
        self.bars = max(self.bars, bar + bars)

    # -- output --
    def seconds(self):
        return self.bars * self.beats * 60.0 / self.tempo

    def midi(self, passes, only=None):
        """only: the numbers of the events to include, for rendering one layer."""
        total = self.bars * self.beats
        msgs = [(0, 0, b"\xff\x51\x03" + round(60e6 / self.tempo).to_bytes(3, "big"))]
        for ch, prog, vol, pan, rev in self.setup:
            msgs.append((0, 1, bytes([0xC0 | ch, prog])))
            for cc, val in ((7, vol), (10, pan), (91, min(127, round(rev * self.reverb * 2))), (93, 0)):
                msgs.append((0, 1, bytes([0xB0 | ch, cc, val])))
        for n in range(passes):
            for i, (ch, start, dur, p, vel) in enumerate(self.events):
                if only is not None and i not in only:
                    continue
                a = round((n * total + start) * PPQ)
                b = max(a + 1, round((n * total + start + dur) * PPQ))
                msgs.append((a, 3, bytes([0x90 | ch, p, vel])))
                msgs.append((b, 2, bytes([0x80 | ch, p, 0])))
        msgs.sort(key=lambda m: m[:2])
        out, last = bytearray(), 0
        for tick, _, data in msgs:
            out += _varlen(tick - last) + data
            last = tick
        out += _varlen(PPQ * 8) + b"\xff\x2f\x00"
        return b"MThd" + struct.pack(">IHHH", 6, 0, 1, PPQ) + b"MTrk" + struct.pack(">I", len(out)) + bytes(out)

    def check_harmony(self):
        """Long notes on a strong beat that sit a semitone from the chord: likely wrong notes."""
        bad = []
        for bar, at, d, name, c in self.checks:
            _, tones, root = chord(c)
            pc = pitch(name) % 12
            pcs = {(root + t) % 12 for t in tones}
            if d >= 1.0 and at % 1.0 == 0 and pc not in pcs and {(pc + 1) % 12, (pc - 1) % 12} & pcs:
                bad.append("bar %d beat %g: %s over %s" % (bar, at + 1, name, c))
        return bad


def _varlen(n):
    out = [n & 0x7F]
    while n > 0x7F:
        n >>= 7
        out.append((n & 0x7F) | 0x80)
    return bytes(reversed(out))


def fluidsynth(midi_path, wav_path, gain=0.5):
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", str(gain), "-r", str(RATE), "-T", "wav", "-O", "s16",
                    "-o", "synth.reverb.room-size=0.6", "-o", "synth.reverb.level=0.7", "-o", "synth.reverb.damp=0.3",
                    "-F", wav_path, SOUNDFONT, midi_path], check=True, stdout=subprocess.DEVNULL)
