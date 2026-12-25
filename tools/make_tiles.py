"""Paints the ground and wall tiles: game/art/tiles.png. One row per material, eight 32px variants each."""
import numpy as np, os
from PIL import Image
T = 32
rng = np.random.default_rng(7)

def fbm(w, h, scale, octaves=4, seed=0):
    r = np.random.default_rng(seed); out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octaves):
        n = max(2, int(w / scale * 2 ** o)); g = r.random((n, n))
        ys = np.arange(h) / h * n; xs = np.arange(w) / w * n
        y0 = ys.astype(int); x0 = xs.astype(int); fy = (ys - y0)[:, None]; fx = (xs - x0)[None]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        a = g[y0 % n][:, x0 % n]; b = g[y0 % n][:, (x0 + 1) % n]; c = g[(y0 + 1) % n][:, x0 % n]; d = g[(y0 + 1) % n][:, (x0 + 1) % n]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy); tot += amp; amp *= .55
    return out / tot

def hexs(s): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], float)
def ramp(v, pal):
    p = hexs(pal); i = np.clip((v * len(p)).astype(int), 0, len(p) - 1); return p[i]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
def dither(v, n): return v + np.tile(BAYER, (v.shape[0] // 4 + 1, v.shape[1] // 4 + 1))[:v.shape[0], :v.shape[1]] / n

def strip(): return np.zeros((T, T * 8, 3))
def tile(s, i): return s[:, i * T:(i + 1) * T]
rows = []

def metal(pal, seam, bolt, wear, seed):
    s = ramp(dither(.35 + .4 * fbm(256, 256, 60, 4, seed)[:T], 9), pal)
    for i in range(8):
        t = tile(s, i)
        t[0] = hexs(seam)[0]; t[:, 0] = hexs(seam)[0]; t[1, 1:] = t[1, 1:] * 1.22; t[1:, 1] = t[1:, 1] * 1.14; t[-1, 1:] *= .82
        for a, b in ((4, 4), (4, 27), (27, 4), (27, 27)):
            t[a, b] = hexs(bolt)[0]; t[a + 1, b] *= .6
        if i in (2, 5): t[15] = hexs(seam)[0]; t[16] *= 1.2
        if i == 3: t[9:23:3, 8:24] = hexs(seam)[0]; t[10:24:3, 8:24] *= 1.25
        if i == 6: t[:, 15] = hexs(seam)[0]; t[:, 16] *= 1.2
        for _ in range(wear):
            x, y, l = rng.integers(3, 26), rng.integers(3, 29), rng.integers(2, 6); t[y, x:x + l] *= 1.28
    return s
rows.append(("deck", metal("2f3a50 364259 3d4a63 45536d", "1d2435", "7486a4", 3, 1)))
# grating
s = strip()
for i in range(8):
    t = tile(s, i); t[:] = hexs("151a28")[0]
    t[::4] = hexs("4a566c")[0]; t[1::4] = hexs("333d50")[0]; t[:, ::8] = hexs("56647c")[0]; t[:, 0:2] = hexs("b88a3a")[0]; t[:, 30:32] = hexs("b88a3a")[0]
    t[(np.arange(T) // 4) % 2 == 0, 0:2] = hexs("262633")[0]; t[(np.arange(T) // 4) % 2 == 0, 30:32] = hexs("262633")[0]
rows.append(("grate", s))
rows.append(("lab", metal("5a6c80 64788c 6e8498 78909f", "3c4a5c", "a8bccb", 1, 3)))
# planks
s = strip()
for i in range(8):
    t = tile(s, i)
    for k in range(4):
        v = .3 + .5 * fbm(64, 64, 30, 3, 40 + i * 4 + k)[:8, :T]; t[k * 8:k * 8 + 8] = ramp(dither(v, 8), "4a3024 5a3a2a 684632 76523a")
        t[k * 8] = hexs("2c1c18")[0]; t[k * 8 + 1] *= 1.15; j = (i * 11 + k * 13) % 28 + 2; t[k * 8:k * 8 + 8, j] = hexs("2c1c18")[0]
rows.append(("wood", s))
rows.append(("bay", metal("3c3a40 45434a 4e4b53 57545c", "26252b", "8a858f", 6, 5)))
s = metal("3a3f44 43494e 4c5358 565d62", "24282c", "8c9498", 5, 6)
for i in (1, 7):
    t = tile(s, i)
    for y in range(12, 20):
        for x in range(1, 31): t[y, x] = hexs("c89a34")[0] * (.85 + .15 * rng.random()) if (x + y) // 5 % 2 else hexs("22232a")[0]
rows.append(("hold", s))
# moss ground, made from one wide strip so neighbours blend
v = fbm(256, 256, 40, 5, 9)
s = ramp(dither(np.clip((v[:T] - .28) * 1.9, 0, .99), 7), "1f3530 28443a 325243 3f624a 507553 668a5c"); s = s.copy()
for _ in range(150):
    x, y = rng.integers(0, 254), rng.integers(2, 31); c = hexs("7aa06a 8fb87a 2a4a3c")[rng.integers(0, 3)]; s[y - 2:y, x] = c
for _ in range(14): x, y = rng.integers(0, 254), rng.integers(2, 30); s[y, x] = hexs("a8f0d0 d8c0ff")[rng.integers(0, 2)]
rows.append(("moss", s))
# water, eight animation frames
s = strip(); yy, xx = np.mgrid[0:T, 0:T]
for i in range(8):
    p = i / 8 * 2 * np.pi
    w = np.sin((xx + yy * 2) / 32 * 2 * np.pi + p) + np.sin((xx * 2 - yy) / 32 * 2 * np.pi - p) + .7 * np.sin((yy * 3) / 32 * 2 * np.pi + p)
    tile(s, i)[:] = ramp(np.clip(dither((w + 2.7) / 5.4, 8), 0, .99), "10262e 153440 1a4250 1f5060 2f6f7c 6fb8b8")
rows.append(("water", s))
# alien floor
v = fbm(256, 256, 50, 4, 12)[:T]; s = ramp(dither(.2 + .6 * v, 8), "26243a 2d2b45 353350 3e3b5c")
for i in range(8):
    t = tile(s, i); m = (np.abs(xx - 16) + np.abs(yy - 16)); t[m == 16] = hexs("191828")[0]; t[m == 15] *= 1.3; t[0] = hexs("191828")[0]; t[:, 0] = hexs("191828")[0]
    if i in (1, 4): t[np.abs(m - 6) < 1] = hexs("7a5fc0")[0]; t[m < 2] = hexs("c8a0ff")[0]
    if i == 6: 
        for k in range(18): t[4 + k, 8 + (k * 7 % 5) + k // 3] = hexs("151422")[0]
rows.append(("vault", s))
def wall(face_pal, trim, seed, kind):
    s = strip(); v = fbm(256, 256, 40, 4, seed)[:T]
    s[:] = ramp(dither(.25 + .5 * v, 8), face_pal); s *= np.linspace(1.12, .62, T)[:, None, None]
    s[:3] = hexs(trim)[0]; s[3] = hexs(trim)[0] * .5; s[-3:] = hexs(trim)[0] * .35
    for i in range(8):
        t = tile(s, i)
        if kind == "ship":
            t[4:29, 0] *= .5; t[4:29, 1] *= 1.3
            if i % 4 == 1: t[10:13, 4:28] = hexs("20283a")[0]; t[11, 5:27] = hexs("5fc8e8")[0]
            if i % 4 == 3: t[8:24, 8:24] *= .75; t[8, 8:24] *= .5; t[12:20:2, 10:22] *= .6
            if i == 5: t[6:9] = hexs("a85a3a")[0]; t[7] *= 1.3; t[20:23] = hexs("4a7a8a")[0]; t[21] *= 1.3
        if kind == "vault":
            t[4:29, 0] *= .45; t[15] *= .5; t[16] *= 1.25
            if i % 3 == 1: t[6:12, 14:18] = hexs("b080ff")[0]; t[8:10, 11:21] = hexs("b080ff")[0]
            if i % 3 == 2: t[20:22, 6:26] = hexs("5a4a98")[0]
        if kind == "rock":
            for _ in range(5): x, y, l = rng.integers(1, 26), rng.integers(6, 26), rng.integers(3, 7); t[y, x:x + l] *= .55; t[y + 1, x:x + l] *= 1.25
            d = (np.sin((np.arange(T) + i * T) / 256 * 2 * np.pi * 9) * 2 + 5 + 2 * np.sin((np.arange(T) + i * T) / 256 * 2 * np.pi * 23)).astype(int)
            for x in range(T): t[:d[x], x] = hexs("3f624a 325243")[x % 2]; t[d[x], x] = hexs("1c2c28")[0]
    return s
rows.append(("ship_wall", wall("4a5870 54637c 5e6e88 6a7b95", "8a9ab4", 20, "ship")))
rows.append(("ship_top", ramp(np.full((T, 256), .2) + .3 * fbm(256, 256, 60, 2, 21)[:T], "141826 181d2d 1c2233")))
rows.append(("vault_wall", wall("3a3658 443f66 4e4875 5a5284", "8a78c0", 22, "vault")))
rows.append(("vault_top", ramp(np.full((T, 256), .2) + .4 * fbm(256, 256, 60, 3, 23)[:T], "12101e 161426 1b182e")))
rows.append(("rock_wall", wall("3a4448 444f52 4f5a5c 5b6766", "3f624a", 24, "rock")))
v = fbm(256, 256, 36, 5, 25)[:T]; s = ramp(dither(np.clip((v - .25) * 1.7, 0, .99), 7), "12211f 172a27 1d352f 254238").copy()
rows.append(("rock_top", s))
img = np.concatenate([r for _, r in rows]); Image.fromarray(np.clip(img, 0, 255).astype("uint8")).save(os.path.join(os.path.dirname(__file__), "../game/art/tiles.png"))
print([n for n, _ in rows])
