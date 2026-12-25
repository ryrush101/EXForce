"""Synthesises all music loops and sound effects into game/audio. Every note is written or generated here."""
import numpy as np, subprocess, os, sys
from multiprocessing import Pool
SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "../game/audio/")
f = lambda m: 440 * 2 ** ((m - 69) / 12)
T = lambda d: np.arange(int(d * SR)) / SR

def adsr(n, a, d, s, r):
    e = np.ones(n) * s; A, D, R = int(a * SR), int(d * SR), int(r * SR)
    A = min(A, n); e[:A] = np.linspace(0, 1, A); D = min(D, n - A); e[A:A + D] = np.linspace(1, s, D)
    R = min(R, n); e[-R:] *= np.linspace(1, 0, R); return e
def lp(x, c):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / (1 + (q / c) ** 4) ** .5, len(x))
def hp(x, c): return x - lp(x, c)
def saw(fr, t, k=12): return sum(np.sin(2 * np.pi * fr * i * t) / i for i in range(1, k + 1) if fr * i < SR / 2.2)

class Mix:
    def __init__(s, sec): s.n = int(sec * SR); s.L = np.zeros(s.n); s.R = np.zeros(s.n)
    def add(s, x, at, vol=1, pan=0):     # wraps around, so loops are seamless
        i = (int(at * SR) + np.arange(len(x))) % s.n
        np.add.at(s.L, i, x * vol * np.sqrt((1 - pan) / 2)); np.add.at(s.R, i, x * vol * np.sqrt((1 + pan) / 2))
    def reverb(s, wet=.3, size=2.2, seed=1):
        r = np.random.default_rng(seed)
        for ch in "LR":
            x = getattr(s, ch); ir = r.normal(size=int(size * SR)) * np.exp(-T(size) * 3.2 / size * 2); ir = lp(ir, 3800); ir /= np.sqrt((ir ** 2).sum())
            ir = np.concatenate([ir, np.zeros(max(0, s.n - len(ir)))])[:s.n]
            setattr(s, ch, x + wet * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir), s.n))
    def save(s, name, peak=.8):
        x = np.stack([s.L, s.R], 1); x = np.tanh(x / np.abs(x).max() * 1.3) / np.tanh(1.3) * peak
        encode(name, x)
def encode(name, x):
    ch = x.shape[1] if x.ndim > 1 else 1
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", "3", OUT + name + ".ogg"], input=(np.clip(x, -1, 1) * 32000).astype("<i2").tobytes()); assert p.returncode == 0

def pad(m, d, bright=900, a=1.2):
    t = T(d + 1.5); x = sum(saw(f(m) * (1 + k), t, 9) for k in (-.0035, 0, .0041)); return lp(x, bright) * adsr(len(t), a, .5, .8, 1.5) * .14
def strings(m, d): t = T(d + .6); return lp(saw(f(m) * 1.0, t + .0008 * np.sin(2 * np.pi * 5.2 * t) / 1, 14), 2300) * adsr(len(t), .18, .2, .8, .55) * .16
def pluck(m, d=.7, b=2600): t = T(d); return lp(saw(f(m), t, 10), b) * np.exp(-t * 6) * .3
def bell(m, d=2.6): t = T(d); return sum(a * np.sin(2 * np.pi * f(m) * r * t) * np.exp(-t * k) for r, a, k in ((1, .5, 1.6), (2.01, .25, 2.4), (2.99, .16, 3.4), (5.4, .07, 6))) * .4
def keys(m, d=1.2): t = T(d); return (np.sin(2 * np.pi * f(m) * t + 1.1 * np.exp(-t * 5) * np.sin(2 * np.pi * f(m) * 2 * t))) * np.exp(-t * 2.4) * .3
def bass(m, d): t = T(d); return lp(saw(f(m), t, 8), 420) * adsr(len(t), .01, .12, .7, .06) * .5
def brass(m, d): t = T(d); e = adsr(len(t), .05, .1, .75, .12); return sum(saw(f(m) * k, t, 10) for k in (1, 1.004)) * .5 * lp(e, 30) * .2
def kick(): t = T(.32); return np.sin(2 * np.pi * (46 * t + 26 * (1 - np.exp(-t * 32)) / 8)) * np.exp(-t * 11) * .95
def snare(r): t = T(.22); return (hp(r.normal(size=len(t)), 1500) * .32 + np.sin(2 * np.pi * 185 * t) * .4) * np.exp(-t * 19)
def hat(r, o=0): t = T(.05 + o * .16); return hp(r.normal(size=len(t)), 7000) * np.exp(-t * (70 - o * 48)) * .22
def tom(m): t = T(.4); return np.sin(2 * np.pi * f(m) * (t + .02 * (1 - np.exp(-t * 20)))) * np.exp(-t * 8) * .8

def ambient(name, chords, bar, mel, lead, seed, arp=None, low=True, wet=.55, air=0.0):
    m = Mix(len(chords) * bar); r = np.random.default_rng(seed)
    for i, c in enumerate(chords):
        at = i * bar
        for k, n in enumerate(c): m.add(pad(n, bar), at, .9, (-.6, .6, -.2, .3, 0)[k % 5])
        if low: m.add(pad(c[0] - 12, bar, 300, .6), at, 1.5)
        if arp:
            st = bar / arp
            for k in range(arp):
                if r.random() < .78: m.add(pluck(c[(k * 2 + k // 4) % len(c)] + 12 * (1 + (k % 5 == 3)), .8, 1900), at + k * st, .34, .5 * np.sin(k))
    for at, n, d in mel: m.add(lead(n, d) if lead in (strings, brass) else lead(n), at * bar, .7, .15)
    if air: m.add(lp(hp(r.normal(size=m.n), 300), 900) * (1 + .6 * np.sin(2 * np.pi * np.arange(m.n) / m.n * 3)), 0, air)
    m.reverb(wet, 3.0, seed); m.save(name)

def driving(name, chords, bpm, riff, seed, mel, heavy=False):
    b = 60 / bpm; bar = 4 * b; m = Mix(len(chords) * bar); r = np.random.default_rng(seed)
    for i, c in enumerate(chords):
        at = i * bar
        for s, off in riff: m.add(bass(c[0] - 12 + off, b * .48), at + s * b / 2, .95)
        for k, n in enumerate(c): m.add(pad(n, bar, 1400, .05), at, .55, (-.6, .6, 0, .3)[k % 4])
        for k in range(16): m.add(pluck(c[(k * 3) % len(c)] + 12, .3, 3200), at + k * b / 4, .22, .6 * (-1) ** k)
        for k in range(4):
            if k % 2 == 0 or heavy: m.add(kick(), at + k * b, .8)
            if k % 2: m.add(snare(r), at + k * b, .8)
            if k == 2 and i % 2: m.add(kick(), at + (k + .75) * b, .7)
        for k in range(8): m.add(hat(r, k % 4 == 3), at + k * b / 2, .6, .3)
        if heavy:
            for k, n in ((0, 0), (1.5, 0), (3, 1)): m.add(brass(c[n % len(c)], b * .7), at + k * b, .9, -.2)
        if i % 4 == 3:
            for k in range(6): m.add(tom(50 - k * 2), at + (2.5 + k / 4) * b, .7, -.5 + k * .2)
    for at, n, d in mel: m.add(strings(n, d * b), at * b, .95, -.1); m.add(strings(n + 12, d * b), at * b, .3, .3)
    m.reverb(.18, 1.4, seed); m.save(name)

MUSIC = {
 "title": lambda: ambient("title", [[50, 57, 62, 65], [46, 53, 62, 65], [53, 60, 64, 69], [48, 55, 64, 67], [50, 57, 62, 65], [46, 53, 58, 65], [43, 50, 58, 62], [45, 52, 61, 64]], 5.2,
   [(.0, 74, 2.5), (.5, 77, 2.5), (1, 81, 4.5), (2, 79, 2.5), (2.5, 77, 2.5), (3, 76, 5), (4, 74, 2.5), (4.5, 77, 2), (5, 82, 4), (5.8, 81, 1.2), (6, 79, 4.8), (7, 76, 2.5), (7.5, 73, 2.6)], strings, 3, 8, wet=.6),
 "ship": lambda: ambient("ship", [[48, 55, 64, 67, 71], [45, 52, 60, 67, 71], [41, 48, 57, 64, 67], [43, 50, 59, 62, 69]] * 2, 4.4,
   [(.25, 79, 1), (.5, 76, 1), (1.25, 74, 1), (1.62, 72, 1), (2.5, 76, 1), (3.25, 71, 1), (4.25, 83, 1), (4.5, 79, 1), (4.75, 76, 1), (5.5, 74, 1), (6.25, 72, 1), (6.5, 76, 1), (7.5, 74, 1)], keys, 5, 8, wet=.35),
 "moor": lambda: ambient("moor", [[45, 52, 59, 60], [45, 53, 57, 64], [43, 50, 57, 59], [40, 52, 55, 62]] * 2, 6, [(.3, 76, 1), (.62, 71, 1), (1.6, 72, 1), (2.2, 69, 1), (3.4, 67, 1), (4.3, 76, 1), (4.7, 79, 1), (5.6, 72, 1), (7.2, 74, 1)], bell, 8, None, wet=.8, air=.05),
 "vault": lambda: ambient("vault", [[38, 50, 57, 61], [38, 51, 58, 62], [36, 48, 55, 61], [37, 49, 56, 63]] * 2, 6, [(0, 62, 1), (.12, 74, 1), (.24, 69, 1), (2, 63, 1), (2.12, 75, 1), (2.24, 70, 1), (4, 62, 1), (4.12, 74, 1), (4.24, 69, 1), (6, 61, 1), (6.12, 73, 1), (6.24, 68, 1)], bell, 9, None, wet=.9, air=.03),
 "space": lambda: ambient("space", [[52, 59, 64, 68], [49, 56, 64, 68], [45, 52, 61, 68], [47, 54, 63, 66]] * 2, 5, [(1, 80, 4), (2, 76, 4.4), (3.5, 75, 2.4), (5, 83, 4), (6, 80, 2.4), (6.5, 76, 2.4), (7, 78, 4.6)], strings, 12, 16, wet=.6),
 "battle": lambda: driving("battle", [[45, 57, 60, 64], [45, 57, 60, 64], [41, 57, 60, 65], [43, 55, 59, 62], [45, 57, 60, 64], [48, 55, 60, 64], [41, 53, 57, 60], [40, 56, 59, 64]], 132, [(0, 0), (1, 0), (2, 12), (3, 0), (4, 0), (5, 7), (6, 10), (7, 7)], 4,
   [(0, 69, 3), (3, 72, 1), (4, 76, 3), (7, 74, 1), (8, 72, 2), (10, 69, 2), (12, 71, 3), (16, 76, 3), (19, 79, 1), (20, 84, 3), (23, 83, 1), (24, 81, 2), (26, 77, 2), (28, 76, 2), (30, 80, 2)]),
 "boss": lambda: driving("boss", [[38, 50, 53, 57], [38, 50, 53, 57], [39, 51, 55, 58], [36, 52, 55, 58], [38, 50, 53, 57], [46, 50, 53, 58], [43, 50, 55, 58], [45, 49, 52, 57]], 146, [(0, 0), (1, 0), (2, 0), (3, 1), (4, 0), (5, 12), (6, 0), (7, 6)], 6,
   [(0, 74, 1), (1, 77, 1), (2, 81, 4), (8, 79, 1), (9, 75, 1), (10, 82, 4), (16, 81, 2), (18, 77, 2), (20, 82, 2), (22, 86, 2), (24, 87, 3), (27, 86, 1), (28, 85, 4)], True),
}
def noise(d, s=0): return np.random.default_rng(s).normal(size=int(d * SR))
def sweep(a, b, d, k=1.0): t = T(d); fr = a * (b / a) ** ((t / d) ** k); return np.sin(2 * np.pi * np.cumsum(fr) / SR)
E = lambda d, k: np.exp(-T(d) * k)
def seq(*p):
    n = max(int(a * SR) + len(x) for a, x in p); o = np.zeros(n)
    for a, x in p: i = int(a * SR); o[i:i + len(x)] += x
    return o
SFX = {
 "blip": lambda: sweep(880, 900, .05) * E(.05, 60) * .5, "move": lambda: sweep(520, 560, .035) * E(.035, 80) * .35, "confirm": lambda: seq((0, bell(76, .3)), (.06, bell(83, .5))), "cancel": lambda: sweep(420, 260, .1) * E(.1, 25) * .5,
 "talk": lambda: np.sin(2 * np.pi * 330 * T(.045) + np.sin(2 * np.pi * 660 * T(.045))) * np.hanning(int(.045 * SR)) * .5, "step": lambda: lp(noise(.07), 900) * E(.07, 60) * 1.4,
 "door": lambda: seq((0, lp(noise(.5, 1), 1200) * np.hanning(int(.5 * SR)) * .7), (.42, lp(noise(.15, 2), 500) * E(.15, 25) * 2.5)), "airlock": lambda: seq((0, hp(noise(1.2, 3), 2500) * E(1.2, 3) * .4), (.1, sweep(140, 60, .8) * E(.8, 4))),
 "alarm": lambda: np.concatenate([sweep(440, 620, .35) * .5, sweep(620, 440, .35) * .5] * 3), "pickup": lambda: seq((0, bell(79, .3)), (.07, bell(83, .3)), (.14, bell(88, .7))), "secret": lambda: seq(*[(i * .11, bell(n, 1.4)) for i, n in enumerate((62, 69, 74, 77, 81))]),
 "level": lambda: seq(*[(i * .09, seq((0, bell(n, 1.2)), (0, brass(n - 12, .4)))) for i, n in enumerate((67, 71, 74, 79))]), "boom": lambda: lp(noise(1.1, 4), 700) * E(1.1, 4.5) * 2 + sweep(110, 30, 1.1) * E(1.1, 4) * 1.2,
 "dice": lambda: seq(*[(t, hp(noise(.03, i), 1800) * E(.03, 120) * (1 - i * .07) + sweep(1500, 1100, .03) * E(.03, 130) * .5) for i, t in enumerate((0, .08, .17, .24, .34, .41, .52, .6, .7))]), "dice_land": lambda: hp(noise(.08, 9), 900) * E(.08, 60) + sweep(700, 500, .08) * E(.08, 50) * .6,
 "crit": lambda: seq((0, brass(74, .5) + brass(81, .5) + brass(86, .5)), (.02, bell(98, 1.2))), "fumble": lambda: seq((0, brass(58, .25)), (.24, brass(57, .25)), (.48, brass(55, .6) * (1 + .3 * np.sin(2 * np.pi * 6 * T(.6))))),
 "swing": lambda: lp(hp(noise(.25, 5), 500), 2500) * np.hanning(int(.25 * SR)) * 1.1, "hit": lambda: lp(noise(.25, 6), 1500) * E(.25, 20) * 1.6 + sweep(190, 60, .25) * E(.25, 14), "clang": lambda: sum(np.sin(2 * np.pi * q * T(.8)) * E(.8, k) for q, k in ((523, 6), (1187, 8), (1741, 10), (2689, 14))) * .35 + hp(noise(.8, 7), 3000) * E(.8, 60),
 "shot": lambda: hp(noise(.35, 8), 400) * E(.35, 18) * 1.1 + sweep(800, 70, .35) * E(.35, 16), "arc": lambda: np.sign(np.sin(2 * np.pi * 90 * T(.5) + 5 * lp(noise(.5, 10), 300))) * hp(noise(.5, 11), 1500) * E(.5, 6) * .7, "fire": lambda: lp(noise(.6, 12), 1800) * np.hanning(int(.6 * SR)) * 1.3,
 "sonic": lambda: (np.sin(2 * np.pi * 311 * T(.7)) + np.sin(2 * np.pi * 317 * T(.7)) + .5 * np.sin(2 * np.pi * 933 * T(.7))) * E(.7, 5) * .5, "acid": lambda: hp(noise(.6, 13), 3500) * E(.6, 5) * .5 + sweep(300, 900, .2).repeat(3)[:int(.6 * SR)] * E(.6, 9) * .3,
 "heal": lambda: seq(*[(i * .07, bell(n, .9)) for i, n in enumerate((72, 76, 79, 84))]), "shield": lambda: bell(91, .5) + hp(noise(.5, 14), 4000) * E(.5, 30) * .4, "break": lambda: seq((0, hp(noise(.7, 15), 2000) * E(.7, 8)), *[(i * .035, bell(96 - i * 2 + (i * 5) % 7, .4)) for i in range(9)]),
 "miss": lambda: hp(noise(.18, 16), 1500) * np.hanning(int(.18 * SR)) * .6, "cue": lambda: seq((0, bell(81, .6)), (.09, bell(86, .9))), "show": lambda: seq((0, sweep(80, 900, 1.0, 1.6) * np.linspace(0, .7, SR)), (1.0, lp(noise(1.4, 17), 3000) * E(1.4, 3) + brass(62, 1.4) + brass(69, 1.4) + brass(74, 1.4) + brass(78, 1.4))),
 "enter": lambda: seq((0, sweep(1200, 90, .7) * E(.7, 2) * .6 + hp(noise(.7, 18), 2000) * E(.7, 5) * .6), (.45, lp(noise(.8, 19), 400) * E(.8, 5) * 3)), "drill": lambda: lp(np.sign(np.sin(2 * np.pi * 62 * T(.9) + 3 * np.sin(2 * np.pi * 9 * T(.9)))), 900) * np.hanning(int(.9 * SR)) * .8 + lp(noise(.9, 20), 1500) * np.hanning(int(.9 * SR)) * .4,
 "scan": lambda: sweep(500, 1400, .5) * np.hanning(int(.5 * SR)) * .4 + sweep(1000, 2800, .5) * np.hanning(int(.5 * SR)) * .15, "low": lambda: bell(50, 2.8) + bell(62, 2.8) * .4, "mid": lambda: bell(57, 2.8) + bell(69, 2.8) * .4, "high": lambda: bell(65, 2.8) + bell(77, 2.8) * .4,
 "stamp": lambda: lp(noise(.2, 21), 900) * E(.2, 25) * 2.5 + sweep(140, 70, .2) * E(.2, 18), "gust": lambda: lp(hp(noise(1.0, 22), 250), 1300) * np.hanning(SR) * 1.6, "applause": lambda: hp(lp(noise(2.6, 23) * (np.random.default_rng(24).random(int(2.6 * SR)) < .02) * 14, 5000), 700) * np.hanning(int(2.6 * SR)) ** .4,
}
def run(k):
    if k in MUSIC: MUSIC[k]()
    else: x = SFX[k](); x = np.concatenate([x, np.zeros(400)]); encode(k, x / max(np.abs(x).max(), 1e-6) * .7)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool(3) as p: p.map(run, sys.argv[1:] or list(MUSIC) + list(SFX))
