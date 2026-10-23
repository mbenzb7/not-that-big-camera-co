"""The title camera seen at an angle (three-quarter view, like a product shot): a tiny ray caster
draws a 3D retro SLR — box body with silver plates and black leatherette, a low prism hump with a
hot shoe, two low dials, a red shutter button and a big lens barrel sticking out towards us — in
chunky pixels with a dark outline. Our own drawing.

Run from the project folder:  python tools/draw_title_camera_angled.py
Writes assets/images/title_camera_angled.png (W x H, a spare: the game uses the front view) and tools/title_camera_angled_preview.png.
"""
import math
from PIL import Image

W, H = 72, 56
YAW, PITCH = math.radians(-32), math.radians(22)   # turn the camera so its left side shows; look down a little


def C(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


K = C('#1b1420')
SILVER = [C('#7a818d'), C('#a9b0bb'), C('#d3d8e0'), C('#f4f6f9')]   # dark → light
LEATHER = [C('#17171d'), C('#202028'), C('#2b2b35'), C('#3a3a47')]
RED, RED_L = C('#e0303f'), C('#ff9a9a')
GLASS = [C('#0d1433'), C('#1d3274'), C('#2f55b0'), C('#5d8fe0'), C('#a8dcf6')]
PURPLE = C('#a46be0')
LETTER = C('#e6e9ee')

# ---- 3D helpers (world: x right along the front, y down, z away from the front) ----------------
cy_, sy_ = math.cos(YAW), math.sin(YAW)
cp_, sp_ = math.cos(PITCH), math.sin(PITCH)


def to_view(p):
    x, y, z = p
    x, z = x * cy_ + z * sy_, -x * sy_ + z * cy_          # yaw round y
    y, z = y * cp_ - z * sp_, y * sp_ + z * cp_            # pitch round x
    return (x, y, z)


def to_world(v):
    x, y, z = v
    y, z = y * cp_ + z * sp_, -y * sp_ + z * cp_
    x, z = x * cy_ - z * sy_, x * sy_ + z * cy_
    return (x, y, z)


D = to_world((0, 0, 1))          # ray direction (into the screen)
LIGHT = (-0.55, -0.7, -0.45)      # from the top left front
ll = math.sqrt(sum(c * c for c in LIGHT))
LIGHT = tuple(c / ll for c in LIGHT)


def shade(n):
    return max(0.0, -(n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2]))


def ramp(cols, t):
    return cols[max(0, min(len(cols) - 1, int(t * len(cols))))]


# ---- shapes: each returns (t, normal, material, local info) or None ---------------------------
def box(o, d, lo, hi):
    tmin, tmax, nmin = -1e9, 1e9, None
    for a in range(3):
        if abs(d[a]) < 1e-9:
            if o[a] < lo[a] or o[a] > hi[a]:
                return None
            continue
        t1, t2 = (lo[a] - o[a]) / d[a], (hi[a] - o[a]) / d[a]
        n = [0, 0, 0]
        n[a] = -1 if d[a] > 0 else 1
        if t1 > t2:
            t1, t2 = t2, t1
        if t1 > tmin:
            tmin, nmin = t1, tuple(n)
        tmax = min(tmax, t2)
        if tmin > tmax:
            return None
    return tmin, nmin


def cyl(o, d, axis, c, r, a0, a1):
    """Cylinder along [axis] (1 = y, 2 = z) through centre c (the other two coords), from a0 to a1."""
    u, v = [i for i in range(3) if i != axis]
    ou, ov = o[u] - c[0], o[v] - c[1]
    du, dv = d[u], d[v]
    best = None
    A = du * du + dv * dv
    if A > 1e-12:
        B = 2 * (ou * du + ov * dv)
        Cc = ou * ou + ov * ov - r * r
        disc = B * B - 4 * A * Cc
        if disc >= 0:
            t = (-B - math.sqrt(disc)) / (2 * A)
            h = o[axis] + t * d[axis]
            if a0 <= h <= a1:
                n = [0, 0, 0]
                n[u], n[v] = (ou + t * du) / r, (ov + t * dv) / r
                best = (t, tuple(n), 'side')
    for cap, sgn in ((a0, -1), (a1, 1)):
        if abs(d[axis]) > 1e-12:
            t = (cap - o[axis]) / d[axis]
            pu, pv = ou + t * du, ov + t * dv
            if pu * pu + pv * pv <= r * r and (best is None or t < best[0]):
                n = [0, 0, 0]
                n[axis] = sgn
                if (n[axis] * d[axis]) < 0:
                    best = (t, tuple(n), 'cap')
    return best


# ---- the camera ---------------------------------------------------------------------------------
BW, BH, BD = 54, 26, 11            # body: x 0..54, y 0..26, z 0..11
LENS_C = (31.0, 14.5)               # lens centre on the front (x, y)


def hit(o, d):
    hits = []
    b = box(o, d, (0, 0, 0), (BW, BH, BD))
    if b:
        hits.append((b[0], b[1], 'body'))
    # prism hump (a low box with a smaller box on top = hot shoe)
    p = box(o, d, (17, -4, 1), (37, 0, 10))
    if p:
        hits.append((p[0], p[1], 'prism'))
    p2 = box(o, d, (21, -6, 2), (33, -4, 9))
    if p2:
        hits.append((p2[0], p2[1], 'prism_top'))
    s = box(o, d, (24, -7, 3), (30, -6, 8))
    if s:
        hits.append((s[0], s[1], 'shoe'))
    for name, cx, cz, r in (('dial', 8.0, 5.5, 4.2), ('dial', 46.0, 5.5, 3.8)):
        c = cyl(o, d, 1, (cx, cz), r, -3, 0)
        if c:
            hits.append((c[0], c[1], name + '_' + c[2]))
    bt = cyl(o, d, 1, (14.5, 4.0), 1.4, -1.6, 0)
    if bt:
        hits.append((bt[0], bt[1], 'button'))
    ln = cyl(o, d, 2, LENS_C, 11.0, -8, 0)
    if ln:
        hits.append((ln[0], ln[1], 'lens_' + ln[2]))
    ln2 = cyl(o, d, 2, LENS_C, 12.2, -2, 0)        # a wider base ring against the body
    if ln2:
        hits.append((ln2[0], ln2[1], 'lensbase_' + ln2[2]))
    if not hits:
        return None
    return min(hits, key=lambda h: h[0])


def colour(name, p, n):
    s = shade(n)
    x, y, z = p
    if name == 'body':
        if n[2] == -1:              # front
            if y < 5 or y > 22:
                col = ramp(SILVER, 0.35 + s * 0.7) if y > 22 else ramp(SILVER, 0.5 + s * 0.6)
            else:
                col = LEATHER[1] if (int(x) + (int(y) // 2) * 2) % 4 else LEATHER[0]
                if (int(x) + int(y)) % 9 == 0:
                    col = LEATHER[2]
                # red self-timer button and lever (left of the lens)
                if (x - 7) ** 2 + (y - 9) ** 2 < 4.5:
                    col = RED_L if (x - 6.3) ** 2 + (y - 8.3) ** 2 < 1 else RED
                if 6 < x < 8 and 13 < y < 19:
                    col = SILVER[2]
            if 46 < x < 52 and 1 < y < 4:
                col = GLASS[1] if not (46.5 < x < 48 and 1 < y < 2.5) else GLASS[4]   # viewfinder window
            return col
        if n[0] == -1:              # left side
            if y < 5 or y > 22:
                return ramp(SILVER, 0.3 + s * 0.6)
            col = LEATHER[0] if (int(z) + int(y) // 2) % 3 else LEATHER[1]
            if 2 < z < 5 and 2 < y < 5:
                col = SILVER[1]      # strap lug
            return col
        if n[1] == -1:              # top
            return ramp(SILVER, 0.55 + s * 0.5)
        return ramp(SILVER, s)
    if name in ('prism', 'prism_top'):
        col = ramp(SILVER, 0.35 + s * 0.75)
        if name == 'prism' and n[2] == -1 and -3 < y < -1.5:
            col = SILVER[0]          # name plate stripe (no brand)
        if name == 'prism_top' and n[2] == -1 and abs(x - 27) < 0.8 and -5.5 < y < -4.5:
            col = RED
        return col
    if name == 'shoe':
        return SILVER[0] if n[1] != -1 else SILVER[1]
    if name.startswith('dial'):
        if name.endswith('cap'):
            return ramp(SILVER, 0.6 + s * 0.5)
        ang = math.atan2(z - 5.5, x - (8 if x < 27 else 46))
        return SILVER[1] if int(ang * 4) % 2 else SILVER[0]   # knurled side
    if name == 'button':
        return RED_L if n[1] == -1 else RED
    if name.startswith('lensbase'):
        return LEATHER[2] if name.endswith('side') else LEATHER[1]
    if name.startswith('lens'):
        dx, dy = x - LENS_C[0], y - LENS_C[1]
        if name.endswith('side'):
            ang = math.atan2(dy, dx)
            col = ramp(SILVER, 0.25 + s * 0.8)
            if int((ang + math.pi) * 10) % 2 == 0 and z > -6:
                col = SILVER[max(0, SILVER.index(col) - 1)]   # knurled grip ring
            if -3 < z < -1.5:
                col = LEATHER[1]                              # a black band round the barrel
            return col
        r = math.hypot(dx, dy)       # the front of the lens
        ang = math.atan2(dy, dx)
        if r > 9.6:
            return SILVER[2]
        if r > 7.4:
            col = LEATHER[0]
            if 8.1 < r < 8.9 and int((ang + math.pi) * 6) % 4 == 0 and not (-0.5 < ang < 0.5):
                col = LETTER
            if 8.0 < r < 9.0 and -1.8 < ang < -1.35:
                col = RED
            return col
        if r > 6.2:
            return SILVER[3] if dx + dy < 0 else SILVER[1]
        col = GLASS[1] if r > 3.8 else GLASS[2]
        if r > 5.2:
            col = GLASS[0]
        if -4.6 < dx < -1.0 and -4.6 < dy < -1.0 and r < 4.6:
            col = GLASS[4] if dx + dy < -5.5 else GLASS[3]
        if 1.2 < dx < 3.2 and 1.2 < dy < 3.2:
            col = PURPLE
        return col
    return (255, 0, 255)


def render(scale_px=1.0):
    # frame the camera: project its bounding box and centre it in W x H
    corners = [to_view((x, y, z)) for x in (0, BW) for y in (-7, BH) for z in (-8, BD)]
    minx = min(c[0] for c in corners); maxx = max(c[0] for c in corners)
    miny = min(c[1] for c in corners); maxy = max(c[1] for c in corners)
    s = max((maxx - minx) / (W - 4), (maxy - miny) / (H - 4))
    ox = (minx + maxx) / 2 - W / 2 * s
    oy = (miny + maxy) / 2 - H / 2 * s
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ids = {}
    for j in range(H):
        for i in range(W):
            vx, vy = ox + (i + 0.5) * s, oy + (j + 0.5) * s
            o = to_world((vx, vy, -500))
            h = hit(o, D)
            if not h:
                continue
            t, n, name = h
            p = tuple(o[k] + t * D[k] for k in range(3))
            img.putpixel((i, j), colour(name, p, n) + (255,))
            ids[(i, j)] = (name.split('_')[0], t)
    # dark outline outside, and dark lines where a nearer part overlaps a farther one
    px = img.load()
    out = img.copy()
    po = out.load()
    for j in range(H):
        for i in range(W):
            if px[i, j][3]:
                me = ids[(i, j)]
                for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (i + di, j + dj)
                    if q in ids:
                        other = ids[q]
                        if other[0] != me[0] and other[1] < me[1] - 1.5 and me[0] != 'body' or (other[0] != me[0] and other[1] < me[1] - 3):
                            po[i, j] = K + (255,)
                continue
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= i + di < W and 0 <= j + dj < H and px[i + di, j + dj][3]:
                    po[i, j] = K + (255,)
                    break
    return out


if __name__ == '__main__':
    img = render()
    img.save('assets/images/title_camera_angled.png')  # spare (the game uses the front view)
    prev = Image.new('RGBA', (W * 6 + 20, H * 6 + 20), C('#0d1322') + (255,))
    big = img.resize((W * 6, H * 6), Image.NEAREST)
    prev.paste(big, (10, 10), big)
    prev.save('tools/title_camera_angled_preview.png')
    print('ok', img.size)
