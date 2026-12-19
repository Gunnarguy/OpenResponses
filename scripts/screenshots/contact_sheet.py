"""One contact sheet of every composed App Store screenshot, a row per display type.

usage: python3 scripts/screenshots/contact_sheet.py <composed_dir> <contact_sheet.png>
composed_dir is what compose_store_screenshots.py wrote: a folder per display type.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
ROW_H, GAP, LABEL_H = 520, 24, 44
font = ImageFont.truetype("/Library/Fonts/SF-Pro-Display-Regular.otf", 26)
rows = []
for folder in sorted(p for p in SRC.iterdir() if p.is_dir()):
    files = sorted(folder.glob("*.png"))
    if not files:
        continue
    thumbs = []
    for f in files:
        im = Image.open(f).convert("RGB")
        thumbs.append(im.resize((round(im.width * ROW_H / im.height), ROW_H), Image.LANCZOS))
    rows.append((f"{folder.name}  {Image.open(files[0]).size[0]}x{Image.open(files[0]).size[1]}  {len(files)} images", thumbs))
width = max(sum(t.width for t in thumbs) + GAP * (len(thumbs) + 1) for _, thumbs in rows)
sheet = Image.new("RGB", (width, (ROW_H + LABEL_H + GAP) * len(rows) + GAP), (245, 245, 247))
d = ImageDraw.Draw(sheet)
y = GAP
for label, thumbs in rows:
    d.text((GAP, y), label, font=font, fill=(30, 30, 34))
    y += LABEL_H
    x = GAP
    for t in thumbs:
        sheet.paste(t, (x, y))
        x += t.width + GAP
    y += ROW_H + GAP
sheet.save(OUT)
print("contact sheet", sheet.size, "->", OUT)
