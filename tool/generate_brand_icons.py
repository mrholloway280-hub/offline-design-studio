#!/usr/bin/env python3
"""Generate native Android, iOS and PWA icon sizes from the exact approved logo."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/branding/app_logo.png"
if not SOURCE.is_file():
    raise SystemExit(f"Missing official logo: {SOURCE}")

with Image.open(SOURCE) as image:
    logo = image.convert("RGBA")

def save_icon(path: Path, size: int):
    path.parent.mkdir(parents=True, exist_ok=True)
    resized = logo.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(path, format="PNG", optimize=True)

# Android launcher icons.
android_sizes = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
for folder, size in android_sizes.items():
    save_icon(ROOT / "android/app/src/main/res" / folder / "ic_launcher.png", size)

# iOS AppIcon asset catalog: derive every required pixel size from Contents.json.
ios_dir = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
contents_path = ios_dir / "Contents.json"
contents = json.loads(contents_path.read_text(encoding="utf-8"))
for item in contents.get("images", []):
    filename = item.get("filename")
    if not filename:
        continue
    logical = float(item["size"].split("x")[0])
    scale = int(item["scale"].replace("x", ""))
    save_icon(ios_dir / filename, round(logical * scale))

# PWA icons, including maskable variants, use the same unaltered logo artwork.
web_icons = ROOT / "web/icons"
for filename, size in (
    ("Icon-192.png", 192),
    ("Icon-512.png", 512),
    ("Icon-maskable-192.png", 192),
    ("Icon-maskable-512.png", 512),
):
    save_icon(web_icons / filename, size)

print("Generated Android, iOS and PWA icons from assets/branding/app_logo.png")
