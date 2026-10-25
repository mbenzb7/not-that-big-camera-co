"""Product icons for the newer product types (16 x 16, same look as tools/draw_pixel_art.py).

Run from the project folder:  python tools/draw_product_icons2.py
Writes assets/images/ic_<id>.png for action (waterproof), actioncam, instant, medium, fisheye, macro, gimbal, drone
and res_<id>.png for research that unlocks a spec (af, stabilization, fullframe, video8k),
and tools/icons2_preview.png. Each icon is 16 rows of letters; '.' is transparent.
(Kept apart from draw_pixel_art.py so the other art is never redrawn by accident.)
"""
import os

from PIL import Image

PAL = {
    'K': '#1b1420',  # outline
    'c': '#c9ced6', 'C': '#e6e9ee',  # silver
    'd': '#2b2b35', 'G': '#5c6b7a',  # black body, dark grey
    'L': '#5c6b7a', 'O': '#3d6fb0', 'W': '#cfe7ef',  # lens ring, glass, glint
    'r': '#d1495b', 'y': '#f2c14e', 'g': '#66a182', 'b': '#3d7ea6', 'o': '#e07a5f',
    'w': '#f4f1e8', 'e': '#d8d2c2',  # cream body
    'P': '#7fb3d8',  # light blue (water, screen)
}

ICONS = {
    # action camera (2004+): a tiny black box (much smaller than other cameras), front screen, lens, REC dot
    'actioncam': [
        "................",
        "................",
        "................",
        "................",
        "......r.........",
        "...KKKKKKKKKK...",
        "...KdddddKKKK...",
        "...KdPPPdKLLLK..",
        "...KdPWPdKLOLK..",
        "...KdPPPdKLWLK..",
        "...KdddddKLLLK..",
        "...KddddddKKK...",
        "...KKKKKKKKKK...",
        "................",
        "................",
        "................",
    ],
    # waterproof camera (1980s compact): chunky yellow body, sealed lens, strap lug, bubbles
    'action': [
        "...........P....",
        "............P...",
        ".KKKKKKKKKKKKK..",
        ".KyyyyyyyyKKyyK.",
        ".KyyyyyyyyKWKyK.",
        ".KyyKKKKKyKKKyK.",
        ".KyKGGGGGKyyyyK.",
        ".KyKGLLLGKyyyyK.",
        ".KyKGLOLGKyrryK.",
        ".KyKGLWLGKyrryK.",
        ".KyKGLLLGKyyyyK.",
        ".KyKGGGGGKyyyyK.",
        ".KyyKKKKKyyyyyK.",
        ".KddddddddddddK.",
        ".KKKKKKKKKKKKKK.",
        "................",
    ],
    # instant camera: cream box, rainbow stripe, lens, photo coming out
    'instant': [
        "................",
        ".KKKKKKKKKKKKKK.",
        ".KwwwwwwwwKKKwK.",
        ".KwwwwwwwwKWKwK.",
        ".KwwwKKKKwKKKwK.",
        ".KwwKLLLLKwwwwK.",
        ".KrrKLOOLKrrrrK.",
        ".KyyKLOWLKyyyyK.",
        ".KggKLLLLKggggK.",
        ".KbbbKKKKbbbbbK.",
        ".KeeeeeeeeeeeeK.",
        ".KKKKKKKKKKKKKK.",
        "...KwwwwwwwwK...",
        "...KwPPPPPPwK...",
        "...KwwwwwwwwK...",
        "...KKKKKKKKKK...",
    ],
    # medium format: boxy body, waist-level finder on top, big lens
    'medium': [
        "................",
        "...KKKKKKKKKK...",
        "...KGGGGGGGGK...",
        "...KKKKKKKKKK...",
        "..KccccccccccK..",
        "..KcKKKKKKKKcK..",
        "..KcKddddddKcK..",
        "..KdKLLLLLLKdK..",
        "..KdKLOOOOLKdK..",
        "..KdKLOWOOLKdK..",
        "..KdKLOOOOLKdK..",
        "..KdKLLLLLLKdK..",
        "..KcKKKKKKKKcK..",
        "..KccccccccccK..",
        "..KKKKKKKKKKKK..",
        "................",
    ],
    # fisheye lens: short barrel, big bulging front glass
    'fisheye': [
        "................",
        "................",
        ".....KKKKKK.....",
        "...KKWWOOOOKK...",
        "..KWWOOOOOOOOK..",
        "..KWOOOOOOOOOK..",
        ".KdKKKKKKKKKKdK.",
        ".KddddddddddddK.",
        ".KdrdddddddddrK.",
        ".KddddddddddddK.",
        "..KGGGGGGGGGGK..",
        "..KccccccccccK..",
        "..KKKKKKKKKKKK..",
        "................",
        "................",
        "................",
    ],
    # macro lens: long barrel with a ruler scale, small front, a flower
    'macro': [
        "................",
        "................",
        "...KKKKKKKKK....",
        "..KLLLLLLLLLK...",
        "..KLOOOOOOOLK...",
        "..KLOWOOOOOLK...",
        "..KLOOOOOOOLK...",
        "..KLLLLLLLLLK...",
        "..KdddddddddK...",
        "..KdwdwdwdwdK...",
        "..KdddddddddK...",
        "..KgdddddddgK.r.",
        "..KcccccccccKrwr",
        "..KKKKKKKKKKK.r.",
        "..............g.",
        "..............g.",
    ],
    # gimbal: handle, motor arms, phone clamped on top
    'gimbal': [
        "................",
        "..KKKKKKKKKKKK..",
        "..KdPPPPPPPPdK..",
        "..KKKKKKKKKKKK..",
        "....KGK..KGK....",
        "....KGKKKKGK....",
        "....KGGGGGGK....",
        "....KKKGKKKK....",
        "......KGK.......",
        ".....KdddK......",
        ".....KdrdK......",
        ".....KdddK......",
        ".....KdddK......",
        ".....KdddK......",
        ".....KKKKK......",
        "................",
    ],
    # camera drone: four rotors, body, camera under it
    'drone': [
        "................",
        ".KKKK......KKKK.",
        "..KK........KK..",
        "...K........K...",
        "...KK......KK...",
        "....KKKKKKKK....",
        "....KcccccrK....",
        "....KccccccK....",
        "...KKKKKKKKKK...",
        "...K..KddK..K...",
        "..KK..KOOK..KK..",
        ".KKKK.KKKK.KKKK.",
        "................",
        "................",
        "................",
        "................",
    ],
}


# Research that unlocks a spec instead of a product (shown on the research screen as res_<id>.png).
# Drawn dark on clear so they read on the yellow / green / cream boxes behind them.
def _video8k():
    g = [list('................') for _ in range(16)]
    for x in range(1, 15):
        g[2][x] = g[12][x] = 'K'
    for y in range(2, 13):
        g[y][1] = g[y][14] = 'K'
    for y in range(3, 12):
        for x in range(2, 14):
            g[y][x] = 'd'
    eight = ["www", "w.w", "www", "w.w", "www"]
    kay = ["w..w", "w.w.", "ww..", "w.w.", "w..w"]
    for j in range(5):
        for i, ch in enumerate(eight[j]):
            if ch == 'w':
                g[5 + j][3 + i] = 'w'
        for i, ch in enumerate(kay[j]):
            if ch == 'w':
                g[5 + j][8 + i] = 'w'
    g[4][12] = 'r'
    g[13][6] = g[13][9] = 'K'
    for x in range(4, 12):
        g[14][x] = 'K'
    return [''.join(r) for r in g]


RESEARCH = {
    # autofocus: viewfinder corner brackets with a red focus point
    'af': [
        "................",
        ".KKKK......KKKK.",
        ".K............K.",
        ".K............K.",
        ".K............K.",
        "................",
        "......KKKK......",
        "......KrrK......",
        "......KrrK......",
        "......KKKK......",
        "................",
        ".K............K.",
        ".K............K.",
        ".K............K.",
        ".KKKK......KKKK.",
        "................",
    ],
    # stabilization: a camera held steady between shake marks
    'stabilization': [
        "................",
        "................",
        "................",
        ".....KKKK.......",
        ".K.KKKccKKKKK.K.",
        "K..KccccccccK..K",
        "K..KddKKKKddK..K",
        "K..KdKLOOLKdK..K",
        "K..KdKOWOOKdK..K",
        "K..KddKKKKddK..K",
        ".K.KKKKKKKKKK.K.",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    # full-frame sensor: a big image chip with pins
    'fullframe': [
        "................",
        "...K.K.K.K.K.K..",
        "..KKKKKKKKKKKK..",
        ".KKGGGGGGGGGGKK.",
        "..KGbbbbbbbbGK..",
        ".KKGbPPPPPPbGKK.",
        "..KGbPWPPPPbGK..",
        ".KKGbPPPPPPbGKK.",
        "..KGbPPPPPPbGK..",
        ".KKGbPPPPPPbGKK.",
        "..KGbbbbbbbbGK..",
        ".KKGGGGGGGGGGKK.",
        "..KKKKKKKKKKKK..",
        "...K.K.K.K.K.K..",
        "................",
        "................",
    ],
    # 8K video: a screen showing 8K with a red REC dot
    'video8k': _video8k(),
}


def C(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def draw(rows):
    assert len(rows) == 16
    img = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for j, row in enumerate(rows):
        assert len(row) == 16, (row, len(row))
        for i, ch in enumerate(row):
            if ch != '.':
                img.putpixel((i, j), C(PAL[ch]))
    return img


if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, '..', 'assets', 'images')
    imgs = []
    for name, rows in ICONS.items():
        im = draw(rows)
        im.save(os.path.join(out, 'ic_%s.png' % name))
        imgs.append(im)
    for name, rows in RESEARCH.items():
        im = draw(rows)
        im.save(os.path.join(out, 'res_%s.png' % name))
        imgs.append(im)
    sheet = Image.new('RGBA', (len(imgs) * 100, 100), (46, 61, 95, 255))
    for k, im in enumerate(imgs):
        big = im.resize((96, 96), Image.NEAREST)
        sheet.paste(big, (k * 100 + 2, 2), big)
    sheet.save(os.environ.get('ICONS2_PREVIEW', os.path.join(here, 'icons2_preview.png')))
    print('ok')
