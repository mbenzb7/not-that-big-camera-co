"""Owner character parts: 16 x 32 pixel layers, shared by the preview script and the Dart code generator.

Each layer is (first_row, [rows]); '.' is transparent. Role letters are coloured by the game:
K outline, S skin, s skin shade, H hair, h hair shade, T top, t top shade, W white,
B bottom, b bottom shade, F shoe, f shoe shade, E eye, M mouth, P blush.

Draw order: hair back → body → bottoms → top → shoes → face → hair front.
Run `python tools/owner_parts.py` to regenerate lib/owner_parts.dart and a preview sheet.
"""

W, H = 16, 32

BODY = (0, [
    "................",
    "....KKKKKKKK....",
    "...KSSSSSSSSK...",
    "..KSSSSSSSSSSK..",
    "..KSSSSSSSSSSK..",
    "..KSSSSSSSSSSK..",
    ".KsSSSSSSSSSSsK.",
    ".KsSSSSSSSSSSsK.",
    "..KSSSSSSSSSSK..",
    "..KSSSSSSSSSSK..",
    "...KSSSSSSSSK...",
    "....KKSSSSKK....",
    "......KssK......",
    "....KKSSSSKK....",
    "...KSSSSSSSSK...",
    "..KSSSSSSSSSSK..",
    ".KSKSSSSSSSSKSK.",
    ".KSKSSSSSSSSKSK.",
    ".KSKSSSSSSSSKSK.",
    ".KsKSSSSSSSSKsK.",
    ".KKKSSSSSSSSKKK.",
    "...KSSSSSSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "...KSSSKKSSSK...",
    "..KSSSSKKSSSSK..",
    "..KsSSSKKsSSSK..",
    "..KKKKKKKKKKKK..",
])

FACE = {
    'male': (7, [
        ".....E....E.....",
        ".....E....E.....",
        "................",
        ".......MM.......",
    ]),
    'female': (6, [
        "....K......K....",
        ".....E....E.....",
        ".....E....E.....",
        "....P......P....",
        ".......MM.......",
    ]),
}

# (id, Thai label, back layer or None, front layer)
HAIR = [
    ('short', 'สั้น', None, (0, [
        "....KKKKKKKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHhHH..HHhHK..",
        "..KH........HK..",
    ])),
    ('spiky', 'ตั้งชี้', None, (0, [
        "..K..KK..KK..K..",
        "..KHKHHKKHHKHK..",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHHH.HH.HHHK..",
        "..KH........HK..",
    ])),
    ('buzz', 'เกรียน', None, (1, [
        "....KKKKKKKK....",
        "...KhhhhhhhhK...",
        "..KhhhhhhhhhhK..",
        "..Kh........hK..",
    ])),
    ('side', 'แสกข้าง', None, (0, [
        "....KKKKKKKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHH..HK..",
        "..KHHHh.....HK..",
        "..KHh.......HK..",
    ])),
    ('bob', 'บ็อบ', None, (0, [
        "....KKKKKKKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        ".KHHHHHHHHHHHHK.",
        ".KHH........HHK.",
        ".KHh........hHK.",
        ".KHh........hHK.",
        ".KHH........HHK.",
        ".KHH........HHK.",
        ".KKK........KKK.",
    ])),
    ('long', 'ยาว', (10, [
        ".KHHHHHHHHHHHHK.",
        ".KHHHHHHHHHHHHK.",
        ".KHHHHHHHHHHHHK.",
        ".KHHHHHHHHHHHHK.",
        ".KKKKKKKKKKKKKK.",
    ]), (0, [
        "....KKKKKKKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        ".KHHHHHHHHHHHHK.",
        ".KHH........HHK.",
        ".KHh........hHK.",
        ".KHh........hHK.",
        ".KHH........HHK.",
        ".KHH........HHK.",
        ".KHH........HHK.",
        ".KHh........hHK.",
        ".KHh........hHK.",
        ".KHH........HHK.",
        ".KKK........KKK.",
    ])),
    ('ponytail', 'หางม้า', (2, [
        "..............K.",
        ".............KHK",
        ".............KHK",
        "............KHhK",
        "............KHhK",
        "............KHHK",
        ".............KHK",
        "..............K.",
    ]), (0, [
        "....KKKKKKKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHH......HHK..",
        "..KH........HK..",
    ])),
    ('bun', 'มวยผม', None, (0, [
        "......KHHK......",
        "....KKHhhHKK....",
        "...KHHHHHHHHK...",
        "..KHHHHHHHHHHK..",
        "..KHHHHHHHHHHK..",
        "..KHHH....HHHK..",
        "..KH........HK..",
    ])),
]

# (id, Thai label, layer)
TOPS = [
    ('tshirt', 'เสื้อยืด', (13, [
        "....KKTTTTKK....",
        "...KTTTTTTTTK...",
        "..KTTTTTTTTTTK..",
        ".KTKTTTTTTTTKTK.",
        ".KtKTTTTTTTTKtK.",
        "...KTTTTTTTTK...",
        "...KTTTTTTTTK...",
        "...KTTTTTTTTK...",
        "...KttttttttK...",
    ])),
    ('longsleeve', 'แขนยาว', (13, [
        "....KKTTTTKK....",
        "...KTTTTTTTTK...",
        "..KTTTTTTTTTTK..",
        ".KTKTTTTTTTTKTK.",
        ".KTKTTTTTTTTKTK.",
        ".KTKTTTTTTTTKTK.",
        ".KtKTTTTTTTTKtK.",
        "...KTTTTTTTTK...",
        "...KttttttttK...",
    ])),
    ('collar', 'เชิ้ตปก', (13, [
        "....KWWKKWWK....",
        "...KTWWTTWWTK...",
        "..KTTTTWWTTTTK..",
        ".KTKTTTKKTTTKTK.",
        ".KtKTTTWWTTTKtK.",
        "...KTTTKKTTTK...",
        "...KTTTWWTTTK...",
        "...KTTTKKTTTK...",
        "...KttttttttK...",
    ])),
    ('sweater', 'สเวตเตอร์', (13, [
        "....KKttttKK....",
        "...KTTTTTTTTK...",
        "..KTTTTTTTTTTK..",
        ".KTKWWWWWWWWKTK.",
        ".KTKTTTTTTTTKTK.",
        ".KWKWWWWWWWWKWK.",
        ".KtKTTTTTTTTKtK.",
        "...KTTTTTTTTK...",
        "...KttttttttK...",
    ])),
    ('jacket', 'แจ็กเก็ต', (13, [
        "....KKTWWTKK....",
        "...KTTTWWTTTK...",
        "..KTTTKWWKTTTK..",
        ".KTKTTKWWKTTKTK.",
        ".KTKTTKWWKTTKTK.",
        ".KTKTTKWWKTTKTK.",
        ".KtKTTKWWKTTKtK.",
        "...KTTKWWKTTK...",
        "...KttKKKKttK...",
    ])),
]

BOTTOMS = [
    ('pants', 'กางเกงขายาว', (21, [
        "...KBBBBBBBBK...",
        "...KBBBKKBBBK...",
        "...KBBBKKBBBK...",
        "...KBBBKKBBBK...",
        "...KBBBKKBBBK...",
        "...KBBBKKBBBK...",
        "...KbBBKKBBbK...",
        "...KbbbKKbbbK...",
    ])),
    ('shorts', 'กางเกงขาสั้น', (21, [
        "...KBBBBBBBBK...",
        "...KBBBKKBBBK...",
        "...KbbbKKbbbK...",
        "...KKKKKKKKKK...",
    ])),
    ('skirt', 'กระโปรงสั้น', (21, [
        "...KBBBBBBBBK...",
        "..KBBBBBBBBBBK..",
        "..KBbBBBBBBbBK..",
        ".KBbBBBBBBBBbBK.",
        ".KKKKKKKKKKKKKK.",
    ])),
    ('longskirt', 'กระโปรงยาว', (21, [
        "...KBBBBBBBBK...",
        "..KBBBBBBBBBBK..",
        "..KBBBBBBBBBBK..",
        "..KBbBBBBBBbBK..",
        ".KBBbBBBBBBbBBK.",
        ".KBBbBBBBBBbBBK.",
        ".KbbbbbbbbbbbbK.",
        ".KKKKKKKKKKKKKK.",
    ])),
]

SHOES = [
    ('sneakers', 'ผ้าใบ', (28, [
        "...KFFFKKFFFK...",
        "..KFFFFKKFFFFK..",
        "..KWWWWKKWWWWK..",
        "..KKKKKKKKKKKK..",
    ])),
    ('boots', 'บูท', (25, [
        "...KFFFKKFFFK...",
        "...KFFFKKFFFK...",
        "...KFFFKKFFFK...",
        "...KfffKKfffK...",
        "..KFFFFKKFFFFK..",
        "..KfFFFKKfFFFK..",
        "..KKKKKKKKKKKK..",
    ])),
    ('sandals', 'รองเท้าแตะ', (29, [
        "..KSFSSKKSFSSK..",
        "..KFFFFKKFFFFK..",
        "..KKKKKKKKKKKK..",
    ])),
]

# Colour choices (main colour; the shade is computed by darkening)
SKINS = ['#f5cba7', '#e8b583', '#c68642', '#8d5524']
HAIR_COLORS = ['#2b2118', '#8b5a2b', '#e0b84a', '#b5452f', '#b9bec7', '#e78fb3', '#4f7cc9']
CLOTH_COLORS = ['#d1495b', '#3d7ea6', '#66a182', '#f2c14e', '#7b5ea7', '#f1efe8', '#2b2b35', '#8b5a2b', '#2e3d5f']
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
        '// 16 x 32 pixel layers for the company owner. Letters are colour roles (see OwnerSprite).',
        '',
        'class OwnerLayer {',
        '  const OwnerLayer(this.top, this.rows);',
        '  final int top; // first row on the 32-row sprite',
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
