"""Isometric offices drawn pixel by pixel (1 art pixel = 1 board pixel), with their layout data.

Run from the project folder:  python tools/draw_office.py
Writes, for each office (0 small, 1 modern, 2 luxury):
  assets/images/office<n>.png          background: sky, city, building, walls, floor, chairs, wall decor
  assets/images/office<n>_desk.png     one staff desk (drawn in depth order with the people)
  assets/images/office<n>_ceo.png      the owner's desk
  assets/images/deco_<id>.png          shop decorations (same sprite in every office)
  lib/office_layouts.dart              GENERATED: seats, desk/decor spots, walking routes, door, CEO spot
  tools/office_preview.png             all three offices with sample people (not used by the game)

The room is a 2:1 isometric box. Floor coordinates (u, v) in pixels: u runs to the screen's
lower right, v to the lower left, z is height. screen x = OX + u - v, y = OY + (u + v) / 2 - z.
The two back walls stand on v = 0 (right wall) and u = 0 (left wall); the front is cut away.
"""
import math
import os
import random

from PIL import Image, ImageDraw

W, H = 1000, 1300        # world picture: the office building in its city block (1 art px = 1 board px)
OX, OY = 440, 470        # screen position of the room's back corner (u = v = 0)
GROUND = 102             # the street is this far below the office floor (slab + two storeys)
SCALE = 1.25             # the world is designed at 1.25x: 312 art px across the screen, like Game Dev Story
PX = 1                   # every picture is saved with pixels PX times bigger (1 = full detail, the 32-bit look; 2 = 8-bit)
CHAR = 2                 # characters (12 x 18) are drawn this many world px per character pixel (smoothed 2x, Scale2x)
VIEW_W, VIEW_H = 312, 488  # the office screen's window onto the world, in art pixels
U, V = 416, 376          # room size on the floor
LOBBY_V = 314            # past this v the floor is the stone-tiled reception area
WALL = 84                # wall height
DOOR_U = 140             # door in the right wall (v = 0), centre
DESK_DU, DESK_DV, DESK_H = 36, 20, 13


def C(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def dark(c, f=0.78):
    return (int(c[0] * f), int(c[1] * f), int(c[2] * f), 255)


def light(c, f=0.25):
    return mix(c, (255, 255, 255, 255), f)


K = C('#1a1622')  # outline


def P(u, v, z=0):
    return (OX + u - v, OY + (u + v) / 2 - z)


def chunky(img, left=0, top=0):
    """8-bit look: lower the resolution by PX (each target pixel covers PX x PX source pixels, 1 or 2 per
    side when PX is not whole) keeping dark outlines. Returns (small image, left / PX, top / PX)."""
    w2, h2 = math.ceil(img.width / PX), math.ceil(img.height / PX)
    src = img.load()
    out = Image.new('RGBA', (w2, h2), (0, 0, 0, 0))
    dst = out.load()
    def span(b, n):
        return range(math.ceil(b * PX - 1e-9), min(n, math.ceil((b + 1) * PX - 1e-9)))
    lum = lambda c: c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11
    for by in range(h2):
        ys = span(by, img.height)
        for bx in range(w2):
            block = [src[i, j] for j in ys for i in span(bx, img.width)]
            solid = [c for c in block if c[3] >= 128]
            if not solid:
                continue
            counts = {}
            for c in solid:
                counts[c] = counts.get(c, 0) + 1
            mode = max(counts, key=lambda c: (counts[c], -lum(c)))
            darkest = min(solid, key=lum)
            if lum(darkest) < 70 and lum(darkest) < lum(mode) * 0.6:
                dst[bx, by] = darkest  # keep the outline
            elif len(solid) * 2 >= len(block):
                dst[bx, by] = mode
    return out, left / PX, top / PX


def Pi(u, v, z=0):
    x, y = P(u, v, z)
    return (int(round(x)), int(round(y)))


class Canvas:
    def __init__(self, w=W, h=H):
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.px = self.im.load()
        self.w, self.h = w, h

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h and c is not None:
            if len(c) == 4 and c[3] < 255:
                if c[3] == 0:
                    return
                b = self.px[x, y]
                t = c[3] / 255
                c = (int(b[0] + (c[0] - b[0]) * t), int(b[1] + (c[1] - b[1]) * t), int(b[2] + (c[2] - b[2]) * t), 255)
            self.px[x, y] = c

    def rect(self, x, y, w, h, c):
        for j in range(int(y), int(y + h)):
            for i in range(int(x), int(x + w)):
                self.put(i, j, c)

    def poly(self, pts, fill, outline=None):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=fill, outline=outline)

    # ---- textured planes: fn gets plane coordinates and returns a colour (or None) ----

    def floor(self, u0, v0, u1, v1, fn, z=0):
        xs = [P(u, v, z)[0] for u in (u0, u1) for v in (v0, v1)]
        ys = [P(u, v, z)[1] for u in (u0, u1) for v in (v0, v1)]
        for y in range(max(0, int(min(ys)) - 1), min(self.h, int(max(ys)) + 2)):
            for x in range(max(0, int(min(xs)) - 1), min(self.w, int(max(xs)) + 2)):
                a = x - OX
                b = 2 * (y + z - OY)
                u = (a + b) / 2
                v = (b - a) / 2
                if u0 <= u < u1 and v0 <= v < v1:
                    self.put(x, y, fn(u, v))

    def wall_v(self, c, u0, u1, z0, z1, fn):
        """Plane v = c (faces the lower left), coordinates (u, z)."""
        for x in range(max(0, int(OX + u0 - c) - 1), min(self.w, int(OX + u1 - c) + 1)):
            u = x - OX + c
            if not (u0 <= u < u1):
                continue
            base = OY + (u + c) / 2
            for y in range(max(0, int(base - z1) - 1), min(self.h, int(base - z0) + 2)):
                z = base - y
                if z0 <= z < z1:
                    self.put(x, y, fn(u, z))

    def wall_u(self, c, v0, v1, z0, z1, fn):
        """Plane u = c (faces the lower right), coordinates (v, z)."""
        for x in range(max(0, int(OX + c - v1) - 1), min(self.w, int(OX + c - v0) + 2)):
            v = OX + c - x
            if not (v0 < v <= v1):
                continue
            base = OY + (c + v) / 2
            for y in range(max(0, int(base - z1) - 1), min(self.h, int(base - z0) + 2)):
                z = base - y
                if z0 <= z < z1:
                    self.put(x, y, fn(v, z))

    def box(self, u, v, z, du, dv, dz, top, left, right, outline=K, top_fn=None, left_fn=None, right_fn=None):
        """Solid block. left = face at v + dv (lower left), right = face at u + du (lower right)."""
        u1, v1, z1 = u + du, v + dv, z + dz
        self.wall_v(v1, u, u1, z, z1, left_fn or (lambda a, b: left))
        self.wall_u(u1, v, v1, z, z1, right_fn or (lambda a, b: right))
        if top is not None or top_fn is not None:
            self.floor(u, v, u1, v1, top_fn or (lambda a, b: top), z=z1)
        if top is None:
            top = left
        if outline:
            pts = [P(u, v, z1), P(u1, v, z1), P(u1, v, z), P(u1, v1, z), P(u, v1, z), P(u, v1, z1)]
            self.d.line([(round(x), round(y)) for x, y in pts + [pts[0]]], fill=outline)
            self.d.line([Pi(u1, v1, z1), Pi(u1, v, z1)], fill=dark(top, 0.85))
            self.d.line([Pi(u1, v1, z1), Pi(u, v1, z1)], fill=dark(top, 0.85))
            self.d.line([Pi(u1, v1, z1), Pi(u1, v1, z)], fill=dark(right, 0.8))

    def paste(self, img, x, y):
        self.im.alpha_composite(img, (int(x), int(y)))


def noise(a, b, seed=0):
    n = (int(a) * 374761393 + int(b) * 668265263 + seed * 2246822519) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return (n & 0xffff) / 65535


# ---------------------------------------------------------------------------
# Office themes (our own colours)

THEMES = [
    dict(  # 0: small office in a shophouse: terracotta tiles, mint walls
        name='small',
        sky_top=C('#8fa7d9'), sky_bottom=C('#f7c9b6'), city=C('#9d8fc4'), city2=C('#b5a6d6'), city_win=C('#fde7a8'),
        facade=C('#e3d6c1'), facade_d=C('#c9b99f'), facade_line=C('#b5a487'), trim=C('#3f7c85'), glass=C('#a7d3d6'),
        wall=C('#cfe3d2'), wall_d=C('#b6cfbb'), wainscot=C('#7aa38e'), wainscot_d=C('#5f8873'), wall_top=C('#f3efe4'),
        floor_a=C('#cf8562'), floor_b=C('#c27556'), floor_line=C('#a9604a'),
        desk_top=C('#e6cfa3'), desk_left=C('#c8a477'), desk_right=C('#b08d63'),
        chair=C('#3f6f88'), chair_d=C('#2d5167'),
        ceo_top=C('#8a5a3c'), ceo_left=C('#6e4530'), ceo_right=C('#5c3926'), ceo_chair=C('#8f2f3b'),
        rug=C('#e9c46a'), rug_d=C('#d9a441'),
    ),
    dict(  # 1: modern: oak herringbone, white walls with a navy feature wall
        name='modern',
        sky_top=C('#6f9bd1'), sky_bottom=C('#f3d3b8'), city=C('#8b8fc0'), city2=C('#a3a7d2'), city_win=C('#fff0b8'),
        facade=C('#d6dbe0'), facade_d=C('#b9c0c8'), facade_line=C('#a3abb5'), trim=C('#2e3d5f'), glass=C('#9cc7e0'),
        wall=C('#eceef0'), wall_d=C('#d8dce1'), wainscot=C('#2e3d5f'), wainscot_d=C('#22304d'), wall_top=C('#ffffff'),
        floor_a=C('#ddbb8b'), floor_b=C('#d1aa76'), floor_line=C('#b88f5d'),
        desk_top=C('#f4f4f2'), desk_left=C('#c9cdd2'), desk_right=C('#b3b8bf'),
        chair=C('#e07a5f'), chair_d=C('#b85c44'),
        ceo_top=C('#3b4252'), ceo_left=C('#2b313d'), ceo_right=C('#222731'), ceo_chair=C('#1d1f25'),
        rug=C('#81b29a'), rug_d=C('#5e917a'),
    ),
    dict(  # 2: luxury: deep green walls with gold trim, navy carpet with a gold pattern
        name='luxury',
        sky_top=C('#3c4a8a'), sky_bottom=C('#f2a477'), city=C('#5d5a93'), city2=C('#7a72a8'), city_win=C('#ffd77a'),
        facade=C('#2f3b52'), facade_d=C('#243045'), facade_line=C('#3d4b66'), trim=C('#d8b25a'), glass=C('#f2c48a'),
        wall=C('#2f5a4c'), wall_d=C('#264b3f'), wainscot=C('#5a3a2a'), wainscot_d=C('#462c20'), wall_top=C('#d8b25a'),
        floor_a=C('#25345a'), floor_b=C('#22304f'), floor_line=C('#c9a24d'),
        desk_top=C('#6b3f2a'), desk_left=C('#55311f'), desk_right=C('#462818'),
        chair=C('#7d1f2c'), chair_d=C('#5c1520'),
        ceo_top=C('#e8e2d0'), ceo_left=C('#c8a24b'), ceo_right=C('#a8862f'), ceo_chair=C('#7d1f2c'),
        rug=C('#8c1c2b'), rug_d=C('#6d1421'),
    ),
]


# ---------------------------------------------------------------------------
# Sky, city and the building around the room


def sky_and_city(c, t, seed):
    top_y = 0
    for y in range(H):
        col = mix(t['sky_top'], t['sky_bottom'], min(1, y / 260))
        for x in range(W):
            # gentle dithering between bands
            if (x + y) % 2 == 0 and noise(x // 3, y // 3, 7) > 0.85:
                col2 = mix(t['sky_top'], t['sky_bottom'], min(1, (y + 6) / 260))
                c.px[x, y] = col2
            else:
                c.px[x, y] = col
    rnd = random.Random(seed)
    # clouds: soft pixel puffs
    for _ in range(6):
        cx, cy = rnd.randrange(0, W), rnd.randrange(14, 120)
        for k in range(5):
            ox, oy, r = cx + rnd.randrange(-18, 18), cy + rnd.randrange(-4, 4), rnd.randrange(6, 12)
            for y in range(oy - r, oy + r):
                for x in range(ox - r * 2, ox + r * 2):
                    if ((x - ox) / 2) ** 2 + (y - oy) ** 2 <= r * r:
                        c.put(x, y, C('#ffffff', 150 if y > oy else 200))
    # two rows of city blocks
    for layer, col, base in ((0, t['city2'], 150), (1, t['city'], 175)):
        x = -10
        while x < W:
            bw = rnd.randrange(14, 34)
            bh = rnd.randrange(30, 90) + layer * 10
            c.rect(x, base - bh, bw, H, col)
            if rnd.random() < 0.3:  # antenna / water tank
                c.rect(x + bw // 2, base - bh - 8, 1, 8, col)
            for wy in range(base - bh + 4, base + 40, 6):
                for wx in range(x + 3, x + bw - 3, 5):
                    if noise(wx, wy, layer + seed) > 0.55:
                        c.rect(wx, wy, 2, 3, mix(col, t['city_win'], 0.7 if layer else 0.45))
            x += bw + rnd.randrange(0, 4)


def building(c, t):
    """The two storeys under the office (front faces): offices upstairs, a shop front at street level."""
    slab = 10
    below = GROUND
    shop = below - 46  # street level storey starts this far down

    def window(a, zz, period, w0, w1):
        wa, wz = a % period, zz % 46
        if w0 <= wa < w1 and 12 <= wz < 38:
            if wa in (w0, w1 - 1) or wz in (12, 37) or wa == (w0 + w1) // 2:
                return t['trim']
            g = t['glass']
            if (wa + (wz - 12)) % 17 < 3:
                return light(g, 0.45)
            return g if wz > 18 else dark(g, 0.85)
        return None

    def storefront(a, zz, base, door_at=None):
        lz = zz - shop  # 0 at the top of the street storey
        if lz < 6:
            return t['trim'] if lz < 5 else K  # awning band
        if lz < 9:
            return light(t['trim'], 0.3) if int(a) % 6 < 3 else t['trim']  # striped awning
        if door_at is not None and abs(a - door_at) < 14 and lz >= 14:
            if abs(a - door_at) >= 13 or lz == 14:
                return K
            if abs(a - door_at) < 0.6:
                return K
            return light(t['glass'], 0.25) if (a + lz) % 11 > 2 else light(t['glass'], 0.6)
        if 14 <= lz < 40 and int(a) % 40 > 3:
            return t['glass'] if (a + lz) % 19 > 2 else light(t['glass'], 0.5)
        return base

    def facade_right(v, z):
        col = t['facade_d']
        if z > -slab:
            return dark(t['facade_d'], 0.85) if z > -2 else t['facade_line']
        zz = -z - slab
        if zz >= shop - slab:
            return storefront(v, zz + slab, col)
        if zz % 46 < 2:
            return t['facade_line']
        return window(v, zz, 44, 8, 36) or (col if (int(v) // 2 + int(zz)) % 9 else dark(col, 0.96))

    def facade_left(u, z):
        col = t['facade']
        if z > -slab:
            return t['facade_line'] if z <= -2 else light(t['facade'], 0.2)
        zz = -z - slab
        if zz >= shop - slab:
            return storefront(u, zz + slab, col, door_at=U / 2)
        if zz % 46 < 2:
            return t['facade_line']
        return window(u, zz, 52, 10, 44) or (col if (int(u) // 2 + int(zz)) % 11 else dark(col, 0.97))

    c.wall_u(U, 0, V, -below, 0, facade_right)
    c.wall_v(V, 0, U, -below, 0, facade_left)
    c.d.line([Pi(U, V, 0), Pi(U, V, -below)], fill=dark(t['facade_d'], 0.7))


# ---------------------------------------------------------------------------
# The city block around the building (at street level, z = -GROUND)

G = -GROUND
ROADS_V = []  # roads running along u (between these v), set by set_office()
ROADS_U = []  # roads running along v (between these u)


# Each office is a bigger room: (U, V, LOBBY_V, DOOR_U). The lobby is the stone-tiled front strip.
ROOMS = [
    (250, 250, 200, 110),   # small: one island
    (330, 300, 250, 130),   # modern
    (416, 376, 314, 140),   # luxury
]


def set_office(office):
    """Room size and the roads around the building for one office."""
    global U, V, LOBBY_V, DOOR_U, ROADS_V, ROADS_U
    U, V, LOBBY_V, DOOR_U = ROOMS[office]
    ROADS_V = [(V + 44, V + 104), (-420, -360)]
    ROADS_U = [(U + 44, U + 104), (-440, -380)]
WALK = 22  # sidewalk width beside each road
LOT = 22   # paved plaza around our building

GRASS_A, GRASS_B = C('#7cbf5a'), C('#6fb24f')
ASPHALT, ASPHALT_D = C('#6d7078'), C('#60636b')
WALK_A, WALK_B = C('#d9b48f'), C('#cfa57f')
PLAZA_A, PLAZA_B = C('#d6d3cc'), C('#cbc7bf')


def zone(u, v):
    """What the ground is at (u, v): 'road', 'walk', 'lot' or 'grass'."""
    for a, b in ROADS_V:
        if a <= v < b:
            return 'road'
    for a, b in ROADS_U:
        if a <= u < b:
            return 'road'
    for a, b in ROADS_V:
        if a - WALK <= v < a or b <= v < b + WALK:
            return 'walk'
    for a, b in ROADS_U:
        if a - WALK <= u < a or b <= u < b + WALK:
            return 'walk'
    if -LOT <= u < U + LOT and -LOT <= v < V + LOT:
        return 'lot'
    return 'grass'


def ground(c):
    def fn(u, v):
        z = zone(u, v)
        if z == 'road':
            in_v = [ab for ab in ROADS_V if ab[0] <= v < ab[1]]
            in_u = [ab for ab in ROADS_U if ab[0] <= u < ab[1]]
            if in_v and in_u:
                # crossing: zebra stripes at the edges
                (a, b), (p, q) = in_v[0], in_u[0]
                if (v - a < 12 or b - v < 12) and int(u) % 8 < 4:
                    return C('#f4f4f2')
                if (u - p < 12 or q - u < 12) and int(v) % 8 < 4:
                    return C('#f4f4f2')
                return ASPHALT
            if in_v:
                a, b = in_v[0]
                mid = (a + b) / 2
                if abs(v - mid) < 1.2 and int(u) % 24 < 12:
                    return C('#f2c14e')
                if v - a < 1 or b - v < 1.5:
                    return C('#a8aab0')
            if in_u:
                a, b = in_u[0]
                mid = (a + b) / 2
                if abs(u - mid) < 1.2 and int(v) % 24 < 12:
                    return C('#f2c14e')
                if u - a < 1 or b - u < 1.5:
                    return C('#a8aab0')
            return ASPHALT if noise(int(u) // 2, int(v) // 2, 5) > 0.15 else ASPHALT_D
        if z == 'walk':
            if int(u) % 10 == 0 or int(v) % 10 == 0:
                return dark(WALK_A, 0.88)
            return WALK_A if (int(u) // 10 + int(v) // 10) % 2 else WALK_B
        if z == 'lot':
            if int(u) % 16 == 0 or int(v) % 16 == 0:
                return dark(PLAZA_A, 0.9)
            return PLAZA_A if (int(u) // 16 + int(v) // 16) % 2 else PLAZA_B
        n = noise(int(u) // 3, int(v) // 3, 9)
        if n > 0.93:
            return C('#9bd36f')  # little flowers / light tufts
        return GRASS_A if n > 0.45 else GRASS_B

    c.floor(-2000, -2000, 3000, 3000, fn, z=G)


def tree(c, u, v, kind, rnd):
    """A tree standing at ground point (u, v)."""
    x, y = Pi(u, v, G)
    c.floor(u - 4, v - 4, u + 6, v + 6, lambda a, b: (20, 40, 20, 70), z=G)  # shadow
    c.rect(x - 1, y - 6, 3, 6, C('#6b4a35'))
    c.put(x + 1, y - 6, C('#4a2c1d'))
    greens = [C('#3f8f4a'), C('#57a85a'), C('#2f7040'), C('#79c46a')]
    if kind == 0:  # cone (like a cypress)
        h = rnd.randrange(16, 24)
        for j in range(h):
            half = int((j + 2) * 6 / h) + 1
            yy = y - 5 - h + j
            for i in range(-half, half + 1):
                col = greens[0]
                if i < -half // 2:
                    col = greens[3] if (i + j) % 3 else greens[1]
                elif i > half // 2:
                    col = greens[2]
                elif (i * 3 + j) % 5 == 0:
                    col = greens[1]
                if abs(i) == half:
                    col = dark(greens[2], 0.75)
                c.put(x + i, yy, col)
        c.put(x, y - 6 - h, dark(greens[2], 0.75))
    else:  # round
        r = rnd.randrange(6, 9)
        cy = y - 5 - r
        for yy in range(cy - r, cy + r + 1):
            for xx in range(x - r - 1, x + r + 2):
                d = ((xx - x) / 1.1) ** 2 + (yy - cy) ** 2
                if d > r * r:
                    continue
                col = greens[0]
                if d > (r - 1) ** 2:
                    col = dark(greens[2], 0.75)
                elif xx - x + yy - cy < -r * 0.6:
                    col = greens[3]
                elif xx - x + yy - cy > r * 0.6:
                    col = greens[2]
                elif noise(xx, yy, 3) > 0.7:
                    col = greens[1]
                c.put(xx, yy, col)


def lamp(c, u, v):
    x, y = Pi(u, v, G)
    c.rect(x, y - 22, 1, 22, C('#3c3f48'))
    c.rect(x - 3, y - 24, 6, 2, C('#3c3f48'))
    c.rect(x - 2, y - 22, 4, 1, C('#fde7a8'))
    c.rect(x - 1, y, 3, 1, C('#2a2c33'))


def car(c, u, v, col, along_u=True):
    du, dv = (22, 11) if along_u else (11, 22)
    c.floor(u + 1, v + 1, u + du + 2, v + dv + 2, lambda a, b: (20, 20, 30, 80), z=G)
    c.box(u, v, G + 1, du, dv, 6, light(col, 0.15), col, dark(col, 0.8))
    if along_u:
        c.box(u + 5, v + 1, G + 7, 11, dv - 2, 4, C('#bfe3f0'), C('#9fd3f0'), C('#7cb9d8'))
    else:
        c.box(u + 1, v + 5, G + 7, du - 2, 11, 4, C('#bfe3f0'), C('#9fd3f0'), C('#7cb9d8'))


def neighbor(c, u, v, du, dv, floors, wall, roof, kind=0):
    """A neighbouring building: box with windows and a flat roof with a parapet."""
    h = floors * 30
    def wall_fn(a, z, base=wall):
        lz = z - G
        if lz < 2:
            return dark(base, 0.7)
        fz = (lz - 2) % 30
        if kind == 1 and lz < 30:  # shop front on the ground floor
            if lz > 24:
                return C('#e07a5f') if int(a) % 6 < 3 else C('#f4f4f2')
            if 4 <= lz < 22 and int(a) % 18 > 2:
                return C('#bfe3f0')
            return base
        if 10 <= fz < 24 and int(a) % 14 in range(3, 11):
            return C('#bfe3f0') if (int(a) + int(fz)) % 9 else C('#e9f6fa')
        return base
    c.floor(u + 2, v + 2, u + du + 6, v + dv + 6, lambda a, b: (20, 20, 30, 60), z=G)
    c.box(u, v, G, du, dv, h, roof, wall, dark(wall, 0.82),
          left_fn=lambda a, z: wall_fn(a, z), right_fn=lambda a, z: wall_fn(a, z, dark(wall, 0.82)))
    c.box(u + 3, v + 3, G + h, du - 6, dv - 6, 0.5, dark(roof, 0.92), roof, roof, outline=None)
    if kind == 2:  # water tank on the roof
        c.box(u + du // 2, v + dv // 2 - 4, G + h, 8, 8, 9, C('#6fa3c9'), C('#3d6fb0'), C('#2d5a90'))


def city(office):
    """Objects around the building, each (depth, draw function)."""
    rnd = random.Random(42)
    items = []
    taken = []  # floor rectangles with something on them

    def free(u, v, pad=6):
        if zone(u, v) != 'grass':
            return False
        for (a, b, c2, d) in taken:
            if a - pad <= u < c2 + pad and b - pad <= v < d + pad:
                return False
        return True

    blocks = [
        # (u, v, du, dv, floors, wall, roof, kind)
        (40, V + 150, 90, 60, 2, C('#e8d8b8'), C('#a8562e'), 1),     # the camera shop across the road
        (160, V + 150, 70, 70, 3, C('#c9d6df'), C('#8a8f99'), 2),
        (U + 150, 30, 70, 90, 3, C('#e3c9a8'), C('#7a5a3a'), 0),
        (U + 150, 160, 60, 60, 1, C('#f1e3c4'), C('#c86f4a'), 1),
        (-200, -200, 110, 70, 4, C('#d6dbe0'), C('#6d7078'), 2),
        (40, -260, 90, 60, 2, C('#f1e3c4'), C('#5e917a'), 0),
        (-260, 120, 70, 100, 2, C('#e8d8b8'), C('#a8562e'), 0),
        (U + 150, -250, 90, 80, 5, C('#c9d6df'), C('#3c4252'), 2),
    ]
    for (u, v, du, dv, fl, wall, roof, kind) in blocks:
        taken.append((u, v, u + du, v + dv))
        items.append((u + du + v + dv, lambda c, a=(u, v, du, dv, fl, wall, roof, kind): neighbor(c, *a)))
    # trees in the grass, on a jittered grid
    for gu in range(-1300, 1500, 26):
        for gv in range(-1300, 1500, 26):
            u, v = gu + rnd.randrange(-9, 10), gv + rnd.randrange(-9, 10)
            if rnd.random() < 0.18 or not free(u, v):
                continue
            kind = 0 if noise(gu // 120, gv // 120, 4) > 0.45 else 1
            items.append((u + v, lambda c, u=u, v=v, k=kind, s=rnd.randrange(1 << 30): tree(c, u, v, k, random.Random(s))))
    # street lamps along the sidewalks, parked cars
    for a, b in ROADS_V:
        for u in range(-1300, 1500, 72):
            if zone(u, a - 6) == 'walk':
                items.append((u + a - 6, lambda c, u=u, v=a - 6: lamp(c, u, v)))
    for a, b in ROADS_U:
        for v in range(-1300, 1500, 72):
            if zone(b + 6, v) == 'walk':
                items.append((b + 6 + v, lambda c, u=b + 6, v=v: lamp(c, u, v)))
    cars = [(60, V + 50, C('#d1495b'), True), (190, V + 84, C('#3d6fb0'), True), (U + 50, 60, C('#f2c14e'), False),
            (U + 84, -120, C('#f4f4f2'), False), (-300, V + 50, C('#66a182'), True), (U + 50, V + 220, C('#2a2c33'), False)]
    for (u, v, col, al) in cars:
        items.append((u + v + 30, lambda c, u=u, v=v, col=col, al=al: car(c, u, v, col, al)))
    return items


def walls(c, t, office):
    """The two back walls with their top caps, windows on the left wall and the door on the right."""
    th = 6  # wall thickness shown on the top cap

    def deco(a, z):
        if z < 3:
            return K if z < 1 else t['wainscot_d']
        if z < 26:
            if office == 2 and int(a) % 24 in (0, 1):
                return t['wainscot_d']
            if z > 24:
                return light(t['wainscot'], 0.15)
            return t['wainscot'] if int(a + z) % 7 else dark(t['wainscot'], 0.95)
        if 26 <= z < 28:
            return t['wall_top'] if office == 2 else dark(t['wall'], 0.85)
        if office == 2 and z > WALL - 6:
            return t['wall_top']
        if office == 1 and z > WALL - 4:
            return t['wall_d']
        base = t['wall']
        if office == 0 and int(a) % 10 < 1:
            return t['wall_d']  # stripes
        if office == 2 and (int(a) % 12, int(z) % 12) in ((6, 6), (6, 7), (7, 6), (5, 6), (6, 5)):
            return dark(base, 0.88)  # damask dots
        return base

    # left wall (u = 0): faces the lower right
    def left_wall(v, z):
        col = deco(v, z)
        # windows
        for wv0 in (30, 100, 170, 240, 310):
            if wv0 <= v < wv0 + 50 and 34 <= z < WALL - 10:
                lv, lz = v - wv0, z - 34
                h = WALL - 44
                if lv < 2 or lv >= 48 or lz < 2 or lz >= h - 2:
                    return t['trim'] if office != 0 else C('#f3efe4')
                if lv in (24, 25) or lz in (h // 2, h // 2 + 1):
                    return t['trim'] if office != 0 else C('#f3efe4')
                sky = mix(t['sky_bottom'], t['sky_top'], min(1, lz / h))
                if (lv + lz) % 23 < 3:
                    return light(sky, 0.5)
                if lz < 9 and noise(lv // 3, wv0, 3) > 0.4:
                    return mix(sky, t['city'], 0.6)  # city through the glass
                return sky
            if wv0 - 2 <= v < wv0 + 52 and 31 <= z < 34:
                return dark(t['wall_top'], 0.9)  # sill
        return dark(col, 0.92)

    # right wall (v = 0): faces the lower left
    def right_wall(u, z):
        col = deco(u, z)
        d0 = DOOR_U - 15
        if False and d0 <= u < d0 + 30 and z < 60:  # no back door: people use the stairs at the front
            lu = u - d0
            if lu < 2 or lu >= 28 or z >= 58:
                return K if (lu in (0, 29) or z >= 59) else C('#d9d2c5')
            door = C('#6b4a35') if office != 1 else C('#e07a5f')
            if office == 2:
                door = C('#4a2c1d')
            if lu == 14:
                return dark(door, 0.7)
            if (5 <= lu < 12 or 17 <= lu < 24) and (10 <= z < 26 or 32 <= z < 52):
                return light(door, 0.12) if office != 1 else C('#9cc7e0')
            if lu in (11, 18) and 28 <= z < 31:
                return C('#f2c14e')  # handles
            return door
        return col

    c.wall_u(0, 0, V, 0, WALL, left_wall)
    c.wall_v(0, 0, U, 0, WALL, right_wall)
    # caps on top of the walls
    cap = t['wall_top'] if office != 2 else C('#d8b25a')
    c.floor(-th, -th, 0, V, lambda u, v: cap, z=WALL)
    c.floor(0, -th, U, 0, lambda u, v: cap, z=WALL)
    c.d.line([Pi(-th, V, WALL), Pi(-th, -th, WALL), Pi(U, -th, WALL)], fill=K)
    # wall ends at the front
    c.wall_v(V, -th, 0, -10, WALL, lambda u, z: dark(cap, 0.8))
    c.wall_u(U, -th, 0, -10, WALL, lambda v, z: dark(cap, 0.7))
    # skirting line where wall meets floor
    c.d.line([Pi(0, V), Pi(0, 0), Pi(U, 0)], fill=dark(t['wainscot_d'], 0.7))


def floor(c, t, office):
    def fn(u, v):
        if v >= LOBBY_V:  # reception area: big pale stone tiles
            if abs(v - LOBBY_V) < 2:
                return dark(t['floor_line'], 0.9)
            tu, tv = int(u) % 24, int(v - LOBBY_V) % 24
            if tu == 0 or tv == 0:
                return C('#a9a59c')
            return C('#cfcbc2') if (int(u) // 24 + int(v - LOBBY_V) // 24) % 2 else C('#c3bfb6')
        if office == 0:  # terracotta tiles 20 x 20 with grout and a bit of wear
            tu, tv = int(u) % 20, int(v) % 20
            if tu == 0 or tv == 0:
                return t['floor_line']
            base = t['floor_a'] if (int(u) // 20 + int(v) // 20) % 2 else t['floor_b']
            if noise(int(u) // 3, int(v) // 3, 11) > 0.9:
                return dark(base, 0.94)
            if tu == 1 or tv == 1:
                return light(base, 0.1)
            return base
        if office == 1:  # herringbone oak
            a = int(u + v) // 8
            b = int(u - v)
            if a % 2 == 0:
                k = (b + 400) % 32
                if k == 0:
                    return t['floor_line']
            else:
                k = (b + 416) % 32
                if k == 0:
                    return t['floor_line']
            if int(u + v) % 8 == 0:
                return t['floor_line']
            base = t['floor_a'] if (a + (b + 400) // 32) % 3 else t['floor_b']
            if noise(int(u) // 2, int(v) // 6, a) > 0.85:
                return dark(base, 0.95)
            return base
        # luxury carpet with a gold lattice
        cu, cv = int(u) % 24, int(v) % 24
        base = t['floor_a'] if (int(u) // 2 + int(v)) % 5 else t['floor_b']
        if cu in (0, 23) or cv in (0, 23):
            return dark(t['floor_line'], 0.8) if (int(u) + int(v)) % 3 else base
        if abs(cu - 11.5) + abs(cv - 11.5) in (5, 6) or (abs(cu - 11.5) < 1 and abs(cv - 11.5) < 1):
            return t['floor_line']
        return base

    c.floor(0, 0, U, V, fn)
    # front edge of the floor
    c.d.line([Pi(U, 0), Pi(U, V), Pi(0, V)], fill=K)


# ---------------------------------------------------------------------------
# Furniture


def shadow(c, u, v, du, dv, a=70):
    c.floor(u + 1, v + 1, u + du + 3, v + dv + 3, lambda a_, b_: (20, 14, 30, a))


def rug(c, t, u, v, du, dv):
    def fn(a, b):
        e = min(a - u, b - v, u + du - a, v + dv - b)
        if e < 2:
            return t['rug_d']
        if e < 4:
            return light(t['rug'], 0.3)
        if (int(a - u) // 6 + int(b - v) // 6) % 2 == 0 and e > 7:
            return dark(t['rug'], 0.93)
        return t['rug']
    c.floor(u, v, u + du, v + dv, fn)


def chair(c, t, u, v, office):
    """Office chair seen from the front (the person sits on it, facing the viewer)."""
    col, cd = t['chair'], t['chair_d']
    shadow(c, u - 6, v - 6, 12, 12, 50)
    # base and post
    x, y = Pi(u, v)
    c.rect(x - 5, y - 1, 11, 1, K)
    c.rect(x, y - 6, 1, 6, K)
    # seat
    c.box(u - 6, v - 5, 6, 12, 10, 3, light(col, 0.15), col, cd)
    # back rest (behind the person: on the far side)
    c.box(u - 6, v - 7, 9, 12, 2, 14 if office != 2 else 18, light(col, 0.2), col, cd)


DESK_KINDS = ['computer', 'camera', 'lamp']
# which kind of desk each seat gets, by desk index (a mix, like a real office)
DESK_PATTERN = ['computer', 'camera', 'lamp', 'computer', 'lamp', 'camera', 'camera', 'computer']


def desk_sprite(t, office, front=False, kind='computer'):
    """One staff desk as its own image. [front]: the person sits on the near side (+v) with their
    back to us; otherwise they sit on the far side facing us. Desks of an island meet in the middle.
    [kind] decides what is on it: 'computer' (monitor + keyboard), 'camera' (a camera being built,
    a lens, tools and a parts tray) or 'lamp' (desk lamp, blueprints, pen cup).
    Returns (image, (x, y) of the image's top-left relative to the desk's (u, v) corner on screen)."""
    c = Canvas(W, H)
    u, v = 60, 60
    du, dv, h = DESK_DU, DESK_DV, DESK_H
    near = (lambda b, size: v + dv - b - size) if front else (lambda b, size: v + b)  # b from the person's edge
    far = (lambda b, size: v + b) if front else (lambda b, size: v + dv - b - size)   # b from the island's middle
    shadow(c, u, v, du, dv)

    # --- the desk itself, one style per office ---
    if office == 0:
        c.box(u + 1, v + 1, 0, 2, 2, h - 2, None, dark(t['desk_left'], 0.8), dark(t['desk_right'], 0.8), outline=None)
        c.box(u + du - 10, v + 1, 0, 9, dv - 2, h - 2, None, t['desk_left'], t['desk_right'],
              left_fn=lambda a, z: dark(t['desk_left'], 0.85) if int(z) in (4, 8) else t['desk_left'])
        c.box(u + 1, v + dv - 3, 0, 2, 2, h - 2, None, t['desk_left'], t['desk_right'], outline=K)
        c.box(u, v, h - 2, du, dv, 2, t['desk_top'], t['desk_left'], t['desk_right'])
        shell, shell_l, shell_d, glass, logo = C('#e8dcc0'), C('#d6c8a6'), C('#b8a884'), C('#2f7a4c'), C('#d1495b')  # beige CRT
    elif office == 1:
        for (a, b) in ((u + 1, v + 1), (u + du - 3, v + 1), (u + 1, v + dv - 3), (u + du - 3, v + dv - 3)):
            c.box(a, b, 0, 2, 2, h - 2, None, C('#8a8f99'), C('#6e737c'), outline=None)
        c.box(u, v, h - 2, du, dv, 2, t['desk_top'], t['desk_left'], t['desk_right'])
        shell, shell_l, shell_d, glass, logo = C('#d8dce1'), C('#c9cdd2'), C('#9aa1aa'), C('#3d6fb0'), C('#e07a5f')
    else:
        c.box(u, v, 0, du, dv, h, t['desk_top'], t['desk_left'], t['desk_right'],
              left_fn=lambda a, z: (C('#d8b25a') if int(a) % 15 in (0,) or int(z) == h - 3 else
                                    (dark(t['desk_left'], 0.85) if (int(a) % 15 in (2, 13) or int(z) in (3, h - 5)) else t['desk_left'])))
        c.floor(u + 2, v + 2, u + du - 2, v + dv - 2, lambda a, b: C('#3b6b4f'), z=h)
        shell, shell_l, shell_d, glass, logo = C('#2b313d'), C('#222731'), C('#1d1f25'), C('#2f7a4c'), C('#d8b25a')

    def screen(a, z):
        la, lz = a - (u + 4), z - (h + 4)
        if la < 1 or la >= 17 or lz < 1.5 or lz >= 11:
            return K
        if (la + lz) % 9 < 1.5:
            return C('#e9f6fa')
        return glass if int(lz) % 3 else light(glass, 0.25)

    def lamp(lu, lv, shade_col):
        c.box(lu, lv, h, 4, 3, 1, C('#2a2c33'), K, K, outline=None)
        x, y = Pi(lu + 2, lv + 1, h + 1)
        c.rect(x, y - 8, 1, 8, C('#2a2c33'))
        c.rect(x + 1, y - 9, 4, 1, C('#2a2c33'))  # arm
        c.rect(x + 2, y - 11, 6, 3, shade_col)
        c.rect(x + 3, y - 8, 4, 1, C('#fde7a8'))
        c.rect(x + 2, y - 7, 6, 1, C('#fde7a8', 120))  # light

    if kind == 'computer':
        key = C('#e8e2d0') if office != 1 else C('#3c3f48')
        c.box(u + 6, near(2, 4), h, 12, 4, 0.5, key, K, K, outline=None)  # keyboard
        c.box(u + 21, near(3, 2), h, 3, 2, 0.5, key, K, K, outline=None)  # mouse
        mv = far(1, 2)
        c.box(u + 11, mv + (0 if front else -1), h, 2, 2, 4, C('#b3b8bf'), C('#8a8f99'), C('#6e737c'), outline=None)
        if front:  # screen towards us
            c.box(u + 4, mv, h + 4, 18, 2, 12, shell, lambda a, z: None, shell_d, left_fn=screen)
        else:  # back of the monitor towards us
            c.box(u + 4, mv, h + 4, 18, 2, 12, shell, shell_l, shell_d)
            x, y = Pi(u + 13, mv + 2, h + 12)
            c.rect(x - 1, y + 1, 3, 2, logo)
        c.box(u + 26, near(3, 3), h, 3, 3, 4, C('#81b29a'), C('#5e917a'), C('#4c7c66'), outline=None)  # mug
    elif kind == 'camera':
        cv = near(3, 6)  # a camera being put together, lens off
        c.box(u + 8, cv, h, 10, 6, 6, C('#c9ced6'), C('#2a2c33'), C('#1d1f25'),
              left_fn=lambda a, z: C('#c9ced6') if z > h + 4 else C('#2a2c33'))
        x, y = Pi(u + 13, cv + 6, h + 3)
        c.rect(x - 1, y - 1, 3, 3, C('#1d1f25'))
        c.put(x, y, C('#3d6fb0'))
        c.box(u + 20, near(3, 4), h, 4, 4, 5, C('#2a2c33'), C('#3c3f48'), C('#1d1f25'))  # the lens, standing
        x, y = Pi(u + 22, near(3, 4) + 2, h + 5)
        c.put(x, y, C('#9fd3f0'))
        tv = far(2, 6)  # parts tray with screws and springs
        c.box(u + 4, tv, h, 12, 6, 1.5, C('#8a8f99'), C('#6e737c'), C('#5c6068'))
        rnd = random.Random(office * 7 + (1 if front else 0))
        for k in range(6):
            x, y = Pi(u + 5 + rnd.random() * 10, tv + 1 + rnd.random() * 4, h + 2)
            c.put(int(x), int(y), rnd.choice([C('#f2c14e'), C('#e9f6fa'), C('#d1495b')]))
        c.d.line([Pi(u + 22, far(3, 1), h + 1), Pi(u + 30, far(5, 1), h + 1)], fill=C('#d1495b'))  # screwdriver
        c.d.line([Pi(u + 28, far(4, 1), h + 1), Pi(u + 31, far(5, 1), h + 1)], fill=C('#c9ced6'))
    else:  # lamp: blueprints, a desk lamp and a pen cup
        bv = near(2, 10)
        c.box(u + 4, bv, h, 16, 10, 0.5, C('#3d6fb0'), C('#2d5a90'), C('#2d5a90'), outline=None)  # blueprint
        for k in (3, 6):
            c.d.line([Pi(u + 6, bv + k, h + 1), Pi(u + 17, bv + k, h + 1)], fill=C('#bfe3f0'))
        x, y = Pi(u + 11, bv + 5, h + 1)
        c.rect(x - 2, y - 1, 4, 2, C('#e9f6fa'))
        lamp(u + 24, far(2, 3), C('#3f7c85') if office != 2 else C('#2f7a4c'))
        c.box(u + 22, near(3, 3), h, 3, 3, 4, C('#e07a5f'), C('#c86f4a'), C('#a8562e'), outline=None)  # pen cup
        x, y = Pi(u + 23, near(3, 3) + 1, h + 4)
        c.rect(x, y - 3, 1, 3, C('#2a2c33'))
        c.rect(x + 1, y - 2, 1, 2, C('#d1495b'))
    bbox = c.im.getbbox()
    img = c.im.crop(bbox)
    sx, sy = P(u, v)
    return img, (bbox[0] - sx, bbox[1] - sy)


def chair_back_sprite(t, office):
    """Chair seen from behind, for people with their back to us: drawn in front of them.
    Returns (image, offset from the seat point on screen)."""
    c = Canvas(W, H)
    u, v = 60, 60
    col, cd = t['chair'], t['chair_d']
    c.box(u - 6, v - 5, 6, 12, 10, 3, light(col, 0.15), col, cd)
    c.box(u - 6, v + 5, 7, 12, 2, 8 if office != 2 else 10, light(col, 0.2), col, cd,
          left_fn=lambda a, z: dark(col, 0.9) if int(z) % 5 == 0 else col)
    bbox = c.im.getbbox()
    img = c.im.crop(bbox)
    sx, sy = P(u, v)
    return img, (bbox[0] - sx, bbox[1] - sy)


def ceo_sprite(t, office):
    """The owner's big desk (seen from the front; the owner sits behind it)."""
    c = Canvas(W, H)
    u, v = 60, 60
    du, dv, h = 52, 22, 15
    shadow(c, u, v, du, dv, 80)
    c.box(u, v, 0, du, dv, h, t['ceo_top'], t['ceo_left'], t['ceo_right'],
          left_fn=lambda a, z: (dark(t['ceo_left'], 0.85) if (int(a - u) % 13 in (0, 12) or int(z) in (2, h - 3))
                                else (C('#d8b25a') if office == 2 and int(z) == h - 2 else t['ceo_left'])))
    # nameplate, papers, phone, trophy
    c.box(u + 18, v + dv - 4, h, 14, 2, 3, C('#d8b25a'), C('#a8862f'), C('#8a6d26'))
    c.box(u + 4, v + 5, h, 10, 8, 0.5, C('#fbf6ea'), C('#d8d0bf'), C('#d8d0bf'), outline=None)
    c.box(u + 38, v + 5, h, 7, 5, 3, C('#2a2c33'), K, K)
    c.box(u + 44, v + 14, h, 3, 3, 6, C('#f2c14e'), C('#c9952b'), C('#a07a22'), outline=None)
    x, y = Pi(u + 45, v + 15, h + 6)
    c.rect(x - 2, y - 4, 5, 4, C('#f2c14e'))
    bbox = c.im.getbbox()
    img = c.im.crop(bbox)
    sx, sy = P(u, v)
    return img, (bbox[0] - sx, bbox[1] - sy)


def plant(c, u, v, big=True, pot=C('#c86f4a')):
    shadow(c, u - 5, v - 5, 10, 10)
    c.box(u - 5, v - 5, 0, 10, 10, 9, light(pot, 0.1), pot, dark(pot, 0.8))
    x, y = Pi(u, v, 9)
    rnd = random.Random(u * 31 + v)
    hgt = 30 if big else 16
    leaves = [C('#3f8f5a'), C('#59a96e'), C('#2f6f46'), C('#7cc28a')]
    for k in range(70 if big else 30):
        a = rnd.random() * math.tau
        r = rnd.random() ** 0.6 * (11 if big else 7)
        lx = x + int(math.cos(a) * r)
        ly = y - 4 - int(rnd.random() * hgt * 0.8) - int(abs(math.sin(a)) * 3)
        col = leaves[rnd.randrange(4)]
        c.rect(lx, ly, 3, 2, col)
        c.put(lx, ly + 2, dark(col, 0.7))


def shelf(c, u, v, du, wood, items_seed=1):
    """Low shelf against the right wall with boxes, books and camera bodies."""
    shadow(c, u, v, du, 10)
    c.box(u, v, 0, du, 10, 22, light(wood, 0.1), wood, dark(wood, 0.8),
          left_fn=lambda a, z: dark(wood, 0.7) if int(z) in (7, 15) else (dark(wood, 0.55) if 1 < int(z) % 8 < 7 and int(a) % 2 else wood))
    rnd = random.Random(items_seed)
    for k in range(du // 6):
        col = rnd.choice([C('#e07a5f'), C('#3d6fb0'), C('#f2c14e'), C('#81b29a'), C('#2a2c33'), C('#c9ced6')])
        hgt = rnd.randrange(3, 7)
        c.box(u + 1 + k * 6, v + 2, 22, 4, 5, hgt, light(col, 0.15), col, dark(col, 0.8))


def bookcase(c, u, v, du, dv):
    """Tall bookcase against the right wall, full of binders and camera boxes."""
    wood = C('#8a5a3c')
    shadow(c, u, v, du, dv)
    rnd = random.Random(u)
    cols = [C('#3d6fb0'), C('#d1495b'), C('#f2c14e'), C('#66a182'), C('#e3a35a'), C('#f4f4f2'), C('#2a2c33')]
    books = {}
    def left(a, z):
        la = int(a - u)
        if z < 3 or int(z) % 11 in (0, 1) or la < 2 or la >= du - 2:
            return dark(wood, 0.85) if int(z) % 11 == 0 else wood
        key = (la // 3, int(z) // 11)
        if key not in books:
            books[key] = rnd.choice(cols) if rnd.random() > 0.15 else None
        col = books[key]
        if col is None or int(z) % 11 > 9 - (key[0] % 3):
            return dark(wood, 0.6)
        return col if la % 3 else dark(col, 0.8)
    c.box(u, v, 0, du, dv, 36, light(wood, 0.1), wood, dark(wood, 0.8), left_fn=left)


def meeting_table(c, t, u, v, du, dv):
    """Small meeting table with four chairs."""
    col, cd = t['chair'], t['chair_d']
    for (a, b) in ((u + 8, v - 9), (u + du - 18, v - 9)):
        c.box(a, b, 0, 10, 8, 7, light(col, 0.15), col, cd)
    shadow(c, u, v, du, dv)
    c.box(u + 3, v + 3, 0, 2, 2, 10, None, C('#6e737c'), C('#5c6068'), outline=None)
    c.box(u + du - 5, v + dv - 5, 0, 2, 2, 10, None, C('#6e737c'), C('#5c6068'), outline=None)
    c.box(u, v, 10, du, dv, 2, t['desk_top'], t['desk_left'], t['desk_right'])
    c.box(u + 8, v + 6, 12, 10, 7, 0.5, C('#fbf6ea'), C('#d8d0bf'), C('#d8d0bf'), outline=None)
    c.box(u + 30, v + 12, 12, 4, 4, 4, C('#81b29a'), C('#5e917a'), C('#4c7c66'), outline=None)
    for (a, b) in ((u + 8, v + dv + 2), (u + du - 18, v + dv + 2)):
        c.box(a, b, 0, 10, 8, 7, light(col, 0.15), col, cd)
        c.box(a, b + 6, 7, 10, 2, 8, light(col, 0.2), col, cd)


def reception(c, t, u, v, du, dv):
    """L-shaped reception counter in the lobby with two screens and a little sign."""
    top, side, side_d = C('#fbfbf7'), C('#e6e8eb'), C('#c9cdd2')
    shadow(c, u, v, du, dv)
    c.box(u, v + dv - 10, 0, du, 10, 16, top, side, side_d,
          left_fn=lambda a, z: t['trim'] if 10 <= z < 12 else side)
    c.box(u + du - 12, v, 0, 12, dv - 10, 16, top, side, side_d)
    for k in (18, 52):
        c.box(u + k, v + dv - 18, 0, 3, 3, 12, None, C('#3c3f48'), C('#2a2c33'), outline=None)
        c.box(u + k - 6, v + dv - 16, 12, 14, 2, 9, C('#3c3f48'), C('#2a2c33'), C('#1d1f25'))
    c.box(u + 34, v + dv - 9, 16, 12, 4, 4, C('#f2c14e'), C('#c9952b'), C('#a07a22'))


def whiteboard(c, u0, z0, w, h):
    def fn(u, z):
        lu, lz = u - u0, z - z0
        if lu < 1 or lu >= w - 1 or lz < 1 or lz >= h - 1:
            return C('#8a8f99')
        if 5 < lz < 7 and 4 < lu < w * 0.6:
            return C('#d1495b')
        if 10 < lz < 11 and 4 < lu < w * 0.8:
            return C('#3d6fb0')
        if 14 < lz < 15 and 4 < lu < w * 0.5:
            return C('#3d6fb0')
        # a little bar chart
        for k, bh in enumerate((6, 9, 5, 12)):
            if w - 22 + k * 4 <= lu < w - 20 + k * 4 and h - 4 - bh <= h - lz < h - 4:
                return C('#66a182')
        return C('#fbfbf7')
    c.wall_v(0.5, u0, u0 + w, z0, z0 + h, fn)


def frame_on_left_wall(c, v0, z0, w, h, fn):
    c.wall_u(0.5, v0, v0 + w, z0, z0 + h, fn)


def photo(c, u0, z0, w, h, kind, on_left=False, frame=C('#2a2c33')):
    def fn(a, z):
        la, lz = a - u0, z - z0
        if la < 1 or la >= w - 1 or lz < 1 or lz >= h - 1:
            return frame
        t = lz / h
        if kind == 0:  # mountain photo
            sky = mix(C('#f7c9b6'), C('#8fa7d9'), t)
            m = abs(la - w / 2) / (w / 2)
            if t < 0.6 - m * 0.4:
                return C('#5f8873') if t > 0.3 - m * 0.2 else C('#3f6f88')
            return sky
        if kind == 1:  # camera poster
            if 0.3 < t < 0.75 and 0.2 < la / w < 0.8:
                if abs(la - w / 2) ** 2 + ((t - 0.5) * h) ** 2 < (h * 0.17) ** 2:
                    return C('#3d6fb0')
                return C('#2a2c33')
            return C('#f2c14e')
        # sunset photo
        return mix(C('#f2a477'), C('#3c4a8a'), t) if not (0.35 < t < 0.45 and la > 2) else C('#ffd77a')
    if on_left:
        c.wall_u(0.5, u0, u0 + w, z0, z0 + h, fn)
    else:
        c.wall_v(0.5, u0, u0 + w, z0, z0 + h, fn)


def clock(c, u0, z0):
    def fn(u, z):
        du, dz = u - u0, z - z0
        r = math.hypot(du, dz)
        if r > 6:
            return None
        if r > 5:
            return K
        if (abs(du) < 0.6 and 0 < dz < 4) or (abs(dz) < 0.6 and 0 < du < 3):
            return K
        return C('#fbfbf7')
    c.wall_v(0.5, u0 - 7, u0 + 7, z0 - 7, z0 + 7, fn)


def water_cooler(c, u, v):
    shadow(c, u - 4, v - 4, 8, 8)
    c.box(u - 4, v - 4, 0, 8, 8, 20, C('#e8eaee'), C('#c9cdd2'), C('#aab0b8'))
    c.box(u - 3, v - 3, 20, 6, 6, 9, C('#bfe3f0'), C('#9fd3f0'), C('#7cb9d8'), outline=K)


def copier(c, u, v):
    shadow(c, u, v, 18, 12)
    c.box(u, v, 0, 18, 12, 16, C('#d8dce1'), C('#c4c9cf'), C('#a8aeb6'))
    c.box(u + 2, v + 2, 16, 14, 8, 2, C('#3c3f48'), C('#2a2c33'), C('#1d1f25'))
    x, y = Pi(u + 18, v + 6, 12)
    c.rect(x, y, 2, 1, C('#66a182'))


def light_table(c, u, v):
    """A film light table: the camera company's own touch."""
    shadow(c, u, v, 22, 14)
    c.box(u, v, 0, 22, 14, 14, C('#fffbe8'), C('#c9ced6'), C('#a8aeb6'))
    for k in range(4):
        c.floor(u + 3 + k * 4, v + 3, u + 6 + k * 4, v + 11, lambda a, b, k=k: C('#e3a35a') if int(b) % 3 else C('#2a2c33'), z=14)


def drying_line(c, u0, u1, z):
    """Film strips hanging on a line along the right wall."""
    def fn(u, zz):
        if abs(zz - z) < 0.6:
            return C('#5c4a3a')
        k = int(u - u0) % 14
        if 3 <= k < 7 and z - 16 < zz < z:
            if int(zz) % 3 == 0:
                return C('#1d1f25')
            return C('#c9824a') if k in (4, 5) else C('#2a2c33')
        return None
    c.wall_v(3, u0, u1, z - 17, z + 1, fn)


# ---------------------------------------------------------------------------
# Decorations (shop) as separate sprites, the same in every office

def deco_sprite(kind):
    c = Canvas(W, H)
    u, v = 60, 60
    if kind == 'plant':
        plant(c, u, v, big=True, pot=C('#2e3d5f'))
    elif kind == 'vending':
        shadow(c, u - 8, v - 6, 16, 12)
        c.box(u - 8, v - 6, 0, 16, 12, 38, C('#f4f4f2'), C('#d1495b'), C('#a8394a'),
              left_fn=lambda a, z: (C('#fde7a8') if 18 <= z < 34 and 1 < (a - (u - 8)) < 11 else
                                    (C('#f4f4f2') if 4 <= z < 9 and 2 < (a - (u - 8)) < 10 else C('#d1495b'))))
        for row, z in enumerate((20, 25, 30)):
            for k in range(4):
                x, y = Pi(u - 6 + k * 2.6, v + 6, z)
                col = [C('#3d6fb0'), C('#66a182'), C('#f2c14e'), C('#e07a5f')][(k + row) % 4]
                c.rect(x, y - 3, 2, 3, col)
    elif kind == 'sofa':
        shadow(c, u - 18, v - 8, 36, 16)
        col = C('#5e917a')
        c.box(u - 18, v - 8, 0, 36, 14, 6, light(col, 0.15), col, dark(col, 0.8))
        c.box(u - 18, v - 8, 6, 36, 4, 10, light(col, 0.2), col, dark(col, 0.8))  # back
        c.box(u - 18, v - 4, 6, 4, 10, 5, light(col, 0.2), col, dark(col, 0.8))  # arm
        c.box(u + 14, v - 4, 6, 4, 10, 5, light(col, 0.2), col, dark(col, 0.8))
        c.box(u - 8, v + 1, 6, 6, 4, 4, C('#f2c14e'), C('#c9952b'), C('#a07a22'))  # cushion
        c.box(u - 10, v + 12, 0, 20, 10, 7, C('#e6cfa3'), C('#c8a477'), C('#b08d63'))  # coffee table
        c.box(u - 4, v + 14, 7, 4, 3, 2, C('#fbfbf7'), C('#d8dce1'), C('#c4c9cf'), outline=None)
    elif kind == 'studio':
        # backdrop paper roll, softbox and a camera on a tripod
        def backdrop(a, z):
            return mix(C('#d6dbe0'), C('#9cc7e0'), min(1, z / 40))
        c.box(u - 20, v - 12, 0, 30, 2, 40, C('#e8eaee'), C('#c9cdd2'), C('#aab0b8'), left_fn=backdrop)
        c.floor(u - 20, v - 10, u + 10, v + 6, lambda a, b: C('#c6dbe8'))
        c.box(u - 22, v - 13, 40, 34, 3, 3, C('#2a2c33'), K, K)
        # softbox
        x, y = Pi(u + 14, v - 4)
        c.rect(x, y - 30, 1, 30, C('#2a2c33'))
        c.rect(x - 2, y, 5, 1, C('#2a2c33'))
        c.rect(x - 6, y - 40, 13, 10, K)
        c.rect(x - 5, y - 39, 11, 8, C('#fffbe8'))
        # tripod + camera
        x, y = Pi(u + 6, v + 14)
        for dx in (-4, 0, 4):
            c.d.line([(x + dx, y), (x, y - 18)], fill=C('#2a2c33'))
        c.rect(x - 4, y - 24, 9, 6, C('#2a2c33'))
        c.rect(x - 2, y - 22, 3, 3, C('#3d6fb0'))
        c.rect(x - 3, y - 25, 3, 1, C('#c9ced6'))
    elif kind == 'showcase':
        shadow(c, u - 10, v - 6, 20, 12)
        wood = C('#6b3f2a')
        c.box(u - 10, v - 6, 0, 20, 12, 8, light(wood, 0.1), wood, dark(wood, 0.8))
        glass = C('#bfe3f0', 120)
        c.box(u - 10, v - 6, 8, 20, 12, 30, C('#bfe3f0', 90), glass, C('#9fd3f0', 120))
        rnd = random.Random(4)
        for z in (10, 21, 32):
            c.floor(u - 9, v - 5, u + 9, v + 5, lambda a, b: C('#e8eaee', 160), z=z - 1)
            for k in range(3):
                col = rnd.choice([C('#2a2c33'), C('#c9ced6'), C('#d8b25a')])
                c.box(u - 7 + k * 6, v - 1, z, 4, 3, 3, light(col, 0.2), col, dark(col, 0.8))
        c.box(u - 10, v - 6, 38, 20, 12, 2, light(wood, 0.1), wood, dark(wood, 0.8))
    elif kind in EXTRA_DECO:
        extra_deco(c, kind, u, v)
    bbox = c.im.getbbox()
    img = c.im.crop(bbox)
    sx, sy = P(u, v)
    return img, (bbox[0] - sx, bbox[1] - sy)


# The 20 pricier decorations: id -> (du, dv) floor footprint, centred on the spot.
EXTRA_DECO = {
    'bonsai': (8, 8), 'espresso': (14, 8), 'arcade': (10, 10), 'clock': (6, 6),
    'aquarium': (10, 24), 'library': (30, 10), 'neon': (24, 6), 'darkroom': (26, 20), 'trophy': (20, 10),
    'pingpong': (32, 18), 'testlab': (24, 18), 'globe': (14, 14),
    'piano': (26, 22), 'telescope': (12, 12), 'museum': (30, 14), 'statue': (16, 16), 'robot': (22, 16),
    'fountain': (24, 24), 'vrpod': (14, 14), 'rocket': (16, 16),
}

# Where each decoration stands (centre u, v) in each office; bigger offices have room for more.
EXTRA_SPOTS = [
    {'bonsai': (44, 22), 'clock': (40, 8), 'espresso': (222, 14), 'arcade': (236, 50)},
    {'bonsai': (44, 24), 'clock': (146, 8), 'espresso': (231, 18), 'arcade': (318, 40),
     'aquarium': (9, 46), 'library': (115, 9), 'neon': (268, 123), 'darkroom': (275, 196),
     'trophy': (74, 241), 'pingpong': (112, 231), 'testlab': (308, 189), 'globe': (239, 43)},
    {'bonsai': (44, 22), 'clock': (176, 8), 'espresso': (261, 18), 'arcade': (361, 35),
     'aquarium': (9, 52), 'library': (125, 9), 'neon': (332, 163), 'darkroom': (393, 200),
     'trophy': (80, 295), 'pingpong': (346, 229), 'testlab': (396, 237), 'globe': (387, 67),
     'piano': (243, 131), 'telescope': (36, 46), 'museum': (55, 337), 'statue': (108, 338),
     'robot': (29, 230), 'fountain': (140, 338), 'vrpod': (77, 167), 'rocket': (404, 108)},
]


def extra_deco(c, kind, u, v):
    du, dv = EXTRA_DECO[kind]
    u0, v0 = u - du / 2, v - dv / 2
    wood, dwood = C('#7a4a2b'), C('#5a3520')
    metal, steel = C('#c9ced6'), C('#8a8f99')
    gold = C('#e8b931')
    if kind not in ('neon', 'clock', 'telescope', 'globe', 'pingpong'):
        shadow(c, u0, v0, du, dv)
    if kind == 'bonsai':
        c.box(u0, v0, 0, du, dv, 4, C('#3a6ea5'), C('#2e5a8a'), C('#24476d'))
        x, y = Pi(u, v, 4)
        c.rect(x - 1, y - 9, 2, 9, C('#6b4426'))
        c.rect(x - 4, y - 8, 3, 1, C('#6b4426'))
        for (dx, dy, w) in ((-8, -14, 9), (-1, -17, 9), (-5, -21, 8), (2, -12, 7)):
            c.rect(x + dx, y + dy, w, 4, C('#3f8f5a'))
            c.rect(x + dx + 1, y + dy, w - 2, 1, C('#7cc28a'))
    elif kind == 'espresso':
        c.box(u0, v0, 0, du, dv, 14, wood, wood, dwood)
        c.box(u0 + 2, v0 + 1, 14, 9, 6, 9, C('#d8dce1'), metal, steel)
        x, y = Pi(u0 + 6, v0 + 7, 14)
        c.rect(x - 1, y - 5, 3, 2, C('#2a2c33'))
        c.box(u0 + 11, v0 + 2, 14, 2, 2, 3, C('#fbfbf7'), C('#fbfbf7'), C('#e0e0e0'), outline=None)
    elif kind == 'arcade':
        body = C('#3d2a6b')
        c.box(u0, v0, 0, du, dv, 30, body, body, dark(body, 0.75),
              left_fn=lambda a, z: (C('#2fd0e0') if 15 <= z < 26 and 2 < a - u0 < 8 else
                                    (C('#f2c14e') if 11 <= z < 13 else body)))
        c.box(u0 - 1, v0 - 1, 30, du + 2, dv + 2, 3, C('#d1495b'), C('#d1495b'), C('#a8394a'))
    elif kind == 'clock':
        c.box(u0, v0, 0, du, dv, 36, wood, wood, dwood,
              left_fn=lambda a, z: (C('#fffbe8') if 26 <= z < 33 else (C('#e8b931') if 8 <= z < 20 and abs(a - u) < 1.5 else wood)))
        c.box(u0 - 1, v0 - 1, 36, du + 2, dv + 2, 2, dwood, dwood, dwood)
    elif kind == 'aquarium':
        c.box(u0, v0, 0, du, dv, 10, C('#2a2c33'), C('#2a2c33'), K)
        water = C('#3fa7d6', 170)
        c.box(u0, v0, 10, du, dv, 20, C('#9fe0f5', 120), water, C('#2f8bb8', 170))
        rnd = random.Random(7)
        for k in range(6):
            x, y = Pi(u0 + du, v0 + 3 + k * 3.5, 14 + rnd.randint(0, 12))
            c.rect(x - 1, y, 3, 2, rnd.choice([C('#f2c14e'), C('#e07a5f'), C('#fbfbf7')]))
        c.box(u0, v0, 30, du, dv, 2, C('#2a2c33'), C('#2a2c33'), K)
    elif kind == 'library':
        c.box(u0, v0, 0, du, dv, 40, wood, wood, dwood)
        rnd = random.Random(3)
        for z in (4, 15, 26):
            a = u0 + 1
            while a < u0 + du - 2:
                w = rnd.choice([2, 2, 3])
                col = rnd.choice([C('#9c2f43'), C('#1d5a80'), C('#3b6b51'), C('#c9952b'), C('#5c4a3a')])
                c.wall_v(v0 + dv, a, a + w, z, z + rnd.randint(7, 10), lambda aa, zz, col=col: col)
                a += w
    elif kind == 'neon':
        c.box(u0, v0 + 2, 0, 2, 2, 22, steel, steel, dark(steel))
        c.box(u0 + du - 2, v0 + 2, 0, 2, 2, 22, steel, steel, dark(steel))
        c.box(u0, v0 + 2, 22, du, 2, 14, C('#1a1622'), C('#1a1622'), K,
              left_fn=lambda a, z: (C('#ff5fa2') if (z in (25, 32) or int(a) % 6 in (0, 1)) and 24 <= z <= 33 else
                                    (C('#5ff0ff') if z == 28 and int(a) % 3 == 0 else C('#1a1622'))))
    elif kind == 'darkroom':
        red = C('#7a1f2c')
        c.box(u0, v0, 0, du, dv, 34, dark(red, 0.6), red, dark(red, 0.7),
              left_fn=lambda a, z: (C('#2a2c33') if a - u0 > du - 9 and z < 26 else
                                    (C('#ff4d4d') if 28 <= z < 31 and 3 < a - u0 < 9 else red)))
    elif kind == 'trophy':
        c.box(u0, v0, 0, du, dv, 8, wood, wood, dwood)
        c.box(u0, v0, 8, du, dv, 22, C('#bfe3f0', 90), C('#bfe3f0', 110), C('#9fd3f0', 120))
        for k, col in enumerate((gold, C('#c9ced6'), gold, C('#c8834a'))):
            x, y = Pi(u0 + 3 + k * 4.5, v0 + dv - 2, 9)
            c.rect(x - 1, y - 6, 3, 3, col)
            c.rect(x, y - 3, 1, 2, col)
            c.rect(x - 1, y - 1, 3, 1, dark(col))
        c.box(u0, v0, 30, du, dv, 2, wood, wood, dwood)
    elif kind == 'pingpong':
        for (a, b) in ((u0 + 2, v0 + 2), (u0 + du - 4, v0 + 2), (u0 + 2, v0 + dv - 4), (u0 + du - 4, v0 + dv - 4)):
            c.box(a, b, 0, 2, 2, 10, steel, steel, dark(steel), outline=None)
        green = C('#2f7a52')
        c.box(u0, v0, 10, du, dv, 2, None, dark(green), dark(green, 0.7),
              top_fn=lambda a, b: C('#fbfbf7') if abs(a - (u0 + du / 2)) < 0.6 or abs(b - (v0 + dv / 2)) < 0.5 else green)
        c.box(u0 + du / 2 - 0.5, v0 - 1, 12, 1, dv + 2, 4, C('#fbfbf7'), C('#d8dce1'), C('#c4c9cf'), outline=None)
    elif kind == 'testlab':
        c.box(u0, v0, 0, du, dv, 10, C('#e8eaee'), C('#c9cdd2'), C('#aab0b8'))
        c.box(u0 + 2, v0 + 2, 10, 8, 8, 14, C('#bfe3f0', 120), C('#9fd3f0', 140), C('#7fc0e0', 150))
        x, y = Pi(u0 + 6, v0 + 6, 12)
        c.rect(x - 2, y - 3, 4, 3, C('#2a2c33'))
        c.box(u0 + 14, v0 + 4, 10, 8, 10, 8, C('#2a2c33'), C('#3a3d46'), K,
              left_fn=lambda a, z: C('#66d17a') if z >= 14 and z < 16 else C('#3a3d46'))
    elif kind == 'globe':
        c.box(u - 3, v - 3, 0, 6, 6, 3, dwood, wood, dwood)
        x, y = Pi(u, v, 3)
        c.rect(x, y - 8, 1, 8, gold)
        cx, cy, r = x, y - 16, 8
        for j in range(-r, r + 1):
            for i in range(-r, r + 1):
                if i * i + j * j <= r * r:
                    land = ((i * 3 + j * 5) % 7 < 3) and abs(j) < r - 1
                    col = C('#4a9a5c') if land else C('#3a7fc0')
                    if i * i + j * j > (r - 1) * (r - 1):
                        col = K
                    elif i < -3 and j < -3:
                        col = light(col, 0.3)
                    c.put(cx + i, cy + j, col)
    elif kind == 'piano':
        black = C('#1d1b24')
        c.box(u0, v0, 0, du, dv, 16, black, black, K)
        c.box(u0, v0 + dv - 5, 16, du, 5, 2, None, C('#fbfbf7'), C('#d8dce1'),
              top_fn=lambda a, b: C('#1d1b24') if int(a) % 3 == 0 else C('#fbfbf7'))
        c.box(u0 + 2, v0, 18, du - 6, dv - 7, 2, C('#2a2833'), black, K)
        x, y = Pi(u0 + du - 4, v0 + 2, 20)
        c.d.line([(x, y), (x - 10, y - 14)], fill=K)
        c.rect(x - 1, y - 1, 3, 2, gold)
    elif kind == 'telescope':
        x, y = Pi(u, v)
        for dx in (-5, 0, 5):
            c.d.line([(x + dx, y + (2 if dx else 4)), (x, y - 14)], fill=C('#2a2c33'))
        for k in range(14):
            c.rect(x - 8 + k, y - 18 - k // 2, 3, 4, C('#e8eaee') if k % 5 else gold)
        c.rect(x - 9, y - 19, 2, 5, K)
    elif kind == 'museum':
        c.box(u0, v0, 0, du, dv, 10, C('#f1e6c4'), C('#d8c89a'), C('#b8a677'))
        c.box(u0, v0, 10, du, dv, 16, C('#bfe3f0', 80), C('#bfe3f0', 100), C('#9fd3f0', 110))
        for k in range(4):
            col = [C('#2a2c33'), C('#c9ced6'), C('#6b3f2a'), C('#2a2c33')][k]
            c.box(u0 + 3 + k * 7, v0 + 4, 10, 5, 4, 4, light(col, 0.2), col, dark(col, 0.8))
            x, y = Pi(u0 + 5.5 + k * 7, v0 + 8, 12)
            c.rect(x - 1, y - 1, 2, 2, C('#3d6fb0'))
        c.box(u0 - 1, v0 - 1, 26, du + 2, dv + 2, 2, wood, wood, dwood)
    elif kind == 'statue':
        marble = C('#e8e4da')
        c.box(u0, v0, 0, du, dv, 10, marble, C('#cfc9bb'), C('#b5ae9e'))
        c.box(u0 + 3, v0 + 4, 10, 10, 7, 7, light(gold, 0.3), gold, dark(gold, 0.8))
        c.box(u0 + 3, v0 + 4, 17, 4, 7, 3, light(gold, 0.3), gold, dark(gold, 0.8))
        x, y = Pi(u0 + 8, v0 + 11, 13)
        c.rect(x - 2, y - 3, 5, 5, dark(gold, 0.6))
        c.rect(x - 1, y - 2, 3, 3, light(gold, 0.5))
    elif kind == 'robot':
        c.box(u0, v0, 0, du, dv, 6, C('#3a3d46'), C('#2a2c33'), K)
        orange = C('#f08a24')
        c.box(u0 + 3, v0 + 4, 6, 6, 6, 14, light(orange, 0.2), orange, dark(orange, 0.75))
        c.box(u0 + 3, v0 + 4, 20, 14, 4, 4, light(orange, 0.2), orange, dark(orange, 0.75))
        c.box(u0 + 15, v0 + 4, 12, 3, 4, 8, C('#2a2c33'), C('#3a3d46'), K)
        c.box(u0 + 13, v0 + 9, 6, 6, 5, 3, C('#1d1b24'), C('#2a2c33'), K)
    elif kind == 'fountain':
        stone = C('#d6d3cc')
        c.box(u0, v0, 0, du, dv, 6, None, stone, dark(stone, 0.8),
              top_fn=lambda a, b: C('#5fb7e0') if 2 < a - u0 < du - 2 and 2 < b - v0 < dv - 2 else stone)
        c.box(u - 2, v - 2, 6, 4, 4, 14, stone, stone, dark(stone, 0.8))
        c.box(u - 5, v - 5, 20, 10, 10, 2, None, stone, dark(stone, 0.8),
              top_fn=lambda a, b: C('#7fcbea'))
        x, y = Pi(u, v, 22)
        for k in range(8):
            c.rect(x - 1, y - 4 - k, 2, 1, C('#bfe9f8'))
        for dx in (-6, 6):
            c.d.line([(x, y - 11), (x + dx, y + 4)], fill=C('#bfe9f8'))
    elif kind == 'vrpod':
        white = C('#f4f4f2')
        c.box(u0, v0, 0, du, dv, 4, C('#2a2c33'), C('#3a3d46'), K)
        c.box(u0 + 2, v0 + 2, 4, du - 4, dv - 4, 18, white, white, C('#d8dce1'),
              left_fn=lambda a, z: C('#5ff0ff') if 12 <= z < 15 else white)
        c.box(u0 + 3, v0 + 3, 22, du - 6, dv - 6, 3, C('#5ff0ff'), white, C('#d8dce1'))
    elif kind == 'rocket':
        c.box(u0, v0, 0, du, dv, 4, C('#2a2c33'), C('#3a3d46'), K)
        x, y = Pi(u, v, 4)
        for k in range(40):
            w = 7 if k < 30 else max(1, 7 - (k - 30))
            col = C('#f4f4f2') if (k // 8) % 2 == 0 else C('#d1495b')
            c.rect(x - w // 2, y - k, w, 1, col)
            c.put(x - w // 2 - 1, y - k, K)
            c.put(x + (w - 1) // 2 + 1, y - k, K)
        c.rect(x - 7, y - 8, 4, 8, C('#d1495b'))
        c.rect(x + 4, y - 8, 4, 8, C('#d1495b'))
        c.rect(x - 1, y - 24, 2, 2, C('#3d6fb0'))


def layout(office):
    """Desks as (u, v, front), CEO desk corner and decoration spots (u, v) per decor id.

    Desks stand in islands: two rows back to back with the monitors in the middle. People in the
    far row face us; people in the near row (front = True) sit with their back to us."""
    # like Game Dev Story: one island on the left, the second one lower right, the boss at the back
    if office == 0:
        pods = [(60, 128, 2)]                # (u, v, desks per row)
        ceo = (62, 34)
        deco = {'plant': (16, 90), 'vending': (14, 150), 'sofa': (204, 80), 'studio': (206, 176), 'showcase': (30, 206)}
    elif office == 1:
        pods = [(90, 160, 2), (200, 160, 1)]  # both islands in one line along u (same v)
        ceo = (72, 52)
        deco = {'plant': (20, 132), 'vending': (14, 176), 'sofa': (276, 92), 'studio': (306, 150), 'showcase': (314, 268)}
    else:
        pods = [(120, 207, 2), (234, 207, 2)]  # both islands in one line along u (same v), 42 px apart
        ceo = (75, 63)
        deco = {'plant': (24, 160), 'vending': (14, 198), 'sofa': (300, 90), 'studio': (390, 280), 'showcase': (380, 336)}
    deco = dict(deco, **EXTRA_SPOTS[office])
    desks = []
    for (pu, pv, n) in pods:
        for k in range(n):
            desks.append((pu + k * DESK_DU, pv, False))
            desks.append((pu + k * DESK_DU, pv + DESK_DV, True))
    return desks, ceo, deco


def furniture(office):
    """Fixed furniture on the floor: (kind, u, v, du, dv) — drawn by background() and avoided by walkers."""
    rec = ('reception',) + RECEPTION[office]
    if office == 0:
        return [('shelf', 134, 2, 44, 10), ('cooler', 190, 10, 8, 8), ('light_table', 206, 128, 22, 14), rec,
                ('plant_lobby', 70, 222, 10, 10)]
    if office == 1:
        return [('shelf', 160, 2, 44, 10), ('cooler', 212, 10, 8, 8), ('bookcase', 240, 2, 70, 12),
                ('meeting', 14, 80, 50, 26), rec, ('printer', 292, 130, 22, 14),
                ('plant_lobby', 140, 276, 10, 10), ('plant_lobby2', 296, 284, 10, 10),
                ('copier', 30, 216, 18, 12), ('plant_white', 16, 16, 10, 10)]
    return [('shelf', 192, 2, 44, 10), ('cooler', 240, 10, 8, 8), ('bookcase', 272, 2, 70, 12),
            ('meeting', 18, 100, 50, 26), rec, ('printer', 352, 128, 22, 14),
            ('plant_lobby', 342, 354, 10, 10), ('plant_lobby2', 176, 349, 10, 10),
            ('light_table', 32, 264, 22, 14), ('plant_gold', 16, 16, 10, 10), ('plant_gold2', 400, 16, 10, 10)]


# Stairs down to the street at the front of each office (u, v, du, dv): staff come and go here.
ENTRANCES = [(186, 220, 28, 24), (256, 270, 28, 24), (300, 344, 28, 24)]

# Reception counter (u, v, du, dv) and the two receptionists sitting behind it.
RECEPTION = [(90, 214, 84, 24), (160, 266, 84, 24), (200, 336, 84, 24)]


def receptionist_seats(office):
    u, v, du, dv = RECEPTION[office]
    return [(u + 24, v + 5), (u + 56, v + 5)]


def stairs(c, t, u, v, du, dv):
    """An opening in the floor with steps going down and a railing around it."""
    rail, rail_d = C('#c9ced6'), C('#8a8f99')
    def steps(a, b):
        k = int(b - v)
        if k < 2 or a - u < 2 or u + du - a < 2:
            return dark(t['floor_line'], 0.8)
        depth = (k - 2) // 4
        return mix(C('#d6d3cc'), C('#3c3f48'), min(1, depth / 5)) if (k - 2) % 4 else C('#2a2c33')
    c.floor(u, v, u + du, v + dv, steps)
    c.box(u, v - 2, 0, du, 2, 10, rail, rail, rail_d, outline=None)
    c.box(u - 2, v - 2, 0, 2, dv, 10, rail, rail, rail_d, outline=None)
    c.box(u + du, v - 2, 0, 2, dv - 8, 10, rail, rail, rail_d, outline=None)


def reception_sprite(t):
    """Reception counter as its own image (the receptionists sit behind it).
    Returns (image, offset from the counter's (u, v) corner on screen)."""
    c = Canvas(W, H)
    u, v = 60, 60
    du, dv = RECEPTION[0][2], RECEPTION[0][3]
    top, side, side_d = C('#fbfbf7'), C('#e6e8eb'), C('#c9cdd2')
    shadow(c, u, v + 12, du, dv - 12)
    c.box(u + du - 12, v, 0, 12, 12, 16, top, side, side_d)
    c.box(u, v + 12, 0, du, 12, 16, top, side, side_d,
          left_fn=lambda a, z: t['trim'] if 10 <= z < 12 else (side if int(a - u) % 28 else side_d))
    c.box(u + 66, v + 18, 16, 12, 4, 4, C('#f2c14e'), C('#c9952b'), C('#a07a22'))
    bbox = c.im.getbbox()
    img = c.im.crop(bbox)
    sx, sy = P(u, v)
    return img, (bbox[0] - sx, bbox[1] - sy)


# wall decorations per office: whiteboard u, clock u, photo u, extra u (drying line / photo)
WALL_DECO = [(20, 120, 66, 200), (24, 150, 76, 280), (30, 168, 88, 360)]
RUGS = [(50, 116, 104, 76), (78, 144, 172, 76), (108, 192, 212, 72)]


DECO_SIZE = {'plant': (-5, -5, 10, 10), 'vending': (-8, -6, 16, 12), 'sofa': (-18, -8, 36, 30),
             'studio': (-22, -13, 36, 30), 'showcase': (-10, -6, 20, 12)}


def deco_size(k):
    if k in DECO_SIZE:
        return DECO_SIZE[k]
    du, dv = EXTRA_DECO[k]
    return (-du / 2, -dv / 2, du, dv)


def focus(office):
    """Middle of the window: between the owner's head and the front desk."""
    set_office(office)
    # framed like Game Dev Story: the back corner near the top, a little right of the middle;
    # smaller rooms are centred so the whole room (and the street around it) shows
    room_h = 84 + (U + V) / 2 + 40
    if room_h >= VIEW_H:
        return (OX - VIEW_W // 10, OY - 84 - 34 + VIEW_H // 2)
    return (int(OX + (U - V) / 2), int(OY - 84 + room_h / 2))


def seat_of(desk):
    """Floor point (u, v) where the person sits: behind the desk (far row) or in front of it (near row)."""
    u, v, front = desk
    return (u + DESK_DU // 2, v + DESK_DV + 8) if front else (u + DESK_DU // 2, v - 8)


def plan(start, goal, blocked):
    """Shortest walk on a 2 px grid that avoids [blocked] cells, preferring few turns.
    Returns the corner points from start to goal."""
    import heapq
    step = 2
    def cell(p):
        return (int(round(p[0] / step)), int(round(p[1] / step)))
    s0, g0 = cell(start), cell(goal)
    dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    best = {}
    heap = [(0, s0, -1)]
    prev = {}
    while heap:
        cost, c, d = heapq.heappop(heap)
        if (c, d) in best:
            continue
        best[(c, d)] = cost
        if c == g0:
            end = (c, d)
            break
        for k, (du, dv) in enumerate(dirs):
            n = (c[0] + du, c[1] + dv)
            if n != g0 and n in blocked:
                continue
            if not (0 <= n[0] <= U // step and 0 <= n[1] <= V // step):
                continue
            nc = cost + 1 + (5 if d not in (-1, k) else 0)
            if (n, k) not in best:
                key = (n, k)
                if key not in prev or nc < prev[key][0]:
                    prev[key] = (nc, (c, d))
                    heapq.heappush(heap, (nc, n, k))
    else:
        raise RuntimeError('no path from %s to %s' % (start, goal))
    cells = []
    node = end
    while node[0] != s0 or node[1] != -1:
        cells.append(node[0])
        if node not in prev:
            break
        node = prev[node][1]
    cells.append(s0)
    cells.reverse()
    pts = [(x * step, y * step) for x, y in cells]
    out = [start]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        if (b[0] - a[0], b[1] - a[1]) != (c[0] - b[0], c[1] - b[1]):
            out.append(b)
    out.append(goal)
    return dedupe(out)


def blocked_cells(office, except_seat=None):
    desks, ceo, deco = layout(office)
    rects = []
    pad = 5
    for (u, v, front) in desks:
        rects.append((u - pad, v - pad + 3, u + DESK_DU + pad, v + DESK_DV + pad))
        su, sv = seat_of((u, v, front))
        if (su, sv) != except_seat:
            rects.append((su - 7, sv - 6, su + 7, sv + 5))  # someone else's chair
    cu, cv = ceo
    rects.append((cu - pad, cv - pad, cu + 52 + pad, cv + 22 + pad))
    rects.append((cu + 16, cv - 14, cu + 36, cv))  # the owner's chair
    for k, (u, v) in deco.items():
        a, b, du, dv = deco_size(k)
        rects.append((u + a - pad, v + b - pad, u + a + du + pad, v + b + dv + pad))
    for (_, u, v, du, dv) in furniture(office):
        rects.append((u - pad, v - pad, u + du + pad, v + dv + pad))
    cells = set()
    for x in range(0, U // 2 + 1):
        for y in range(0, V // 2 + 1):
            u, v = x * 2, y * 2
            near_wall = u < 6 or v < 6
            if near_wall:
                cells.add((x, y))
                continue
            for (a, b, c2, d) in rects:
                if a <= u <= c2 and b <= v <= d:
                    cells.add((x, y))
                    break
    return cells


def routes(office):
    desks, ceo, deco = layout(office)
    eu, ev, edu, edv = ENTRANCES[office]
    door = (eu + edu // 2, ev + edv // 2)  # on the stairs
    ceo_spot = (ceo[0] + 26, ceo[1] + 34)  # in front of the CEO desk (feet)
    seat_routes, ceo_routes = [], []
    for d in desks:
        seat = seat_of(d)
        blocked = blocked_cells(office, except_seat=seat)
        seat_routes.append(plan(door, seat, blocked))
        ceo_routes.append(plan(seat, ceo_spot, blocked))
    return door, ceo_spot, seat_routes, ceo_routes


def dedupe(points):
    out = []
    for p in points:
        if not out or out[-1] != p:
            out.append(p)
    return out


# ---------------------------------------------------------------------------

def background(office):
    t = THEMES[office]
    c = Canvas()
    ground(c)
    things = sorted(city(office), key=lambda it: it[0])
    behind = [f for d, f in things if d < U + V - 60]
    front = [f for d, f in things if d >= U + V - 60]
    # Everything whose depth is behind the building's front corner is drawn first, the rest last.
    for f in behind:
        f(c)
    building(c, t)
    walls(c, t, office)
    floor(c, t, office)
    desks, ceo, deco = layout(office)

    # wall decorations
    wb, ck, ph, ex = WALL_DECO[office]
    whiteboard(c, wb, 32, 46, 30)
    clock(c, ck, 70)
    photo(c, ph, 40, 22, 18, 1)
    if office == 0:
        drying_line(c, ex, ex + 40, 52)
    elif office == 1:
        photo(c, ex, 34, 26, 20, 2)
    else:
        photo(c, ex, 30, 28, 22, 0, frame=C('#d8b25a'))

    # floor furniture behind everything else
    rug(c, t, *RUGS[office])
    for (kind, u, v, du, dv) in sorted(furniture(office), key=lambda f: f[1] + f[3] + f[2] + f[4]):
        if kind == 'bookcase':
            bookcase(c, u, v, du, dv)
        elif kind == 'meeting':
            meeting_table(c, t, u, v, du, dv)
        elif kind == 'reception':
            for (ru, rv) in receptionist_seats(office):
                chair(c, t, ru, rv, office)
        elif kind == 'reception_old':
            reception(c, t, u, v, du, dv)
        elif kind == 'printer':
            copier(c, u, v)
        elif kind.startswith('plant_lobby'):
            plant(c, u + 5, v + 5, big=True, pot=C('#3c3f48'))
        elif kind == 'shelf':
            shelf(c, u, v, du, C('#8a5a3c') if office != 1 else C('#c9cdd2'), items_seed=office)
        elif kind == 'cooler':
            water_cooler(c, u + 4, v + 4)
        elif kind == 'copier':
            copier(c, u, v)
        elif kind == 'light_table':
            light_table(c, u, v)
        elif kind == 'plant_white':
            plant(c, u + 5, v + 5, big=True, pot=C('#f4f4f2'))
        else:
            plant(c, u + 5, v + 5, big=True, pot=C('#d8b25a'))

    stairs(c, t, *ENTRANCES[office])

    # chairs of the far rows (the people sit on them, drawn between the chair and the desk);
    # near-row chairs are sprites drawn in front of their person
    for d in desks:
        if not d[2]:
            chair(c, t, *seat_of(d), office)
    cu, cv = ceo
    chair_u, chair_v = cu + 26, cv - 7
    col = t['ceo_chair']
    shadow(c, chair_u - 8, chair_v - 8, 16, 14, 50)
    c.box(chair_u - 7, chair_v - 5, 6, 14, 11, 4, light(col, 0.15), col, dark(col, 0.8))
    c.box(chair_u - 8, chair_v - 8, 8, 16, 3, 24, light(col, 0.2), col, dark(col, 0.8),
          left_fn=lambda a, z: dark(col, 0.85) if int(a) % 4 == 0 and z > 14 else col)
    for f in front:
        f(c)
    return c.im


def shrink(d):
    """Layout of one office in the small (8-bit) world: every position / PX, sprites chunky."""
    def pt(p):
        return (p[0] / PX, p[1] / PX)
    def spr(x):
        small, _, _ = chunky(x['img'])
        return dict(image=x['image'], left=math.floor(x['left'] / PX), top=math.floor(x['top'] / PX),
                    base=x['base'] / PX, img=small)
    return dict(
        image=d['image'], seats=[pt(p) for p in d['seats']], seat_back=d['seat_back'],
        receptionists=[pt(p) for p in d['receptionists']], props=[spr(x) for x in d['props']],
        desks=[spr(x) for x in d['desks']], ceo=spr(d['ceo']), owner=pt(d['owner']),
        decor={k: spr(v) for k, v in d['decor'].items()}, door=pt(d['door']), ceo_spot=pt(d['ceo_spot']),
        seat_routes=[[pt(p) for p in r] for r in d['seat_routes']],
        ceo_routes=[[pt(p) for p in r] for r in d['ceo_routes']])


def write_dart(path, data):
    def off(p):
        return 'Offset(%g, %g)' % (round(p[0], 1), round(p[1], 1))

    out = [
        '// GENERATED by tools/draw_office.py: do not edit by hand.',
        '// Positions are pixels of the world picture (%d x %d art px, 8-bit chunky).' % (math.ceil(W / PX), math.ceil(H / PX)),
        "import 'dart:ui';",
        '',
        'const double worldW = %d, worldH = %d;' % (math.ceil(W / PX), math.ceil(H / PX)),
        '',
        '/// The world is drawn at this scale (board pixels per art pixel), no zooming.',
        'const double worldScale = %r;' % (SCALE * PX),
        '',
        '/// Characters (12 x 18 px) are drawn at this many world pixels per character pixel.',
        'const double charScale = %r;' % CHAR,
        '',
        '/// World point shown in the middle of the screen for each office (the owner and the desks).',
        'const List<Offset> roomFocus = [%s];' % ', '.join('Offset(%g, %g)' % tuple(c / PX for c in focus(o)) for o in range(3)),
        '',
        'class OfficeSprite {',
        '  const OfficeSprite(this.image, this.left, this.top, this.baseY);',
        '  final String image; // assets/images/<image>.png',
        '  final double left, top; // top-left of the image',
        '  final double baseY; // front-most floor point: things are drawn from back to front by this',
        '}',
        '',
        'class OfficeArt {',
        '  const OfficeArt({required this.image, required this.seats, required this.desks, required this.ceoDesk,',
        '      required this.ownerFeet, required this.decor, required this.door, required this.ceoSpot,',
        '      required this.seatRoutes, required this.ceoRoutes, required this.seatBack, required this.props,',
        '      required this.receptionists});',
        '  final String image;',
        '  final List<Offset> seats; // feet of each seated worker (the sprite sinks into the chair)',
        '  final List<OfficeSprite> desks;',
        '  final List<bool> seatBack; // this seat faces away from us: draw the worker from behind',
        '  final List<OfficeSprite> props; // chairs in front of people sitting with their back to us, the reception counter',
        '  final List<Offset> receptionists; // feet of the two receptionists behind the counter',
        '  final OfficeSprite ceoDesk;',
        '  final Offset ownerFeet;',
        '  final Map<String, OfficeSprite> decor;',
        '  final Offset door; // feet, where people appear and leave',
        '  final Offset ceoSpot; // feet, in front of the CEO desk',
        '  final List<List<Offset>> seatRoutes; // door → seat',
        '  final List<List<Offset>> ceoRoutes; // seat aisle → CEO',
        '}',
        '',
        'const double seatSink = %r; // seated people are drawn this much lower than their feet' % SEAT_SINK,
        'const double seatSinkBack = %g; // the same for people sitting with their back to us' % SEAT_SINK_BACK,
        '',
        'const List<OfficeArt> officeArt = [',
    ]
    for d in data:
        def spr(s):
            return "OfficeSprite('%s', %g, %g, %g)" % (s['image'], s['left'], s['top'], s['base'])
        out.append('  OfficeArt(')
        out.append("    image: '%s'," % d['image'])
        out.append('    seats: [%s],' % ', '.join(off(p) for p in d['seats']))
        out.append('    desks: [%s],' % ', '.join(spr(s) for s in d['desks']))
        out.append('    seatBack: [%s],' % ', '.join('true' if b else 'false' for b in d['seat_back']))
        out.append('    props: [%s],' % ', '.join(spr(s) for s in d['props']))
        out.append('    receptionists: [%s],' % ', '.join(off(p) for p in d['receptionists']))
        out.append('    ceoDesk: %s,' % spr(d['ceo']))
        out.append('    ownerFeet: %s,' % off(d['owner']))
        out.append('    decor: {%s},' % ', '.join("'%s': %s" % (k, spr(v)) for k, v in d['decor'].items()))
        out.append('    door: %s,' % off(d['door']))
        out.append('    ceoSpot: %s,' % off(d['ceo_spot']))
        out.append('    seatRoutes: [%s],' % ', '.join('[%s]' % ', '.join(off(p) for p in r) for r in d['seat_routes']))
        out.append('    ceoRoutes: [%s],' % ', '.join('[%s]' % ', '.join(off(p) for p in r) for r in d['ceo_routes']))
        out.append('  ),')
    out.append('];')
    out.append('')
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))


SEAT_SINK = 4
SEAT_SINK_BACK = 0  # people with their back to us sit a bit higher so their shoulders show over the chair


def main(preview_only=False):
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.join(here, '..')
    img_dir = os.path.join(root, 'assets', 'images')
    data = []
    deco_imgs = {k: deco_sprite(k) for k in ['plant', 'vending', 'sofa', 'studio', 'showcase'] + list(EXTRA_DECO)}
    def save_px(img, name):
        small, _, _ = chunky(img)
        small.save(os.path.join(img_dir, name + '.png'))
        return small
    for k, (img, _) in deco_imgs.items():
        save_px(img, 'deco_%s' % k)
    previews = []
    for office in range(3):
        set_office(office)
        t = THEMES[office]
        bg = background(office)
        bg_small = save_px(bg, 'office%d' % office)
        desk_imgs = {}
        for kind in DESK_KINDS:
            for front in (False, True):
                img, off_ = desk_sprite(t, office, front=front, kind=kind)
                name = 'office%d_desk_%s%s' % (office, kind, '_front' if front else '')
                save_px(img, name)
                desk_imgs[(kind, front)] = (name, img, off_)
        chair_img, chair_off = chair_back_sprite(t, office)
        save_px(chair_img, 'office%d_chair' % office)
        ceo_img, ceo_off = ceo_sprite(t, office)
        save_px(ceo_img, 'office%d_ceo' % office)
        desks, ceo, deco = layout(office)
        door, ceo_spot, seat_routes, ceo_routes = routes(office)

        def sprite_at(name, img, offset, u, v, du, dv):
            sx, sy = P(u, v)
            return dict(image=name, left=sx + offset[0], top=sy + offset[1], base=P(u + du, v + dv)[1], img=img)

        dk = []
        for i, (u, v, f) in enumerate(desks):
            name, img, off_ = desk_imgs[(DESK_PATTERN[i % len(DESK_PATTERN)], f)]
            # near-row desks sort just after the far-row desk they touch (same front edge), so that
            # desk's hidden front face never paints over them
            dk.append(sprite_at(name, img, off_, u, v, DESK_DU // 2, 1 if f else DESK_DV))
        props = []
        for d in desks:
            if d[2]:  # chair in front of someone sitting with their back to us
                sx, sy = P(*seat_of(d))
                props.append(dict(image='office%d_chair' % office, left=sx + chair_off[0], top=sy + chair_off[1],
                                  base=sy + 0.5, img=chair_img))
        rec_img, rec_off = reception_sprite(t)
        save_px(rec_img, 'office%d_reception' % office)
        ru, rv, rdu, rdv = RECEPTION[office]
        props.append(sprite_at('office%d_reception' % office, rec_img, rec_off, ru, rv, rdu // 2, rdv))
        cd = sprite_at('office%d_ceo' % office, ceo_img, ceo_off, ceo[0], ceo[1], 26, 22)
        dc = {}
        for k, (u, v) in deco.items():
            img, offset = deco_imgs[k]
            sx, sy = P(u, v)
            if k in EXTRA_DECO:  # stands in depth order by its front corner
                du, dv = EXTRA_DECO[k]
                base = P(u + du / 2, v + dv / 2)[1]
            else:
                base = sy + 8
            dc[k] = dict(image='deco_' + k, left=sx + offset[0], top=sy + offset[1], base=base, img=img)
        data.append(dict(
            image='office%d' % office,
            seats=[P(*seat_of(d)) for d in desks],
            seat_back=[d[2] for d in desks],
            receptionists=[P(*p) for p in receptionist_seats(office)],
            props=props,
            desks=dk, ceo=cd, owner=P(ceo[0] + 26, ceo[1] - 7), decor=dc,
            door=P(*door), ceo_spot=P(*ceo_spot),
            seat_routes=[[P(*p) for p in dedupe(r)] for r in seat_routes],
            ceo_routes=[[P(*p) for p in dedupe(r)] for r in ceo_routes],
        ))
        data[-1] = shrink(data[-1])
        previews.append(compose_preview(bg_small, data[-1], office))
    write_dart(os.path.join(root, 'lib', 'office_layouts.dart'), data)
    sw, sh = math.ceil(W / PX), math.ceil(H / PX)
    sheet = Image.new('RGBA', (sw * ZP * 3 + 20, sh * ZP), (13, 19, 34, 255))
    for i, p in enumerate(previews):
        sheet.paste(p, (i * (sw * ZP + 10), 0))
    sheet.save(os.path.join(here, 'office_preview.png'))
    # what the phone shows at the start: the window around the focus at the game's scale
    vw, vh, zs = round(VIEW_W / PX), round(VIEW_H / PX), SCALE * PX
    views = Image.new('RGBA', (int(vw * zs) * 3 + 20, int(vh * zs)), (13, 19, 34, 255))
    for i, p in enumerate(previews):
        fx, fy = focus(i)
        x0, y0 = int(fx / PX) - vw // 2, int(fy / PX) - vh // 2
        crop = p.crop((x0 * ZP, y0 * ZP, (x0 + vw) * ZP, (y0 + vh) * ZP)).resize((int(vw * zs), int(vh * zs)), Image.NEAREST)
        views.paste(crop, (i * (int(vw * zs) + 10), 0))
    views.save(os.path.join(here, 'office_view_preview.png'))
    print('ok')


def back_view(img, look, op):
    """The same person from behind (like OwnerSprite back: true): the face area becomes hair."""
    def rgb(h):
        h = h.lstrip('#')
        return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
    skin = rgb(op.SKINS[look['skin']]); skin_s = rgb(op.shade(op.SKINS[look['skin']], 0.85))
    hair = rgb(op.HAIR_COLORS[look['hairColor']]); hair_s = rgb(op.shade(op.HAIR_COLORS[look['hairColor']]))
    out = img.copy()
    px = out.load()
    ink = img.load()
    for y in range(1, 9):
        row = [x for x in range(op.W) if ink[x, y][3]]
        if not row:
            continue
        x0, x1 = row[0], row[-1]
        for x in range(x0 + 1, x1):
            px[x, y] = hair_s if (x in (x0 + 1, x1 - 1) or y == 8) else hair
    return out


ZP = 1  # previews are drawn this many times bigger than the world (characters are smoothed 2x, so CHAR * ZP / 2 per pixel)


def big(img):
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from scale2x import scale2x
    img = scale2x(img)  # like the game: characters are smoothed to twice the pixels
    img.info['char'] = True  # a character: drawn at CHAR world px per (original) pixel
    return img


def compose_preview(bg, d, office):
    """Background + desks, decor and sample people drawn in depth order, like the game does."""
    import importlib.util
    here = os.path.dirname(os.path.abspath(__file__))
    spec = importlib.util.spec_from_file_location('owner_parts', os.path.join(here, 'owner_parts.py'))
    op = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(op)
    rnd = random.Random(office)
    im = bg.copy()
    items = []
    for i, s in enumerate(d['desks']):
        items.append((s['base'], 'img', s['img'], (s['left'], s['top'])))
        fx, fy = d['seats'][i]
        look = dict(gender=rnd.choice(['male', 'female']), hair=rnd.randrange(len(op.HAIR)),
                    hairColor=rnd.randrange(len(op.HAIR_COLORS)), skin=rnd.randrange(4), top=rnd.randrange(len(op.TOPS)),
                    topColor=rnd.randrange(9), bottom=rnd.randrange(len(op.BOTTOMS)), bottomColor=rnd.randrange(9),
                    shoes=rnd.randrange(len(op.SHOES)), shoeColor=rnd.randrange(4))
        img = op.render(look)
        if d['seat_back'][i]:
            img = back_view(img, look, op)
        img = big(img)
        items.append((fy, 'img', img, (fx - op.W * CHAR / 2, fy - op.H * CHAR + (SEAT_SINK_BACK if d['seat_back'][i] else SEAT_SINK))))
    c = d['ceo']
    items.append((c['base'], 'img', c['img'], (c['left'], c['top'])))
    ox, oy = d['owner']
    items.append((oy, 'img', big(op.render(dict(gender='male', hair=1, hairColor=0, skin=1, top=2, topColor=4, bottom=0,
                                            bottomColor=6, shoes=0, shoeColor=0))), (ox - op.W * CHAR / 2, oy - op.H * CHAR + SEAT_SINK)))
    for k, s in d['decor'].items():
        items.append((s['base'], 'img', s['img'], (s['left'], s['top'])))
    for s in d['props']:
        items.append((s['base'], 'img', s['img'], (s['left'], s['top'])))
    for k, (fx, fy) in enumerate(d['receptionists']):
        look = dict(gender='male' if k == 0 else 'female', hair=1 if k == 0 else 5, hairColor=0 if k == 0 else 1, skin=1,
                    top=2, topColor=8 if k == 0 else 0, bottom=0, bottomColor=6, shoes=0, shoeColor=0)
        items.append((fy, 'img', big(op.render(look)), (fx - op.W * CHAR / 2, fy - op.H * CHAR + SEAT_SINK)))
    # a walker on the route
    r = d['seat_routes'][-1]
    wx, wy = r[2]
    items.append((wy, 'img', big(op.render(dict(gender='female', hair=5, hairColor=2, skin=0, top=1, topColor=2, bottom=1,
                                            bottomColor=3, shoes=1, shoeColor=1))), (wx - op.W * CHAR / 2, wy - op.H * CHAR)))
    items.sort(key=lambda it: it[0])
    im = im.resize((im.width * ZP, im.height * ZP), Image.NEAREST)
    for _, _, img, (x, y) in items:
        f = CHAR * ZP / 2 if img.info.get('char') else ZP
        img = img.resize((round(img.width * f), round(img.height * f)), Image.NEAREST)
        im.alpha_composite(img, (int(round(x * ZP)), int(round(y * ZP))))
    # route dots
    dr = ImageDraw.Draw(im)
    for rr in d['seat_routes'] + d['ceo_routes']:
        dr.line([(round(x * ZP), round(y * ZP)) for x, y in rr], fill=(255, 0, 255, 120), width=ZP)
    return im


if __name__ == '__main__':
    main()
