#!/usr/bin/env python3
"""Makes every tune and sound effect in assets/music and assets/sfx.

    python3 tools/audio/build.py            everything
    python3 tools/audio/build.py title hit  just these

Needs numpy, ffmpeg, fluidsynth and the free FluidR3 sound font:
    apt install ffmpeg fluidsynth fluid-soundfont-gm
A file you made yourself has the same name as one of these? Building that name
overwrites it, so name only the ones you want to remake.
"""
import multiprocessing
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

import effects
import songs
from score import RATE, Song, fluidsynth

ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets")
MUSIC_LUFS = -20.0
LEAD_OVER = 4.0
LOUDNESS = {"battle": -18.5, "boss": -18.0, "final_boss": -18.0, "veil": -23.0, "tender": -22.0,
            "archive": -22.0, "grove": -22.0, "victory": -17.0, "defeat": -20.0, "chapter_end": -19.0}


def read_wav(path):
    with wave.open(path) as w:
        return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()) / 32768.0


def write_ogg(data, path, quality):
    """data: float array, (samples, channels)"""
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", str(pcm.shape[1]), "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(quality), path],
                   input=pcm.tobytes(), check=True)


def loudness(data):
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2").tobytes()
    log = subprocess.run(["ffmpeg", "-hide_banner", "-f", "s16le", "-ar", str(RATE), "-ac", str(data.shape[1]), "-i", "-",
                          "-af", "ebur128", "-f", "null", "-"], input=pcm, capture_output=True).stderr.decode()
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])


def play(song, only=None):
    """A song (or some of its events) as samples. A looping song is played twice and
    the second time kept, so the last echoes ring on into the first bar: no seam."""
    with tempfile.TemporaryDirectory() as tmp:
        mid, wav = os.path.join(tmp, "a.mid"), os.path.join(tmp, "a.wav")
        with open(mid, "wb") as f:
            f.write(song.midi(2 if song.loop else 1, only))
        fluidsynth(mid, wav)
        data = read_wav(wav)
    if not song.loop:
        return data
    n = round(song.seconds() * RATE)
    data = np.vstack([data, np.zeros((max(0, 2 * n - len(data)), 2))])
    loop = data[n:2 * n].copy()
    # The two passes differ by a hair, so slide into the lead-up to the first bar.
    k = RATE // 25
    slide = np.linspace(0, 1, k)[:, None]
    loop[-k:] = loop[-k:] * (1 - slide) + data[n - k:n] * slide
    return loop


def level(data):
    """Rough loudness in dB, ignoring the low end the ear mostly ignores too."""
    spec = np.abs(np.fft.rfft(data.mean(axis=1))) ** 2
    f = np.fft.rfftfreq(len(data), 1 / RATE)
    return 10 * np.log10((spec * (f > 250)).sum() / len(data) ** 2 + 1e-12)


def render(song):
    """Looping songs are mixed from two layers, so the tune always sits LEAD_OVER dB
    above the band, whichever instrument has it in that section."""
    if not song.loop:
        return trim(play(song))
    tune, band = play(song, song.lead), play(song, set(range(len(song.events))) - song.lead)
    sections = max(1, song.bars // 4)
    size = len(tune) / sections
    gains = []
    for i in range(sections):
        a, b = int(i * size), int((i + 1) * size)
        t, m = level(tune[a:b]), level(band[a:b])
        gains.append(min(8.0, max(-12.0, LEAD_OVER - (t - m))) if t > -70 else 0.0)
    # Hold each section's gain, sliding to the next over half a second, round the loop.
    edges, values = [], []
    for i, g in enumerate(gains):
        edges += [i * size + RATE / 4, (i + 1) * size - RATE / 4]
        values += [g, g]
    curve = np.interp(np.arange(len(tune)), edges, values, period=len(tune))
    return tune * 10 ** (curve / 20)[:, None] + band


def trim(data):
    """Cuts trailing silence, with a short fade."""
    mono = np.abs(data).max(axis=1)
    loud = np.nonzero(mono > mono.max() * 0.004)[0]
    data = data[:loud[-1] + 1].copy()
    n = min(len(data), RATE // 50)
    data[-n:] *= np.linspace(1, 0, n)[:, None]
    return data


def build(job):
    kind, name = job
    if kind == "music":
        data = render(getattr(songs, name)())
        gain = 10 ** ((LOUDNESS.get(name, MUSIC_LUFS) - loudness(data)) / 20)
        # Turn the rare tall peak down smoothly instead of clipping it.
        data = data * gain
        over = np.abs(data) > 0.8
        data[over] = np.sign(data[over]) * (0.8 + 0.18 * np.tanh((np.abs(data[over]) - 0.8) / 0.18))
        write_ogg(data, os.path.join(ASSETS, "music", name + ".ogg"), 3)
        seam = np.abs(data[0] - data[-1]).max()
        return "%-13s %5.1f s  peak %.2f  loop seam %.3f" % (name, len(data) / RATE, np.abs(data).max(), seam)
    made = getattr(effects, name)()
    data = render(made).mean(axis=1, keepdims=True) if isinstance(made, Song) else trim(made[:, None])
    data = data / np.abs(data).max() * effects.LEVELS[name]
    write_ogg(data, os.path.join(ASSETS, "sfx", name + ".ogg"), 4)
    return "%-13s %5.2f s" % (name, len(data) / RATE)


def main():
    jobs = [("music", f.__name__) for f in songs.SONGS] + [("sfx", n) for n in effects.LEVELS]
    if len(sys.argv) > 1:
        wanted = set(sys.argv[1:])
        unknown = wanted - {n for _, n in jobs}
        if unknown:
            sys.exit("No such sound: " + ", ".join(sorted(unknown)))
        jobs = [j for j in jobs if j[1] in wanted]
    for d in ("music", "sfx"):
        os.makedirs(os.path.join(ASSETS, d), exist_ok=True)
    with multiprocessing.Pool() as pool:
        for line in pool.imap(build, jobs):
            print(line, flush=True)


if __name__ == "__main__":
    main()
