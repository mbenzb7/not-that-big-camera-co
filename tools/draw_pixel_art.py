import os, random, sys
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/images"
os.makedirs(OUT, exist_ok=True)

def C(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

K = C('#1b1420')

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.px = self.img.load()

    def p(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def r(self, x, y, w, h, c):
        for i in range(x, x + w):
            for j in range(y, y + h):
                self.p(i, j, c)

    def box(self, x, y, w, h, fill, edge=K):
        self.r(x, y, w, h, edge)
        self.r(x + 1, y + 1, w - 2, h - 2, fill)

    def circle(self, cx, cy, rad, c):
        for i in range(cx - rad - 1, cx + rad + 2):
            for j in range(cy - rad - 1, cy + rad + 2):
                if (i - cx) ** 2 + (j - cy) ** 2 <= rad * rad + rad * 0.6:
                    self.p(i, j, c)

    def sprite(self, x, y, rows, pal):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != '.' and ch in pal:
                    self.p(x + i, y + j, pal[ch])

    def save(self, name):
        self.img.save(os.path.join(OUT, name))

# ---------- shared sprites ----------
SEAT_SHORT = [
    "....KKKK....",
    "..KKHHHHKK..",
    ".KHHHHHHHHK.",
    ".KHHHHHHHHK.",
    "KHHhSSSShHHK",
    "KHhSSSSSShHK",
    "KhSSESSESSsK",
    ".KSSESSESSK.",
    ".KsSSSSSSsK.",
    "..KSSmmSSK..",
    "...KKKKKK...",
    "..KBBWWBBK..",
    ".KBBBWWBBBK.",
    "KBbBBBBBBbBK",
    "KBbBBBBBBbBK",
    "KBbBBBBBBbBK",
]
SEAT_LONG = [
    "...KKKKKK...",
    "..KHHHHHHK..",
    ".KHHHHHHHHK.",
    "KHHHHHHHHHHK",
    "KHHhSSSShHHK",
    "KHhSSSSSShHK",
    "KHSSESSESSHK",
    "KHSSESSESSHK",
    "KHsSSSSSSsHK",
    "KHHKSmmSKHHK",
    "KHHKKKKKKHHK",
    ".KKBBWWBBKK.",
    ".KBBBWWBBBK.",
    "KBbBBBBBBbBK",
    "KBbBBBBBBbBK",
    "KBbBBBBBBbBK",
]
CAM = [
    "...KKK...",
    "..KcccK..",
    "KKKKKKKKK",
    "KcccccccK",
    "KddKOOKdK",
    "KddKOOKdK",
    "KKKKKKKKK",
]
LENS = [
    ".KKKK.",
    "KccccK",
    "KddddK",
    "KccccK",
    "KddddK",
    "KOOOOK",
    ".KKKK.",
]
LAMP = [
    "..KKKK..",
    ".KyyyyK.",
    "KyyyyyyK",
    "..KWWK..",
    "...Ka...",
    "..Ka....",
    ".Ka.....",
    ".Ka.....",
    "KKKK....",
    "KaaaK...",
]
GEAR = {'K': K, 'c': C('#c9ced6'), 'd': C('#2b2b35'), 'O': C('#7fb3d8'),
        'y': C('#f2c14e'), 'W': C('#fff3b0'), 'a': C('#8a8f99')}

def person_pal(hair, hair_s, shirt, shirt_s, skin='#f5cba7', skin_s='#dba27d'):
    return {'K': K, 'H': C(hair), 'h': C(hair_s), 'S': C(skin), 's': C(skin_s),
            'E': K, 'm': C('#c0645a'), 'B': C(shirt), 'b': C(shirt_s), 'W': C('#fff6e6')}

# ---------- office scene 195 x 177 ----------
# Staff are drawn by the game on top of the desks (they can be hired), so the scene has empty seats.
DRAW_PEOPLE = False
W, H = 195, 177
s = Canvas(W, H)
rnd = random.Random(4)

# wall
s.r(0, 0, W, 58, C('#9cc2b4'))
for x in range(0, W, 6):
    s.r(x, 4, 1, 36, C('#91b8aa'))
s.r(0, 0, W, 3, C('#6f9a8a'))
s.r(0, 3, W, 1, C('#c3e0d5'))
# wainscot
s.r(0, 40, W, 18, C('#8a5d3b'))
s.r(0, 40, W, 2, C('#a8754c'))
s.r(0, 42, W, 1, C('#5e3e28'))
for x in range(2, W, 24):
    s.r(x, 44, 20, 10, C('#7a5236'))
    s.r(x, 44, 20, 1, C('#5e3e28'))
    s.r(x, 44, 1, 10, C('#5e3e28'))
    s.r(x, 53, 20, 1, C('#a8754c'))
    s.r(x + 19, 44, 1, 10, C('#a8754c'))
s.r(0, 55, W, 3, C('#4a3020'))

# floor planks
for row in range(0, 21):
    y0 = 58 + row * 6
    base = C('#c58f57') if row % 2 == 0 else C('#bb8650')
    s.r(0, y0, W, 6, base)
    s.r(0, y0 + 5, W, 1, C('#8f5f33'))
    off = (row * 11) % 24
    for x in range(off, W, 24):
        s.r(x, y0, 1, 5, C('#8f5f33'))
    for _ in range(14):
        gx, gy = rnd.randrange(W), y0 + rnd.randrange(1, 4)
        s.r(gx, gy, rnd.choice([2, 3, 4]), 1, C('#ad7a46'))
s.r(0, 58, W, 2, C('#8a5a30'))

# rug
rx, ry, rw, rh = 6, 70, 132, 100
s.r(rx, ry, rw, rh, C('#4f3a73'))
s.r(rx + 2, ry + 2, rw - 4, rh - 4, C('#7b5ea7'))
s.r(rx + 5, ry + 5, rw - 10, rh - 10, C('#6a4f93'))
s.r(rx + 6, ry + 6, rw - 12, rh - 12, C('#7b5ea7'))
for x in range(rx + 10, rx + rw - 8, 8):
    for y in range(ry + 10, ry + rh - 8, 8):
        s.p(x, y, C('#b39ddb'))
        s.p(x + 1, y, C('#9b85c4'))
for x in range(rx, rx + rw, 2):
    s.p(x, ry - 1, C('#d8cbe8'))
    s.p(x, ry + rh, C('#d8cbe8'))

# window with curtains
s.r(4, 6, 48, 1, C('#4a3020'))
s.box(10, 8, 34, 26, C('#efe3c4'))
for j in range(20):
    sky = C('#7fbfe6') if j < 7 else C('#9fd3f0')
    s.r(13, 11 + j, 13, 1, sky)
    s.r(28, 11 + j, 13, 1, sky)
s.r(15, 14, 6, 2, C('#ffffff')); s.r(14, 15, 9, 2, C('#ffffff'))
s.r(31, 20, 5, 2, C('#ffffff')); s.r(30, 21, 8, 1, C('#ffffff'))
s.r(13, 27, 13, 4, C('#7fb36b')); s.r(28, 26, 13, 5, C('#6aa35a'))
s.r(9, 34, 36, 2, C('#d9c9a3')); s.r(9, 36, 36, 1, C('#6f9a8a'))
for cx in (5, 43):
    s.r(cx, 7, 6, 31, C('#d1495b'))
    for k in range(cx + 1, cx + 6, 2):
        s.r(k, 7, 1, 31, C('#a8364a'))
    s.r(cx, 37, 6, 1, C('#7a2535'))

# logo sign
s.box(58, 10, 28, 20, C('#fff6e6'))
dk = C('#2b2b35')
for (cx, cy, dx, dy) in [(62, 13, 1, 1), (81, 13, -1, 1), (62, 26, 1, -1), (81, 26, -1, -1)]:
    s.r(min(cx, cx + dx * 4), cy, 5, 1, dk)
    s.r(cx, min(cy, cy + dy * 4), 1, 5, dk)
s.circle(72, 19, 3, C('#d1495b')); s.p(71, 18, C('#f7b2bd'))

# door on the back wall: staff walk in and out here (feet point 96,60)
s.r(87, 18, 18, 40, K)
s.r(88, 19, 16, 39, C('#7a5236'))
s.r(89, 20, 14, 37, C('#8f6240'))
for dy in (22, 38):
    s.r(91, dy, 10, 12, C('#7a5236')); s.r(91, dy, 10, 1, C('#5e3e28')); s.r(91, dy, 1, 12, C('#5e3e28'))
s.r(100, 37, 2, 2, C('#e6c27a'))  # handle
s.r(86, 56, 20, 2, C('#4a3020'))  # threshold
s.r(92, 13, 8, 4, K); s.r(93, 14, 6, 2, C('#66a182'))  # exit sign

# pinboard
s.box(106, 9, 40, 28, C('#c49a6c'))
for _ in range(60):
    s.p(rnd.randrange(107, 145), rnd.randrange(10, 36), C('#a8804f'))
s.r(109, 12, 13, 9, C('#3d6fb0'))
for x in range(110, 121, 3):
    s.r(x, 13, 1, 7, C('#7fa6d8'))
s.r(110, 16, 11, 1, C('#9cc0ee'))
s.r(124, 12, 10, 11, C('#ffffff')); s.r(125, 13, 8, 5, C('#9fd3f0')); s.r(125, 18, 8, 4, C('#6aa35a'))
s.r(136, 13, 8, 8, C('#f2d16b')); s.r(137, 15, 5, 1, C('#b08a2a')); s.r(137, 17, 4, 1, C('#b08a2a'))
s.r(110, 24, 11, 10, C('#ffffff')); s.r(111, 25, 9, 6, C('#2b2b35')); s.r(114, 27, 3, 2, C('#7fb3d8'))
s.r(124, 25, 19, 10, C('#ffffff'))
for i, yy in enumerate([32, 31, 31, 30, 29, 30, 28, 27, 27, 26, 26, 25, 26, 27, 26, 26]):
    s.p(126 + i, yy, C('#d1495b'))
for pxx, pyy in [(115, 12), (128, 12), (139, 13), (115, 24), (133, 25)]:
    s.p(pxx, pyy, C('#d1495b'))

# display cabinet
s.box(152, 12, 38, 62, C('#7a5236'))
s.r(154, 14, 34, 50, C('#cfe7ef'))
for j in range(14, 64):
    s.p(154 + (j - 14) // 2 + 6, j, C('#e9f6fa'))
s.r(154, 30, 34, 2, C('#7a5236'))
s.r(154, 47, 34, 2, C('#7a5236'))
s.r(153, 64, 36, 9, C('#8a5d3b')); s.r(158, 67, 26, 2, C('#5e3e28')); s.r(169, 66, 4, 1, C('#e6c27a'))
s.r(154, 73, 3, 3, K); s.r(185, 73, 3, 3, K)
s.sprite(157, 23, CAM, GEAR); s.sprite(169, 23, CAM, {**GEAR, 'd': C('#d1495b')}); s.sprite(181, 24, LENS, GEAR)
s.sprite(157, 41, LENS, GEAR); s.sprite(165, 40, CAM, {**GEAR, 'd': C('#3d6fb0')}); s.sprite(177, 40, CAM, GEAR)
s.sprite(159, 57, LENS, {**GEAR, 'c': C('#f0ece2')}); s.sprite(168, 57, LENS, GEAR); s.sprite(176, 56, CAM, {**GEAR, 'd': C('#66a182')})

# plant left
def plant(x, y, big=False):
    w = 12 if big else 10
    s.box(x, y + 12, w, 9, C('#b5653b'))
    s.r(x + 1, y + 13, w - 2, 1, C('#d07d4f'))
    leaves = [(-3, 4), (0, 0), (3, -2), (6, 1), (9, 4), (2, 6), (6, 7)]
    for lxo, lyo in leaves:
        s.circle(x + lxo + 2, y + lyo + 4, 3, C('#3f7a4c'))
    for lxo, lyo in leaves:
        s.circle(x + lxo + 2, y + lyo + 3, 2, C('#66a182'))
        s.p(x + lxo + 1, y + lyo + 2, C('#9fd1a8'))
plant(2, 36)

# desks with workers
def desk(x, yt, pal, rows, item):
    s.box(x + 15, yt - 8, 14, 10, C('#5a3d2b'))
    s.r(x + 16, yt - 7, 12, 1, C('#7a5640'))
    if DRAW_PEOPLE:
        s.sprite(x + 16, yt - 13, rows, pal)
    s.r(x + 2, yt + 14, 44, 2, C('#6b4423'))
    s.box(x, yt, 44, 14, C('#d79a5b'))
    s.r(x + 1, yt + 1, 42, 1, C('#ecb57a'))
    s.r(x + 1, yt + 6, 42, 7, C('#a8693a'))
    s.r(x + 1, yt + 6, 42, 1, K)
    s.box(x + 28, yt + 8, 12, 4, C('#8f5530'))
    s.r(x + 33, yt + 9, 2, 1, C('#e6c27a'))
    s.r(x + 3, yt + 1, 12, 4, C('#3d6fb0'))
    s.r(x + 4, yt + 2, 10, 1, C('#9cc0ee')); s.r(x + 6, yt + 3, 1, 1, C('#9cc0ee')); s.r(x + 11, yt + 3, 1, 1, C('#9cc0ee'))
    if item == 'cam':
        s.sprite(x + 32, yt - 3, CAM, GEAR)
    elif item == 'lens':
        s.sprite(x + 34, yt - 3, LENS, GEAR)
    elif item == 'lamp':
        s.sprite(x + 33, yt - 6, LAMP, GEAR)
    elif item == 'mug':
        s.box(x + 35, yt - 2, 5, 5, C('#fff6e6')); s.r(x + 40, yt - 1, 2, 2, K)

desk(16, 92, person_pal('#2b2118', '#1b1410', '#3d7ea6', '#2d5f80'), SEAT_SHORT, 'cam')
desk(76, 92, person_pal('#8b5a2b', '#6b4423', '#d1495b', '#a8364a'), SEAT_LONG, 'lamp')
desk(16, 142, person_pal('#e0b84a', '#b8902e', '#66a182', '#4a7d62', '#e8b583', '#c68f5e'), SEAT_SHORT, 'lens')
desk(76, 142, person_pal('#2b2118', '#1b1410', '#7b5ea7', '#5a427f', '#c68642', '#a36a2f'), SEAT_LONG, 'mug')

# CEO desk on the right: the owner sits here (owner sprite top-left 157,93)
cx, cy = 136, 108
s.box(cx + 17, cy - 22, 24, 22, C('#7a2535'))          # tall leather chair back
s.r(cx + 18, cy - 21, 22, 2, C('#a8364a'))
for bx2 in range(cx + 20, cx + 40, 6):
    s.p(bx2, cy - 15, C('#5c1a28')); s.p(bx2, cy - 9, C('#5c1a28'))
s.r(cx + 2, cy + 18, 54, 2, C('#4a3020'))              # shadow
s.box(cx, cy, 56, 18, C('#6b4423'))                    # big wooden desk
s.r(cx + 1, cy + 1, 54, 2, C('#8f5f33'))
s.r(cx + 1, cy + 6, 54, 1, K)
s.r(cx + 1, cy + 7, 54, 10, C('#5a3820'))
for px_ in range(cx + 4, cx + 54, 10):
    s.r(px_, cy + 9, 6, 6, C('#4a2e1a')); s.r(px_ + 2, cy + 11, 2, 1, C('#e6c27a'))
s.box(cx + 4, cy - 3, 12, 4, C('#e6c27a')); s.r(cx + 6, cy - 2, 8, 1, C('#7a5a12'))   # nameplate
s.box(cx + 38, cy - 4, 6, 5, K); s.r(cx + 39, cy - 3, 4, 3, C('#2b2b35'))         # phone
s.r(cx + 22, cy - 2, 12, 3, C('#ffffff')); s.r(cx + 23, cy - 1, 8, 1, C('#c3cad2'))  # papers
s.sprite(cx + 46, cy - 9, LAMP, GEAR)

plant(178, 150, big=True)  # bottom-right corner
s.save('scene.png')

# ======================================================================
# Bigger offices (same size, same door and CEO desk spot, more desks).
# Desk lists here must match officeLayouts in lib/office_scene.dart.
# ======================================================================

def walls_door(c, wood, wood_d, wood_l, frame=K):
    # door on the back wall at x87..105, feet point (96, 60)
    c.r(87, 18, 18, 40, frame)
    c.r(88, 19, 16, 39, wood_d)
    c.r(89, 20, 14, 37, wood)
    for dy in (22, 38):
        c.r(91, dy, 10, 12, wood_d)
        c.r(92, dy + 1, 8, 10, wood_l)
    c.r(100, 37, 2, 2, C('#e6c27a'))
    c.r(86, 56, 20, 2, C('#3a3a40'))
    c.r(92, 13, 8, 4, K); c.r(93, 14, 6, 2, C('#66a182'))

def ceo_desk(c, top, top_l, front, front_d, chair, chair_l, trim=None):
    cx, cy = 136, 108   # owner sprite top-left 157,93
    c.box(cx + 17, cy - 22, 24, 22, chair)
    c.r(cx + 18, cy - 21, 22, 2, chair_l)
    c.r(cx + 2, cy + 18, 54, 2, C('#2a2228'))
    c.box(cx, cy, 56, 18, top)
    c.r(cx + 1, cy + 1, 54, 2, top_l)
    c.r(cx + 1, cy + 6, 54, 1, K)
    c.r(cx + 1, cy + 7, 54, 10, front)
    for px_ in range(cx + 4, cx + 54, 10):
        c.r(px_, cy + 9, 6, 6, front_d)
        c.r(px_ + 2, cy + 11, 2, 1, trim or C('#e6c27a'))
    if trim:
        c.r(cx + 1, cy + 7, 54, 1, trim)
        c.r(cx + 1, cy + 16, 54, 1, trim)
    c.box(cx + 4, cy - 3, 12, 4, C('#e6c27a')); c.r(cx + 6, cy - 2, 8, 1, C('#7a5a12'))
    c.box(cx + 38, cy - 4, 6, 5, K); c.r(cx + 39, cy - 3, 4, 3, C('#2b2b35'))
    c.r(cx + 22, cy - 2, 12, 3, C('#ffffff')); c.r(cx + 23, cy - 1, 8, 1, C('#c3cad2'))
    c.sprite(cx + 46, cy - 9, LAMP, GEAR)

def pot_plant(c, x, y, pot, pot_l, tall=False):
    c.box(x, y + 14, 12, 9, pot)
    c.r(x + 1, y + 15, 10, 1, pot_l)
    leaves = [(-3, 4), (0, 0), (3, -2), (6, 1), (9, 4), (2, 6), (6, 7)]
    if tall:
        leaves += [(1, -6), (5, -8), (3, -12), (7, -4)]
        c.r(x + 5, y - 2, 2, 16, C('#5e3e28'))
    for lxo, lyo in leaves:
        c.circle(x + lxo + 2, y + lyo + 4, 3, C('#3f7a4c'))
    for lxo, lyo in leaves:
        c.circle(x + lxo + 2, y + lyo + 3, 2, C('#66a182'))
        c.p(x + lxo + 1, y + lyo + 2, C('#9fd1a8'))

# ---------------- modern office: 6 desks ----------------
MODERN_DESKS = [(4, 92), (44, 92), (84, 92), (4, 142), (44, 142), (84, 142)]  # desk x, top y; width 36
m = Canvas(W, H)
rnd = random.Random(7)
# wall
m.r(0, 0, W, 58, C('#ecebe6'))
m.r(0, 0, W, 2, C('#c9c7c0'))
for x in range(0, W, 8):
    m.r(x, 2, 1, 50, C('#e3e1db'))
m.r(0, 52, W, 3, C('#d6d3cb')); m.r(0, 55, W, 3, C('#3a3a40'))
# wood slat feature behind the CEO
for x in range(110, 195, 4):
    m.r(x, 2, 3, 50, C('#b98a5e')); m.r(x + 3, 2, 1, 50, C('#8f6640'))
# big window with a city view
m.box(2, 6, 82, 36, C('#2b2d33'))
for j in range(34):
    m.r(3, 7 + j, 80, 1, C('#8fc6ef') if j < 18 else C('#b6dcf5'))
for bx_, bw_, bh_ in [(4, 9, 18), (14, 7, 24), (22, 11, 14), (34, 8, 28), (43, 10, 20), (54, 6, 26), (61, 12, 16), (74, 8, 22)]:
    m.r(bx_, 41 - bh_, bw_, bh_, C('#6b88a8'))
    for wy in range(41 - bh_ + 2, 40, 3):
        for wx in range(bx_ + 1, bx_ + bw_ - 1, 2):
            m.p(wx, wy, C('#cfe3f5'))
for x in (29, 56):
    m.r(x, 7, 2, 34, C('#2b2d33'))
m.r(2, 42, 82, 2, C('#c9c7c0'))
walls_door(m, C('#d8b88f'), C('#a9875f'), C('#e8d2b0'), frame=C('#2b2d33'))
# floating shelf with cameras, framed prints
m.r(112, 14, 36, 2, C('#ffffff')); m.r(112, 16, 36, 1, C('#b0aea8'))
m.sprite(114, 7, CAM, GEAR); m.sprite(126, 8, LENS, GEAR); m.sprite(134, 7, CAM, {**GEAR, 'd': C('#d1495b')})
m.r(112, 30, 36, 2, C('#ffffff')); m.r(112, 32, 36, 1, C('#b0aea8'))
m.box(114, 19, 14, 11, C('#ffffff')); m.r(116, 21, 10, 7, C('#2b2b35')); m.r(118, 23, 4, 3, C('#7fb3d8'))
m.box(131, 19, 14, 11, C('#ffffff')); m.r(133, 21, 10, 4, C('#9fd3f0')); m.r(133, 25, 10, 3, C('#6aa35a'))
# white display cabinet
m.box(152, 12, 38, 62, C('#f4f5f7'))
m.r(154, 14, 34, 50, C('#dcecf2'))
for j in range(14, 64):
    m.p(154 + (j - 14) // 2 + 6, j, C('#eef7fa'))
m.r(154, 30, 34, 1, C('#b0aea8')); m.r(154, 47, 34, 1, C('#b0aea8'))
m.r(153, 64, 36, 9, C('#e4e5e8')); m.r(158, 67, 26, 1, C('#b0aea8'))
m.sprite(157, 22, CAM, GEAR); m.sprite(169, 22, CAM, {**GEAR, 'd': C('#3d6fb0')}); m.sprite(181, 23, LENS, GEAR)
m.sprite(157, 39, LENS, GEAR); m.sprite(166, 38, CAM, GEAR); m.sprite(178, 38, CAM, {**GEAR, 'd': C('#66a182')})
m.sprite(159, 56, LENS, GEAR); m.sprite(170, 55, CAM, GEAR)
# polished concrete floor
for ty in range(58, H, 14):
    for tx in range(0, W, 20):
        shade = C('#c7c9cc') if (tx // 20 + ty // 14) % 2 == 0 else C('#c1c3c6')
        m.r(tx, ty, 20, 14, shade)
        m.r(tx, ty, 20, 1, C('#b3b5b9')); m.r(tx, ty, 1, 14, C('#b3b5b9'))
m.r(0, 58, W, 2, C('#9ea1a6'))
# charcoal rug
m.r(1, 70, 124, 100, C('#3e4249'))
m.r(3, 72, 120, 96, C('#545964'))
m.r(5, 74, 116, 92, C('#4b4f58'))
for x in range(9, 120, 6):
    m.p(x, 76, C('#6c717c')); m.p(x, 163, C('#6c717c'))

def modern_desk(c, x, yt, item):
    w = 36
    c.box(x + 11, yt - 9, 14, 11, C('#2b2d33'))       # black mesh chair
    c.r(x + 12, yt - 8, 12, 1, C('#4a4e57'))
    c.r(x + 2, yt + 12, w - 4, 2, C('#8e9196'))      # shadow
    c.box(x, yt, w, 12, C('#fafafa'))
    c.r(x + 1, yt + 1, w - 2, 1, C('#ffffff'))
    c.r(x + 1, yt + 5, w - 2, 6, C('#dfe1e5')); c.r(x + 1, yt + 5, w - 2, 1, K)
    c.r(x + 2, yt + 11, 2, 3, K); c.r(x + w - 4, yt + 11, 2, 3, K)
    c.box(x + 26, yt - 7, 9, 8, C('#c9ced6'))        # slim monitor
    c.r(x + 27, yt - 6, 7, 5, C('#5aa9e6')); c.r(x + 28, yt - 5, 3, 1, C('#bfe3ff'))
    c.r(x + 30, yt + 1, 1, 2, K)
    c.r(x + 13, yt + 2, 10, 2, C('#c9ced6'))         # keyboard
    if item == 'cam':
        c.sprite(x + 1, yt - 4, CAM, GEAR)
    elif item == 'lens':
        c.sprite(x + 2, yt - 4, LENS, GEAR)
    elif item == 'mug':
        c.box(x + 3, yt - 2, 5, 5, C('#ffffff')); c.r(x + 8, yt - 1, 1, 2, K)
    elif item == 'plant':
        c.box(x + 2, yt - 1, 6, 4, C('#ffffff'))
        c.circle(x + 5, yt - 4, 2, C('#66a182'))

for (dx, dy), it in zip(MODERN_DESKS, ['cam', 'mug', 'lens', 'plant', 'cam', 'mug']):
    modern_desk(m, dx, dy, it)
ceo_desk(m, C('#7a5236'), C('#a8754c'), C('#f2f2f2'), C('#d9dbe0'), C('#2b2d33'), C('#4a4e57'), trim=C('#3a3a40'))
pot_plant(m, 178, 146, C('#ffffff'), C('#ffffff'), tall=True)
pot_plant(m, 128, 152, C('#ffffff'), C('#ffffff'))
m.save('scene_modern.png')

# ---------------- luxury office: 8 desks ----------------
LUXURY_DESKS = [(2, 92), (32, 92), (62, 92), (92, 92), (2, 142), (32, 142), (62, 142), (92, 142)]  # width 28
L = Canvas(W, H)
rnd = random.Random(11)
GOLD, GOLD_D, GOLD_L = C('#d9a93a'), C('#a07a22'), C('#f6d77a')
# green damask wallpaper
L.r(0, 0, W, 58, C('#2f5a4a'))
for y in range(4, 34, 6):
    for x in range((y // 6) % 2 * 4, W, 8):
        L.p(x, y, C('#3f7461')); L.p(x + 1, y + 1, C('#3f7461')); L.p(x - 1, y + 1, C('#3f7461')); L.p(x, y + 2, C('#3f7461'))
L.r(0, 0, W, 3, GOLD_D); L.r(0, 3, W, 1, GOLD_L)
# dark wood wainscot with gold trim
L.r(0, 36, W, 22, C('#4a2c18'))
L.r(0, 36, W, 2, GOLD); L.r(0, 38, W, 1, GOLD_D)
for x in range(2, W, 22):
    L.r(x, 41, 18, 11, C('#5c3820')); L.r(x, 41, 18, 1, C('#3a2212')); L.r(x, 41, 1, 11, C('#3a2212'))
    L.r(x, 51, 18, 1, C('#7a4c2c'))
L.r(0, 55, W, 3, C('#2a1810'))
# arched windows with red velvet curtains
for wx in (6, 46):
    L.box(wx, 8, 30, 28, GOLD_D)
    for j in range(26):
        L.r(wx + 1, 9 + j, 28, 1, C('#7fbfe6') if j < 12 else C('#a8d6f2'))
    L.r(wx + 14, 9, 2, 26, GOLD_D); L.r(wx + 1, 21, 28, 1, GOLD_D)
    L.r(wx + 3, 26, 10, 9, C('#6aa35a')); L.r(wx + 17, 24, 11, 11, C('#5b9450'))
    for k in range(0, 4):
        L.r(wx - 3 + k, 6, 1, 32, C('#8e1b2c') if k % 2 else C('#b02a3e'))
        L.r(wx + 30 + k, 6, 1, 32, C('#8e1b2c') if k % 2 else C('#b02a3e'))
    L.r(wx - 4, 5, 38, 2, GOLD)
# chandelier
L.r(41, 0, 1, 6, GOLD_D)
L.r(36, 6, 11, 2, GOLD); L.p(35, 5, GOLD_L); L.p(47, 5, GOLD_L)
for k in (36, 41, 46):
    L.r(k, 4, 1, 2, C('#fff3b0'))
walls_door(L, C('#6b3a1e'), C('#4a2814'), C('#7d4a2a'), frame=GOLD_D)
# gold-framed painting of a camera
L.box(110, 8, 34, 24, GOLD)
L.r(112, 10, 30, 20, C('#2b2236'))
L.sprite(122, 16, CAM, {**GEAR, 'd': C('#8e1b2c')})
L.r(112, 28, 30, 2, C('#3c3048'))
# trophy cabinet
L.box(152, 10, 38, 64, C('#4a2814'))
L.r(154, 12, 34, 52, C('#e8dcc0'))
for j in range(12, 64):
    L.p(154 + (j - 12) // 2 + 6, j, C('#f5ecd6'))
L.r(154, 29, 34, 2, C('#4a2814')); L.r(154, 46, 34, 2, C('#4a2814'))
TROPHY = ["KKKKK", "KyyyK", ".KyK.", "..K..", ".KaK.", "KKKKK"]
for (tx, ty) in [(157, 21), (167, 20), (178, 21), (160, 38), (174, 38)]:
    L.sprite(tx, ty, TROPHY, {'K': K, 'y': GOLD, 'a': GOLD_D})
L.sprite(167, 38, CAM, GEAR); L.sprite(158, 55, LENS, GEAR); L.sprite(168, 55, CAM, GEAR); L.sprite(180, 55, LENS, GEAR)
L.r(153, 64, 36, 9, C('#5c3820')); L.r(158, 67, 26, 1, GOLD)
# marble checker floor
for ty in range(58, H, 12):
    for tx in range(0, W, 12):
        light = (tx // 12 + ty // 12) % 2 == 0
        L.r(tx, ty, 12, 12, C('#f1ead9') if light else C('#d9ceb4'))
        if light and rnd.random() < 0.5:
            vx, vy = tx + rnd.randrange(2, 10), ty + rnd.randrange(2, 10)
            L.r(vx, vy, 3, 1, C('#e0d6c0'))
L.r(0, 58, W, 2, C('#b8ab8e'))
# red carpet with a gold border
L.r(0, 68, 124, 104, GOLD_D)
L.r(1, 69, 122, 102, GOLD)
L.r(3, 71, 118, 98, C('#7a1626'))
L.r(5, 73, 114, 94, C('#9a2233'))
for x in range(9, 118, 8):
    for y in range(77, 165, 8):
        L.p(x, y, C('#c4495a')); L.p(x + 1, y + 1, C('#7a1626'))

def lux_desk(c, x, yt, item):
    w = 28
    c.box(x + 7, yt - 10, 14, 12, C('#5a1420'))        # tall red leather chair
    c.r(x + 8, yt - 9, 12, 1, C('#8e1b2c'))
    for k in range(x + 9, x + 20, 4):
        c.p(k, yt - 6, GOLD_D)
    c.r(x + 2, yt + 12, w - 4, 2, C('#3a2a20'))
    c.box(x, yt, w, 12, C('#5c2e14'))
    c.r(x + 1, yt + 1, w - 2, 1, C('#8a4a24'))
    c.r(x + 1, yt + 5, w - 2, 6, C('#4a2410')); c.r(x + 1, yt + 5, w - 2, 1, GOLD)
    c.r(x + 11, yt + 7, 6, 3, C('#3a1a0a')); c.r(x + 13, yt + 8, 2, 1, GOLD_L)
    c.r(x + 22, yt - 5, 1, 6, GOLD_D)                 # banker's lamp
    c.r(x + 20, yt - 6, 6, 2, C('#2f7a4c')); c.r(x + 21, yt - 7, 4, 1, C('#4fa070'))
    c.r(x + 21, yt + 1, 3, 1, GOLD_D)
    c.r(x + 8, yt + 2, 12, 3, C('#f5ecd6')); c.r(x + 9, yt + 3, 8, 1, C('#c9bfa8'))   # papers
    if item == 'cam':
        c.sprite(x - 1, yt - 4, CAM, GEAR)
    elif item == 'pen':
        c.box(x + 2, yt - 3, 4, 5, GOLD_D); c.r(x + 3, yt - 6, 1, 3, K); c.r(x + 4, yt - 5, 1, 2, C('#3d6fb0'))

for (dx, dy), it in zip(LUXURY_DESKS, ['cam', 'pen', 'cam', 'pen', 'pen', 'cam', 'pen', 'cam']):
    lux_desk(L, dx, dy, it)
ceo_desk(L, C('#4a1e0c'), C('#7a3a1a'), C('#3a160a'), C('#2a1006'), C('#8e1b2c'), C('#b02a3e'), trim=GOLD)
# globe and palm
L.r(130, 160, 2, 10, GOLD_D); L.r(126, 169, 10, 2, GOLD_D)
L.circle(131, 156, 5, C('#3d6fb0')); L.r(128, 153, 4, 3, C('#6aa35a')); L.r(131, 158, 3, 2, C('#6aa35a'))
pot_plant(L, 178, 146, GOLD, GOLD_L, tall=True)
L.save('scene_luxury.png')

# ---------- HUD icons 8x8 ----------
coin = Canvas(8, 8)
coin.sprite(0, 0, ["..KKKK..", ".KyyyyK.", "KyWyyyoK", "KyWyyyoK", "KyyyyyoK", "KyyyyyoK", ".KooooK.", "..KKKK.."],
            {'K': K, 'y': C('#f2c14e'), 'W': C('#fff3b0'), 'o': C('#c9952b')})
coin.save('coin.png')

# ---------- stat icons 10x10 (shown in the bubbles over staff heads) ----------
STAT_ICONS = {
    'stat_optic': ([  # lens
        "...KKKK...",
        "..KbbbbK..",
        ".KbWWbbbK.",
        "KbWWbbbbdK",
        "KbWbbbbbdK",
        "KbbbbbbbdK",
        "KbbbbbbddK",
        ".KbbbbddK.",
        "..KddddK..",
        "...KKKK...",
    ], {'K': K, 'b': C('#5aa9e6'), 'd': C('#2d6fa3'), 'W': C('#dff1ff')}),
    'stat_usability': ([  # pointing hand on a button
        "...KK.....",
        "..KSSK....",
        "..KSSK....",
        "..KSSKKK..",
        ".KKSSSSSKK",
        "KSKSSSSSSK",
        "KSSSSSSSSK",
        ".KSSSSSSK.",
        "..KyyyyK..",
        "..KKKKKK..",
    ], {'K': K, 'S': C('#f5cba7'), 'y': C('#f2c14e')}),
    'stat_design': ([  # pencil
        "......KKK.",
        ".....KpppK",
        "....KyyKpK",
        "...KyyyyK.",
        "..KyyyyK..",
        ".KyyyyK...",
        "KwyyyK....",
        "KwwyK.....",
        "KKwK......",
        "KK........",
    ], {'K': K, 'p': C('#e87a8c'), 'y': C('#f2c14e'), 'w': C('#f5deb3')}),
    'stat_durability': ([  # shield
        "KKKKKKKKKK",
        "KggggggddK",
        "KgWggggddK",
        "KgWggggddK",
        "KggggggddK",
        ".KggggddK.",
        ".KggggddK.",
        "..KggddK..",
        "...KgdK...",
        "....KK....",
    ], {'K': K, 'g': C('#66a182'), 'd': C('#3b6b51'), 'W': C('#c8ead2')}),
    'bug': ([  # red bug: a defect slipped in
        "K..KK..K..",
        ".K.KK.K...",
        "..KKKK....",
        "KKrrKrrKK.",
        ".KrWKrrK..",
        "KKrrKrrKK.",
        ".KrrKrrK..",
        "KKrrKrrKK.",
        "..KrKrK...",
        "...KKK....",
    ], {'K': K, 'r': C('#e0303f'), 'W': C('#ff9aa3')}),
}
for name, (rows, pal) in STAT_ICONS.items():
    ic = Canvas(10, 10)
    ic.sprite(0, 0, rows, pal)
    ic.save(name + '.png')
heart = Canvas(8, 8)
heart.sprite(0, 0, [".KK..KK.", "KrrKKrrK", "KrWrrrrK", "KrrrrrrK", ".KrrrrK.", "..KrrK..", "...KK...", "........"],
             {'K': K, 'r': C('#d1495b'), 'W': C('#f7b2bd')})
heart.save('heart.png')
idea = Canvas(8, 8)  # light bulb: idea points
idea.sprite(0, 0, ["..KKKK..", ".KyyWyK.", "KyyyyWyK", "KyyyyyyK", ".KyyyyK.", "..KooK..", "..KggK..", "...KK..."],
            {'K': K, 'y': C('#f2c14e'), 'W': C('#fff3b0'), 'o': C('#c9952b'), 'g': C('#8a8f99')})
idea.save('idea.png')

# ---------- avatars 16x16 ----------
FACE = [
    "....KKKKKKKK....",
    "...KHHHHHHHHK...",
    "..KHHHHHHHHHHK..",
    ".KHHHHHHHHHHHHK.",
    ".KHHhSSSSSShHHK.",
    ".KHhSSSSSSSShHK.",
    ".KhSSSSSSSSSSsK.",
    ".KSSEESSSSEESSK.",
    ".KSSEESSSSEESSK.",
    ".KsSSSSssSSSSsK.",
    "..KSSSSSSSSSSK..",
    "..KsSSSMMSSSsK..",
    "...KKSSSSSSKK...",
    "..KKBBKSSKBBKK..",
    ".KBBBBBKKBBBBBK.",
    "KBBBBBBBBBBBBBBK",
]
def avatar(name, hair, hair_s, shirt, skin='#f5cba7', skin_s='#dba27d', bg='#a8d8ea', mod=None):
    a = Canvas(16, 16)
    a.r(0, 0, 16, 16, C(bg))
    pal = {'K': K, 'H': C(hair), 'h': C(hair_s), 'S': C(skin), 's': C(skin_s), 'E': K,
           'M': C('#a8364a'), 'B': C(shirt)}
    a.sprite(0, 0, FACE, pal)
    if mod == 'glasses':
        for gx in (3, 9):
            a.r(gx, 6, 4, 1, K); a.r(gx, 9, 4, 1, K); a.r(gx, 6, 1, 4, K); a.r(gx + 3, 6, 1, 4, K)
            a.r(gx + 1, 7, 2, 2, C('#cfe7ef')); a.p(gx + 1, 8, K)
        a.r(7, 7, 2, 1, K)
        a.r(5, 10, 6, 1, C(hair))
    if mod == 'long':
        for y in range(4, 13):
            a.p(1, y, C(hair)); a.p(0, y, K); a.p(14, y, C(hair)); a.p(15, y, K)
        a.r(12, 1, 3, 2, C('#d1495b')); a.p(13, 0, C('#d1495b'))
    if mod == 'bald':
        for y in range(0, 4):
            for x in range(16):
                if FACE[y][x] == 'H':
                    a.p(x, y, C(skin))
        a.r(5, 2, 2, 1, C('#ffe2c4'))
        a.r(2, 4, 2, 3, C(hair)); a.r(12, 4, 2, 3, C(hair))
        a.r(5, 10, 6, 1, C(hair)); a.r(4, 11, 2, 1, C(hair)); a.r(10, 11, 2, 1, C(hair))
    if mod == 'cap':
        a.r(3, 0, 10, 4, C('#d1495b')); a.r(2, 1, 12, 3, C('#d1495b'))
        a.r(3, 0, 10, 1, K); a.r(1, 3, 1, 1, K); a.r(14, 3, 1, 1, K)
        a.r(6, 1, 3, 1, C('#f2a0ad'))
        a.r(1, 4, 14, 1, C('#7a2535'))
    a.save(name)

avatar('av1.png', '#b9bec7', '#8f949c', '#3d7ea6', mod='glasses', bg='#a8d8ea')
avatar('av2.png', '#8b5a2b', '#6b4423', '#d1495b', bg='#f7d6a8', mod='long')
avatar('av3.png', '#e6e6e6', '#bdbdbd', '#66a182', skin='#e8b583', skin_s='#c68f5e', bg='#c9e3b5', mod='bald')
avatar('av4.png', '#2b2118', '#1b1410', '#7b5ea7', skin='#c68642', skin_s='#a36a2f', bg='#d8cbe8', mod='cap')

# ---------- product icons 16x16 ----------
CAMPAL = {'K': K, 'c': C('#c9ced6'), 'd': C('#2b2b35'), 'L': C('#5c6b7a'), 'O': C('#3d6fb0'),
          'W': C('#cfe7ef'), 'r': C('#d1495b')}
SLR = [
    "................",
    "................",
    "......KKKK......",
    ".....KccccK.....",
    ".KKKKccccccKKKK.",
    "KcccccccccccccrK",
    "KddddKKKKKKddddK",
    "KdddKLLLLLLKdddK",
    "KdddKLOOOOLKdddK",
    "KdddKLOWOOLKdddK",
    "KdddKLOOOOLKdddK",
    "KdddKLLLLLLKdddK",
    "KddddKKKKKKddddK",
    "KccccccccccccccK",
    ".KKKKKKKKKKKKKK.",
    "................",
]
RF = [
    "................",
    "................",
    "................",
    "..KK........KK..",
    ".KKKKKKKKKKKKKK.",
    "KccccccccccccccK",
    "KcKKKcccccKOOKcK",
    "KcKWKcccccKOOKcK",
    "KddddKKKKKKddddK",
    "KdddKLLLLLLKdddK",
    "KdddKLOOOOLKdddK",
    "KdddKLOWOOLKdddK",
    "KdddKLLLLLLKdddK",
    "KccccKKKKKKccccK",
    ".KKKKKKKKKKKKKK.",
    "................",
]
def icon_sprite(name, rows, pal):
    c = Canvas(16, 16); c.sprite(0, 0, rows, pal); c.save(name); return c
icon_sprite('ic_slr.png', SLR, CAMPAL)
FILM_ROLL = [  # 35mm film canister with the leader pulled out
    "................",
    "....KKK.........",
    "...KKKKKK.......",
    "..KyyyyyyK......",
    "..KyyWyyyKKKKKK.",
    "..KrrrrrrKbbbbbK",
    "..KrrrrrrKbobobK",
    "..KrWrrrrKbbbbbK",
    "..KrrrrrrKbobobK",
    "..KrrrrrrKbbbbbK",
    "..KyyyyyyKKKKKK.",
    "..KyyyyyyK......",
    "...KKKKKK.......",
    "....KKK.........",
    "................",
    "................",
]
icon_sprite('ic_film.png', FILM_ROLL, {'K': K, 'y': C('#f2c14e'), 'W': C('#fff3b0'), 'r': C('#d1495b'),
                                      'b': C('#5e3e28'), 'o': C('#c58f57')})
icon_sprite('ic_rf.png', RF, CAMPAL)
COMPACT = [  # point-and-shoot film compact: pop-up flash, viewfinder, small zoom lens
    "................",
    "................",
    "..KKKKK.........",
    "..KWWWK....KK...",
    ".KKKKKKKKKKrrKK.",
    "KssssssssssssssK",
    "KsKKKsssKKKKssbK",
    "KsKOKssKddddKsbK",
    "KsKKKsKdLLLLdKbK",
    "KssssKdLOhOOLdKK",
    "KssssKdLOOOOLdKK",
    "KssssKdLLLLLLdKK",
    "KssssssKddddKssK",
    ".KKKKKKKKKKKKKK.",
    "................",
    "................",
]
icon_sprite('ic_compact.png', COMPACT, {'K': K, 's': C('#c9ced6'), 'b': C('#8a8f99'), 'W': C('#fff3b0'),
                                       'O': C('#7fb3d8'), 'L': C('#5c6b7a'), 'd': C('#2b2b35'), 'r': C('#d1495b'), 'h': C('#e9f6fa')})

l50 = Canvas(16, 16)
l50.circle(8, 8, 7, K); l50.circle(8, 8, 6, C('#2b2b35'))
for a_ in range(0, 16, 2):
    pass
l50.circle(8, 8, 5, C('#5c6b7a')); l50.circle(8, 8, 4, K); l50.circle(8, 8, 3, C('#3d6fb0'))
l50.r(6, 5, 2, 2, C('#cfe7ef')); l50.p(9, 10, C('#7fb3d8'))
for (x, y) in [(8, 1), (14, 8), (8, 14), (2, 8)]:
    l50.p(x, y, C('#8a8f99'))
l50.save('ic_lens50.png')

tele = Canvas(16, 16)
tele.box(0, 5, 3, 6, C('#2b2b35'))
tele.box(2, 4, 10, 8, C('#e8e4da')); tele.r(3, 5, 8, 1, C('#ffffff'))
tele.r(9, 5, 1, 6, C('#d1495b'))
tele.box(11, 3, 5, 10, C('#2b2b35')); tele.r(12, 4, 3, 1, C('#5c6b7a'))
tele.r(5, 8, 3, 1, C('#b8b2a2'))
tele.save('ic_tele.png')

fl = Canvas(16, 16)
fl.box(3, 1, 10, 6, C('#2b2b35')); fl.r(4, 2, 8, 4, C('#fff3b0')); fl.r(4, 2, 8, 1, C('#ffffff'))
fl.box(5, 6, 6, 7, C('#2b2b35')); fl.r(6, 8, 2, 1, C('#66a182')); fl.r(8, 10, 2, 1, C('#d1495b'))
fl.box(3, 12, 10, 3, C('#8a8f99'))
fl.save('ic_flash.png')

tlr = Canvas(16, 16)
tlr.box(3, 0, 10, 16, C('#2b2b35')); tlr.r(4, 1, 8, 1, C('#c9ced6')); tlr.r(4, 14, 8, 1, C('#c9ced6'))
for cy in (5, 11):
    tlr.circle(8, cy, 3, K); tlr.circle(8, cy, 2, C('#5c6b7a')); tlr.p(8, cy, C('#3d6fb0')); tlr.p(7, cy - 1, C('#cfe7ef'))
tlr.save('ic_tlr.png')
print('ok', sorted(os.listdir(OUT)))


# ---------- staff looks: 12 x 13, the part visible above a desk ----------
LOOKS = [
    # hair, hair shade, shirt, shirt shade, skin, skin shade, long hair?
    ('#2b2118', '#1b1410', '#3d7ea6', '#2d5f80', '#f5cba7', '#dba27d', False),
    ('#8b5a2b', '#6b4423', '#d1495b', '#a8364a', '#f5cba7', '#dba27d', True),
    ('#e0b84a', '#b8902e', '#66a182', '#4a7d62', '#e8b583', '#c68f5e', False),
    ('#2b2118', '#1b1410', '#7b5ea7', '#5a427f', '#c68642', '#a36a2f', True),
    ('#8b5a2b', '#6b4423', '#fff6e6', '#d8cdb5', '#f5cba7', '#dba27d', False),
    ('#b9bec7', '#8f949c', '#3b6b51', '#2a4d3a', '#e8b583', '#c68f5e', False),
    ('#d1495b', '#a8364a', '#f2c14e', '#c9952b', '#f5cba7', '#dba27d', True),
    ('#1b1420', '#0d0a10', '#2e3d5f', '#1f2a44', '#a36a2f', '#7d4f22', True),
]
for n, (h, hs, sh, shs, sk, sks, long_) in enumerate(LOOKS):
    c = Canvas(12, 13)
    c.sprite(0, 0, (SEAT_LONG if long_ else SEAT_SHORT)[:13], person_pal(h, hs, sh, shs, sk, sks))
    c.save(f'staff{n}.png')

# ---------- more product icons 16 x 16 ----------
zoom = Canvas(16, 16)
zoom.box(0, 5, 3, 6, C('#2b2b35'))
zoom.box(2, 4, 7, 8, C('#2b2b35')); zoom.r(3, 5, 5, 1, C('#5c6b7a'))
for gx in range(3, 8, 2):
    zoom.r(gx, 6, 1, 5, C('#5c6b7a'))
zoom.box(8, 3, 6, 10, C('#2b2b35')); zoom.r(9, 4, 4, 1, C('#5c6b7a'))
zoom.r(9, 8, 4, 1, C('#d1495b'))
zoom.box(13, 2, 3, 12, C('#2b2b35')); zoom.r(14, 3, 1, 10, C('#3d6fb0'))
zoom.save('ic_zoom.png')

tri = Canvas(16, 16)
tri.box(4, 0, 8, 4, C('#2b2b35')); tri.r(5, 1, 6, 1, C('#5c6b7a'))  # head
tri.box(6, 4, 4, 4, C('#8a8f99'))  # column
for i in range(8):  # three legs spreading out
    tri.p(7 - i * 5 // 7, 8 + i, K)
    tri.p(8, 8 + i, C('#5c6b7a'))
    tri.p(8 + i * 5 // 7, 8 + i, K)
tri.save('ic_tripod.png')

dslr = [
    "................",
    "......KKKK......",
    ".....KddddK.....",
    ".KKKKddddddKKKK.",
    "KdddddddddddddrK",
    "KddddKKKKKKddddK",
    "KdddKLLLLLLKdGGK",
    "KdddKLOOOOLKdGGK",
    "KdddKLOWOOLKdGGK",
    "KdddKLOOOOLKdGGK",
    "KdddKLLLLLLKdGGK",
    "KddddKKKKKKddGGK",
    "KddddddddddddddK",
    ".KKKKKKKKKKKKKK.",
    "................",
    "................",
]
c = Canvas(16, 16); c.sprite(0, 0, dslr, {**CAMPAL, 'd': C('#2b2b35'), 'G': C('#5c6b7a')}); c.save('ic_dslr.png')

mirrorless = [
    "................",
    "................",
    "................",
    "...KKK..........",
    ".KKcccKKKKKKKKK.",
    "KccccccccccccrcK",
    "KddddKKKKKKddddK",
    "KdddKLLLLLLKdddK",
    "KdddKLOOOOLKdddK",
    "KdddKLOWOOLKdddK",
    "KdddKLOOOOLKdddK",
    "KdddKLLLLLLKdddK",
    "KddddKKKKKKddddK",
    ".KKKKKKKKKKKKKK.",
    "................",
    "................",
]
c = Canvas(16, 16); c.sprite(0, 0, mirrorless, CAMPAL); c.save('ic_mirrorless.png')

digi = Canvas(16, 16)
digi.box(1, 3, 14, 10, C('#c9ced6'))
digi.r(2, 4, 12, 1, C('#e6e9ee'))
digi.box(3, 5, 7, 6, C('#2b2b35')); digi.r(4, 6, 5, 4, C('#7fb3d8')); digi.r(4, 6, 2, 1, C('#cfe7ef'))
digi.r(11, 6, 2, 1, C('#d1495b')); digi.r(11, 8, 2, 2, C('#5c6b7a'))
digi.r(11, 2, 3, 1, K)
digi.save('ic_digicompact.png')
print('extra ok')
