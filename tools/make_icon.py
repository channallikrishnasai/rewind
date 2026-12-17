"""Draws the REWIND app icons (no external art): a blue rewind ring on deep navy.
Run: python tools/make_icon.py  -> assets/icon/*.png"""
import math
from PIL import Image, ImageDraw, ImageFilter

NAVY = (6, 10, 28)
BLUE = (64, 140, 255)
CYAN = (40, 220, 235)


def glyph(size, scale=1.0):
    """Transparent layer: open ring with a back-pointing arrow head, plus a double chevron."""
    s = size * 4  # supersample
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c, r, w = s / 2, s * 0.30 * scale, s * 0.055 * scale
    d.arc([c - r, c - r, c + r, c + r], start=-60, end=230, fill=BLUE, width=int(w))
    # Arrow head at the ring's open end (angle -60 deg), pointing anticlockwise.
    a = math.radians(-60)
    tip = (c + r * math.cos(a), c + r * math.sin(a))
    k = w * 1.6
    d.polygon([(tip[0] - k, tip[1] - k * 0.2), (tip[0] + k, tip[1] - k * 0.2), (tip[0], tip[1] + k * 1.3)], fill=BLUE)
    # Double rewind chevron in the middle.
    h = r * 0.42
    for dx in (-h * 0.55, h * 0.55):
        x = c + dx
        d.polygon([(x - h * 0.55, c), (x + h * 0.45, c - h * 0.7), (x + h * 0.45, c + h * 0.7)], fill=CYAN)
    img = img.resize((size, size), Image.LANCZOS)
    glow = img.filter(ImageFilter.GaussianBlur(size * 0.03))
    return Image.alpha_composite(glow, img)


def save(img, name):
    img.save(f"assets/icon/{name}.png")


full = Image.new("RGBA", (512, 512), NAVY + (255,))
full = Image.alpha_composite(full, glyph(512))
save(full, "icon_512")
save(full.resize((192, 192), Image.LANCZOS), "icon_192")
save(Image.new("RGBA", (432, 432), NAVY + (255,)), "adaptive_background_432")
save(glyph(432, 0.72), "adaptive_foreground_432")  # adaptive icons crop to the centre 66%
alpha = glyph(432, 0.72).getchannel("A")
white = Image.new("L", alpha.size, 255)
mono = Image.merge("RGBA", (white, white, white, alpha))
save(mono, "adaptive_monochrome_432")
print("icons written")
