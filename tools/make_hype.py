"""Draws the pictures of the Hype race (Hype.lua): our own drawings, like
the coin. The game cannot turn text, so the two stamps are pictures; the
rest (rays, arrow, ring, heart, star) are pictures because the game has
no shapes of its own. Whatever the game turns is drawn on a square, its
drawing inside the circle that fits it: a turned picture then looks the
same whichever way the game turns pictures.

Writes, in ThatLuckyBastard/Media (uncompressed 32-bit TGA, sides that are
powers of two, what the game loads):

    hype-rays.tga     256x256  white rays from the middle (tinted in game)
    hype-arrow.tga    128x128  a fat red arrow pointing right
    hype-ring.tga     128x128  a red ring drawn twice, by hand
    hype-lucky.tga    512x512  the stamp THAT LUCKY / BASTARD (480x232 of it)
    hype-robbed.tga   256x256  the stamp ROBBED (236x108 of it)
    hype-heart.tga    32x32
    hype-star.tga     32x32

and, given a folder as its argument, a preview there: hype-preview.png.

    python tools/make_hype.py [preview folder]

The stamps' letters are Anton (Media/Anton-Regular.ttf, Open Font License).
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

K = 4  # drawn at 4x and scaled down, for clean edges
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MEDIA = os.path.join(ROOT, "ThatLuckyBastard", "Media")
FONT = os.path.join(MEDIA, "Anton-Regular.ttf")

RED = (240, 22, 30, 255)
WHITE = (255, 255, 255, 255)
GOLD = (255, 211, 74, 255)
DARK_RED = (110, 8, 8, 235)
STAMP_RED = (255, 42, 42, 255)
STAMP_BACK = (20, 0, 0, 150)
HEART = (255, 51, 85, 255)


def canvas(w, h):
    return Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0))


def finish(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def rays():
    """Fourteen wedges, every other one left empty, to the picture's edge."""
    w = h = 256
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    cx, cy, r, n = w * K / 2, h * K / 2, w * K * 0.75, 14
    for i in range(n):
        a = i * 2 * math.pi / n
        b = a + math.pi / n
        d.polygon([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r),
                   (cx + math.cos(b) * r, cy + math.sin(b) * r)], fill=WHITE)
    # A round edge, so that turning it shows no corner.
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).ellipse([2 * K, 2 * K, w * K - 2 * K, h * K - 2 * K], fill=255)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), mask))
    return finish(img, w, h)


def arrow():
    """Pointing right, its tip at the middle of the right edge."""
    w, h = 128, 128
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    tip, mid = (w - 6) * K, h * K / 2
    shape = [(tip, mid), (tip - 46 * K, mid - 26 * K), (tip - 46 * K, mid - 11 * K), (10 * K, mid - 11 * K),
             (10 * K, mid + 11 * K), (tip - 46 * K, mid + 11 * K), (tip - 46 * K, mid + 26 * K)]
    d.polygon(shape, fill=WHITE)
    d.line(shape + [shape[0]], fill=WHITE, width=8 * K, joint="curve")
    d.polygon(shape, fill=RED)
    return finish(img, w, h)


def ring():
    """Two turns of a red pen, not quite closed, not quite the same."""
    w = h = 128
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    d.arc([10 * K, 12 * K, (w - 12) * K, (h - 10) * K], 20, 375, fill=RED, width=7 * K)
    d.arc([5 * K, 6 * K, (w - 5) * K, (h - 6) * K], 150, 440, fill=RED, width=4 * K)
    return finish(img, w, h)


def stamp(side, w, h, lines, size, ink, back):
    """A rubber stamp `w` by `h` in the middle of a square: a thick frame,
    a thin one inside, its words."""
    img = canvas(side, side)
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(FONT, size * K)
    x0, y0 = (side - w) / 2 * K, (side - h) / 2 * K
    x1, y1 = x0 + w * K, y0 + h * K
    d.rounded_rectangle([x0, y0, x1, y1], radius=10 * K, fill=back, outline=ink, width=8 * K)
    d.rounded_rectangle([x0 + 14 * K, y0 + 14 * K, x1 - 14 * K, y1 - 14 * K], radius=5 * K, outline=ink, width=3 * K)
    line_h = size * K * 1.06
    top = side * K / 2 - line_h * len(lines) / 2
    for i, text in enumerate(lines):
        box = d.textbbox((0, 0), text, font=font)
        x = side * K / 2 - (box[2] - box[0]) / 2 - box[0]
        y = top + i * line_h + (line_h - (box[3] - box[1])) / 2 - box[1]
        d.text((x, y), text, font=font, fill=ink)
    return finish(img, side, side)


def heart():
    w = h = 32
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    r = 8 * K
    d.ellipse([3 * K, 4 * K, 3 * K + 2 * r - 3 * K, 4 * K + 2 * r - 3 * K], fill=HEART)
    d.ellipse([16 * K, 4 * K, 16 * K + 2 * r - 3 * K, 4 * K + 2 * r - 3 * K], fill=HEART)
    d.polygon([(3.6 * K, 13.5 * K), (28.4 * K, 13.5 * K), (16 * K, 29 * K)], fill=HEART)
    return finish(img, w, h)


def star():
    w = h = 32
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(10):
        rr = (15 if i % 2 == 0 else 6.5) * K
        a = i * math.pi / 5 - math.pi / 2
        pts.append((16 * K + math.cos(a) * rr, 16.5 * K + math.sin(a) * rr))
    d.polygon(pts, fill=GOLD)
    return finish(img, w, h)


def save(img, name):
    path = os.path.join(MEDIA, name)
    img.save(path)
    with open(path, "rb") as f:
        header = f.read(18)
    assert header[2] == 2 and header[16] == 32, "not an uncompressed 32-bit TGA"
    print("wrote", path, img.size)


def main():
    made = {
        "hype-rays.tga": rays(),
        "hype-arrow.tga": arrow(),
        "hype-ring.tga": ring(),
        "hype-lucky.tga": stamp(512, 480, 232, ["THAT LUCKY", "BASTARD"], 92, GOLD, DARK_RED),
        "hype-robbed.tga": stamp(256, 236, 108, ["ROBBED"], 58, STAMP_RED, STAMP_BACK),
        "hype-heart.tga": heart(),
        "hype-star.tga": star(),
    }
    for name, img in made.items():
        save(img, name)
    if len(sys.argv) > 1:
        sheet = Image.new("RGBA", (1100, 560), (31, 35, 41, 255))
        x, y, row = 10, 10, 0
        for name, img in made.items():
            shown = img if img.width <= 512 else img.resize((256, 256), Image.LANCZOS)
            if name == "hype-rays.tga":
                shown = img.resize((256, 256), Image.LANCZOS)
            if x + shown.width > 1090:
                x, y, row = 10, y + row + 10, 0
            sheet.alpha_composite(shown, (x, y))
            x, row = x + shown.width + 10, max(row, shown.height)
        sheet.save(os.path.join(sys.argv[1], "hype-preview.png"))
        print("wrote the preview")


if __name__ == "__main__":
    main()
