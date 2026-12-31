#!/usr/bin/env python3
"""Render Guitar Mate studio artwork at true 4K (3840 px on the long edge)."""

from __future__ import annotations

import os
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Resources" / "Artwork"
OUT.mkdir(parents=True, exist_ok=True)

NAVY = (9, 11, 17)
CYAN = (69, 219, 255)
VIOLET = (163, 89, 255)
PINK = (252, 74, 161)
AMBER = (255, 173, 71)
LIME = (168, 240, 97)
CREAM = (227, 240, 255)


def font(size: int, bold: bool = False):
    candidates = [
        "/System/Library/Fonts/Supplemental/Avenir Next.ttc",
        "/System/Library/Fonts/Supplemental/GillSans.ttc",
        "/System/Library/Fonts/SFNS.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size=size, index=1 if bold and path.endswith(".ttc") else 0)
            except OSError:
                continue
    return ImageFont.load_default()


def navy_canvas(w: int, h: int) -> Image.Image:
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    top = np.array([12, 16, 28], dtype=np.float32)
    bot = np.array([6, 8, 14], dtype=np.float32)
    row = top * (1 - y) + bot * y
    arr = np.repeat(row[:, None, :], w, axis=1)
    img = Image.fromarray(arr.astype(np.uint8), "RGB")
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    step = 28
    for i in range(-h, w, step):
        d.line([(i, h), (i + h, 0)], fill=(*CYAN, 18), width=2)
    return Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")


def add_glow(img: Image.Image, color, center, radius, alpha=140) -> Image.Image:
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    x, y = center
    d.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(*color, alpha))
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=max(8, int(radius * 0.42))))
    return Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def draw_guitar(draw: ImageDraw.ImageDraw, origin, scale=1.0, body=(92, 48, 28), neck=(48, 28, 18), top=(168, 104, 52)):
    ox, oy = origin
    s = scale

    def p(x, y):
        return (ox + x * s, oy + y * s)

    draw.ellipse([p(-210, 430), p(250, 560)], fill=(0, 0, 0, 90))
    draw.ellipse([p(-168, 168), p(168, 500)], fill=body)
    draw.ellipse([p(-132, 70), p(132, 250)], fill=body)
    draw.ellipse([p(-92, 128), p(92, 268)], fill=lerp(body, (20, 12, 8), 0.25))
    draw.ellipse([p(-148, 188), p(148, 478)], fill=top)
    draw.ellipse([p(-118, 88), p(118, 238)], fill=lerp(top, CREAM, 0.08))
    draw.ellipse([p(-46, 214), p(46, 306)], fill=(18, 10, 8))
    draw.ellipse([p(-38, 222), p(38, 298)], outline=AMBER, width=max(2, int(3 * s)))
    draw.rounded_rectangle([p(-62, 392), p(62, 418)], radius=max(2, 6 * s), fill=(28, 16, 10))
    draw.rectangle([p(-54, 398), p(54, 404)], fill=CREAM)
    draw.pieslice([p(18, 250), p(128, 390)], 200, 20, fill=lerp(body, (30, 16, 10), 0.4))
    draw.polygon([p(-28, -250), p(28, -250), p(34, 92), p(-34, 92)], fill=neck)
    draw.polygon([p(-24, -248), p(24, -248), p(28, 88), p(-28, 88)], fill=(62, 36, 22))
    for i, fy in enumerate(range(-230, 80, 22)):
        w = 24 + i * 0.15
        draw.line([p(-w, fy), p(w, fy)], fill=(196, 198, 204), width=max(1, int(2 * s)))
        if i in (2, 4, 6, 8):
            draw.ellipse([p(-4, fy + 8), p(4, fy + 16)], fill=CREAM)
    draw.polygon([p(-34, -250), p(40, -268), p(52, -392), p(-22, -378)], fill=lerp(neck, (20, 10, 8), 0.2))
    for ty in (-292, -318, -344):
        draw.ellipse([p(28, ty), p(44, ty + 14)], fill=(180, 184, 190))
        draw.ellipse([p(-40, ty + 8), p(-24, ty + 22)], fill=(180, 184, 190))
    for i, sx in enumerate((-18, -11, -4, 4, 11, 18)):
        shade = 210 - i * 8
        draw.line([p(sx * 0.7, -340), p(sx, 400)], fill=(shade, shade, min(255, shade + 8)), width=max(1, int((1.2 + i * 0.15) * s)))


def grain(img: Image.Image) -> Image.Image:
    noise = Image.effect_noise(img.size, 12).convert("L")
    noise_rgb = Image.merge("RGB", (noise, noise, noise))
    return Image.blend(img, noise_rgb, 0.06)


def finish(img: Image.Image, path: Path):
    img = grain(img)
    img = ImageEnhance.Contrast(img).enhance(1.08)
    img = ImageEnhance.Color(img).enhance(1.06)
    img.save(path, "PNG", optimize=True)
    print(f"{path.name} {img.size[0]}x{img.size[1]}", flush=True)


def hero():
    w, h = 3840, 2160
    img = navy_canvas(w, h)
    img = add_glow(img, CYAN, (2680, 420), 780, 90)
    img = add_glow(img, VIOLET, (980, 1500), 820, 80)
    img = add_glow(img, PINK, (3200, 1680), 420, 50)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.polygon([(0, 1580), (3840, 1460), (3840, 2160), (0, 2160)], fill=(14, 18, 28, 255))
    d.polygon([(0, 1580), (3840, 1460), (3840, 1510), (0, 1635)], fill=(28, 36, 52, 255))
    img = Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    draw_guitar(gd, (1980, 980), scale=2.15, body=(78, 38, 22), top=(186, 112, 54))
    g = g.rotate(-18, resample=Image.Resampling.BICUBIC, center=(1980, 1100))
    img = Image.alpha_composite(img.convert("RGBA"), g).convert("RGB")
    finish(img, OUT / "hero-studio.png")


def cover(name: str, palette, caption_year: str):
    w = h = 3840
    img = navy_canvas(w, h)
    img = add_glow(img, palette[0], (1100, 900), 1200, 100)
    img = add_glow(img, palette[1], (2800, 2700), 1100, 90)
    img = add_glow(img, palette[2], (3000, 700), 700, 70)
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    draw_guitar(gd, (1920, 1980), scale=3.4)
    img = Image.alpha_composite(img.convert("RGBA"), g).convert("RGB")
    d = ImageDraw.Draw(img)
    d.rectangle((0, 3380, 3840, 3840), fill=(8, 10, 16))
    d.rectangle((0, 3372, 3840, 3380), fill=palette[0])
    d.text((180, 3460), "GUITAR MATE  ·  ORIGINAL STUDY", font=font(72, True), fill=CREAM)
    d.text((180, 3580), caption_year, font=font(56), fill=palette[0])
    finish(img, OUT / f"{name}.png")


def lesson_plate(name: str, title: str, accent):
    w, h = 3840, 2160
    img = navy_canvas(w, h)
    img = add_glow(img, accent, (2900, 1080), 900, 90)
    img = add_glow(img, VIOLET, (700, 1600), 700, 60)
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    if "strum" in name:
        draw_guitar(gd, (2680, 1180), scale=2.4, body=(60, 32, 20), top=(150, 92, 48))
        gd.polygon([(980, 860), (1180, 980), (1040, 1180), (860, 1020)], fill=(*CYAN, 230))
    elif "write" in name:
        gd.rounded_rectangle((420, 420, 1680, 1760), radius=28, fill=(232, 220, 196, 255))
        for i in range(8):
            y = 620 + i * 110
            gd.line([(520, y), (1560, y)], fill=(40, 36, 32, 180), width=4)
        draw_guitar(gd, (2760, 1280), scale=2.1)
    else:
        gd.rounded_rectangle((280, 620, 3560, 1540), radius=40, fill=(58, 34, 22, 255))
        gd.rectangle((280, 620, 3560, 700), fill=(86, 52, 30, 255))
        for i in range(13):
            x = 420 + i * 250
            gd.line([(x, 640), (x, 1520)], fill=(198, 200, 206, 255), width=8)
            if i in (3, 5, 7, 9, 12):
                gd.ellipse((x + 100, 1020, x + 148, 1068), fill=(*CREAM, 255))
        for s in range(6):
            y = 760 + s * 120
            gd.line([(300, y), (3540, y)], fill=(220, 220, 226, 255), width=4 + s)
        gd.ellipse((1480, 860, 1680, 1100), fill=(214, 168, 132, 255))
        gd.ellipse((1760, 980, 1960, 1220), fill=(206, 158, 122, 255))
        gd.ellipse((2060, 1100, 2260, 1340), fill=(214, 168, 132, 255))
    img = Image.alpha_composite(img.convert("RGBA"), g).convert("RGB")
    d = ImageDraw.Draw(img)
    d.text((160, 120), "GUITAR MATE", font=font(54, True), fill=CYAN)
    d.text((160, 200), title, font=font(92, True), fill=CREAM)
    finish(img, OUT / f"{name}.png")


def icon():
    w = h = 3840
    img = navy_canvas(w, h)
    img = add_glow(img, CYAN, (1920, 1600), 1400, 110)
    img = add_glow(img, VIOLET, (2400, 900), 900, 80)
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    draw_guitar(gd, (1920, 2140), scale=3.55, body=(70, 36, 22), top=(176, 108, 52))
    img = Image.alpha_composite(img.convert("RGBA"), g).convert("RGB")
    vig = Image.new("L", (w, h), 0)
    vd = ImageDraw.Draw(vig)
    vd.rounded_rectangle((80, 80, w - 80, h - 80), radius=720, fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(18))
    bg = Image.new("RGB", (w, h), NAVY)
    img = Image.composite(img, bg, vig)
    finish(img, OUT / "icon-4k.png")
    img.resize((1024, 1024), Image.Resampling.LANCZOS).save(OUT / "icon-1024.png", "PNG")


def chord_sheet():
    w, h = 3840, 2160
    img = navy_canvas(w, h)
    d = ImageDraw.Draw(img)
    d.text((140, 80), "OPEN CHORD ATLAS  ·  4K STUDY PLATE", font=font(64, True), fill=CREAM)
    d.text((140, 168), "Standard tuning  E A D G B E", font=font(36), fill=CYAN)
    shapes = {
        "C": [None, 3, 2, 0, 1, 0],
        "D": [None, None, 0, 2, 3, 2],
        "E": [0, 2, 2, 1, 0, 0],
        "G": [3, 2, 0, 0, 0, 3],
        "A": [None, 0, 2, 2, 2, 0],
        "Am": [None, 0, 2, 2, 1, 0],
        "Em": [0, 2, 2, 0, 0, 0],
        "Dm": [None, None, 0, 2, 3, 1],
        "F": [1, 3, 3, 2, 1, 1],
        "Bm": [None, 2, 4, 4, 3, 2],
    }
    for i, name in enumerate(shapes):
        col, row = i % 5, i // 5
        x0 = 160 + col * 740
        y0 = 320 + row * 900
        d.rounded_rectangle((x0, y0, x0 + 680, y0 + 820), radius=28, outline=CYAN, width=3)
        d.text((x0 + 36, y0 + 28), name, font=font(72, True), fill=CREAM)
        left, top = x0 + 140, y0 + 180
        gap_x, gap_y = 80, 110
        d.rectangle((left - 8, top, left + 5 * gap_x + 8, top + 16), fill=CREAM)
        for f in range(5):
            y = top + f * gap_y
            d.line((left, y, left + 5 * gap_x, y), fill=(180, 190, 210), width=4)
        for s in range(6):
            x = left + s * gap_x
            d.line((x, top, x, top + 4 * gap_y), fill=(210, 216, 226), width=3)
        for s, fret in enumerate(shapes[name]):
            x = left + s * gap_x
            if fret is None:
                d.text((x - 12, top - 70), "X", font=font(36, True), fill=PINK)
            elif fret == 0:
                d.ellipse((x - 16, top - 62, x + 16, top - 30), outline=LIME, width=4)
            else:
                y = top + (fret - 0.5) * gap_y
                d.ellipse((x - 26, y - 26, x + 26, y + 26), fill=CYAN)
    finish(img, OUT / "chord-atlas-4k.png")


def main():
    icon()
    hero()
    cover("cover-folk", (CYAN, VIOLET, LIME), "2016  ·  INDIE FOLK")
    cover("cover-pop", (PINK, VIOLET, CYAN), "2017–2022  ·  ACOUSTIC POP")
    cover("cover-country", (AMBER, CYAN, PINK), "2018–2023  ·  MODERN COUNTRY")
    cover("cover-indie", (VIOLET, CYAN, PINK), "2019–2024  ·  INDIE ROCK")
    cover("cover-current", (LIME, CYAN, AMBER), "2025–2026  ·  CURRENT ROOM")
    lesson_plate("lesson-fretboard", "Fretboard and chord shapes", CYAN)
    lesson_plate("lesson-strum", "Strum hand and pulse", AMBER)
    lesson_plate("write-desk", "Song writing desk", VIOLET)
    chord_sheet()
    print("4K artwork complete", flush=True)


if __name__ == "__main__":
    main()
