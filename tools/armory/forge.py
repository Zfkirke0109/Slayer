"""Original artwork and sounds for the 2.1.5 armory expansion.

Each row of game/art/arsenal.png is a 288x176 cell, painted at twice the 144x88
layout used by tools/opening/gear.py. The grip sits at (16,34) in layout units,
so the runtime draws every row with the same Rect2(-16,-34,144,88) as gear.png.
Rows 0-11 are weapons (armory slots 37-48). Rows 12-19 are outfitter pieces.
"""
import math
import random
import struct
import sys
import wave
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools' / 'opening'))
from illustration import path, circle, group, raster, ink, gold  # noqa: E402

ART = ROOT / 'game' / 'art'
AUDIO = ROOT / 'game' / 'audio'
STEEL = '#c9d3dc'
DARK_STEEL = '#6f7f8f'
WOOD = '#8b5a33'
LEATHER = '#5b3324'


def shape(d, c, w=2):
    return path(d, c, ink, w)


def line(d, c, w):
    return path(d, 'none', c, w)


def grip(length=26):
    """A wrapped two-tone grip from the pommel to the guard."""
    s = line(f'M-9 0H{length}', ink, 10) + line(f'M-8 0H{length + 1}', LEATHER, 6)
    for x in range(-6, length - 10, 5):
        s += line(f'M{x} -3l2 6', gold, 1.4)
    return s + circle(-9, 0, 5, ink) + circle(-9, 0, 3, gold)


def shaft(start, end, color=WOOD, width=8):
    return line(f'M{start} 0H{end}', ink, width) + line(f'M{start} 0H{end}', color, width - 4)


def spikes(cx, cy, r, count, length, color, phase=0.0):
    s = ''
    for j in range(count):
        a = phase + j * math.tau / count
        ox, oy = cx + r * math.cos(a), cy + r * math.sin(a)
        tx, ty = cx + (r + length) * math.cos(a), cy + (r + length) * math.sin(a)
        px, py = -math.sin(a) * 3.2, math.cos(a) * 3.2
        s += shape(f'M{ox + px:.1f} {oy + py:.1f}L{tx:.1f} {ty:.1f} {ox - px:.1f} {oy - py:.1f}Z', color, 1.4)
    return s


def weapon(k):
    if k == 0:
        # Executioner's Greatsword: a broad, square-ended blade with a mourning hole.
        s = grip(30)
        s += shape('M22 -9H112Q121 -9 121 -1V1Q121 9 112 9H22Z', STEEL)
        s += path('M26 0H108', 'none', DARK_STEEL, 3)
        s += path('M24 4H110Q116 4 116 1L24 6Z', '#9aa8b6')
        s += circle(108, 0, 4.2, ink) + circle(108, 0, 2.4, '#2b3442')
        s += shape('M18 -21L26 -16 26 16 18 21 14 12 14 -12Z', '#a77540')
        s += shape('M16 -24L22 -20 20 -12 14 -14Z M16 24L22 20 20 12 14 14Z', gold, 1.4)
        s += path('M30 -6L70 -6', 'none', '#eef4f8', 1.6)
        return s + circle(20, 0, 3, '#b2283a')
    if k == 1:
        # Spiked Flail: the chain droops from a capped haft to a studded ball.
        s = grip(22) + shaft(18, 34, '#7b4b2b', 9)
        s += shape('M32 -6H40V6H32Z', gold)
        pts = [(40 + 6.2 * i, 2 + 13 * math.sin(i / 6 * math.pi * .9)) for i in range(7)]
        for i, (x, y) in enumerate(pts):
            s += f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="4.2" ry="2.6" fill="none" stroke="{ink}" stroke-width="3.4" transform="rotate({35 if i % 2 else -25} {x:.1f} {y:.1f})"/>'
            s += f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="4.2" ry="2.6" fill="none" stroke="#b6c0ca" stroke-width="1.5" transform="rotate({35 if i % 2 else -25} {x:.1f} {y:.1f})"/>'
        s += spikes(92, 10, 14, 10, 9, '#d7dde3', .2)
        s += circle(92, 10, 15, ink) + circle(92, 10, 13, '#566373') + circle(88, 6, 5, '#8d9bab')
        for j in range(5):
            a = j * math.tau / 5 + .5
            s += circle(92 + 8 * math.cos(a), 10 + 8 * math.sin(a), 1.7, gold)
        return s
    if k == 2:
        # Thunder Hammer: a storm-iron drum bound in silver with a living rune.
        s = grip(24) + shaft(20, 70, '#3f4f6f', 8)
        s += shape('M50 -25Q50 -29 54 -29H86Q90 -29 90 -25V25Q90 29 86 29H54Q50 29 50 25Z', '#2c3e66')
        s += shape('M47 -22H93V-15H47Z M47 15H93V22H47Z', '#b9c8d8')
        s += shape('M90 -8L104 0 90 8Z', '#b9c8d8')
        s += shape('M73 -15L61 2 70 2 64 16 80 -3 71 -3 78 -15Z', '#8fe3ff', 1.4)
        s += line('M44 -14l-7 -6 3 -5 -6 -4 M98 12l7 6 -3 5 6 4', '#8fe3ff', 2)
        return s + circle(70, 0, 2, '#ffffff')
    if k == 3:
        # Repeating Crossbow: a lever-fed magazine above a short stock.
        s = shape('M-12 4L-8 -6H34L40 -2H96V4L40 6 34 10H-2Z', '#8a5634')
        s += shape('M30 -22H58V-6H30Z', '#6b4a2f')
        s += line('M34 -16H54 M34 -11H54', '#c99a62', 2)
        s += shape('M24 -26L44 -34 48 -30 30 -21Z', '#b9c3cc', 1.6)
        s += path('M88 -34Q101 -2 88 34', 'none', ink, 7) + path('M88 -34Q101 -2 88 34', 'none', '#b7864f', 4)
        s += path('M88 -32L60 0 88 32', 'none', '#f3e6c4', 1.3)
        s += line('M58 -1H112', ink, 4) + line('M58 -1H110', '#d9c08a', 2)
        s += shape('M110 -5L122 -1 110 3Z', STEEL, 1.4)
        s += shape('M6 6L12 16H4Z', '#3a2618', 1.4)
        return s
    if k == 4:
        # Dragonfire Cannon: a brass barrel whose muzzle is a roaring head.
        s = shape('M-12 -3L4 -8 10 6 -6 14Z', '#6b3f22')
        s += shape('M6 -11H82L88 -14V14L82 11H6Z', '#c8963c')
        s += line('M14 -11V11 M40 -11V11 M66 -11V11', '#7d5a22', 3)
        s += shape('M86 -16L104 -22 122 -14 112 -6 120 -2 106 2 98 -2 88 6Z', '#b0362e')
        s += shape('M88 6L100 12 116 10 104 18 88 14Z', '#8e2522')
        s += circle(104, -12, 3, ink) + circle(105, -13, 1.2, '#ffd25a')
        s += shape('M98 -18L94 -30 104 -21Z M106 -20L108 -32 114 -19Z', '#e8d4a4', 1.4)
        s += path('M108 1Q124 4 130 -2Q122 8 110 6Z', '#ffb03a')
        s += circle(112, 2, 3.5, '#fff1a0')
        return s + shape('M4 10L10 22H2Z', '#3a2618', 1.4)
    if k == 5:
        # Serrated Halberd: saw-toothed axe, top spike and rear hook.
        s = grip(18) + shaft(14, 108, '#7a5232', 8)
        teeth = ''.join(f'L{86 + i * 4} {30 - (i % 2) * 4}' for i in range(7))
        s += shape(f'M74 -6Q86 -26 106 -24L108 -6 104 6Q108 20 112 30{teeth}L84 26Q76 12 74 6Z', '#b8c4cf')
        s += path('M80 -2Q90 -18 102 -18L102 0Z', '#e3ebf1')
        s += shape('M104 -5L126 0 104 5Z', '#b8c4cf')
        s += shape('M76 -6L62 -20 66 -6Z', '#8f9caa')
        return s + circle(96, 0, 3, gold)
    if k == 6:
        # Frostbound Scythe: a crystalline blade hangs forward under a rime of shards.
        s = grip(18) + shaft(14, 104, '#cfd9df', 7)
        s += line('M30 0l4 -5 M48 0l3 5 M66 0l4 -5', '#9ef0ff', 2)
        s += shape('M96 -4L112 -6Q128 6 118 34L106 50 108 30 96 42 100 22 86 30 96 6Z', '#bff3ff')
        s += path('M104 0L114 4Q120 16 112 32L104 24Z', '#5ec8e8')
        s += path('M98 10L106 14 100 28Z', '#e9fdff')
        s += shape('M102 -10L108 -20 112 -8Z', '#e9fdff', 1.4)
        return s + circle(100, 0, 3.4, '#5ec8e8')
    if k == 7:
        # Chain Whip: forged links ripple out to a barbed tip.
        s = grip(16)
        s += shape('M12 -5H20V5H12Z', gold)
        prev = (20, 0)
        for i in range(1, 15):
            x = 20 + i * 6.3
            y = 9 * math.sin(i * .62) * (i / 14)
            s += line(f'M{prev[0]:.1f} {prev[1]:.1f}L{x:.1f} {y:.1f}', ink, 5)
            s += line(f'M{prev[0]:.1f} {prev[1]:.1f}L{x:.1f} {y:.1f}', '#aab5bf', 2.4)
            s += circle(x, y, 2.2, '#dfe6ec')
            prev = (x, y)
        x, y = prev
        s += shape(f'M{x - 2:.1f} {y - 5:.1f}L{x + 16:.1f} {y:.1f} {x - 2:.1f} {y + 5:.1f} {x + 3:.1f} {y:.1f}Z', '#e0e7ee', 1.4)
        return s + shape(f'M{x + 2:.1f} {y - 3:.1f}L{x - 4:.1f} {y - 10:.1f} {x + 6:.1f} {y - 4:.1f}Z', '#b8c4cf', 1.2)
    if k == 8:
        # Black Knight's Lance: a black-and-gold spiral tapering from a vamplate.
        s = grip(8)
        s += shape('M2 -4L126 -1 126 1 2 4Z', '#20232c')
        for x in range(26, 118, 13):
            w = 4.2 * (1 - (x - 2) / 124) + .8
            s += path(f'M{x} {-w:.1f}L{x + 7} {w:.1f}', 'none', gold, 1.8)
        s += shape('M6 -20Q24 -12 30 0Q24 12 6 20Z', '#2a2e3a')
        s += path('M10 -14Q22 -8 26 0', 'none', '#6c7489', 2)
        s += shape('M86 -2L90 -24 110 -14 90 -6Z', '#20232c', 1.6)
        s += path('M92 -18L100 -14', 'none', gold, 2)
        return s + circle(18, 0, 3, '#b2283a')
    if k == 9:
        # Gravedigger's Spade: a dented blade, rivets and a little grave dirt.
        s = path('M-4 -8H-12Q-17 -8 -17 -3V3Q-17 8 -12 8H-4', 'none', ink, 7)
        s += path('M-4 -8H-12Q-17 -8 -17 -3V3Q-17 8 -12 8H-4', 'none', '#7a5232', 3.4)
        s += shaft(-4, 82, '#8c6239', 8)
        s += shape('M76 -6H86V6H76Z', '#7d8790')
        s += shape('M84 -19H110Q122 -16 124 -4L126 0 124 4Q122 16 110 19H84Z', '#9aa6b0')
        s += path('M92 -14H108Q116 -10 118 0L112 -2Z', '#c7d1d9')
        s += circle(90, -10, 1.6, ink) + circle(90, 10, 1.6, ink)
        return s + path('M116 8Q122 12 124 4L120 14Z', '#6b4a2f')
    if k == 10:
        # Ogre's Cudgel: a knotted club studded with nails, bound with rope.
        s = grip(14)
        s += shape('M10 -7Q60 -14 96 -24Q120 -26 124 -6Q126 12 106 20Q62 14 10 7Z', '#8b5a2b')
        s += path('M24 -3Q66 -8 108 -16', 'none', '#a8733f', 3)
        s += circle(70, 4, 3.6, '#5e3a1c') + circle(100, -6, 4.2, '#5e3a1c')
        for x, y in [(84, -16), (104, -20), (118, -10), (116, 8), (98, 14), (86, 8)]:
            s += shape(f'M{x - 2} {y}L{x} {y - 6} {x + 2} {y}Z', '#cfd6dc', 1.1)
            s += circle(x, y, 1.8, '#6f7f8f')
        return s + line('M20 -7V7 M25 -8V8 M30 -8V8', '#d8c08c', 2)
    if k == 11:
        # Spiked Bulwark: an iron heater shield with a boss and a spiked rim.
        s = grip(10)
        for x, y, dx, dy in [(90, -26, 1, -.3), (90, -6, 1, 0), (85, 12, .9, .4), (75, 27, .6, .8)]:
            nx, ny = -dy * 4, dx * 4
            s += shape(f'M{x + nx:.1f} {y + ny:.1f}L{x + dx * 13:.1f} {y + dy * 13:.1f} {x - nx:.1f} {y - ny:.1f}Z', '#d7dde3', 1.4)
        s += shape('M62 -34L58 -46 66 -34Z', '#d7dde3', 1.4)
        s += shape('M34 -34H90Q94 4 62 40Q30 4 34 -34Z', '#3a4656')
        s += path('M38 -30H86Q88 2 62 34Q36 2 38 -30Z', 'none', gold, 2.4)
        s += path('M62 -30V34 M38 -6H86', 'none', '#566476', 2)
        s += circle(62, -4, 9, ink) + circle(62, -4, 7, '#8d9bab')
        s += shape('M62 -4L80 -4 62 1Z', '#e8eef2', 1.2)
        return s + circle(58, -8, 2, '#f2f6f8')
    raise ValueError(k)


def outfit(k):
    """Outfitter icons share the weapon frame; their centre sits at (56,0)."""
    if k == 0:  # Boiled Leather cuirass
        s = shape('M36 -26L48 -30Q56 -22 64 -30L76 -26 82 -8 74 -4 74 28Q56 34 38 28V-4L30 -8Z', '#8a5634')
        s += path('M42 -2H70 M42 10H70 M42 22H70', 'none', '#5b3324', 2)
        return s + circle(56, -20, 2, gold) + path('M48 -30Q56 -22 64 -30', 'none', '#c99a62', 2)
    if k == 1:  # Blackened Mail shirt
        s = shape('M34 -26L48 -30Q56 -24 64 -30L78 -26 86 -4 76 0 76 30H36V0L26 -4Z', '#3b4350')
        for y in range(-20, 30, 6):
            for x in range(40, 74, 6):
                s += f'<circle cx="{x + (3 if (y // 6) % 2 else 0)}" cy="{y}" r="2.6" fill="none" stroke="#7d8898" stroke-width="1.1"/>'
        return s + path('M48 -30Q56 -24 64 -30', 'none', '#9aa6b0', 2)
    if k == 2:  # Kite Shield
        s = shape('M56 -34Q78 -32 82 -16Q80 14 56 38Q32 14 30 -16Q34 -32 56 -34Z', '#3f7f86')
        s += path('M56 -28Q74 -26 76 -14Q74 10 56 30Q38 10 36 -14Q38 -26 56 -28Z', 'none', '#b9c8d8', 2.4)
        return s + path('M56 -26V28 M38 -10H74', 'none', '#e6bf73', 3) + circle(56, -10, 4, gold)
    if k == 3:  # Tower Shield
        s = shape('M30 -36H82V30Q56 42 30 30Z', '#4e5866')
        s += path('M34 -32H78V27Q56 37 34 27Z', 'none', '#b9c8d8', 2.2)
        for x in (40, 72):
            for y in (-26, 0, 22):
                s += circle(x, y, 2.2, gold)
        return s + shape('M50 -12H62V12H50Z', '#2c3e66') + circle(56, 0, 3, '#8fe3ff')
    if k == 4:  # Whetstone
        s = shape('M28 2L40 -14H86L92 -2 80 14H34Z', '#8f97a0')
        s += path('M40 -8H82', 'none', '#c4cad1', 3) + path('M36 6H80', 'none', '#6b737c', 2)
        return s + line('M92 -16l8 -8 M96 -6l10 -2 M88 -24l2 -10', '#ffd25a', 2.4)
    if k == 5:  # Gilded Spurs
        s = path('M32 -6Q32 18 56 18Q80 18 80 -6', 'none', ink, 9) + path('M32 -6Q32 18 56 18Q80 18 80 -6', 'none', '#e6bf73', 5)
        s += line('M56 18V26', ink, 5) + line('M56 18V26', '#e6bf73', 2.5)
        s += spikes(56, 32, 4, 8, 6, '#ffd25a', .2) + circle(56, 32, 5, ink) + circle(56, 32, 3, '#ffd25a')
        return s + circle(32, -8, 3, gold) + circle(80, -8, 3, gold)
    if k == 6:  # Phoenix Feather (rare)
        s = shape('M30 24Q46 -8 84 -30Q78 4 40 30Z', '#d8462f')
        s += path('M36 22Q54 -2 80 -24Q72 2 44 26Z', '#ff9a3c')
        s += path('M42 18Q58 0 74 -16', 'none', '#fff1a0', 2.2)
        s += line('M30 24L22 34', ink, 4) + line('M30 24L22 34', '#f3e6c4', 2)
        return s + line('M86 -34l6 -4 M90 -24l8 0 M80 -38l2 -8', '#ffd25a', 2)
    if k == 7:  # Executioner's Hood (rare)
        s = shape('M30 30Q28 -10 56 -34Q84 -10 82 30Z', '#1b1d24')
        s += path('M38 26Q38 -6 56 -24Q74 -6 74 26Z', '#2a2e3a')
        s += shape('M42 -6Q48 -10 52 -4Q48 0 42 -2Z M60 -4Q64 -10 70 -6Q70 -2 60 0Z', '#0a0b0f', 1.2)
        return s + circle(47, -4, 1.4, '#ff4241') + circle(65, -4, 1.4, '#ff4241')
    raise ValueError(k)


def build_art():
    rows = [weapon(k) for k in range(12)] + [outfit(k) for k in range(8)]
    strip = Image.new('RGBA', (288, 176 * len(rows)))
    for i, body in enumerate(rows):
        strip.paste(raster(group(body, 'translate(16 34)'), 144, 88, 2), (0, i * 176))
    strip.save(ART / 'arsenal.png', optimize=True)


RATE = 22050


def write(name, duration, fn):
    rng = random.Random(215 + len(name))
    frames = bytearray()
    count = int(duration * RATE)
    for j in range(count):
        t = j / RATE
        u = j / count
        s = fn(t, u, rng)
        s *= min(1.0, u * 60) * min(1.0, (1 - u) * 30)
        frames += struct.pack('<h', int(max(-1, min(1, s)) * 14000))
    with wave.open(str(AUDIO / (name + '.wav')), 'wb') as f:
        f.setparams((1, 2, RATE, 0, 'NONE', 'NONE'))
        f.writeframes(bytes(frames))


def build_sounds():
    tau = math.tau
    noise = lambda rng: rng.uniform(-1, 1)
    # Heavy, low whoosh for the greatsword and lance.
    write('cleave', .42, lambda t, u, r: (.55 * noise(r) * math.sin(math.pi * u) ** 2 + .5 * math.sin(tau * t * (120 - 70 * u))) * (1 - u) ** .6)
    # Chain rattle: bursts of bright noise at a quickening rate.
    write('rattle', .34, lambda t, u, r: noise(r) * (.25 + .75 * (math.sin(tau * t * (28 + 40 * u)) > .6)) * (1 - u))
    # Thunder crack with a rumbling tail.
    write('thunder', .9, lambda t, u, r: (noise(r) * (1 - u) ** 3 * 1.2 + .5 * math.sin(tau * t * 46) * (1 - u) ** 1.5 * r.uniform(.6, 1)))
    # Crossbow twang: plucked string with a wooden knock.
    write('twang', .26, lambda t, u, r: (math.sin(tau * t * (330 - 90 * u)) * (1 - u) ** 2 + .4 * noise(r) * (1 - u) ** 12))
    # Cannon boom: a pitch-dropping thump and noise.
    write('boom', .8, lambda t, u, r: (math.sin(tau * t * (90 - 60 * u)) * (1 - u) ** 2 + .7 * noise(r) * (1 - u) ** 4))
    # Serrated rasp: sawtooth scrape.
    write('rasp', .3, lambda t, u, r: ((t * (180 + 140 * u)) % 1 * 2 - 1) * .6 * math.sin(math.pi * u) + .25 * noise(r) * (1 - u))
    # Ice shatter: high, inharmonic partials.
    write('shatter', .55, lambda t, u, r: sum(math.sin(tau * t * f) for f in (1830, 2410, 3170, 3990)) * .22 * (1 - u) ** 3 + .3 * noise(r) * (1 - u) ** 8)
    # Whip crack: sharp transient.
    write('crack', .2, lambda t, u, r: noise(r) * (1 - u) ** 6 + .4 * math.sin(tau * t * 900) * (1 - u) ** 10)
    # Lance charge: galloping triplets under a rising horn.
    write('charge', .5, lambda t, u, r: .5 * math.sin(tau * t * (220 + 110 * u)) * math.sin(math.pi * u) + .5 * noise(r) * (math.sin(tau * t * 9) > .7))
    # Spade clank: metallic ping plus dirt.
    write('clank', .3, lambda t, u, r: (math.sin(tau * t * 760) + .5 * math.sin(tau * t * 1290)) * (1 - u) ** 4 + .35 * noise(r) * (1 - u) ** 2)
    # Cudgel thud: dull wood on flesh.
    write('thud', .32, lambda t, u, r: math.sin(tau * t * (70 - 25 * u)) * (1 - u) ** 2 + .3 * noise(r) * (1 - u) ** 6)
    # Bulwark clang: a ringing shield bell.
    write('clang', .6, lambda t, u, r: (math.sin(tau * t * 520) + .6 * math.sin(tau * t * 1340) + .3 * math.sin(tau * t * 2210)) * .5 * (1 - u) ** 2.5)
    # Decapitation and boss finishers: a wet slice for adult foes.
    write('sever', .36, lambda t, u, r: (.6 * noise(r) * (1 - u) ** 3 + .4 * math.sin(tau * t * (400 - 300 * u)) * (1 - u) ** 2))
    # Relic explosion: rising chime into a soft boom.
    write('relic', 1.1, lambda t, u, r: (.5 * math.sin(tau * t * (440 + 440 * min(u * 2, 1))) * (1 - u) + .6 * noise(r) * max(0, u - .45) * (1 - u) ** 2 * 4))


if __name__ == '__main__':
    build_art()
    build_sounds()
