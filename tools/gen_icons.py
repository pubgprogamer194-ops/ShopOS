#!/usr/bin/env python3
"""Generate every launcher/app icon for ShopOS.

The mark is drawn once at 512 px and everything else is a resize of it, so the
repository stays readable (no committed binary icons) and the CI runners can
rebuild the icons before compiling.

If docs/icon-512.png exists it is used as the source, otherwise the brass
ShopOS tile is painted here with Pillow so a fresh clone still gets real icons.

    python3 -m pip install pillow
    python3 tools/gen_icons.py
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "icon-512.png")

GRAPHITE = (11, 13, 16)
BRASS_TOP = (236, 205, 132)
BRASS_BOTTOM = (176, 129, 58)
INK = (27, 19, 5)

ANDROID = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

IOS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]


def paint_mark(size: int = 512) -> Image.Image:
    """The brand mark: a brass tile on graphite, carrying a dark S."""
    image = Image.new("RGBA", (size, size), GRAPHITE + (255,))

    # Brass gradient, top-light to bottom-deep, the way the tile is lit in app.
    tile = Image.new("RGB", (size, size))
    tile_draw = ImageDraw.Draw(tile)
    for y in range(size):
        t = y / max(size - 1, 1)
        tile_draw.line(
            [(0, y), (size, y)],
            fill=tuple(
                int(top + (bottom - top) * t)
                for top, bottom in zip(BRASS_TOP, BRASS_BOTTOM)
            ),
        )

    inset = size * 0.085
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [inset, inset, size - inset, size - inset],
        radius=size * 0.215,
        fill=255,
    )
    image.paste(tile, (0, 0), mask)

    draw = ImageDraw.Draw(image)
    letter = _letter_font(size)
    if letter is not None:
        left, top, right, bottom = draw.textbbox((0, 0), "S", font=letter)
        draw.text(
            ((size - (right - left)) / 2 - left, (size - (bottom - top)) / 2 - top),
            "S",
            font=letter,
            fill=INK,
        )
    else:
        _paint_s(draw, size)

    return image


def _letter_font(size: int):
    try:
        return ImageFont.load_default(size=int(size * 0.66))
    except TypeError:
        return None


def _paint_s(draw: ImageDraw.ImageDraw, size: int) -> None:
    """Fallback S stroke, for Pillow builds without a scalable default font."""
    box = [size * 0.27, size * 0.24, size * 0.73, size * 0.54]
    draw.arc(box, start=20, end=290, fill=INK, width=int(size * 0.115))
    box = [size * 0.27, size * 0.46, size * 0.73, size * 0.76]
    draw.arc(box, start=200, end=470, fill=INK, width=int(size * 0.115))


def main() -> None:
    if os.path.exists(SRC):
        src = Image.open(SRC).convert("RGBA")
    else:
        src = paint_mark()

    done = []

    for density, size in ANDROID.items():
        out_dir = os.path.join(ROOT, "android", "app", "src", "main", "res", f"mipmap-{density}")
        os.makedirs(out_dir, exist_ok=True)
        out = os.path.join(out_dir, "ic_launcher.png")
        src.resize((size, size), Image.LANCZOS).save(out, "PNG", optimize=True)
        done.append(out)

    ios_dir = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    os.makedirs(ios_dir, exist_ok=True)
    for name, size in IOS.items():
        out = os.path.join(ios_dir, name)
        # App Store icons must not carry an alpha channel.
        flat = Image.new("RGB", (size, size), GRAPHITE)
        flat.paste(src.resize((size, size), Image.LANCZOS), (0, 0))
        flat.save(out, "PNG", optimize=True)
        done.append(out)

    ico_dir = os.path.join(ROOT, "windows", "runner", "resources")
    os.makedirs(ico_dir, exist_ok=True)
    ico = os.path.join(ico_dir, "app_icon.ico")
    src.resize((256, 256), Image.LANCZOS).save(ico, sizes=[(s, s) for s in ICO_SIZES])
    done.append(ico)

    for path in done:
        print(os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
