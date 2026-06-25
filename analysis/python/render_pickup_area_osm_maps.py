#!/usr/bin/env python3
"""Render static OSM basemap coverage maps for CCNY pickup points."""

from __future__ import annotations

import argparse
import csv
import math
import time
from pathlib import Path
from urllib.parse import urlparse

import requests
from PIL import Image, ImageDraw, ImageFont


TILE_SIZE = 256
OSM_TILE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png"
USER_AGENT = "CodeZero-CCNY-pickup-area-coverage/1.0 (local research figure generation)"
ATTRIBUTION = "\u00a9 OpenStreetMap contributors"


def lonlat_to_pixel(lon: float, lat: float, zoom: int) -> tuple[float, float]:
    lat_rad = math.radians(lat)
    scale = TILE_SIZE * (2**zoom)
    x = (lon + 180.0) / 360.0 * scale
    y = (1.0 - math.log(math.tan(lat_rad) + 1.0 / math.cos(lat_rad)) / math.pi) / 2.0 * scale
    return x, y


def metres_to_pixels(radius_m: float, lat: float, zoom: int) -> float:
    metres_per_pixel = 156543.03392 * math.cos(math.radians(lat)) / (2**zoom)
    return radius_m / metres_per_pixel


def read_sites(path: Path) -> list[dict]:
    with path.open(newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        row["latitude"] = float(row["latitude"])
        row["longitude"] = float(row["longitude"])
        row["included_in_central_7"] = str(row["included_in_central_7"]).upper() == "TRUE"
    return rows


def tile_cache_path(cache_dir: Path, zoom: int, x: int, y: int) -> Path:
    return cache_dir / str(zoom) / str(x) / f"{y}.png"


def fetch_tile(cache_dir: Path, zoom: int, x: int, y: int, delay_seconds: float) -> Image.Image:
    path = tile_cache_path(cache_dir, zoom, x, y)
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        url = OSM_TILE_URL.format(z=zoom, x=x, y=y)
        response = requests.get(url, headers={"User-Agent": USER_AGENT}, timeout=20)
        response.raise_for_status()
        path.write_bytes(response.content)
        if delay_seconds > 0:
            time.sleep(delay_seconds)
    return Image.open(path).convert("RGB")


def build_basemap(
    sites: list[dict],
    radius_m: float,
    zoom: int,
    cache_dir: Path,
    padding_px: int,
    delay_seconds: float,
) -> tuple[Image.Image, float, float]:
    pixels = [lonlat_to_pixel(row["longitude"], row["latitude"], zoom) for row in sites]
    radii = [metres_to_pixels(radius_m, row["latitude"], zoom) for row in sites]
    min_x = min(px[0] - r for px, r in zip(pixels, radii)) - padding_px
    max_x = max(px[0] + r for px, r in zip(pixels, radii)) + padding_px
    min_y = min(px[1] - r for px, r in zip(pixels, radii)) - padding_px
    max_y = max(px[1] + r for px, r in zip(pixels, radii)) + padding_px

    min_width_px = 900
    min_height_px = 720
    current_width = max_x - min_x
    current_height = max_y - min_y
    if current_width < min_width_px:
        extra = (min_width_px - current_width) / 2.0
        min_x -= extra
        max_x += extra
    if current_height < min_height_px:
        extra = (min_height_px - current_height) / 2.0
        min_y -= extra
        max_y += extra

    tile_min_x = math.floor(min_x / TILE_SIZE)
    tile_max_x = math.floor(max_x / TILE_SIZE)
    tile_min_y = math.floor(min_y / TILE_SIZE)
    tile_max_y = math.floor(max_y / TILE_SIZE)

    width = (tile_max_x - tile_min_x + 1) * TILE_SIZE
    height = (tile_max_y - tile_min_y + 1) * TILE_SIZE
    image = Image.new("RGB", (width, height), "white")

    for tx in range(tile_min_x, tile_max_x + 1):
        for ty in range(tile_min_y, tile_max_y + 1):
            tile = fetch_tile(cache_dir, zoom, tx, ty, delay_seconds)
            image.paste(tile, ((tx - tile_min_x) * TILE_SIZE, (ty - tile_min_y) * TILE_SIZE))

    crop_left = int(round(min_x - tile_min_x * TILE_SIZE))
    crop_top = int(round(min_y - tile_min_y * TILE_SIZE))
    crop_right = int(round(max_x - tile_min_x * TILE_SIZE))
    crop_bottom = int(round(max_y - tile_min_y * TILE_SIZE))
    cropped = image.crop((crop_left, crop_top, crop_right, crop_bottom)).convert("RGBA")
    return cropped, min_x, min_y


def font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/Library/Fonts/Arial Bold.ttf" if bold else "/Library/Fonts/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return ImageFont.truetype(candidate, size=size)
    return ImageFont.load_default()


def text_box(draw: ImageDraw.ImageDraw, xy: tuple[int, int], text: str, text_font, fill=(20, 20, 20, 255)) -> None:
    x, y = xy
    bbox = draw.textbbox((x, y), text, font=text_font)
    pad = 4
    draw.rectangle((bbox[0] - pad, bbox[1] - pad, bbox[2] + pad, bbox[3] + pad), fill=(255, 255, 255, 210))
    draw.text((x, y), text, font=text_font, fill=fill)


def point_label_xy(
    draw: ImageDraw.ImageDraw,
    image_size: tuple[int, int],
    point_xy: tuple[int, int],
    text: str,
    text_font,
) -> tuple[int, int]:
    image_width, image_height = image_size
    x, y = point_xy
    bbox = draw.textbbox((0, 0), text, font=text_font)
    text_width = bbox[2] - bbox[0]
    text_height = bbox[3] - bbox[1]
    label_x = x + 10
    label_y = y - 18
    if label_x + text_width + 8 > image_width:
        label_x = x - text_width - 12
    if label_y < 8:
        label_y = y + 12
    if label_y + text_height + 8 > image_height:
        label_y = y - text_height - 14
    label_x = max(8, min(label_x, image_width - text_width - 8))
    label_y = max(8, min(label_y, image_height - text_height - 8))
    return int(label_x), int(label_y)


def draw_map(
    sites: list[dict],
    radius_m: float,
    group: str,
    output_path: Path,
    zoom: int,
    cache_dir: Path,
    delay_seconds: float,
) -> None:
    selected_sites = sites if group == "all_10" else [row for row in sites if row["included_in_central_7"]]
    basemap, origin_x, origin_y = build_basemap(
        selected_sites,
        radius_m=radius_m,
        zoom=zoom,
        cache_dir=cache_dir,
        padding_px=110,
        delay_seconds=delay_seconds,
    )
    overlay = Image.new("RGBA", basemap.size, (255, 255, 255, 0))
    draw = ImageDraw.Draw(overlay)

    central_fill = (30, 120, 180, 58)
    central_outline = (20, 80, 120, 210)
    excluded_fill = (210, 95, 20, 50)
    excluded_outline = (145, 65, 20, 210)

    for row in selected_sites:
        px, py = lonlat_to_pixel(row["longitude"], row["latitude"], zoom)
        x = px - origin_x
        y = py - origin_y
        r = metres_to_pixels(radius_m, row["latitude"], zoom)
        is_central = row["included_in_central_7"]
        draw.ellipse(
            (x - r, y - r, x + r, y + r),
            fill=central_fill if is_central else excluded_fill,
            outline=central_outline if is_central else excluded_outline,
            width=3,
        )

    for row in selected_sites:
        px, py = lonlat_to_pixel(row["longitude"], row["latitude"], zoom)
        x = int(round(px - origin_x))
        y = int(round(py - origin_y))
        is_central = row["included_in_central_7"]
        marker_fill = (0, 91, 150, 255) if is_central else (190, 80, 15, 255)
        marker_outline = (255, 255, 255, 255)
        if is_central:
            draw.ellipse((x - 7, y - 7, x + 7, y + 7), fill=marker_fill, outline=marker_outline, width=2)
        else:
            draw.polygon([(x, y - 9), (x - 9, y + 8), (x + 9, y + 8)], fill=marker_fill, outline=marker_outline)

    label_font = font(15)
    for row in selected_sites:
        px, py = lonlat_to_pixel(row["longitude"], row["latitude"], zoom)
        x = int(round(px - origin_x))
        y = int(round(py - origin_y))
        text_box(draw, point_label_xy(draw, basemap.size, (x, y), row["pickup_point_name"], label_font), row["pickup_point_name"], label_font)

    title_font = font(24, bold=True)
    subtitle_font = font(16)
    group_label = "All 10 pickup points" if group == "all_10" else "Central 7 pickup points"
    radius_label = f"{int(radius_m / 1000)} km" if radius_m % 1000 == 0 else f"{int(radius_m)} m"
    text_box(draw, (16, 14), f"CCNY Coverage: {group_label}, {radius_label} radius", title_font)
    text_box(draw, (16, 52), "Straight-line catchments; not clipped to Oslo boundary", subtitle_font)

    attribution_font = font(12)
    attrib_text = f"{ATTRIBUTION} | Map tiles: {urlparse(OSM_TILE_URL).netloc}"
    bbox = draw.textbbox((0, 0), attrib_text, font=attribution_font)
    draw.rectangle(
        (basemap.width - (bbox[2] - bbox[0]) - 14, basemap.height - 24, basemap.width, basemap.height),
        fill=(255, 255, 255, 215),
    )
    draw.text((basemap.width - (bbox[2] - bbox[0]) - 8, basemap.height - 20), attrib_text, font=attribution_font, fill=(20, 20, 20, 255))

    output_path.parent.mkdir(parents=True, exist_ok=True)
    Image.alpha_composite(basemap, overlay).convert("RGB").save(output_path, "PNG")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sites", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--cache-dir", required=True, type=Path)
    parser.add_argument("--zoom", default=12, type=int)
    parser.add_argument("--delay-seconds", default=0.1, type=float)
    args = parser.parse_args()

    sites = read_sites(args.sites)
    specs = [
        ("all_10", 1000, "ccny_pickup_area_osm_map_all_10_1km.png"),
        ("all_10", 3000, "ccny_pickup_area_osm_map_all_10_3km.png"),
        ("central_7", 1000, "ccny_pickup_area_osm_map_central_7_1km.png"),
        ("central_7", 3000, "ccny_pickup_area_osm_map_central_7_3km.png"),
    ]
    for group, radius_m, filename in specs:
        draw_map(
            sites,
            radius_m=radius_m,
            group=group,
            output_path=args.output_dir / filename,
            zoom=args.zoom,
            cache_dir=args.cache_dir,
            delay_seconds=args.delay_seconds,
        )


if __name__ == "__main__":
    main()
