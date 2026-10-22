"""Special staff from the Andromeda Galaxy recruiting channel: 12 x 18 chibi sprites like
everyone else (big head, big shiny eyes). All characters are original designs.

Run from the project folder:  python tools/special_staff.py
Writes assets/images/sp_<id>.png and tools/special_preview.png (12 characters).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scale2x import scale2x  # noqa: E402
from PIL import Image

OUT = 'assets/images'
SW, SH = 12, 18


def C(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


K = C('#1b1420')
WH = C('#ffffff')

SPRITES = {
    'monkey': ([
        "............",
        "...KKKKKK...",
        "..KFFFFFFK..",
        ".KFFFFFFFFK.",
        "KKFSSSSSSFKK",
        "KSKWESSWEKSK",
        "KSKEESSEEKSK",
        ".KKSSSSSSKK.",
        "..KSSMMSSK..",
        "...KKFFKK...",
        "..KFFSSFFK..",
        ".KFKFSSFKFK.",
        ".KFKFSSFKFK.",
        ".KSKFFFFKSK.",
        "...KFFFFK.K.",
        "...KFKKFKKF.",
        "...KFKKFKFK.",
        "...KSKKSK...",
    ], {'F': C('#8b5a2b'), 'S': C('#f0c99e'), 'W': WH, 'E': K, 'M': C('#6b4423')}),
    'robot': ([
        ".....KK.....",
        "....KRRK....",
        "...KKKKKK...",
        "..KGGGGGGK..",
        ".KGGGGGGGGK.",
        ".KGKKKKKKGK.",
        ".KGBWBBWBGK.",
        ".KGGGGGGGGK.",
        "..KGGKKGGK..",
        "...KKGGKK...",
        "..KGGGGGGK..",
        ".KGKRBYRKGK.",
        ".KGKGGGGKGK.",
        ".KgKGGGGKgK.",
        "...KGGGGK...",
        "...KGKKGK...",
        "...KGKKGK...",
        "..KgggKgggK.",
    ], {'G': C('#c9ced6'), 'g': C('#8a8f99'), 'B': C('#3f86e8'), 'W': C('#e9f6fa'), 'R': C('#e8414f'),
        'Y': C('#ffc93c')}),
    'wizard': ([
        ".....KK.....",
        "....KPPK....",
        "...KPPYPK...",
        "..KPPPPPPK..",
        ".KKKKKKKKKK.",
        "..KWESSWEK..",
        "..KSSSSSSK..",
        "..KWWWWWWK..",
        "...KWWWWK...",
        "....KWWK....",
        "..KPPWWPPK..",
        ".KPKPPPPKPK.",
        ".KPKPYPPKPK.",
        ".KSKPPPPKSK.",
        "..KPPPPPPK..",
        "..KPPPPPPK..",
        "..KppppppK..",
        "..KKKKKKKK..",
    ], {'P': C('#6b4fd1'), 'p': C('#4a35a0'), 'Y': C('#ffc93c'), 'W': C('#f6f3ea'), 'S': C('#f5cba7'), 'E': K}),
    'hero': ([
        "............",
        "...KKKKKK...",
        "..KHHHHHHK..",
        ".KHHHHHHHHK.",
        ".KSSSSSSSSK.",
        ".KKWEKKWEKK.",
        ".KSSSSSSSSK.",
        "..KSSMMSSK..",
        "...KSSSSK...",
        "..RKKSSKKR..",
        ".RKBBYYBBKR.",
        "RKBKBYYBKBKR",
        "RKBKBBBBKBKR",
        "RKSKBBBBKSKR",
        "R..KYYYYK..R",
        "...KBKKBK...",
        "...KBKKBK...",
        "..KRRKKRRK..",
    ], {'H': C('#2b2118'), 'S': C('#f5cba7'), 'B': C('#2f8fd8'), 'R': C('#e8414f'), 'Y': C('#ffc93c'), 'W': WH,
        'E': K, 'M': C('#c0645a')}),
    'alien': ([
        "..K......K..",
        "...K....K...",
        "...KKKKKK...",
        "..KGGGGGGK..",
        ".KGGGGGGGGK.",
        ".KGEEGGEEGK.",
        ".KGEWGGEWGK.",
        ".KGGGGGGGGK.",
        "..KGGMMGGK..",
        "...KKGGKK...",
        "..KSSSSSSK..",
        ".KGKSSSSKGK.",
        ".KGKSYYSKGK.",
        ".KGKSSSSKGK.",
        "...KSSSSK...",
        "...KSKKSK...",
        "...KSKKSK...",
        "..KKKKKKKK..",
    ], {'G': C('#7ed957'), 'S': C('#c9ced6'), 'Y': C('#ffc93c'), 'E': K, 'W': WH, 'M': C('#3a7d2a')}),
    'ninja': ([
        "............",
        "...KKKKKK...",
        "..KNNNNNNK..",
        ".KNNNNNNNNK.",
        ".KRRRRRRRRK.",
        ".KSWESSWESK.",
        ".KNNNNNNNNK.",
        ".KNNNNNNNNK.",
        "..KNNNNNNK..",
        "...KKNNKK.R.",
        "..KNRRRRNKR.",
        ".KNKNNNNKNK.",
        ".KNKNNNNKNK.",
        ".KSKNNNNKSK.",
        "...KRRRRK...",
        "...KNKKNK...",
        "...KNKKNK...",
        "..KKKKKKKK..",
    ], {'N': C('#2b2b35'), 'R': C('#e8414f'), 'S': C('#f5cba7'), 'W': WH, 'E': K}),
    'cat': ([
        ".K........K.",
        ".KOK....KOK.",
        ".KOOKKKKOOK.",
        ".KOOOOOOOOK.",
        ".KOoOOOOoOK.",
        ".KOWEOOWEOK.",
        ".KOEEOOEEOK.",
        "KKOWWPPWWOKK",
        "..KOWWWWOK..",
        "...KKOOKK...",
        "..KOOOOOOK..",
        ".KOKOWWOKOK.",
        ".KOKOWWOKOK.",
        ".KWKOOOOKWK.",
        "...KOOOOK.K.",
        "...KOKKOKKO.",
        "...KOKKOKO..",
        "..KWWKKWWK..",
    ], {'O': C('#f28c28'), 'o': C('#c96a12'), 'W': C('#fff6e6'), 'E': K, 'P': C('#ff8fbf')}),
    'dino': ([
        "....K.K.K...",
        "...KKKKKK...",
        "..KDDDDDDK..",
        ".KDDDDDDDDK.",
        ".KDWEDDWEDK.",
        ".KDEEDDEEDK.",
        ".KDDDDDDDDK.",
        ".KDWDWDWDDK.",
        "..KDDDDDDK..",
        "...KKDDKK...",
        "..KDYYYYDK..",
        ".KDYYYYYYDK.",
        ".KDYYYYYYDK.",
        "..KDYYYYDK..",
        "..KDDDDDDKDK",
        "...KDKKDKDK.",
        "...KDKKDK...",
        "..KDDKKDDK..",
    ], {'D': C('#3dbb6a'), 'Y': C('#ffe08a'), 'W': WH, 'E': K}),
    'ghost': ([
        "............",
        "...KKKKKK...",
        "..KWWWWWWK..",
        ".KWWWWWWWWK.",
        ".KWWWWWWWWK.",
        ".KWEEWWEEWK.",
        ".KWEEWWEEWK.",
        ".KWPWMMWPWK.",
        ".KWWWWWWWWK.",
        "KWKWWWWWWKWK",
        "KWKWWWWWWKWK",
        ".KKWWWWWWKK.",
        ".KWWWWWWWWK.",
        ".KWWWWWWWWK.",
        ".KWbWWWWbWK.",
        ".KWWbWWbWWK.",
        ".KWKWKKWKWK.",
        ".KK.K..K.KK.",
    ], {'W': C('#f6f3ea'), 'b': C('#a8d8ff'), 'E': K, 'P': C('#ff8fbf'), 'M': K}),
    'astronaut': ([
        "...KKKKKK...",
        "..KWWWWWWK..",
        ".KWLLLLLLWK.",
        "KWLLSSSSLLWK",
        "KWLWESSWELWK",
        "KWLEESSEELWK",
        "KWLSSMMSSLWK",
        ".KWLLLLLLWK.",
        "..KWWWWWWK..",
        "...KWWWWK...",
        "..KWWRBWWK..",
        ".KWKWWWWKWK.",
        ".KWKWYWWKWK.",
        ".KgKWWWWKgK.",
        "...KWWWWK...",
        "...KWKKWK...",
        "...KWKKWK...",
        "..KggKKggK..",
    ], {'W': C('#f6f3ea'), 'g': C('#a8aeb6'), 'L': C('#8fd3f0'), 'S': C('#f5cba7'), 'E': K, 'M': C('#c0645a'),
        'R': C('#e8414f'), 'B': C('#3f86e8'), 'Y': C('#ffc93c')}),
    'panda': ([
        ".KK......KK.",
        ".KBKKKKKKBK.",
        "..KWWWWWWK..",
        ".KWWWWWWWWK.",
        ".KBBWWWWBBK.",
        ".KBWBWWBWBK.",
        ".KBBWWWWBBK.",
        ".KWWWKKWWWK.",
        "..KWWMMWWK..",
        "...KKWWKK...",
        "..KBBBBBBK..",
        ".KBKWWWWKBK.",
        ".KBKWWWWKBK.",
        ".KBKWWWWKBK.",
        "...KWWWWK...",
        "...KBKKBK...",
        "...KBKKBK...",
        "..KBBKKBBK..",
    ], {'W': C('#f6f3ea'), 'B': C('#2b2b35'), 'M': C('#c0645a')}),
    'vampire': ([
        "............",
        "...KKKKKK...",
        "..KNNNNNNK..",
        ".KNNNNNNNNK.",
        ".KNNNPPNNNK.",
        ".KPWRPPWRPK.",
        ".KPRRPPRRPK.",
        ".KPPPPPPPPK.",
        "..KPWMMWPK..",
        ".RKKKPPKKKR.",
        "RRKNNWWNNKRR",
        "RKNKNWWNKNKR",
        "RKNKNRRNKNKR",
        "RKPKNNNNKPKR",
        "RR.KNNNNK.RR",
        "R..KNKKNK..R",
        "...KNKKNK...",
        "..KKKKKKKK..",
    ], {'N': C('#2b2b35'), 'P': C('#f0e6e6'), 'R': C('#e8414f'), 'W': WH, 'M': C('#8a1c2b')}),
}


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new('RGBA', (len(SPRITES) * (SW + 4) * 2, (SH + 4) * 2), (61, 67, 92, 255))
    for n, (sid, (rows, pal)) in enumerate(SPRITES.items()):
        assert len(rows) == SH, (sid, len(rows))
        pal = dict(pal, K=K)
        img = Image.new('RGBA', (SW, SH), (0, 0, 0, 0))
        for y, row in enumerate(rows):
            assert len(row) == SW, (sid, y, row, len(row))
            for x, ch in enumerate(row):
                if ch != '.':
                    img.putpixel((x, y), pal[ch])
        img = scale2x(img)  # 32-bit look: 24 x 36, smooth edges
        img.save(os.path.join(OUT, f'sp_{sid}.png'))
        sheet.paste(img, (n * (SW + 4) * 2 + 4, 4), img)
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save('tools/special_preview.png')
    print('ok', list(SPRITES))
