"""App icon (a pixel iris shutter, `iris()`, on a yellow tile), launch screen logo (a retro pixel SLR,
`camera()`) and the small title logo.

Run from the project folder:  python tools/app_icon.py
Writes:
  assets/images/logo.png                                  16 x 12 title logo (drawn big by the game)
  android/app/src/main/res/mipmap-*/ic_launcher.png       legacy icon, 48 px design at 1/1.5/2/3/4x
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png   adaptive icon foreground (108 dp)
  android/app/src/main/res/drawable-nodpi/launch_logo.png native launch screen logo
  tools/app_icon_preview.png
"""
import math
import os
from PIL import Image


def C(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


K = C('#1b1420')
YELLOW = C('#f2c14e')
YELLOW_D = C('#c9952b')
INK = C('#0d1322')

CAMERA = [
    "...KKKKKK.......",
    "..KccccccK..KKK.",
    "KKKKKKKKKKKKKrrK",
    "KddddddddddddddK",
    "KdWWdKKKKKKddddK",
    "KdWWKLLLLLLKdddK",
    "KddKLLOOOOLLKddK",
    "KddKLOOhOOOLKddK",
    "KddKLLOOOOLLKddK",
    "KdddKLLLLLLKdddK",
    "KddddKKKKKKddddK",
    ".KKKKKKKKKKKKKK.",
]
PAL = {'K': K, 'c': C('#c9ced6'), 'd': C('#2b2b35'), 'W': C('#9fd3f0'), 'L': C('#5c6b7a'),
       'O': C('#3d6fb0'), 'h': C('#e9f6fa'), 'r': C('#d1495b')}

RES = 'android/app/src/main/res'
DENSITIES = [('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]


def sprite(img, x, y, scale=1):
    for j, row in enumerate(CAMERA):
        assert len(row) == 16, (j, row)
        for i, ch in enumerate(row):
            if ch != '.':
                for dy in range(scale):
                    for dx in range(scale):
                        img.putpixel((x + i * scale + dx, y + j * scale + dy), PAL[ch])


def big(img, factor):
    return img.resize((int(img.width * factor), int(img.height * factor)), Image.NEAREST)


SIL, SIL_L, SIL_D = C('#c9ced6'), C('#eef1f5'), C('#8a8f99')
BLK, BLK_L, BLK_D = C('#2a2c33'), C('#3c3f48'), C('#1d1f25')
RED = C('#e0303f')
NAVY = C('#1f2a44')
NAVY_D = C('#16203a')


def camera():
    """Front view of a retro pixel SLR (40 x 32): pentaprism hump with a gold badge, speed dial,
    red shutter button, silver plates, textured black body and a big lens with a gold ring."""
    W, H = 40, 32
    im=Image.new('RGBA',(W,H),(0,0,0,0)); p=im.putpixel
    def rect(x,y,w,h,c):
        for i in range(x,x+w):
            for j in range(y,y+h):
                if 0<=i<W and 0<=j<H: p((i,j),c)
    def box(x,y,w,h,fill): rect(x,y,w,h,K); rect(x+1,y+1,w-2,h-2,fill)
    # pentaprism hump (trapezoid)
    for j in range(0,8):
        half=5+j//2 if j<7 else 9
        x0=20-half; x1=20+half
        rect(x0,j,x1-x0,1,K)
        if j>0: rect(x0+1,j,x1-x0-2,1,SIL if j<4 else SIL_D)
    rect(16,1,8,1,SIL_L)
    box(17,4,6,3,BLK); rect(18,5,4,1,YELLOW)  # brand plate
    # top dials
    box(4,4,7,4,SIL); rect(5,5,5,1,SIL_L); rect(6,6,1,1,K); rect(8,6,1,1,K)   # speed dial
    box(29,5,6,3,SIL); rect(30,6,4,1,SIL_L)       # advance lever base
    box(31,2,3,4,RED); rect(32,3,1,1,C('#ff8a95'))  # shutter button
    # top plate
    box(1,8,38,4,SIL); rect(2,9,36,1,SIL_L); rect(2,11,36,1,SIL_D)
    # body leatherette
    box(1,11,38,18,BLK)
    for j in range(12,28):
        for i in range(2,38):
            if (i+j*3)%5==0: p((i,j),BLK_L)
            elif (i*2+j)%7==0: p((i,j),BLK_D)
    # strap lugs
    rect(0,13,1,3,SIL_D); rect(39,13,1,3,SIL_D)
    # self timer lever + red dot
    box(4,14,4,4,SIL); rect(5,15,2,1,SIL_L)
    p((33,15),RED); p((34,15),RED)
    # bottom plate
    box(1,27,38,4,SIL); rect(2,28,36,1,SIL_L); rect(2,29,36,1,SIL_D)
    # lens
    cx,cy=19.5,19.5
    for y in range(H):
        for x in range(W):
            r=math.hypot(x-cx,y-cy); deg=(math.degrees(math.atan2(y-cy,x-cx))+360)%360
            if r>11.6: continue
            if r>10.8: col=K
            elif r>9.2:  # silver knurled mount ring
                col=SIL_L if (int(deg//15)%2==0 and y<cy) else (SIL if int(deg//15)%2==0 else SIL_D)
            elif r>8.4: col=K
            elif r>6.8:
                col=BLK_L if y<cy else BLK
                if 7.2<r<8.0 and int(deg)%40<8 and 190<deg<350: col=C('#e6e9ee')
            elif r>6.2: col=YELLOW if 200<deg<340 else C('#a07a22')   # yellow accent ring
            elif r>5.6: col=K
            else:
                col=C('#3456a6') if r>3.6 else (C('#4a74c9') if r>1.6 else C('#0b0f1c'))
                if 200<deg<255 and 2.4<r<5.0: col=C('#e9f6fa')
                elif 190<deg<265 and 1.8<r<5.4: col=C('#9fd3f0')
                elif 25<deg<55 and 3.0<r<4.8: col=C('#c86bd6')
            p((x,y),col)
    return im


IRIS_BG = C('#f2c14e')      # yellow tile, the game's highlight colour (= @color/ic_launcher_background)
IRIS_BG_D = C('#c9952b')
IRIS_FG = C('#f5ecd2')      # the symbol is drawn light (cream) on the dark tile
BLADE, BLADE_ALT = C('#17181d'), C('#22242b')
SEAM = C('#f5ecd2')         # the light gaps between blades (cream)


def iris(size, radius, blades=8, opening=0.42, curve=0.0, turn=0.2, ring=True, solid=IRIS_FG, light=None):
    """An iris shutter, [size] x [size] pixels — our own pixel take on the classic aperture symbol:
    [blades] straight blades ([solid]) with thin seams round a polygon hole ([light]; None = see-through), inside a ring with a gap. Each pixel is sampled 4 x 4 times so the thin
    seams stay unbroken."""
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    c = (size - 1) / 2
    sec = 2 * math.pi / blades
    ring_w, gap_w = (radius * 0.13, radius * 0.08) if ring else (0, 0)
    inner = radius - ring_w - gap_w  # the blades end here
    ap = opening * inner
    h = ap / math.cos(sec / 2)
    seam_w = 0.5  # half width of a seam, in pixels

    def kind(px, py):
        dx, dy = px - c, py - c
        r = math.hypot(dx, dy)
        if r > radius:
            return None, 0
        if r > radius - ring_w:
            return 'ring', 0
        if r > inner:
            return 'gap', 0
        ang = math.atan2(dy, dx)
        a = (ang - turn) % sec - sec / 2
        if r * math.cos(a) < ap:
            return 'hole', 0
        sw = math.acos(min(1, ap / max(r, 1e-6))) - curve * max(0, r - h) / inner
        rel = (ang - turn - sec / 2 - sw) % (2 * math.pi)
        k = int(rel // sec)
        into = rel - k * sec
        if into * r < seam_w or (sec - into) * r < seam_w:
            return 'seam', k
        return 'blade', k

    n = 4
    for y in range(size):
        for x in range(size):
            counts = {}
            blade_k = 0
            for j in range(n):
                for i in range(n):
                    t, k = kind(x - 0.5 + (i + 0.5) / n, y - 0.5 + (j + 0.5) / n)
                    counts[t] = counts.get(t, 0) + 1
                    if t == 'blade':
                        blade_k = k
            if counts.get(None, 0) >= n * n / 2:
                continue
            if counts.get('hole', 0) >= n * n / 2:
                col = light  # the hole, the same as the seams
            elif counts.get('seam', 0) + counts.get('gap', 0) >= 7 and counts.get('ring', 0) < n * n / 2:
                col = light
            else:
                col = solid  # ring and blades
            if col is not None:  # None = see-through (the tile shows)
                img.putpixel((x, y), col)
    return img


def legacy_icon():
    """48 x 48 (1 px per dp): yellow rounded tile with the iris."""
    img = Image.new('RGBA', (48, 48), (0, 0, 0, 0))
    for y in range(48):
        for x in range(48):
            corner = min(x, 47 - x) + min(y, 47 - y)
            if corner >= 4:
                img.putpixel((x, y), IRIS_BG if y < 44 else IRIS_BG_D)
    ir = iris(40, 19.4, solid=BLADE, light=SEAM)
    img.paste(ir, (4, 3), ir)
    return img


def adaptive_foreground():
    """54 x 54 (108 dp at 0.5 px/dp): the iris centred in the safe zone on a solid yellow square. The
    yellow is painted into the foreground too (not only @color/ic_launcher_background), because some
    launchers swap in their own light background behind adaptive icons."""
    img = Image.new('RGBA', (54, 54), IRIS_BG)
    ir = iris(36, 17.4, solid=BLADE, light=SEAM)
    img.paste(ir, (9, 9), ir)
    return img


if __name__ == '__main__':
    logo = Image.new('RGBA', (16, 12), (0, 0, 0, 0))
    sprite(logo, 0, 0)
    logo.save('assets/images/logo.png')

    icon = legacy_icon()
    fg = adaptive_foreground()
    for name, d in DENSITIES:
        folder = os.path.join(RES, f'mipmap-{name}')
        os.makedirs(folder, exist_ok=True)
        big(icon, d).save(os.path.join(folder, 'ic_launcher.png'))            # 48 dp
        big(fg, 2 * d).save(os.path.join(folder, 'ic_launcher_foreground.png'))  # 108 dp

    os.makedirs(os.path.join(RES, 'drawable-nodpi'), exist_ok=True)
    # launch screen logo (before Android 12): the same aperture as the icon, on the yellow @color/launch_bg
    big(iris(40, 19.4, solid=BLADE, light=SEAM), 5).save(os.path.join(RES, 'drawable-nodpi', 'launch_logo.png'))

    prev = Image.new('RGBA', (48 * 4 + 54 * 4 + 30, 54 * 4 + 20), INK)
    prev.paste(big(icon, 4), (10, 10), big(icon, 4))
    tile = Image.new('RGBA', (54, 54), IRIS_BG)
    tile.paste(fg, (0, 0), fg)
    prev.paste(big(tile, 4), (48 * 4 + 20, 10))
    prev.save('tools/app_icon_preview.png')
    print('ok')
