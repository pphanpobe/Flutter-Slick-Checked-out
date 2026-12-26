"""Composes and renders the game's music as chiptune loops: python music.py <out folder>

Needs numpy and ffmpeg. A song is a melody and its chords, one bar per `|`. Bass, arpeggio, second voice and drums are
made from the chords. Every tail that runs past the end is folded back to the start, so a song loops without a seam.
"""
import os
import re
import subprocess
import sys

import numpy as np

RATE = 44100
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
SHAPE = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 10), 'm7': (0, 3, 10)}


def pitch(name):
    n = NOTE[name[0]] + name.count('#') - name[1:].count('b')
    return n + 12 * (int(name[-1]) + 1)


def freq(p):
    return 440 * 2 ** ((p - 69) / 12)


def tones(chord):
    root, shape = re.fullmatch(r'([A-G][#b]?)(.*)', chord).groups()
    r = pitch(root + '0') % 12
    return r, [(r + s) % 12 for s in SHAPE[shape]]


def wave(p, secs, partials, vibrato=0.0, bright=7000):
    """A tone from its partials, so nothing above `bright` can alias."""
    t = np.arange(int(secs * RATE)) / RATE
    phase = 2 * np.pi * freq(p) * t
    if vibrato:
        phase = phase + vibrato * np.clip((t - .18) * 4, 0, 1) * np.sin(2 * np.pi * 5.5 * t)
    out = np.zeros_like(t)
    for n, a in partials:
        f = freq(p) * n
        if f < bright:
            out += a * np.sin(n * phase) / (1 + (f / 4500) ** 2)
    return out


def pulse(duty):
    return [(n, 2 / (n * np.pi) * np.sin(n * np.pi * duty)) for n in range(1, 40)]


TRIANGLE = [(n, .8 * (-1) ** (n // 2) / n ** 1.6) for n in range(1, 16, 2)]
BOX = [(1, .8), (2, .12), (4, .2), (7, .03)]


def shape(x, attack=.005, decay=.12, sustain=.6, release=.03):
    n = len(x)
    t = np.arange(n) / RATE
    env = np.minimum(1, t / attack) * (sustain + (1 - sustain) * np.exp(-t / decay))
    k = min(n, int(release * RATE))
    env[n - k:] *= np.linspace(1, 0, k) ** 1.5
    return x * env


class Song:
    def __init__(self, beats, bpm):
        self.beat = 60 / bpm
        self.size = int(round(beats * self.beat * RATE))
        self.buses = {}

    def add(self, bus, at, sound, gain=1.0, pan=0.0):
        b = self.buses.setdefault(bus, np.zeros((self.size, 2)))
        i = (int(at * self.beat * RATE) + np.arange(len(sound))) % self.size
        a = (pan + 1) * np.pi / 4
        np.add.at(b, i, np.outer(sound * gain * 1.414, (np.cos(a), np.sin(a))))

    def mix(self, echo):
        out = np.zeros((self.size, 2))
        d = int(.75 * self.beat * RATE)
        for bus, b in self.buses.items():
            out += b
            wet = b * echo.get(bus, 0)
            for k in range(1, 5):
                wet = np.roll(wet, d, 0)[:, ::-1]
                out += wet * .5 ** (k - 1)
        return out


RNG = np.random.default_rng(7)


def noise(secs, low, high, fall):
    n = int(secs * RATE)
    f = np.fft.rfft(RNG.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / RATE)
    f *= 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    x = np.fft.irfft(f, n)
    return x / np.abs(x).max() * np.exp(-np.arange(n) / RATE / fall)


def sweep(a, b, secs, fall):
    t = np.arange(int(secs * RATE)) / RATE
    f = b + (a - b) * np.exp(-t / (secs * .22))
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / fall) * np.minimum(1, t / .002)


DRUMS = {
    'k': lambda: sweep(170, 52, .16, .07),
    's': lambda: .5 * noise(.14, 900, 7000, .045) + .5 * sweep(260, 170, .14, .04),
    'h': lambda: .35 * noise(.05, 6000, 12000, .014),
    'o': lambda: .3 * noise(.16, 6000, 12000, .05),
    't': lambda: .5 * sweep(900, 700, .05, .015),
}


def bars(text):
    return [b.split() for b in text.strip().strip('|').split('|')]


def chord_at(names, beat, per_bar):
    return tones(names[min(len(names) - 1, int(beat / per_bar * len(names)))])


def near(pcs, below):
    """The highest chord tone at least a third under a note."""
    return next(p for p in range(below - 3, below - 15, -1) if p % 12 in pcs)


def compose(parts, bpm, per_bar, lead, second, arp, bass, drums, extra=None):
    """`parts` is a list of (melody, chords, options); the rest say how each voice plays."""
    total = sum(len(bars(m)) for m, _, _ in parts) * per_bar
    s = Song(total, bpm)
    at = 0
    for melody, chords, opt in parts:
        tune, harm = bars(melody), bars(chords)
        assert len(tune) == len(harm), (len(tune), len(harm))
        for nr, (notes, names) in enumerate(zip(tune, harm)):
            t = 0
            for word in notes:
                name, d = word.split(':')
                d = float(d)
                if name != 'r':
                    p = pitch(name) + opt.get('up', 0)
                    s.add('lead', at + t, lead(p, d * s.beat), opt.get('lead', 1))
                    if opt.get('second'):
                        q = near(chord_at(names, t, per_bar)[1], p)
                        s.add('second', at + t, second(q, d * s.beat), opt['second'], .6)
                t += d
            assert abs(t - per_bar) < 1e-6, (nr, notes, t)
            for b, step, length in arp['steps']:
                r, pcs = chord_at(names, b, per_bar)
                up = sorted(p for p in range(arp['low'], arp['low'] + 24) if p % 12 in pcs)
                s.add('arp', at + b, arp['play'](up[step], length * s.beat), arp['gain'] * opt.get('arp', 1), -.6)
            for b, step, length in bass['steps']:
                r, pcs = chord_at(names, b, per_bar)
                root = bass['low'] + (r - bass['low']) % 12
                s.add('bass', at + b, bass['play'](root + {0: 0, 5: 7, 8: 12, 3: (pcs[1] - r) % 12}[step], length * s.beat), bass['gain'])
            if drums and opt.get('drums', 1):
                line = drums[1] if nr % 8 == 7 and len(drums) > 1 else drums[0]
                for voice in line.split():
                    kind, hits = voice[0], voice[2:]
                    for i, c in enumerate(hits):
                        if c != '.':
                            g = {'x': 1, '-': .55}[c] * opt.get('drums', 1)
                            s.add('drums', at + i * per_bar / len(hits), DRUMS[kind](), g, {'h': .3, 'o': .3, 't': -.4}.get(kind, 0))
            if extra:
                extra(s, at, nr, names)
            at += per_bar
    return s


def voice(partials, gate=.85, vibrato=0.0, bright=7000, **env):
    return lambda p, secs: shape(wave(p, max(.05, secs * gate), partials, vibrato, bright), **env)


def bell(fall, partials=BOX):
    return lambda p, secs: shape(wave(p, 1.6, partials, bright=6000), attack=.003, decay=fall, sustain=0, release=.2)


def day():
    a = '''E5:.5 G5:.5 E5:.5 C5:.5 D5:.5 E5:.5 C5:1 | A4:.5 C5:.5 E5:.5 A5:.5 G5:1 E5:1 |
           F5:.5 F5:.5 A5:.5 F5:.5 E5:.5 D5:.5 C5:1 | D5:.5 E5:.5 D5:.5 B4:.5 G4:1 r:.5 G4:.5 |
           E5:.5 G5:.5 E5:.5 C5:.5 D5:.5 E5:.5 G5:1 | B5:.5 G5:.5 E5:.5 G5:.5 B5:.5 A5:.5 G5:1 |
           A5:.5 G5:.5 F5:.5 A5:.5 G5:.5 F5:.5 D5:.5 B4:.5 | C5:.5 r:.5 G4:.5 B4:.5 C5:1 r:1'''
    ac = 'C | Am | F | G | C | Em | F G | C'
    b = '''A5:1 C6:.5 A5:.5 F5:1 r:.5 A5:.5 | B5:1 D6:.5 B5:.5 G5:1 r:.5 G5:.5 |
           G5:.5 B5:.5 G5:.5 E5:.5 B4:1 E5:1 | A5:.5 G5:.5 E5:.5 C5:.5 A4:1 C5:1 |
           D5:.5 F5:.5 A5:.5 F5:.5 D5:1 F5:1 | G5:.5 F5:.5 E5:.5 D5:.5 B4:1 D5:1 |
           E5:1 G5:.5 C6:.5 G5:1 E5:1 | D5:.5 r:.5 G4:.5 A4:.5 B4:.5 D5:.5 r:1'''
    bc = 'F | G | Em | Am | Dm | G | C | G7'
    return compose(
        [(a, ac, {'drums': .5}), (a, ac, {'second': .6, 'drums': .7}), (b, bc, {'second': .55, 'lead': .95, 'drums': .7}), (a, ac, {'second': .65, 'drums': .7})],
        112, 4,
        lead=voice(pulse(.25), .8, .12, decay=.1, sustain=.55),
        second=voice(pulse(.5), .7, decay=.09, sustain=.4),
        arp=dict(low=60, gain=.5, play=voice(pulse(.125), .6, decay=.05, sustain=.2),
                 steps=[(.5, 0, .5), (.5, 1, .5), (.5, 2, .5), (1.5, 1, .5), (1.5, 2, .5), (2.5, 0, .5), (2.5, 1, .5), (2.5, 2, .5), (3.5, 1, .5), (3.5, 2, .5)]),
        bass=dict(low=43, gain=.5, play=voice(TRIANGLE, .8, decay=.2, sustain=.6),
                  steps=[(0, 0, .75), (1, 8, .4), (2, 5, .75), (3, 8, .4), (3.5, 5, .4)]),
        drums=['k:x...x... s:..x...x. h:-x-x-x-x', 'k:x...x... s:..x...xx h:-x-x-x-x']), dict(lead=.22, second=.2, arp=.1), -18


def night():
    a = '''C5:1 F5:1 A5:1 | G5:1.5 F5:.5 D5:1 | D5:1 F5:1 Bb5:1 | A5:1.5 G5:.5 E5:1 |
           C5:1 F5:1 A5:1 | C6:1.5 A5:.5 E5:1 | D5:1 F5:.5 E5:.5 G5:1 | F5:3'''
    ac = 'F | Dm | Bb | C | F | Am | Bb Bb C | F'
    b = '''D6:1.5 C6:.5 Bb5:1 | C6:1.5 A5:.5 E5:1 | Bb5:1.5 A5:.5 G5:1 | A5:2 C5:1 |
           D5:1 F5:1 Bb5:1 | A5:1 E5:1 C5:1 | D5:1 G5:1 Bb5:1 | G5:1 E5:1 C5:1'''
    bc = 'Bb | Am | Gm | F | Bb | Am | Gm | C7'

    def cricket(s, at, nr, names):
        if nr % 4 == 2:
            t = np.arange(int(.42 * RATE)) / RATE
            chirp = np.sin(2 * np.pi * 4300 * t) * np.clip(np.sin(2 * np.pi * 14 * t), 0, 1) ** 2 * np.minimum(1, (.42 - t) * 8)
            s.add('air', at + 1.5, chirp, .15, .7 if nr % 8 == 2 else -.7)

    return compose(
        [(a, ac, {}), (a, ac, {'second': .35}), (b, bc, {'second': .3}), (a, ac, {'second': .35})],
        80, 3,
        lead=bell(.5), second=bell(.45),
        arp=dict(low=53, gain=.3, play=voice(TRIANGLE, 1.2, decay=.25, sustain=.25, attack=.01, release=.1),
                 steps=[(.5, 0, .5), (1, 1, .5), (1.5, 2, .5), (2, 3, .5), (2.5, 2, .5)]),
        bass=dict(low=41, gain=.5, play=voice(TRIANGLE, .95, attack=.02, decay=.6, sustain=.5, release=.2), steps=[(0, 0, 3)]),
        drums=None, extra=cricket), dict(lead=.32, second=.3, arp=.2), -21


def globe():
    a = '''D5:.5 G5:1 A5:.5 B5:1 G5:1 | A5:1.5 F#5:.5 D5:1 r:1 | E5:.5 G5:1 A5:.5 B5:1 D6:1 | C6:.5 B5:.5 A5:.5 G5:.5 E5:1 r:.5 G5:.5 |
           D5:.5 G5:1 A5:.5 B5:1 D6:1 | A5:.5 B5:.5 A5:.5 F#5:.5 D5:1 F#5:1 | E5:.5 G5:.5 C6:.5 B5:.5 A5:.5 F#5:.5 A5:.5 C6:.5 | B5:1 G5:.5 D5:.5 G5:1 r:1'''
    ac = 'G | D | Em | C | G | D | C D | G'
    b = '''B5:1.5 G5:.5 E5:1 G5:1 | C6:1.5 G5:.5 E5:1 G5:1 | B5:.5 D6:.5 B5:.5 G5:.5 D5:1 G5:1 | A5:1 F#5:.5 A5:.5 D6:1 r:1 |
           E6:1 D6:.5 B5:.5 G5:1 B5:1 | C6:.5 B5:.5 A5:.5 G5:.5 E5:1 G5:1 | A5:.5 B5:.5 C6:.5 E6:.5 C6:1 A5:1 | D6:.5 r:.5 A5:.5 B5:.5 C6:.5 A5:.5 F#5:.5 D5:.5'''
    bc = 'Em | C | G | D | Em | C | Am | D7'
    return compose(
        [(a, ac, {'drums': .6}), (a, ac, {'second': .6, 'drums': .7}), (b, bc, {'second': .6, 'drums': .7}), (a, ac, {'second': .6, 'drums': .7})],
        122, 4,
        lead=voice(pulse(.5), .88, .14, bright=6000, decay=.18, sustain=.6),
        second=voice(pulse(.25), .75, decay=.12, sustain=.4),
        arp=dict(low=55, gain=.46, play=voice(pulse(.25), .7, decay=.05, sustain=.2),
                 steps=[(i / 2, [0, 1, 2, 3, 4, 3, 2, 1][i], .5) for i in range(8)]),
        bass=dict(low=43, gain=.5, play=voice(TRIANGLE, .8, decay=.2, sustain=.6),
                  steps=[(0, 0, 1.4), (1.5, 0, .5), (2, 5, .9), (3, 8, .9)]),
        drums=['k:x..xx... s:..x...x. t:x.xxx.xx h:.-.-.-.-', 'k:x..xx... s:..x.x.xx t:x.xxx.xx o:......x.']), dict(lead=.24, second=.2, arp=.15), -18


def lab():
    a = '''A4:.5 C5:.5 E5:.5 D#5:.5 E5:1 r:.5 C5:.5 | A4:.5 C5:.5 F5:.5 E5:.5 F5:1 r:.5 C5:.5 | D5:.5 F5:.5 A5:.5 G#5:.5 A5:1 r:.5 F5:.5 | G#5:.5 B5:.5 G#5:.5 E5:.5 B4:1 r:1 |
           E5:.5 A5:.5 C6:.5 B5:.5 A5:1 r:.5 E5:.5 | F5:.5 A5:.5 C6:.5 A5:.5 F5:1 r:1 | D5:.5 F5:.5 A5:.5 F5:.5 E5:.5 G#5:.5 B5:.5 G#5:.5 | A5:.5 r:.5 E5:.5 r:.5 A4:1 r:1'''
    ac = 'Am | F | Dm | E | Am | F | Dm E | Am'
    b = '''E5:1 G5:.5 E5:.5 C5:1 r:.5 C5:.5 | D5:1 G5:.5 D5:.5 B4:1 r:.5 B4:.5 | C5:.5 D5:.5 E5:.5 A5:.5 E5:1 C5:1 | A5:.5 G5:.5 F5:.5 E5:.5 C5:1 r:1 |
           E5:.5 G5:.5 C6:.5 G5:.5 E5:1 G5:1 | D5:.5 G5:.5 B5:.5 G5:.5 D5:1 G5:1 | A5:.5 F5:.5 C5:.5 F5:.5 E5:.5 G#5:.5 B5:.5 D6:.5 | C6:.5 B5:.5 A5:.5 G#5:.5 A5:1 r:1'''
    bc = 'C | G | Am | F | C | G | F E | Am'

    def bubbles(s, at, nr, names):
        if nr % 4 == 3:
            for i, (b, f) in enumerate([(2.5, 420), (2.75, 560), (3.1, 480), (3.4, 700)]):
                t = np.arange(int(.09 * RATE)) / RATE
                up = np.sin(2 * np.pi * np.cumsum(f * (1 + 9 * t)) / RATE) * np.sin(np.pi * t / .09) ** .7
                s.add('air', at + b, up, .22, [-.6, .5, -.2, .7][i])

    return compose(
        [(a, ac, {'drums': .6}), (b, bc, {'second': .6, 'drums': .6}), (a, ac, {'second': .55, 'drums': .6})],
        104, 4,
        lead=voice([(n, 1.5 * a) for n, a in pulse(.125)], .6, decay=.09, sustain=.5),
        second=voice(pulse(.5), .5, decay=.07, sustain=.35),
        arp=dict(low=57, gain=.42, play=voice(pulse(.5), .5, decay=.04, sustain=.1),
                 steps=[(i / 4, [0, 1, 2, 3, 2, 1, 0, 1, 2, 3, 4, 3, 2, 1, 2, 1][i], .25) for i in range(16)]),
        bass=dict(low=45, gain=.52, play=voice(TRIANGLE, .5, decay=.12, sustain=.6),
                  steps=[(0, 0, .5), (1, 5, .5), (2, 0, .5), (2.5, 3, .5), (3, 5, .5)]),
        drums=['k:x.....x. t:..x...x. h:.-.-.-.-', 'k:x.....x. t:..x..xxx h:.-.-.-.-'], extra=bubbles), dict(lead=.28, second=.2, arp=.15, air=.3), -19


def hunt():
    a = '''A5:.5 A5:.5 r:.5 E5:.5 A5:.5 B5:.5 C6:1 | A5:.5 A5:.5 r:.5 F5:.5 A5:.5 G5:.5 F5:1 | E5:.5 G5:.5 r:.5 C5:.5 E5:.5 G5:.5 C6:1 | B5:.5 A5:.5 G5:.5 D5:.5 G5:1 r:1 |
           A5:.5 A5:.5 r:.5 E5:.5 A5:.5 C6:.5 E6:1 | D6:.5 C6:.5 A5:.5 F5:.5 A5:.5 C6:.5 A5:1 | B5:.5 D6:.5 B5:.5 G5:.5 A5:.5 B5:.5 C6:.5 D6:.5 | C6:1 r:.5 G5:.5 C6:1 r:1'''
    ac = 'Am | F | C | G | Am | F | G | C'
    b = '''C6:1 A5:.5 C6:.5 F5:1 A5:1 | D6:1 B5:.5 D6:.5 G5:1 B5:1 | B5:.5 G5:.5 E5:.5 G5:.5 B5:1 G5:1 | C6:.5 B5:.5 A5:.5 E5:.5 A5:1 C6:1 |
           D6:.5 A5:.5 F5:.5 A5:.5 D6:1 A5:1 | B5:.5 D6:.5 G5:.5 B5:.5 D6:1 r:1 | E6:.5 D6:.5 C6:.5 G5:.5 E5:.5 G5:.5 C6:1 | B5:.5 G#5:.5 E5:.5 G#5:.5 B5:.5 D6:.5 E6:1'''
    bc = 'F | G | Em | Am | Dm | G | C | E7'
    return compose(
        [(a, ac, {'drums': .65}), (a, ac, {'second': .6, 'drums': .65}), (b, bc, {'second': .6, 'drums': .65})],
        146, 4,
        lead=voice(pulse(.25), .75, .1, decay=.09, sustain=.55),
        second=voice(pulse(.25), .65, decay=.07, sustain=.4),
        arp=dict(low=57, gain=.5, play=voice(pulse(.125), .6, decay=.04, sustain=.2),
                 steps=[(i / 2, [0, 2, 1, 2, 0, 2, 1, 2][i], .5) for i in range(8)]),
        bass=dict(low=40, gain=.45, play=voice(TRIANGLE, .7, decay=.12, sustain=.6),
                  steps=[(i / 2, 8 if i % 2 else 0, .5) for i in range(8)]),
        drums=['k:x...x... s:..x...x. h:xxxxxxxx', 'k:x...x... s:..x.x.xx h:xxxxxxxx']), dict(lead=.18, second=.15, arp=.1), -18


def loudness(x):
    r = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'],
                       input=x.astype('<f4').tobytes(), capture_output=True, check=True).stderr.decode()
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1])


def main(folder):
    for make in (day, night, globe, lab, hunt):
        song, echo, level = make()
        x = song.mix(echo)
        x = x - x.mean(0)
        x = x / np.abs(x).max() * .5
        x = x * 10 ** ((level - loudness(x)) / 20)
        peak = np.abs(x).max()
        assert peak < .95, (make.__name__, peak)
        out = os.path.join(folder, make.__name__ + '.ogg')
        subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-',
                        '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '4', out], input=x.astype('<f4').tobytes(), check=True)
        print(f'{make.__name__}: {song.size / RATE:.1f} s, peak {peak:.2f}, {os.path.getsize(out) // 1024} KB')


if __name__ == '__main__':
    main(sys.argv[1])
