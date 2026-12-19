"""Promotional image for the OpenResponses Pro In-App Purchase (1024x1024 PNG, no alpha), in the screenshot theme:
the icon-blue lit panel, the app icon, and "Pro" in SF Pro Display Bold.
  python3 scripts/screenshots/pro_promo_image.py OUT.png
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent.parent
ICON = ROOT / "OpenResponses/Resources/Assets/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
BOLD = "/Library/Fonts/SF-Pro-Display-Bold.otf"
S = 1024

icon = Image.open(ICON).convert("RGB")
small = icon.resize((64, 64))
px = [p for p in (small.getpixel((x, y)) for x in range(8, 56) for y in range(8, 56)) if sum(p) < 600]
base = tuple(sum(c[i] for c in px) // len(px) for i in range(3))
deep = tuple(int(v * 0.5) for v in base)

g = Image.new("RGB", (S, S))
d = ImageDraw.Draw(g)
for y in range(S):
    t = y / (S - 1)
    d.line([(0, y), (S, y)], fill=tuple(int(base[i] * (1 - t) + deep[i] * t) for i in range(3)))
g = g.convert("RGBA")
for (cx, cy, r, col, a) in ((0.5 * S, -0.12 * S, 0.95 * S, (150, 215, 255), 120),
                             (0.05 * S, 0.92 * S, 0.75 * S, (92, 70, 220), 95),
                             (0.98 * S, 0.55 * S, 0.55 * S, (40, 190, 255), 60)):
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse((cx - r, cy - r, cx + r, cy + r), fill=col + (a,))
    g.alpha_composite(layer.filter(ImageFilter.GaussianBlur(int(r * 0.45))))

# The app icon as a rounded tile with a shadow, upper centre.
T = 470
tile = icon.resize((T, T), Image.LANCZOS)
mask = Image.new("L", (T, T), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, T - 1, T - 1], radius=int(T * 0.225), fill=255)
x0, y0 = (S - T) // 2, 150
sh = Image.new("L", (S, S), 0)
ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + 26, x0 + T, y0 + T + 26], radius=int(T * 0.225), fill=150)
g.paste(Image.new("RGBA", (S, S), (6, 20, 50, 255)), (0, 0), sh.filter(ImageFilter.GaussianBlur(30)))
ring = Image.new("L", (T + 8, T + 8), 0)
ImageDraw.Draw(ring).rounded_rectangle([0, 0, T + 7, T + 7], radius=int(T * 0.225) + 4, fill=255)
g.paste(Image.new("RGBA", (T + 8, T + 8), (255, 255, 255, 70)), (x0 - 4, y0 - 4), ring)
g.paste(tile, (x0, y0), mask)

font = ImageFont.truetype(BOLD, 250)
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).text((S // 2, 660 + 12), "Pro", font=font, fill=(6, 30, 70, 130), anchor="ma")
g.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
ImageDraw.Draw(g).text((S // 2, 660), "Pro", font=font, fill=(255, 255, 255, 255), anchor="ma")

out = Path(sys.argv[1])
g.convert("RGB").save(out, "PNG")
print(out, Image.open(out).size, Image.open(out).mode, out.stat().st_size)
