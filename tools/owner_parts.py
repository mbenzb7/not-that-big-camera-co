"""Character parts in a cartoon (chibi) style: 12 x 18 pixel layers with a big head and big shiny
eyes, shared by the preview script and the Dart code generator. The game draws the office at a
coarse pixel size (see tools/draw_office.py), so these small sprites read like an 8-bit cartoon.

Each layer is (first_row, [rows]); '.' is transparent. Role letters are coloured by the game:
K outline, S skin, s skin shade, H hair, h hair shade, T top, t top shade, W white,
B bottom, b bottom shade, F shoe, f shoe shade, E eye, M mouth, P blush.

Draw order: hair back → body → bottoms → top → shoes → face → hair front.
Run `python tools/owner_parts.py` to regenerate lib/owner_parts.dart and a preview sheet.
"""

W, H = 12, 18

# rows 1-8 head (big), 9 neck, 10-14 body and arms, 15-16 legs, 17 feet
BODY = (0, [
    "............",
    "...KKKKKK...",
    "..KSSSSSSK..",
    ".KSSSSSSSSK.",
    ".KSSSSSSSSK.",
    "KsSSSSSSSSsK",
    "KsSSSSSSSSsK",
    ".KSSSSSSSSK.",
    "..KSSSSSSK..",
    "...KKSSKK...",
    "..KSSSSSSK..",
    ".KSKSSSSKSK.",
    ".KSKSSSSKSK.",
    ".KsKSSSSKsK.",
    "...KSSSSK...",
    "...KSKKSK...",
    "...KSKKSK...",
    "...KKKKKK...",
])

# Big eyes with a white shine, rosy cheeks, a small mouth
FACE = {
    'male': (5, [
        "...WE..WE...",
        "...EE..EE...",
        "..P..MM..P..",
    ]),
    'female': (4, [
        "..KK....KK..",
        "...WE..WE...",
        "...EE..EE...",
        "..P..MM..P..",
    ]),
}

# (id, Thai label, back layer or None, front layer)
HAIR = [
    ('short', 'สั้น', None, (0, [
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        ".KHHhHHhHHK.",
        ".KH......HK.",
    ])),
    ('spiky', 'ตั้งชี้', None, (0, [
        ".K..K..K..K.",
        ".KHKHKKHKHK.",
        ".KHHHHHHHHK.",
        ".KHHHHHHHHK.",
        ".KHH.HH.HHK.",
    ])),
    ('buzz', 'เกรียน', None, (1, [
        "...KKKKKK...",
        "..KhhhhhhK..",
        ".Kh......hK.",
    ])),
    ('side', 'แสกข้าง', None, (0, [
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        ".KHHHHHH.HK.",
        ".KHHh....HK.",
    ])),
    ('bob', 'บ็อบ', None, (0, [
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        "KHHHHHHHHHHK",
        "KHH......HHK",
        "KHh......hHK",
        "KHh......hHK",
        "KHH......HHK",
        "KKK......KKK",
    ])),
    ('long', 'ยาว', (9, [
        "KHHHHHHHHHHK",
        "KHHHHHHHHHHK",
        "KHHHHHHHHHHK",
        "KKKKKKKKKKKK",
    ]), (0, [
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        "KHHHHHHHHHHK",
        "KHH......HHK",
        "KHh......hHK",
        "KHh......hHK",
        "KHH......HHK",
        "KHH......HHK",
        "KHK......KHK",
    ])),
    ('ponytail', 'หางม้า', (0, [
        "........KKK.",
        ".......KHHHK",
        ".........KHK",
        "..........K.",
    ]), (0, [
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        ".KHHHHHHHHK.",
        ".KHH....HHK.",
    ])),
    ('bun', 'มวยผม', None, (0, [
        "....KHHK....",
        "..KKHhhHKK..",
        ".KHHHHHHHHK.",
        ".KHHHHHHHHK.",
        ".KHH....HHK.",
    ])),
]

# (id, Thai label, layer)
TOPS = [
    ('tshirt', 'เสื้อยืด', (10, [
        "..KTTTTTTK..",
        ".KTKTTTTKTK.",
        ".KtKTTTTKtK.",
        "...KTTTTK...",
        "...KttttK...",
    ])),
    ('longsleeve', 'แขนยาว', (10, [
        "..KTTTTTTK..",
        ".KTKTTTTKTK.",
        ".KTKTTTTKTK.",
        ".KtKTTTTKtK.",
        "...KttttK...",
    ])),
    ('collar', 'เชิ้ตปก', (10, [
        "..KWWTTWWK..",
        ".KTKTWWTKTK.",
        ".KtKTKKTKtK.",
        "...KTWWTK...",
        "...KttttK...",
    ])),
    ('sweater', 'สเวตเตอร์', (10, [
        "..KttttttK..",
        ".KTKTTTTKTK.",
        ".KWKWWWWKWK.",
        ".KtKTTTTKtK.",
        "...KttttK...",
    ])),
    ('jacket', 'แจ็กเก็ต', (10, [
        "..KTWWWWTK..",
        ".KTKTWWTKTK.",
        ".KTKTWWTKTK.",
        ".KtKTWWTKtK.",
        "...KtKKtK...",
    ])),
]

BOTTOMS = [
    ('pants', 'กางเกงขายาว', (14, [
        "...KBBBBK...",
        "...KBKKBK...",
        "...KbKKbK...",
    ])),
    ('shorts', 'กางเกงขาสั้น', (14, [
        "...KBBBBK...",
        "...KbKKbK...",
    ])),
    ('skirt', 'กระโปรงสั้น', (14, [
        "..KBBBBBBK..",
        ".KBbBBBBbBK.",
    ])),
    ('longskirt', 'กระโปรงยาว', (14, [
        "..KBBBBBBK..",
        ".KBBBBBBBBK.",
        ".KbbbbbbbbK.",
    ])),
]

SHOES = [
    ('sneakers', 'ผ้าใบ', (17, [
        "..KFWKKWFK..",
    ])),
    ('boots', 'บูท', (15, [
        "...KFKKFK...",
        "...KfKKfK...",
        "..KFFKKFFK..",
    ])),
    ('sandals', 'รองเท้าแตะ', (17, [
        "..KSFKKFSK..",
    ])),
]

# Colour choices (main colour; the shade is computed by darkening)
SKINS = ['#f5cba7', '#e8b583', '#c68642', '#8d5524']
HAIR_COLORS = ['#2b2118', '#9a5a26', '#ffcf4a', '#d9452f', '#c4cbd6', '#ff8fbf', '#3f86e8']
CLOTH_COLORS = ['#e8414f', '#2f8fd8', '#3dbb6a', '#ffc93c', '#8e5bd6', '#f6f3ea', '#2b2b35', '#a8652e', '#2e4a8a']
SHOE_COLORS = ['#2b2b35', '#8b5a2b', '#f1efe8', '#d1495b']

FIXED = {'K': '#1b1420', 'E': '#1b1420', 'W': '#fff6e6', 'M': '#c0645a', 'P': '#f4a6a6'}


def _check(name, layer):
    top, rows = layer
    assert top + len(rows) <= H, (name, 'too tall')
    for r in rows:
        assert len(r) == W, (name, repr(r), len(r))


for n, l in [('body', BODY)] + [(k, v) for k, v in FACE.items()] \
        + [(h[0], h[3]) for h in HAIR] + [(h[0] + '-back', h[2]) for h in HAIR if h[2]] \
        + [(t[0], t[2]) for t in TOPS] + [(b[0], b[2]) for b in BOTTOMS] + [(s[0], s[2]) for s in SHOES]:
    _check(n, l)


def shade(hexcol, f=0.72):
    h = hexcol.lstrip('#')
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return '#%02x%02x%02x' % (int(r * f), int(g * f), int(b * f))


def render(look):
    """look: dict gender, hair, hairColor, skin, top, topColor, bottom, bottomColor, shoes, shoeColor (indexes)."""
    from PIL import Image
    pal = dict(FIXED)
    pal['S'] = SKINS[look['skin']]; pal['s'] = shade(pal['S'], 0.85)
    pal['H'] = HAIR_COLORS[look['hairColor']]; pal['h'] = shade(pal['H'])
    pal['T'] = CLOTH_COLORS[look['topColor']]; pal['t'] = shade(pal['T'])
    pal['B'] = CLOTH_COLORS[look['bottomColor']]; pal['b'] = shade(pal['B'])
    pal['F'] = SHOE_COLORS[look['shoeColor']]; pal['f'] = shade(pal['F'])
    hair = HAIR[look['hair']]
    layers = [hair[2], BODY, BOTTOMS[look['bottom']][2], TOPS[look['top']][2], SHOES[look['shoes']][2],
              FACE[look['gender']], hair[3]]
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    px = img.load()
    for layer in layers:
        if not layer:
            continue
        top, rows = layer
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != '.':
                    c = pal[ch].lstrip('#')
                    px[i, top + j] = (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), 255)
    return img


def dart_layer(layer):
    if not layer:
        return 'null'
    top, rows = layer
    inner = ', '.join("'%s'" % r for r in rows)
    return 'OwnerLayer(%d, [%s])' % (top, inner)


def write_dart(path):
    def parts(name, items, layer_index):
        lines = ['const List<OwnerPart> %s = [' % name]
        for it in items:
            lines.append("  OwnerPart('%s', '%s', %s)," % (it[0], it[1], dart_layer(it[layer_index])))
        lines.append('];')
        return '\n'.join(lines)

    def colors(name, values):
        return 'const List<int> %s = [%s];' % (name, ', '.join('0xFF' + v.lstrip('#').upper() for v in values))

    hair_lines = ['const List<OwnerHair> ownerHair = [']
    for h in HAIR:
        hair_lines.append("  OwnerHair('%s', '%s', back: %s, front: %s)," % (h[0], h[1], dart_layer(h[2]), dart_layer(h[3])))
    hair_lines.append('];')

    out = [
        '// GENERATED by tools/owner_parts.py: edit the Python file and re-run it, not this file.',
        '// %d x %d pixel layers for people (cartoon / chibi). Letters are colour roles (see OwnerSprite).' % (W, H),
        '',
        'class OwnerLayer {',
        '  const OwnerLayer(this.top, this.rows);',
        '  final int top; // first row on the sprite',
        '  final List<String> rows;',
        '}',
        '',
        'class OwnerPart {',
        '  const OwnerPart(this.id, this.label, this.layer);',
        '  final String id;',
        '  final String label;',
        '  final OwnerLayer layer;',
        '}',
        '',
        'class OwnerHair {',
        '  const OwnerHair(this.id, this.label, {this.back, required this.front});',
        '  final String id;',
        '  final String label;',
        '  final OwnerLayer? back;',
        '  final OwnerLayer front;',
        '}',
        '',
        'const int ownerW = %d;' % W,
        'const int ownerH = %d;' % H,
        '',
        'const OwnerLayer ownerBody = %s;' % dart_layer(BODY),
        'const OwnerLayer ownerFaceMale = %s;' % dart_layer(FACE['male']),
        'const OwnerLayer ownerFaceFemale = %s;' % dart_layer(FACE['female']),
        '',
        '\n'.join(hair_lines),
        '',
        parts('ownerTops', TOPS, 2),
        '',
        parts('ownerBottoms', BOTTOMS, 2),
        '',
        parts('ownerShoes', SHOES, 2),
        '',
        colors('ownerSkins', SKINS),
        colors('ownerHairColors', HAIR_COLORS),
        colors('ownerClothColors', CLOTH_COLORS),
        colors('ownerShoeColors', SHOE_COLORS),
        '',
        'const Map<String, int> ownerFixedColors = {%s};' % ', '.join(
            "'%s': 0xFF%s" % (k, v.lstrip('#').upper()) for k, v in FIXED.items()),
        '',
    ]
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))


if __name__ == '__main__':
    import os
    import random
    from PIL import Image

    here = os.path.dirname(os.path.abspath(__file__))
    write_dart(os.path.join(here, '..', 'lib', 'owner_parts.dart'))

    # Preview sheet: every hair style, top, bottom and shoe, plus random looks (not used by the game).
    looks = []
    for i in range(len(HAIR)):
        looks.append(dict(gender='female' if i >= 4 else 'male', hair=i, hairColor=i % len(HAIR_COLORS), skin=i % 4,
                          top=i % len(TOPS), topColor=i, bottom=i % len(BOTTOMS), bottomColor=(i + 3) % 9,
                          shoes=i % len(SHOES), shoeColor=i % 4))
    rnd = random.Random(5)
    for _ in range(9):
        looks.append(dict(gender=rnd.choice(['male', 'female']), hair=rnd.randrange(len(HAIR)),
                          hairColor=rnd.randrange(len(HAIR_COLORS)), skin=rnd.randrange(4), top=rnd.randrange(len(TOPS)),
                          topColor=rnd.randrange(9), bottom=rnd.randrange(len(BOTTOMS)), bottomColor=rnd.randrange(9),
                          shoes=rnd.randrange(len(SHOES)), shoeColor=rnd.randrange(4)))
    scale = 5
    sheet = Image.new('RGBA', (len(looks) * (W * scale + 6), H * scale + 6), (60, 72, 100, 255))
    for n, lk in enumerate(looks):
        im = render(lk).resize((W * scale, H * scale), Image.NEAREST)
        sheet.paste(im, (n * (W * scale + 6) + 3, 3), im)
    out = os.environ.get('OWNER_PREVIEW', os.path.join(here, 'owner_preview.png'))
    sheet.save(out)
    print('wrote lib/owner_parts.dart and', out)
