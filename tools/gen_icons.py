#!/usr/bin/env python3
"""Generate every launcher/app icon from docs/icon-512.png.

The ShopOS mark is drawn once at 512 px and everything else is a resize of it,
so the repository stays readable (one source image, no binary junk) and the CI
runners can rebuild the icons before compiling.

    python3 -m pip install pillow
    python3 tools/gen_icons.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "icon-512.png")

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


def main() -> None:
    if not os.path.exists(SRC):
        raise SystemExit(f"missing source mark: {SRC}")

    src = Image.open(SRC).convert("RGBA")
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
        flat = Image.new("RGB", (size, size), (11, 13, 16))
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
