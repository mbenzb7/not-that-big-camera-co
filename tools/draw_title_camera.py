"""The big pixel camera above the game's name (title and preload screens): a silver-and-black
retro SLR with a big lens, our own pixel drawing. Writes assets/images/title_camera.png (64 x 48)
and tools/title_camera_preview.png.

Run from the project folder:  python tools/draw_title_camera.py
"""
import math
from PIL import Image

W, H = 64, 48


def C(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


K = C('#1b1420')
S0, S1, S2, S3 = C('#f4f6f9'), C('#d3d8e0'), C('#a9b0bb'), C('#7a818d')   # silver, light → dark
L0, L1, L2 = C('#34343f'), C('#26262f'), C('#1c1c24')                     # black leather
R0, R1 = C('#e0303f'), C('#ff9a9a')                                      # red button
G0, G1, G2, G3 = C('#121b3f'), C('#25408a'), C('#3f6cc4'), C('#8fd0f2')   # lens glass
P0 = C('#a46be0')                                                        # purple coating glint
T0 = C('#e6e9ee')                                                        # tiny lens lettering

img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
px = img.load()


def put(x, y, c):
    if 0 <= x < W and 0 <= y < H:
        px[x, y] = c


def rect(x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, c)


def outline():
    """A dark 1 px outline round everything drawn so far."""
    solid = {(x, y) for y in range(H) for x in range(W) if px[x, y][3] and px[x, y] != K}
    for (x, y) in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in solid and 0 <= x + dx < W and 0 <= y + dy < H and px[x + dx, y + dy][3] == 0:
                put(x + dx, y + dy, K)


# --- body: silver top plate, black leather, silver bottom plate -----------------------------
rect(5, 15, 57, 20, S1)
rect(5, 15, 57, 15, S0)            # light along the top edge
rect(5, 20, 57, 20, S2)
for x in (5, 57):
    put(x, 15, (0, 0, 0, 0))       # rounded corners
rect(5, 21, 57, 37, L1)
for y in range(21, 38):            # leatherette: little bricks
    for x in range(5, 58):
        if (y - 21) % 3 == 0 and (x + (y // 3) * 2) % 4 == 0:
            put(x, y, L2)
        elif (x + y) % 7 == 0:
            put(x, y, L0)
rect(5, 38, 57, 41, S1)
rect(5, 38, 57, 38, S0)
rect(5, 41, 57, 41, S3)
put(5, 41, (0, 0, 0, 0)); put(57, 41, (0, 0, 0, 0))
rect(6, 21, 6, 37, L0)             # a little light on the left edge of the leather

# --- pentaprism hump with a dark name plate ----------------------------------------------------
for y in range(9, 15):            # a low hump (hot shoe on top), not a tower
    t = (y - 9) / 5
    x0 = round(26 - t * 4)
    x1 = round(38 + t * 4)
    for x in range(x0, x1 + 1):
        c = S1
        if x <= x0 + 1:
            c = S0                 # lit left slope
        elif x >= x1 - 1:
            c = S2                 # shaded right slope
        put(x, y, c)
rect(27, 9, 37, 9, S0)
rect(28, 8, 36, 8, S3)             # the hot shoe on top
rect(29, 7, 35, 7, S2)
rect(25, 12, 39, 13, S3)           # name plate (no brand: just a stripe)
rect(26, 12, 38, 12, S2)
put(32, 10, R0)                    # a tiny red dot

# --- shutter-speed dial + red shutter button (left), rewind knob (right) ---------------------
def knob(x0, x1, y0, y1):
    rect(x0, y0, x1, y0, S0)       # top face
    rect(x0, y0 + 1, x1, y0 + 1, S1)
    for y in range(y0 + 2, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, S2 if (x - x0) % 2 == 0 else S3)   # knurled side


knob(9, 17, 12, 14)                # low dials: just a few pixels above the top plate
rect(11, 11, 15, 11, S1)           # dial cap
rect(19, 13, 21, 14, R0)           # shutter button
put(19, 13, R1)
knob(45, 52, 12, 14)
rect(47, 11, 50, 11, S1)
# viewfinder-ish window on the right of the top plate
rect(47, 16, 53, 19, K)
rect(48, 17, 52, 18, G1)
put(48, 17, G3)

# --- front: red self-timer button and a little lever (left) -----------------------------------
for (x, y) in ((11, 24), (12, 24), (10, 25), (11, 25), (12, 25), (13, 25), (10, 26), (11, 26), (12, 26), (13, 26), (11, 27), (12, 27)):
    put(x, y, R0)
put(11, 25, R1)
rect(11, 30, 12, 35, S2)
rect(11, 30, 11, 35, S1)
rect(10, 35, 13, 36, S1)

# --- the lens -----------------------------------------------------------------------------------
cx, cy = 34.5, 29.5
for y in range(H):
    for x in range(W):
        dx, dy = x - cx, y - cy
        r = math.hypot(dx, dy)
        a = math.atan2(dy, dx)
        if r > 11.6:
            continue
        lit = -dx - dy                 # light from the top left
        if r > 10.0:                   # outer silver ring, knurled
            c = S1 if lit > 4 else S2
            if int((a + math.pi) * 12) % 2 == 0:
                c = S3 if lit < -4 else S2
        elif r > 7.6:                  # black ring with tiny lettering
            c = L2
            if 8.3 < r < 9.4 and int((a + math.pi) * 7) % 3 == 0 and not (-0.6 < a < 0.6):
                c = T0
            if 8.3 < r < 9.4 and -1.8 < a < -1.35:
                c = R0                 # red index mark at the top
        elif r > 6.4:                  # inner silver ring
            c = S0 if lit > 2 else (S2 if lit > -4 else S3)
        else:                          # the glass
            c = G1 if r > 4.2 else (G2 if r > 2.0 else G1)
            if r > 5.4:
                c = G0
            if -4.8 < dx < -1.0 and -4.8 < dy < -1.0 and r < 4.6:
                c = G3 if dx + dy < -5.5 else G2     # big top-left reflection
            if 1.2 < dx < 3.4 and 1.2 < dy < 3.4:
                c = P0                 # purple coating glint
        put(x, y, c)

outline()

if __name__ == '__main__':
    img.save('assets/images/title_camera.png')
    prev = Image.new('RGBA', (W * 6 + 20, H * 6 + 20), C('#0d1322'))
    big = img.resize((W * 6, H * 6), Image.NEAREST)
    prev.paste(big, (10, 10), big)
    prev.save('tools/title_camera_preview.png')
    print('ok')
