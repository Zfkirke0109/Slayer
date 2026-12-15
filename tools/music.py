"""Render Blackthorn March, an original 32-bar score, without samples or soundfonts.
Pass an optional MP3 path for a standalone mix with a closing chord.
"""
import sys
import subprocess
from functools import lru_cache
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 44100
BEAT = .5
BARS = 32
LENGTH = round(BEAT * RATE * 4 * BARS)
TAU = 2 * np.pi
RNG = np.random.default_rng(1609)
mix = np.zeros((LENGTH, 2))
target = Path(__file__).resolve().parents[1] / "game/audio/blackthorn.ogg"


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def noise(t, low, high):
    sos = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, RNG.standard_normal(len(t)))


def put(beat, sample, gain, pan=0):
    # Fold the end of each note back onto bar one so that the final chord rings over.
    start = round(beat * BEAT * RATE) % len(mix)
    n = min(len(mix) - start, len(sample))
    stereo = sample[:, None] * (gain * np.sqrt([1 - pan, 1 + pan]))
    mix[start:start+n] += stereo[:n]
    if n < len(sample):
        mix[:len(sample)-n] += stereo[n:]


@lru_cache(None)
def voice(kind, note, beats):
    f = 440 * 2 ** ((note - 69) / 12)
    duration = beats * BEAT
    release = {"lute": .45, "bell": 2.4, "choir": .56, "fiddle": .15}.get(kind, .09)
    t = clock(duration + release)
    att = {"lute": .002, "bell": .004, "choir": .32, "fiddle": .04, "bow": .016}[kind]
    envelope = np.minimum(1, t / att) * (1 - np.maximum(0, (t - duration) / release)) ** 2
    phase = TAU * t * f
    tone = np.zeros_like(t)
    if kind == "bell":
        for ratio, amp in [(1, 1), (2.01, .43), (2.72, .21), (4.12, .19), (5.43, .11)]:
            tone += amp * np.sin(phase * ratio) * np.exp(-t * (.8 + .45 * ratio))
    elif kind == "lute":
        for k in range(1, 10):
            gain = np.sin(k * .81) * np.exp(-t * (3 + k * .95)) / k
            tone += gain * (np.sin(phase * k) + .55 * np.sin(phase * (k * 1.004)))
        tone += .48 * noise(t, 1450, 7800) * np.exp(-t * 90)
    elif kind == "choir":
        for detune in [-.005, 0, .004]:
            p = phase * (1 + detune) + .19 * np.sin(29 * t) + RNG.uniform(0, TAU)
            for k in range(1, 9):
                formant = np.exp(-((f * k - 650) / 220) ** 2)
                tone += np.sin(k * p) * (.36 + .9 * formant) / (k * 1.6)
    else:
        # Two bowed courses. The lead leans up into each note.
        lead = kind == "fiddle"
        phase += .27 * np.sin(t * 32) * np.minimum(1, t * 6)
        if lead:
            phase += 1.85 * np.exp(-t * 44)
        for k in range(1, 15):
            gain = .62 * (1 if k % 2 else .72) / k ** (.93 if lead else 1.15)
            tone += gain * (np.sin(phase * k) + .72 * np.sin(phase * k * 1.003 + .36))
        tone += .045 * noise(t, 400, 2300)
        tone *= .61 + .36 * np.exp(-t * (4 if lead else 11))
    return tone * envelope


@lru_cache(None)
def drum(kind, variant=0):
    t = clock(.85)
    if kind == "jingle":
        return noise(t, 5300, 14200) * np.exp(-t * 26)
    if kind == "roll":
        return (noise(t, 510, 6300) * .8 + np.sin(TAU * 194 * t) * .5) * np.exp(-t * 18)
    if kind == "wash":
        return noise(t, 3500, 12700) * np.exp(-t * 4.5)
    pitch = (54 if kind == "bass" else 96) + variant * 2
    p = TAU * (pitch * t + 2.3 * (1 - np.exp(-43 * t)))
    skin = np.sin(p) + .31 * np.sin(1.54 * p) + .12 * np.sin(2.11 * p)
    edge = noise(t, 630, 3500) * np.exp(-72 * t)
    return skin * np.exp(-t * (8 if kind == "bass" else 12)) + edge


# Root, third and fifth in close position. The dominant uses a raised seventh.
chords = {"d": (50, 53, 57), "b": (46, 50, 53), "c": (48, 52, 55),
          "a": (45, 49, 52), "g": (43, 46, 50), "f": (41, 45, 48)}
changes = "dbca" "dcga" "dbfc" "gbda" "bgdc" "bgca" "dbfc" "gbda"
# Entries are start in eighths, pitch, and length in eighths.
theme = [
    [(0, 69, 3), (3, 65, 1), (4, 62, 2), (6, 64, 1), (7, 65, 1)],
    [(0, 65, 2), (2, 62, 1), (3, 65, 1), (4, 70, 3)],
    [(0, 67, 2), (2, 64, 1), (3, 67, 1), (4, 72, 2), (6, 67, 2)],
    [(0, 69, 4), (5, 64, 1), (6, 61, 2)],
    [(0, 62, 1), (1, 65, 1), (2, 69, 2), (4, 74, 3), (7, 72, 1)],
    [(0, 72, 2), (2, 67, 2), (4, 64, 1), (5, 65, 1), (6, 67, 2)],
    [(0, 70, 2), (2, 67, 1), (3, 65, 1), (4, 62, 3)],
    [(0, 61, 2), (2, 64, 1), (3, 69, 2), (6, 67, 1), (7, 64, 1)],
]
answer = [
    [(0, 70, 3), (3, 69, 1), (4, 65, 4)], [(0, 67, 4), (5, 62, 3)],
    [(0, 65, 2), (2, 69, 2), (4, 74, 4)], [(0, 72, 6)],
    [(0, 70, 2), (2, 65, 1), (3, 62, 1), (4, 65, 3)],
    [(0, 67, 3), (3, 70, 2), (6, 74, 2)], [(0, 72, 3), (3, 67, 2), (5, 64, 3)],
    [(0, 64, 2), (2, 69, 3), (5, 73, 3)]
]
refrain = [theme[0], theme[1], [(0, 69, 1), (1, 72, 1), (2, 77, 3), (5, 76, 1), (6, 72, 2)],
           theme[2], theme[6], [(0, 65, 1), (1, 70, 2), (3, 74, 3), (6, 72, 2)],
           theme[4], theme[7]]


def arrange():
    for bar, change in enumerate(changes):
        beat = 4 * bar
        root, third, fifth = chords[change]
        section = bar // 8
        quiet = 16 <= bar < 20
        if bar % 4 == 0:
            put(beat, voice("bell", 74 if change == "d" else fifth + 12, 3), .077, -.22)
            put(beat, drum("wash"), .092, .3)
        for i, note in enumerate((root, fifth, third + 12)):
            put(beat + i * .012, voice("choir", note + 12, 4), .076, [-.56, .52, -.1][i])
        for i, note in enumerate((root, fifth, root + 12, third + 12, fifth, third + 12, root + 12, fifth)):
            if i == 0 or i == 3 or i == 6:
                put(beat + .5 * i, voice("bow", root - 12 if i != 6 else fifth - 12, .83), .185)
            t = beat + .5 * i + (.016 if i % 2 else 0)
            put(t, voice("lute", note + 12, .52), .135 if quiet else .094, -.44)
            put(t + .75, voice("lute", note + 12, .52), .028, .55)
            if not quiet:
                put(t, drum("jingle", i % 3), .053 if i % 2 else .023, .42)
        melody = [theme, refrain, answer, refrain][section][bar % 8]
        for start, pitch, span in melody:
            t = beat + start * .5
            put(t, voice("fiddle", pitch - (12 if quiet else 0), span * .47), .134, .12)
            put(t + .013, voice("lute", pitch + (12 if section == 3 else 0), .6), .099, .32)
            if section in [1, 3] and span >= 2:
                put(t, voice("bow", pitch - 12, span * .41), .091, -.3)
        for i in ([0] if quiet else [0, 1.5, 2.75] if bar % 2 else [0, 2, 3.5]):
            put(beat + i, drum("bass", int(i)), .39 if i == 0 else .29)
        if not quiet:
            for i in [1, 3]:
                put(beat + i, drum("roll", i), .214, .09)
                put(beat + i + .008, drum("tom", i), .19, -.15)
            if section in (1, 3):
                for i in [.75, 2.5, 3.75]:
                    put(beat + i, drum("tom", 2), .113, -.34)
        if bar % 4 == 3:
            for i in range(5 if bar % 8 == 7 else 3):
                put(beat + 3.875 - i * .125, drum("roll", i), .15 - .021 * i, -.25 + i * .14)


def master(track):
    # Stereo room response and bass filtering are periodic across the loop boundary.
    room = np.zeros_like(track)
    t = clock(1.65)
    for channel in range(2):
        ir = noise(t, 170, 5400) * np.exp(-t * 3.8) * np.minimum(1, t * 55)
        ir /= np.linalg.norm(ir)
        room[:, channel] = np.fft.irfft(np.fft.rfft(track[:, channel]) *
                                      np.fft.rfft(ir, n=len(track)))
    wet = track + .207 * room + .088 * np.roll(track[:, ::-1], round(RATE * .375), axis=0)
    sos = signal.butter(2, 32, btype="highpass", fs=RATE, output="sos")
    wet = signal.sosfilt(sos, np.vstack((wet[-RATE:], wet)), axis=0)[RATE:]
    return .874 * np.tanh(wet * 1.37)


def encode(samples, path, *options):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                    "-ac", "2", "-i", "-", "-metadata", "title=Blackthorn March",
                    "-metadata", "album=Boy Scout Slayer", *options, str(path)],
                   input=samples.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    arrange()
    encode(master(mix), target, "-c:a", "libvorbis", "-q:a", "4.0")
    if len(sys.argv) > 1:
        mix = np.pad(mix, ((0, 5 * RATE), (0, 0)))
        put(128, drum("bass"), .4)
        for n in [38, 50, 57, 65, 74]:
            put(128, voice("bell" if n == 74 else "bow", n, 3), .104)
        ending = master(mix)
        ending[-4*RATE:] *= np.linspace(1, 0, 4*RATE)[:, None] ** 2
        ending[:900] *= np.linspace(0, 1, 900)[:, None]
        encode(ending, sys.argv[1], "-c:a", "libmp3lame", "-b:a", "192k")
