"""Composes captioned App Store screenshots from raw simulator captures.

usage: python3 scripts/screenshots/compose_store_screenshots.py <raw_dir> <out_dir>
raw_dir holds iphone-<scene>.png (1320x2868), ipad-<scene>.png (2064x2752) and, for the Mac, mac-<scene>.png or
mac-<scene>.w1.png, .w2.png and .windows.txt (scripts/screenshots/capture.sh and mac_capture.sh write them).
out_dir gets one folder per App Store display type: APP_IPHONE_67 (1320x2868), APP_IPHONE_65 (1284x2778),
APP_IPAD_PRO_3GEN_129 (2048x2732) and APP_DESKTOP (2880x1800).

Copied from OpenIntelligence's scripts/compose_store_screenshots.py on 2026-12-19 (docs/store-screenshots-plan.md).
The panel, fonts, device drawing and glow are that script's, unchanged: the screen sits in a drawn device (bezel, and
the Dynamic Island on iPhone) that bleeds off the bottom edge, and each scene can lift one element out of the screen
as an enlarged callout so the point reads at thumbnail size. Only SCENES, the callout boxes, the icon path and the
output folders differ. The headlines are the plan's drafts; Gunnar rewords them before anything is uploaded.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
ICON = Path(__file__).resolve().parent.parent.parent / "OpenResponses/Resources/Assets/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
BOLD = "/Library/Fonts/SF-Pro-Display-Bold.otf"
REG = "/Library/Fonts/SF-Pro-Display-Regular.otf"

# iPad callout boxes in the 2064x2752 capture's pixels; None shows the screen alone. No iPad connectors scene
# (docs/store-screenshots-plan.md). On iPad a sheet is a small panel in the middle of the screen, so the callout is the
# top of the sheet itself, enlarged, and it is seated to cover the whole sheet ("callout_bottom" in SCENES).
IPAD_SHEET = (460, 722, 1604, 1438)
IPAD_BOXES = {
    "web-search": (53, 555, 1600, 1400),
    "request-inspector": (460, 722, 1604, 1447),
    "python": (460, 1236, 1604, 1790),
    "model-picker": IPAD_SHEET,
    "decisions": IPAD_SHEET,
    "workbench": (460, 722, 1604, 1535),
}

# (scene, headline, subline, iPhone callout box, iPad callout box, options). Boxes are (x0, y0, x1, y1) in the
# raw capture's pixels; None shows the screen alone. Scenes without a raw capture are skipped.
# The scene ids are the app's `--screenshot-scene` ids (OpenResponses/App/ScreenshotMode.swift).
# "callout_bottom" is where the callout's lower edge sits, as a fraction of the image height; each value puts both
# edges of the callout in a gap between rows, so no line of the screen under it is cut in half. They depend on the
# captures' layout: after a recapture that moves a row, look at the composed image and adjust.
# The model lock alert and the iPhone Request Inspector are shown without a callout: the alert is already the
# largest thing on screen, and a callout over the request body would cut its lines.
SCENES = [
    ("model-lock", "Nothing switches without you", "When OpenAI retires a model, you choose what happens",
     None, None),
    ("web-search", "Search the web from any model", "Every answer shows the pages it read",
     (90, 1000, 1070, 1800), IPAD_BOXES.get("web-search"), {"callout_bottom": 0.824, "tablet": {"callout_bottom": 0.6951}}),
    ("request-inspector", "See the exact request", "Every field, every token",
     None, IPAD_BOXES.get("request-inspector"), {"tablet": {"callout_bottom": 0.8071}}),
    ("python", "It writes Python. You run it.", "On your device, after you tap Run",
     (60, 1815, 1260, 2300), IPAD_BOXES.get("python"), {"callout_bottom": 0.8943, "tablet": {"callout_bottom": 0.8675}}),
    ("model-picker", "Every OpenAI model, your settings", "GPT-6.2 Sol and Astra, GPT-6 Luna, reasoning your way",
     (60, 690, 1260, 1531), IPAD_BOXES.get("model-picker"), {"callout_bottom": 0.7284, "tablet": {"callout_bottom": 0.802}}),
    ("connectors", "Connect your accounts", "Notion, GitHub and more through MCP",
     (60, 530, 1260, 1460), IPAD_BOXES.get("connectors"), {"callout_bottom": 0.682}),
    ("decisions", "Ask yes or no, get odds", "OpenAI's Decisions API, answered as probabilities",
     (60, 1085, 1260, 1800), IPAD_BOXES.get("decisions"), {"callout_bottom": 0.6965, "tablet": {"callout_bottom": 0.802}}),
    ("workbench", "A full API workbench", "Requests, streams and exports",
     (60, 1345, 1260, 1945), IPAD_BOXES.get("workbench"), {"callout_bottom": 0.737, "tablet": {"callout_bottom": 0.8565}}),
]

# The panel colour comes from the app icon so the listing reads as one product.
icon = Image.open(ICON).convert("RGB").resize((64, 64))
px = [icon.getpixel((x, y)) for x in range(8, 56) for y in range(8, 56)]
px = [p for p in px if sum(p) < 600]  # ignore white glyph pixels
base = tuple(sum(c[i] for c in px) // len(px) for i in range(3))
deep = tuple(max(0, int(v * 0.62)) for v in base)


def gradient(w, h):
    """Icon blue into deep blue, lit from above: a wide pale glow behind the headline, a violet
    glow low on one side, and a faint diagonal sheen, so the panel reads as a lit surface."""
    g = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(g)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(base[i] * (1 - t) + deep[i] * t) for i in range(3)))
    g = g.convert("RGBA")
    m = min(w, h)
    for (cx, cy, r, col, a) in ((0.5 * w, -0.12 * h, 0.95 * m, (150, 215, 255), 120),
                                 (0.05 * w, 0.92 * h, 0.75 * m, (92, 70, 220), 95),
                                 (0.98 * w, 0.55 * h, 0.55 * m, (40, 190, 255), 60)):
        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse((cx - r, cy - r, cx + r, cy + r), fill=col + (a,))
        g.alpha_composite(layer.filter(ImageFilter.GaussianBlur(int(r * 0.45))))
    sheen = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(sheen).polygon([(0, 0.18 * h), (w, -0.1 * h), (w, 0.05 * h), (0, 0.33 * h)], fill=(255, 255, 255, 16))
    g.alpha_composite(sheen.filter(ImageFilter.GaussianBlur(int(0.04 * m))))
    return g.convert("RGB")


def headline(canvas, x, y, text, font, fill):
    """White text with a soft dark-blue shadow under it, for depth against the glow."""
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((x, y + font.size * 0.05), text, font=font, fill=(6, 30, 70, 110), anchor="ma")
    canvas.paste(sh.filter(ImageFilter.GaussianBlur(max(2, font.size // 14))), (0, 0), sh.filter(ImageFilter.GaussianBlur(max(2, font.size // 14))))
    ImageDraw.Draw(canvas).text((x, y), text, font=font, fill=fill, anchor="ma")


def wrap(draw, text, font, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        trial = (cur + " " + w).strip()
        if draw.textlength(trial, font=font) <= width:
            cur = trial
        else:
            lines.append(cur)
            cur = w
    lines.append(cur)
    if len(lines) != 2:
        return lines
    # Two lines: split where the longer line is shortest, so a headline never ends on a lone word
    # ("Bring any file you've / got" was the first render).
    best = min(range(1, len(words)), key=lambda i: max(draw.textlength(" ".join(words[:i]), font=font),
                                                       draw.textlength(" ".join(words[i:]), font=font)))
    return [" ".join(words[:best]), " ".join(words[best:])]


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius=radius, fill=255)
    return mask


def shadow_under(canvas, box, radius, blur, alpha, dy):
    W, H = canvas.size
    s = Image.new("L", (W, H), 0)
    x0, y0, x1, y1 = box
    ImageDraw.Draw(s).rounded_rectangle([x0, y0 + dy, x1, y1 + dy], radius=radius, fill=alpha)
    canvas.paste(Image.new("RGB", (W, H), (8, 18, 40)), (0, 0), s.filter(ImageFilter.GaussianBlur(blur)))


def compose(raw, size, title, sub, callout, phone, opts=None):
    opts = opts or {}
    W, H = size
    canvas = gradient(W, H)
    d = ImageDraw.Draw(canvas)
    title_px, sub_px = (112, 52) if phone else (108, 56)
    tf, sf = ImageFont.truetype(BOLD, title_px), ImageFont.truetype(REG, sub_px)
    y = 150 if phone else 140
    for line in wrap(d, title, tf, W * 0.88):
        headline(canvas, W / 2, y, line, tf, "white")
        y += int(title_px * 1.12)
    y += int(sub_px * 0.4)
    for line in wrap(d, sub, sf, W * 0.86):
        d.text((W / 2, y), line, font=sf, fill=(232, 240, 255), anchor="ma")
        y += int(sub_px * 1.24)
    top = y + int(title_px * 0.62)

    shot = Image.open(raw).convert("RGB")
    sw = int(W * (0.83 if phone else 0.84))
    sh = int(shot.height * sw / shot.width)
    scale = sw / shot.width
    shot = shot.resize((sw, sh), Image.LANCZOS)
    bezel, band = (int(sw * 0.026), int(sw * 0.007)) if phone else (int(sw * 0.034), int(sw * 0.006))
    r_screen = int(sw * (0.125 if phone else 0.03))
    r_dev = r_screen + bezel + band
    dx = (W - sw) // 2
    dev = (dx - bezel - band, top, dx + sw + bezel + band, top + sh + 2 * (bezel + band))
    shadow_under(canvas, dev, r_dev, 56, 175, 34)
    d = ImageDraw.Draw(canvas)
    if phone:  # side buttons: action and volume on the left, side button on the right
        bw = max(6, int(sw * 0.006))
        for (bx, by, bh) in ((dev[0] - bw, 0.17, 0.035), (dev[0] - bw, 0.235, 0.06), (dev[0] - bw, 0.31, 0.06), (dev[2] - 2, 0.25, 0.09)):
            y0 = dev[1] + int((dev[3] - dev[1]) * by)
            d.rounded_rectangle((bx, y0, bx + bw + 2, y0 + int((dev[3] - dev[1]) * bh)), radius=bw // 2 + 1, fill=(74, 77, 84))
    d.rounded_rectangle(dev, radius=r_dev, fill=(118, 122, 130))  # lit edge of the band
    d.rounded_rectangle((dev[0] + 2, dev[1] + 2, dev[2] - 2, dev[3] - 2), radius=r_dev - 2, fill=(58, 60, 66))  # the band
    d.rounded_rectangle((dev[0] + band, dev[1] + band, dev[2] - band, dev[3] - band), radius=r_dev - band, fill=(10, 10, 12))
    sx, sy = dx, top + bezel + band
    canvas.paste(shot, (sx, sy), rounded(shot, r_screen))
    if phone:  # Dynamic Island, over the blank space the simulator leaves for it
        iw, ih, it = int(sw * 0.286), int(sw * 0.084), int(sw * 0.025)
        d.rounded_rectangle((sx + (sw - iw) // 2, sy + it, sx + (sw + iw) // 2, sy + it + ih), radius=ih // 2, fill=(0, 0, 0))

    if callout:
        _, y0, _, y1 = callout
        card = Image.open(raw).convert("RGB").crop(callout)
        cw = int(W * (0.9 if phone else 0.86))
        ch = int(card.height * cw / card.width)
        card = card.resize((cw, ch), Image.LANCZOS)
        cx = (W - cw) // 2
        cy = int(sy + (y0 + y1) / 2 * scale - ch / 2)  # centred on where it sits in the screen
        cy = max(top + int(sw * 0.1), min(cy, H - ch - int(H * 0.05)))
        if "callout_bottom" in opts:
            cy = int(H * opts["callout_bottom"]) - ch
        rc = int(cw * 0.04)
        shadow_under(canvas, (cx, cy, cx + cw, cy + ch), rc, 44, 190, 30)
        d = ImageDraw.Draw(canvas)
        d.rounded_rectangle((cx - 6, cy - 6, cx + cw + 6, cy + ch + 6), radius=rc + 6, fill=(255, 255, 255))
        canvas.paste(card, (cx, cy), rounded(card, rc))
    return canvas



# Mac (APP_DESKTOP, 2880x1800): raw_dir/mac-<scene>.png is a window capture from the debug build
# at 1440x900 points on a 2x display (screencapture -o -l <window>), rounded corners transparent.
# A macOS sheet is its own window, so a sheet scene is captured as mac-<scene>.w1.png (the app
# window), .w2.png (the sheet) and .windows.txt ("id x y w h" per window, points, largest first),
# and layered here. Boxes are in the capture's pixels; "mag" is the callout's size against the
# capture's own pixels, "bottom" seats it low (to cover what should not be featured).
MAC_SCENES = [
    # The plan's Mac scenes (1, 2, 3, 5, 8). Not captured yet (mac_capture.sh needs the Terminal panel), so there are
    # no callout boxes: measure them on the first captures.
    ("model-lock", "Nothing switches without you", "When OpenAI retires a model, you choose what happens", None, {}),
    ("web-search", "Search the web from any model", "Every answer shows the pages it read", None, {}),
    ("request-inspector", "See the exact request", "Every field, every token", None, {}),
    ("model-picker", "Every OpenAI model, your settings", "GPT-6.2 Sol and Astra, GPT-6 Luna, reasoning your way", None, {}),
    ("workbench", "A full API workbench", "Requests, streams and exports", None, {}),
]


def layered(scene):
    """The app window with its sheet window(s) pasted at their on-screen offsets."""
    rows = [list(map(int, l.split())) for l in (RAW / f"mac-{scene}.windows.txt").read_text().split("\n") if l.strip()]
    base = Image.open(RAW / f"mac-{scene}.w1.png").convert("RGBA")
    k = base.width / rows[0][3]  # pixels per point
    for i, (_, x, y, _, _) in enumerate(rows[1:], 2):
        sheet = Image.open(RAW / f"mac-{scene}.w{i}.png").convert("RGBA")
        base.alpha_composite(sheet, (int((x - rows[0][1]) * k), int((y - rows[0][2]) * k)))
    return base


def compose_mac(raw, title, sub, callout, opts):
    W, H = 2880, 1800
    canvas = gradient(W, H)
    d = ImageDraw.Draw(canvas)
    tf, sf = ImageFont.truetype(BOLD, 124), ImageFont.truetype(REG, 60)
    y = 100
    for line in wrap(d, title, tf, W * 0.8):
        headline(canvas, W / 2, y, line, tf, "white")
        y += int(124 * 1.1)
    y += 18
    for line in wrap(d, sub, sf, W * 0.75):
        d.text((W / 2, y), line, font=sf, fill=(232, 240, 255), anchor="ma")
        y += int(60 * 1.22)
    top = y + 56
    src = raw if isinstance(raw, Image.Image) else Image.open(raw).convert("RGBA")
    ww = int(W * 0.9)  # bleeds off the bottom edge, like the iPhone shots
    wh = int(src.height * ww / src.width)
    scale = ww / src.width
    win = src.resize((ww, wh), Image.LANCZOS)
    x = (W - ww) // 2
    shadow_under(canvas, (x, top, x + ww, top + wh), 28, 60, 185, 34)
    canvas.paste(win, (x, top), win)
    if callout:
        _, y0, _, y1 = callout
        card = src.convert("RGB").crop(callout)
        cw = int(min(W * 0.9, card.width * opts.get("mag", 1.2)))
        ch = int(card.height * cw / card.width)
        card = card.resize((cw, ch), Image.LANCZOS)
        cx = (W - cw) // 2
        cy = int(top + (y0 + y1) / 2 * scale - ch / 2)
        cy = max(top + 80, min(cy, H - ch - 50))
        if "bottom" in opts:
            cy = int(H * opts["bottom"]) - ch
        rc = 34
        shadow_under(canvas, (cx, cy, cx + cw, cy + ch), rc, 36, 170, 22)
        d = ImageDraw.Draw(canvas)
        d.rounded_rectangle((cx - 6, cy - 6, cx + cw + 6, cy + ch + 6), radius=rc + 6, fill=(255, 255, 255))
        canvas.paste(card, (cx, cy), rounded(card, rc))
    return canvas.convert("RGB")

def out_dir(display_type):
    """One folder per App Store display type."""
    d = OUT / display_type
    d.mkdir(parents=True, exist_ok=True)
    return d


n = 0
for scene, title, sub, box_phone, box_tablet, *rest in SCENES:
    opts = rest[0] if rest else {}
    tablet_opts = opts.get("tablet", {})
    opts = {k: v for k, v in opts.items() if k != "tablet"}
    phone_raw, tablet_raw = RAW / f"iphone-{scene}.png", RAW / f"ipad-{scene}.png"
    if not phone_raw.exists() and not tablet_raw.exists():
        print("skipped", scene, "(no capture)")
        continue
    n += 1
    if phone_raw.exists():
        img = compose(phone_raw, (1320, 2868), title, sub, box_phone, True, opts)
        img.save(out_dir("APP_IPHONE_67") / f"{n:02d}-{scene}.png")
        img.resize((1284, 2778), Image.LANCZOS).save(out_dir("APP_IPHONE_65") / f"{n:02d}-{scene}.png")
    if tablet_raw.exists():
        compose(tablet_raw, (2048, 2732), title, sub, box_tablet, False, tablet_opts).save(out_dir("APP_IPAD_PRO_3GEN_129") / f"{n:02d}-{scene}.png")
    print("composed", n, scene)
print("panel colour", base, "->", deep)

m = 0
for scene, title, sub, box, opts in MAC_SCENES:
    if (RAW / f"mac-{scene}.windows.txt").exists():
        src = layered(scene)
    elif (RAW / f"mac-{scene}.png").exists():
        src = Image.open(RAW / f"mac-{scene}.png").convert("RGBA")
    else:
        continue
    m += 1
    compose_mac(src, title, sub, box, opts).save(out_dir("APP_DESKTOP") / f"{m:02d}-{scene}.png")
    print("composed mac", m, scene)
