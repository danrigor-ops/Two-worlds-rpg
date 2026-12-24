"""Every sound effect, built from sine waves, filtered noise and a few sampled notes.

Each function returns a mono numpy array at 44100 Hz. Function name = file name.
Loudness is set by LEVELS (peak, 0 to 1) when they are written out.
"""
import numpy as np

from score import RATE, Song

rng = np.random.default_rng(1963)


def t(sec):
    return np.arange(int(sec * RATE)) / RATE


def decay(n, fall, attack=0.003):
    x = np.arange(n) / RATE
    return np.minimum(1.0, x / attack) * np.exp(-x / fall)


def tone(freq, sec, fall=0.1, to=None, harmonics=(1.0,), attack=0.003, vibrato=0.0):
    """A sine (plus harmonics) that dies away; to = glide to this pitch."""
    x = t(sec)
    f = np.full(len(x), float(freq)) if to is None else freq * (to / freq) ** (x / sec)
    if vibrato:
        f = f * (1 + vibrato * np.sin(2 * np.pi * 6 * x))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    return sum(a * np.sin(ph * (i + 1)) for i, a in enumerate(harmonics)) * decay(len(x), fall, attack)


def noise(sec, low, high, fall=0.1, attack=0.003):
    """Noise between two frequencies, with soft edges."""
    n = int(sec * RATE)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.maximum(np.fft.rfftfreq(n, 1 / RATE), 1.0)
    spec *= 1 / np.sqrt(1 + (low / f) ** 6) / np.sqrt(1 + (f / high) ** 6)
    out = np.fft.irfft(spec, n)
    return out / np.abs(out).max() * decay(n, fall, attack)


def sweep_noise(sec, start, end, width=0.5, shape=None):
    """A whoosh: noise whose pitch slides from start to end."""
    n = int(sec * RATE)
    size, hop = 1024, 256
    out = np.zeros(n + size)
    win = np.hanning(size)
    f = np.fft.rfftfreq(size, 1 / RATE)
    for at in range(0, n, hop):
        c = start * (end / start) ** (at / n)
        band = np.exp(-0.5 * (np.log2(np.maximum(f, 1) / c) / width) ** 2)
        out[at:at + size] += win * np.fft.irfft(np.fft.rfft(rng.standard_normal(size) * win) * band, size)
    out = out[:n]
    env = np.sin(np.pi * np.arange(n) / n) if shape is None else shape(np.arange(n) / n)
    return out / np.abs(out).max() * env


def mix(*parts):
    """mix((start seconds, sound, volume), ...)"""
    n = max(int(s * RATE) + len(x) for s, x, _ in parts)
    out = np.zeros(n)
    for s, x, v in parts:
        a = int(s * RATE)
        out[a:a + len(x)] += x * v
    return out


def room(x, sec=0.5, wet=0.3):
    """A small reverb tail."""
    n = len(x) + int(sec * RATE)
    ir = noise(sec, 200, 6000, sec / 4)
    size = 2 ** int(np.ceil(np.log2(n + len(ir))))
    tail = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:n]
    out = np.zeros(n)
    out[:len(x)] = x
    return out + tail / max(1e-9, np.abs(tail).max()) * np.abs(x).max() * wet


def bell(freq, sec=0.8, fall=0.25):
    """A small struck bell, with the slightly sour overtones real ones have."""
    return sum(tone(freq * r, sec, fall / (1 + i * 0.7)) * a for i, (r, a) in enumerate(((1, 1.0), (2.76, 0.45), (5.4, 0.22), (0.5, 0.2))))


def hz(name):
    from score import pitch
    return 440.0 * 2 ** ((pitch(name) - 69) / 12)


def tune(program, text, tempo=120, beats=4, vel=95, chords=None, second=None):
    """A few notes on a sampled instrument. Rendered later, by build.py."""
    s = Song(tempo, beats, reverb=0.5, loop=False)
    s.add("lead", program, 100, 64, 55)
    s.melody("lead", 0, text, vel, 0, 1.6)
    if second:
        s.add("second", second[0], 86, 64, 60)
        s.melody("second", 0, second[1], vel - 15, 0, 1.6)
    return s


# --- Menus ---
def ui_move(): return mix((0, tone(hz("E5"), 0.07, 0.018, harmonics=(1, 0.3)), 1), (0, noise(0.02, 1500, 5000, 0.004), 0.25))
def ui_confirm(): return room(mix((0, tone(hz("G5"), 0.14, 0.05, harmonics=(1, 0.35, 0.1)), 0.8), (0.055, tone(hz("D6"), 0.22, 0.07, harmonics=(1, 0.3, 0.1)), 1)), 0.2, 0.15)
def ui_cancel(): return mix((0, tone(hz("D5"), 0.12, 0.04, harmonics=(1, 0.3)), 0.9), (0.05, tone(hz("A4"), 0.18, 0.05, harmonics=(1, 0.3)), 1))
def ui_error(): return mix((0, tone(hz("Eb4"), 0.12, 0.06, harmonics=(1, 0.5, 0.4, 0.2)), 1), (0.11, tone(hz("D4"), 0.2, 0.07, harmonics=(1, 0.5, 0.4, 0.2)), 1))
def ui_open(): return mix((0, sweep_noise(0.16, 900, 3500), 0.5), (0.03, tone(hz("G5"), 0.18, 0.06), 0.5), (0.07, tone(hz("B5"), 0.2, 0.07), 0.5))
def ui_close(): return mix((0, sweep_noise(0.16, 3200, 800), 0.5), (0.02, tone(hz("B5"), 0.16, 0.05), 0.4), (0.06, tone(hz("E5"), 0.2, 0.06), 0.5))
def text(): return tone(520, 0.035, 0.012, to=480, harmonics=(1, 0.2))
def text_next(): return tone(hz("A5"), 0.08, 0.022, harmonics=(1, 0.25))


# --- Out walking ---
def step_grass(): return noise(0.09, 500, 2600, 0.022, 0.008)
def step_wood(): return mix((0, tone(170, 0.08, 0.02, to=120), 1), (0, noise(0.04, 400, 1600, 0.008), 0.5))
def step_stone(): return mix((0, noise(0.05, 900, 4200, 0.009), 1), (0, tone(260, 0.04, 0.01), 0.4))
def door(): return room(mix((0, tone(150, 0.2, 0.05, to=95, harmonics=(1, 0.5)), 1), (0, noise(0.08, 300, 1800, 0.018), 0.7), (0.13, noise(0.06, 700, 3000, 0.012), 0.4)), 0.35, 0.25)
def leap(): return mix((0, sweep_noise(0.36, 500, 2400), 0.7), (0, tone(260, 0.3, 0.12, to=640, harmonics=(1, 0.2)), 0.6))
def fall(): return mix((0, tone(760, 0.5, 0.25, to=130, harmonics=(1, 0.25)), 0.8), (0.42, noise(0.22, 60, 500, 0.06), 0.9))
def crate(): return mix((0, noise(0.34, 120, 900, 0.16, 0.03), 1), (0.05, noise(0.05, 300, 1300, 0.015), 0.6), (0.18, noise(0.05, 300, 1100, 0.015), 0.6), (0.31, tone(110, 0.12, 0.03, to=70), 0.9))
def swap(): return mix((0, tone(hz("D5"), 0.12, 0.04, harmonics=(1, 0.3)), 0.8), (0.06, tone(hz("G5"), 0.12, 0.04, harmonics=(1, 0.3)), 0.8), (0, sweep_noise(0.2, 1200, 3600), 0.25))
def item_get(): return tune("kalimba", "G5:.5 B5:.5 D6:.5 G6:2.5", 200, second=("celesta", "r:1.5 B5:.5 D6:.5 G6:1.5"))
def quest_new(): return tune("harp", "D5:.5 G5:.5 A5:.5 D6:2.5", 170, second=("celesta", "r:1.5 A5:2.5"))
def quest_done(): return tune("accordion", "G5:.5 G5:.5 A5:.5 B5:.5 D6:2", 190, second=("glock", "G5:.5 B5:.5 D6:.5 G6:.5 B6:2"))
def coin(): return mix((0, bell(1950, 0.35, 0.09), 0.8), (0.07, bell(2600, 0.5, 0.13), 1))
def coins_fall(): return mix(*[(0.05 * i + 0.02 * (i % 3), bell(1700 + 260 * (i * 5 % 7), 0.3, 0.05), 0.6 + 0.4 * (i % 2)) for i in range(9)])
def echo(): return room(mix((0, bell(hz("E5"), 1.0, 0.35), 0.7), (0.16, bell(hz("B5"), 1.0, 0.35), 0.6), (0.32, bell(hz("F#6"), 1.0, 0.35), 0.5)), 1.0, 0.6)
def bloom(): return tune("harp", "C5:.25 E5:.25 G5:.25 A5:.25 C6:.25 E6:.25 G6:.25 A6:2.25", 130)
def lever(): return mix((0, noise(0.05, 700, 3200, 0.01), 0.8), (0.1, tone(210, 0.16, 0.04, to=150, harmonics=(1, 0.6, 0.4)), 1), (0.1, noise(0.07, 400, 2600, 0.016), 0.8))
def gate(): return room(mix((0, noise(1.0, 40, 320, 0.5, 0.15), 1), (0.1, tone(72, 0.9, 0.4, to=50, harmonics=(1, 0.6, 0.3), attack=0.1), 0.6), (0.85, noise(0.25, 50, 700, 0.06), 1)), 0.6, 0.35)
def tide(): return mix((0, sweep_noise(1.6, 260, 1100, 1.0), 1), (0.4, sweep_noise(1.3, 1800, 500, 0.8), 0.45), (0.5, tone(300, 0.1, 0.03, to=620), 0.14), (0.8, tone(360, 0.1, 0.03, to=760), 0.12))


def whistle():
    """The Conductor's Whistle: two reeds a little apart."""
    x = t(0.75)
    trill = 1 + 0.012 * np.sign(np.sin(2 * np.pi * 24 * x))
    env = np.minimum(1, x / 0.03) * np.minimum(1, (0.75 - x) / 0.12)
    a = np.sin(2 * np.pi * np.cumsum(1480 * trill) / RATE) + 0.8 * np.sin(2 * np.pi * np.cumsum(1865 * trill) / RATE)
    return room((a + 0.25 * noise(0.75, 1500, 6000, 9.0)) * env, 0.6, 0.3)


def train():
    """A steam whistle a long way off, then wheels over a joint."""
    x = t(1.5)
    env = np.minimum(1, x / 0.12) * np.minimum(1, (1.5 - x) / 0.35)
    bend = 1 - 0.05 * np.exp(-x / 0.08)
    chord = sum(a * np.sin(2 * np.pi * np.cumsum(f * bend) / RATE + i) for i, (f, a) in enumerate(((311, 1), (370, 0.9), (466, 0.8), (622, 0.3))))
    wheels = [(1.2 + d, mix((0, noise(0.09, 80, 700, 0.025), 1), (0, noise(0.03, 1500, 5000, 0.006), 0.4)), 1.6) for d in (0, 0.14, 0.62, 0.76)]
    return room(mix((0, (chord + 0.4 * noise(1.5, 500, 3500, 9.0)) * env, 1), *wheels), 0.9, 0.45)


def engine():
    """The country bus coughs and pulls away."""
    x = t(1.7)
    rate = 17 + 16 * x / 1.7
    putt = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate) / RATE)) ** 3
    env = np.minimum(1, x / 0.1) * np.minimum(1, (1.7 - x) / 0.6)
    return (noise(1.7, 50, 420, 9.0) + 0.6 * np.sin(2 * np.pi * np.cumsum(rate * 3) / RATE)) * putt * env


# --- Battle ---
def encounter(): return room(mix((0, sweep_noise(0.5, 300, 4200, 0.7, lambda k: k ** 2), 1), (0.45, noise(0.4, 40, 500, 0.12), 1), (0.45, tone(98, 0.4, 0.16, harmonics=(1, 0.6, 0.4)), 0.9)), 0.4, 0.25)
def cue():
    """Rises for exactly as long as the timing ring closes (650 ms), then stops dead."""
    x = t(0.65)
    f = 330 * 2 ** (x / 0.65)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * (0.15 + 0.85 * (x / 0.65) ** 2) * np.minimum(1, (0.65 - x) / 0.01)
def swing(): return sweep_noise(0.2, 700, 3200)
def cast(): return mix((0, tone(420, 0.4, 0.25, to=1250, harmonics=(1, 0.3), attack=0.05, vibrato=0.02), 0.6), (0, sweep_noise(0.4, 1500, 6000), 0.4))
def hit(): return mix((0, noise(0.16, 150, 2600, 0.03), 1), (0, tone(190, 0.16, 0.045, to=70), 1.1))
def hurt(): return mix((0, noise(0.2, 90, 1200, 0.045), 1), (0, tone(150, 0.22, 0.07, to=55, harmonics=(1, 0.5)), 1.2))
def perfect(): return room(mix((0, bell(hz("E6"), 0.5, 0.14), 0.8), (0.05, bell(hz("B6"), 0.6, 0.18), 0.9)), 0.4, 0.3)
def good(): return tone(hz("B5"), 0.22, 0.07, harmonics=(1, 0.4, 0.15))
def dodge(): return mix((0, sweep_noise(0.24, 3800, 900), 0.9), (0.02, tone(700, 0.14, 0.05, to=1100), 0.3))
def guard(): return room(mix((0, bell(620, 0.4, 0.1), 0.7), (0, noise(0.08, 500, 3500, 0.02), 0.7), (0, tone(160, 0.15, 0.05), 0.7)), 0.25, 0.2)
def leaf(): return mix((0, noise(0.07, 1200, 7000, 0.012), 1), (0.02, noise(0.25, 1800, 7000, 0.07), 0.5), (0, tone(230, 0.1, 0.03, to=130), 0.7))
def spark(): return mix(*[(0.028 * i + 0.01 * (i * 7 % 3), noise(0.05, 1800, 9000, 0.009), 0.5 + 0.5 * (i % 2)) for i in range(9)], (0, tone(105, 0.32, 0.14, harmonics=(1, 0.8, 0.7, 0.5, 0.4)), 0.5))
def root(): return mix((0, noise(0.4, 50, 420, 0.13, 0.02), 1), (0.08, tone(80, 0.3, 0.1, to=190, harmonics=(1, 0.5)), 1), (0.12, noise(0.08, 600, 2500, 0.02), 0.5))
def petal(): return mix((0, sweep_noise(0.26, 1100, 5200), 0.7), (0.16, noise(0.05, 1400, 6000, 0.01), 1), (0.16, tone(hz("C#6"), 0.25, 0.08), 0.35))
def star(): return room(mix(*[(0.045 * i, bell(hz(n), 0.35, 0.1), 0.8) for i, n in enumerate(("E6", "G#6", "B6", "E7"))]), 0.4, 0.3)
def stone(): return mix((0, noise(0.3, 45, 650, 0.07), 1.2), (0, tone(95, 0.3, 0.09, to=42), 1.2), (0.09, noise(0.06, 500, 2400, 0.015), 0.5), (0.17, noise(0.05, 500, 2200, 0.013), 0.35))
def dark(): return room(mix((0, tone(196, 0.55, 0.25, to=92, harmonics=(1, 0.7, 0.5, 0.3), attack=0.02, vibrato=0.05), 0.8), (0, tone(207, 0.55, 0.25, to=98, harmonics=(1, 0.5), attack=0.02), 0.6), (0, noise(0.4, 100, 900, 0.12, 0.02), 0.5)), 0.4, 0.3)
def poison(): return mix(*[(0.075 * i, tone(190 + 45 * (i * 3 % 4), 0.09, 0.03, to=420 + 60 * (i % 3)), 0.9) for i in range(5)])
def heal(): return tune("harp", "C5:.25 E5:.25 G5:.25 C6:.25 E6:.5 G6:2.5", 150, second=("celesta", "r:1 E6:.5 G6:2.5"))
def cyclone(): return mix((0, sweep_noise(0.55, 400, 3000, 0.6), 1), (0.12, sweep_noise(0.45, 900, 5000, 0.5), 0.6), (0.32, tone(120, 0.25, 0.08, to=60), 0.9))
def cut_in(): return room(mix((0, sweep_noise(0.5, 250, 5000, 0.8, lambda k: k ** 1.5), 0.9), (0.42, bell(hz("D6"), 0.8, 0.25), 0.6), (0.46, bell(hz("A6"), 0.8, 0.25), 0.6), (0.42, tone(110, 0.4, 0.14), 0.8)), 0.6, 0.35)
def charge(): return mix((0, tone(90, 0.8, 0.9, to=220, harmonics=(1, 0.7, 0.5, 0.3), attack=0.25, vibrato=0.04), 0.8), (0, sweep_noise(0.8, 200, 1500, 0.7, lambda k: k), 0.6))
def phase(): return room(mix((0, tone(65, 0.9, 0.35, harmonics=(1, 0.8, 0.6, 0.4, 0.3)), 1), (0, noise(0.6, 40, 700, 0.18), 1), (0, tone(92, 0.8, 0.3, harmonics=(1, 0.6, 0.4)), 0.6)), 0.7, 0.35)
def summon(): return room(mix((0, tone(300, 0.45, 0.25, to=900, harmonics=(1, 0.5, 0.2), vibrato=0.05, attack=0.03), 0.7), (0.3, noise(0.2, 300, 3000, 0.05), 0.6)), 0.4, 0.3)
def status(): return tone(560, 0.42, 0.2, to=290, harmonics=(1, 0.4, 0.2), vibrato=0.06, attack=0.01)
def shield(): return room(mix((0, bell(hz("G5"), 0.8, 0.25), 0.7), (0.08, bell(hz("D6"), 0.8, 0.25), 0.7), (0, sweep_noise(0.4, 800, 3000), 0.3)), 0.5, 0.35)
def enemy_fall(): return room(mix((0, sweep_noise(0.55, 2600, 350), 0.8), (0, tone(520, 0.5, 0.22, to=110, harmonics=(1, 0.4)), 0.7), (0.1, bell(hz("G6"), 0.5, 0.12), 0.2), (0.22, bell(hz("D6"), 0.5, 0.12), 0.2)), 0.4, 0.3)
def hero_fall(): return mix((0, tone(hz("A4"), 0.7, 0.3, to=hz("D4"), harmonics=(1, 0.4, 0.2), vibrato=0.02), 0.9), (0.45, noise(0.25, 60, 600, 0.06), 0.9))
def level_up(): return tune("celesta", "C5:.33 E5:.33 G5:.34 C6:.33 E6:.33 G6:.34 C7:2", 170, second=("accordion", "r:2 E5:2"))
def run(): return mix(*[(0.085 * i, noise(0.06, 500, 2600, 0.014, 0.004), 1.0 - 0.15 * i) for i in range(6)], (0.05, sweep_noise(0.45, 1500, 500), 0.35))


# Peak level of each file. Quiet things that repeat a lot sit lowest.
LEVELS = dict(
    ui_move=0.22, ui_confirm=0.34, ui_cancel=0.3, ui_error=0.3, ui_open=0.3, ui_close=0.26, text=0.12, text_next=0.16,
    step_grass=0.24, step_wood=0.16, step_stone=0.24, door=0.45, leap=0.4, fall=0.45, crate=0.5, swap=0.32,
    item_get=0.5, quest_new=0.5, quest_done=0.5, coin=0.35, coins_fall=0.35, echo=0.42, bloom=0.5, lever=0.5, gate=0.65, tide=0.5,
    whistle=0.36, train=0.55, engine=0.5,
    encounter=0.65, cue=0.13, swing=0.32, cast=0.34, hit=0.6, hurt=0.65, perfect=0.42, good=0.26, dodge=0.4, guard=0.5,
    leaf=0.55, spark=0.55, root=0.62, petal=0.5, star=0.5, stone=0.72, dark=0.55, poison=0.4, heal=0.5, cyclone=0.55, cut_in=0.6,
    charge=0.45, phase=0.7, summon=0.45, status=0.38, shield=0.45, enemy_fall=0.5, hero_fall=0.55, level_up=0.5, run=0.4)
