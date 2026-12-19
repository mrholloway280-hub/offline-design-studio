#!/usr/bin/env python3
"""Generate native Android, iOS and PWA icons from the exact approved logo."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/branding/app_logo.png"
if not SOURCE.is_file():
    raise SystemExit(f"Missing official logo: {SOURCE}")

with Image.open(SOURCE) as image:
    logo = image.convert("RGBA")

def save_icon(path: Path, size: int, *, safe_area: float = 1.0, background=None):
    """Fit the original artwork inside a square without stretching or cropping."""
    path.parent.mkdir(parents=True, exist_ok=True)
    canvas = Image.new("RGBA", (size, size), background or (0, 0, 0, 0))
    max_edge = max(1, round(size * safe_area))
    artwork = logo.copy()
    artwork.thumbnail((max_edge, max_edge), Image.Resampling.LANCZOS)
    x = (size - artwork.width) // 2
    y = (size - artwork.height) // 2
    canvas.alpha_composite(artwork, (x, y))
    canvas.save(path, format="PNG", optimize=True)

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
# iOS icons use a solid black matte because App Store icons cannot contain alpha.
ios_dir = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
contents_path = ios_dir / "Contents.json"
contents = json.loads(contents_path.read_text(encoding="utf-8"))
for item in contents.get("images", []):
    filename = item.get("filename")
    if not filename:
        continue
    logical = float(item["size"].split("x")[0])
    scale = int(item["scale"].replace("x", ""))
    save_icon(ios_dir / filename, round(logical * scale), background=(0, 0, 0, 255))

# PWA standard icons retain the full artwork. Maskable icons keep it within
# the central 80% safe zone so launcher masks cannot cut off the logo.
web_icons = ROOT / "web/icons"
for filename, size, safe_area in (
    ("Icon-192.png", 192, 1.0),
    ("Icon-512.png", 512, 1.0),
    ("Icon-maskable-192.png", 192, 0.8),
    ("Icon-maskable-512.png", 512, 0.8),
):
    save_icon(web_icons / filename, size, safe_area=safe_area, background=(0, 0, 0, 255))

print("Generated Android, iOS and PWA icons from the exact source: assets/branding/app_logo.png")
