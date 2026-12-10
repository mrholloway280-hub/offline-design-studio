#!/usr/bin/env python3
"""Prepare a genuinely offline Google Fonts library for VELTRIX release builds.

Downloads one regular/static or variable TTF per family from the official
google/fonts repository. The resulting TTFs are packaged inside the app;
runtime font loading never requires a network connection.
"""
from __future__ import annotations

import concurrent.futures
import io
import hashlib
import json
import re
import sys
import time
import threading
import urllib.error
import urllib.request
import urllib.parse
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
FONT_DIR = ROOT / "assets" / "fonts"
MANIFEST = FONT_DIR / "offline_font_catalog.json"
LICENSES = FONT_DIR / "VELTRIX_FONT_LICENSES.txt"
TARGET = 1000
BASE = "https://raw.githubusercontent.com/google/fonts/main"
HEADERS = {"User-Agent": "VELTRIX-STUDIO-offline-font-builder/1.0"}
LICENSE_CACHE: dict[str, str] = {}
LICENSE_LOCK = threading.Lock()

def fetch(url: str, attempts: int = 4) -> bytes:
    for attempt in range(attempts):
        try:
            request = urllib.request.Request(url, headers=HEADERS)
            with urllib.request.urlopen(request, timeout=45) as response:
                return response.read()
        except Exception:
            if attempt + 1 == attempts:
                raise
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError("unreachable")

def families_in(collection: str) -> list[dict]:
    # The pinned index avoids GitHub API rate limits and makes builds repeatable.
    index_path = ROOT / "tool" / "google_fonts_families.json"
    payload = json.loads(index_path.read_text(encoding="utf-8"))
    return [{"name": item["slug"], "collection": item["collection"]}
            for item in payload if item["collection"] == collection]

def shared_license(collection: str, base: str) -> str:
    # Google Fonts stores the same collection licence in each family folder.
    # Fetch it once per collection instead of issuing 1,000 extra HTTP requests.
    with LICENSE_LOCK:
        cached = LICENSE_CACHE.get(collection)
        if cached:
            return cached
        for licence_file in ("OFL.txt", "LICENSE.txt"):
            try:
                licence = fetch(f"{base}/{licence_file}").decode("utf-8", "replace")
                if licence.strip():
                    LICENSE_CACHE[collection] = licence
                    print(f"Loaded {collection} font licence once.", flush=True)
                    return licence
            except Exception:
                continue
    return ""


def prepare_one(item: dict) -> dict | None:
    collection, slug = item["collection"], item["name"]
    base = f"{BASE}/{collection}/{slug}"
    metadata = fetch(f"{base}/METADATA.pb").decode("utf-8", "replace")
    candidates = re.findall(r'filename:\s*"([^"]+\.ttf)"', metadata, re.I)
    if not candidates:
        return None
    # Prefer a regular/static face when available; variable font is a valid
    # fallback and preserves the family axes.
    filename = sorted(candidates, key=lambda name: ("[" in name, "Regular" not in name, len(name)))[0]
    raw = fetch(f"{base}/{urllib.parse.quote(filename)}")
    if len(raw) < 2048 or not raw[:4] in (b"\x00\x01\x00\x00", b"OTTO", b"true", b"ttcf"):
        return None
    # Keep broad Latin coverage while stripping unused scripts/glyphs. This
    # makes the 1,000-font offline pack practical on phones and in web builds.
    font = TTFont(io.BytesIO(raw))
    options = Options()
    options.layout_features = ["*"]
    subsetter = Subsetter(options=options)
    subsetter.populate(unicodes=(
        set(range(0x0020, 0x0250))
        | set(range(0x0300, 0x0370))
        | set(range(0x1E00, 0x1F00))
        | set(range(0x2000, 0x2070))
        | set(range(0x20A0, 0x20D0))
        | set(range(0x2100, 0x2150))
        | set(range(0x2190, 0x2200))
        | set(range(0x25A0, 0x2600))
    ))
    subsetter.subset(font)
    font.flavor = None
    compact = io.BytesIO()
    font.save(compact)
    raw = compact.getvalue()
    family_match = re.search(r'name:\s*"([^"]+)"', metadata)
    family = family_match.group(1) if family_match else slug.replace("-", " ").title()
    safe_slug = re.sub(r"[^a-z0-9]+", "_", slug.lower()).strip("_")
    output_name = f"vx_{collection}_{safe_slug}.ttf"
    (FONT_DIR / output_name).write_bytes(raw)
    licence_text = shared_license(collection, base)
    return {"family": family, "asset": f"assets/fonts/{output_name}",
            "source": f"google/fonts/{collection}/{slug}", "bytes": len(raw),
            "licence_text": licence_text}

def main() -> None:
    FONT_DIR.mkdir(parents=True, exist_ok=True)
    # Reuse a complete cached font pack. GitHub Actions restores this directory
    # between runs, so ordinary app changes do not redownload 1,000 families.
    if MANIFEST.exists():
        try:
            cached = json.loads(MANIFEST.read_text(encoding="utf-8"))
            complete = len(cached) >= TARGET and all(
                (ROOT / item["asset"]).is_file() for item in cached
            )
            if complete:
                print(f"Using cached offline font library: {len(cached)} families.", flush=True)
                return
        except (OSError, ValueError, KeyError, TypeError):
            print("Cached font pack is incomplete; rebuilding it.", flush=True)
    entries = []
    seen = set()
    for collection in ("ofl", "apache"):
        try:
            for item in families_in(collection):
                key = (collection, item["name"])
                if key not in seen:
                    item["collection"] = collection
                    entries.append(item)
                    seen.add(key)
        except Exception as exc:
            print(f"Could not list {collection}: {exc}", file=sys.stderr)
    entries = entries[:]
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        futures = {pool.submit(prepare_one, item): item for item in entries}
        for future in concurrent.futures.as_completed(futures):
            try:
                result = future.result()
                if result:
                    results.append(result)
                    if len(results) % 10 == 0:
                        print(f"Prepared {len(results)} offline font families...", flush=True)
                    if len({item['family'].casefold() for item in results}) >= TARGET:
                        for pending in futures:
                            pending.cancel()
                        break
            except Exception as exc:
                item = futures[future]
                print(f"Skipped {item['name']}: {exc}", file=sys.stderr, flush=True)
    results.sort(key=lambda item: item["family"].casefold())
    unique_families = {}
    for item in results:
        unique_families.setdefault(item["family"].casefold(), item)
    results = list(unique_families.values())
    if len(results) < TARGET:
        raise SystemExit(f"Only {len(results)} fonts downloaded; {TARGET} are required.")
    # Aggregate each distinct upstream licence text once and keep provenance
    # beside every font entry in the manifest.
    unique_licences = {}
    for item in results:
        licence = item.pop("licence_text", "")
        if licence:
            unique_licences.setdefault(hashlib.sha256(licence.encode("utf-8")).hexdigest(), licence)
    MANIFEST.write_text(json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8")
    licence_parts = [
        "VELTRIX STUDIO bundled font library",
        "Fonts are sourced from https://github.com/google/fonts.",
        "Each font is distributed under its upstream licence; the distinct licence texts follow.",
    ]
    licence_parts.extend(unique_licences.values())
    LICENSES.write_text("\n\n".join(licence_parts) + "\n", encoding="utf-8")
    print(f"Prepared {len(results)} fonts ({sum(x['bytes'] for x in results):,} bytes); "
          f"preserved {len(unique_licences)} distinct licences.")

if __name__ == "__main__":
    main()
