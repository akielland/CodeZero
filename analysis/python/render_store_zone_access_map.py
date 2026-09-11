#!/usr/bin/env python3
"""Render the fixed IKEA-store access legs and central-seven 3 km zone."""

from __future__ import annotations

import argparse
import csv
import json
import math
import time
from pathlib import Path
from urllib.parse import urlparse

import requests
from PIL import Image, ImageDraw, ImageFont


TILE_SIZE = 256
ZOOM_DEFAULT = 12
RADIUS_M = 3000
OSM_TILE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png"
USER_AGENT = "CodeZero-store-zone-access/1.0 (local research figure generation)"
ATTRIBUTION = "© OpenStreetMap contributors"
COLORS = {
    "billingstad": (20, 93, 160, 255),
    "furuset": (194, 92, 15, 255),
}


def font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for candidate in candidates:
        if Path(candidate).exists():
            return ImageFont.truetype(candidate, size=size)
    return ImageFont.load_default()


def lonlat_to_pixel(lon: float, lat: float, zoom: int) -> tuple[float, float]:
    scale = TILE_SIZE * (2**zoom)
    lat_rad = math.radians(lat)
    x = (lon + 180.0) / 360.0 * scale
    y = (1.0 - math.log(math.tan(lat_rad) + 1.0 / math.cos(lat_rad)) / math.pi) / 2.0 * scale
    return x, y


def metres_to_pixels(metres: float, lat: float, zoom: int) -> float:
    metres_per_pixel = 156543.03392 * math.cos(math.radians(lat)) / (2**zoom)
    return metres / metres_per_pixel


def read_csv(path: Path) -> list[dict]:
    with path.open(encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def read_inputs(sites_path: Path, reference_path: Path, geometry_path: Path):
    sites = [
        {
            "name": row["pickup_point_name"],
            "lon": float(row["longitude"]),
            "lat": float(row["latitude"]),
        }
        for row in read_csv(sites_path)
        if row["included_in_central_7"].upper() == "TRUE"
    ]
    reference = read_csv(reference_path)
    geometry = json.loads(geometry_path.read_text(encoding="utf-8"))["features"]
    return sites, reference, geometry


def fetch_tile(cache_dir: Path, zoom: int, x: int, y: int, delay_seconds: float) -> Image.Image:
    target = cache_dir / str(zoom) / str(x) / f"{y}.png"
    if not target.exists():
        target.parent.mkdir(parents=True, exist_ok=True)
        response = requests.get(
            OSM_TILE_URL.format(z=zoom, x=x, y=y),
            headers={"User-Agent": USER_AGENT},
            timeout=30,
        )
        response.raise_for_status()
        target.write_bytes(response.content)
        if delay_seconds:
            time.sleep(delay_seconds)
    return Image.open(target).convert("RGB")


def label(draw, xy, text, text_font, anchor="la", fill=(25, 25, 25, 255)):
    x, y = xy
    bbox = draw.textbbox((x, y), text, font=text_font, anchor=anchor)
    pad_x, pad_y = 5, 3
    draw.rounded_rectangle(
        (bbox[0] - pad_x, bbox[1] - pad_y, bbox[2] + pad_x, bbox[3] + pad_y),
        radius=3,
        fill=(255, 255, 255, 225),
    )
    draw.text((x, y), text, font=text_font, fill=fill, anchor=anchor)


def dashed_line(draw, points, fill, width=4, dash=13, gap=8):
    for start, end in zip(points[:-1], points[1:]):
        dx, dy = end[0] - start[0], end[1] - start[1]
        length = math.hypot(dx, dy)
        if length == 0:
            continue
        position = 0.0
        while position < length:
            segment_end = min(position + dash, length)
            a = (start[0] + dx * position / length, start[1] + dy * position / length)
            b = (start[0] + dx * segment_end / length, start[1] + dy * segment_end / length)
            draw.line((a, b), fill=fill, width=width)
            position += dash + gap


def render_map(sites, reference, geometry, output_path, cache_dir, zoom, delay_seconds):
    stores = {}
    crossings = {}
    for row in reference:
        stores[row["store_id"]] = (
            row["store_name"],
            float(row["store_longitude"]),
            float(row["store_latitude"]),
        )
        crossings[(row["store_id"], row["direction"])] = (
            row["crossing_label"],
            float(row["crossing_longitude"]),
            float(row["crossing_latitude"]),
            float(row["routed_distance_km"]),
        )

    lonlat_points = [(site["lon"], site["lat"]) for site in sites]
    lonlat_points.extend((store[1], store[2]) for store in stores.values())
    for feature in geometry:
        lonlat_points.extend(feature["geometry"]["coordinates"])
    pixel_points = [lonlat_to_pixel(lon, lat, zoom) for lon, lat in lonlat_points]
    circle_pad = max(metres_to_pixels(RADIUS_M, site["lat"], zoom) for site in sites)
    min_x = min(point[0] for point in pixel_points) - 55
    max_x = max(point[0] for point in pixel_points) + 55
    min_y = min(point[1] for point in pixel_points) - circle_pad - 35
    max_y = max(point[1] for point in pixel_points) + circle_pad + 35

    tx0, tx1 = math.floor(min_x / TILE_SIZE), math.floor(max_x / TILE_SIZE)
    ty0, ty1 = math.floor(min_y / TILE_SIZE), math.floor(max_y / TILE_SIZE)
    mosaic = Image.new("RGB", ((tx1 - tx0 + 1) * TILE_SIZE, (ty1 - ty0 + 1) * TILE_SIZE), "white")
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            tile = fetch_tile(cache_dir, zoom, tx, ty, delay_seconds)
            mosaic.paste(tile, ((tx - tx0) * TILE_SIZE, (ty - ty0) * TILE_SIZE))

    left = int(round(min_x - tx0 * TILE_SIZE))
    top = int(round(min_y - ty0 * TILE_SIZE))
    right = int(round(max_x - tx0 * TILE_SIZE))
    bottom = int(round(max_y - ty0 * TILE_SIZE))
    base = mosaic.crop((left, top, right, bottom)).convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    def local(lon, lat):
        x, y = lonlat_to_pixel(lon, lat, zoom)
        return x - min_x, y - min_y

    for site in sites:
        x, y = local(site["lon"], site["lat"])
        radius = metres_to_pixels(RADIUS_M, site["lat"], zoom)
        draw.ellipse(
            (x - radius, y - radius, x + radius, y + radius),
            fill=(25, 105, 165, 32),
            outline=(22, 83, 126, 165),
            width=2,
        )

    ordered_geometry = sorted(
        geometry,
        key=lambda feature: feature["properties"]["direction"] == "store_to_zone",
    )
    for feature in ordered_geometry:
        properties = feature["properties"]
        points = [local(lon, lat) for lon, lat in feature["geometry"]["coordinates"]]
        color = COLORS[properties["store_id"]]
        if properties["direction"] == "store_to_zone":
            draw.line(points, fill=(255, 255, 255, 235), width=10, joint="curve")
            draw.line(points, fill=color, width=5, joint="curve")
        else:
            dashed_line(draw, points, fill=(255, 255, 255, 235), width=9, dash=14, gap=7)
            dashed_line(draw, points, fill=color, width=4, dash=14, gap=7)

    for site in sites:
        x, y = local(site["lon"], site["lat"])
        draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(0, 90, 145, 255), outline=(255, 255, 255, 255), width=2)

    point_font = font(18)
    title_font = font(27, bold=True)
    subtitle_font = font(19)
    legend_font = font(16)
    for store_id, (store_name, lon, lat) in stores.items():
        x, y = local(lon, lat)
        color = COLORS[store_id]
        draw.rectangle((x - 7, y - 7, x + 7, y + 7), fill=color, outline=(255, 255, 255, 255), width=2)
        anchor = "ra" if store_id == "furuset" else "la"
        label(draw, (x - 12 if anchor == "ra" else x + 12, y - 12), store_name, point_font, anchor=anchor)

    for store_id in ("billingstad", "furuset"):
        outbound = crossings[(store_id, "store_to_zone")]
        inbound = crossings[(store_id, "zone_to_store")]
        center_lon = (outbound[1] + inbound[1]) / 2
        center_lat = (outbound[2] + inbound[2]) / 2
        x, y = local(center_lon, center_lat)
        color = COLORS[store_id]
        draw.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(255, 255, 255, 255), outline=color, width=4)
        anchor = "la" if store_id == "billingstad" else "ra"
        offset_x = 14 if anchor == "la" else -14
        offset_y = 23 if store_id == "billingstad" else -20
        text = f"{outbound[0]} • {outbound[3]:.2f} km out / {inbound[3]:.2f} km back"
        label(draw, (x + offset_x, y + offset_y), text, point_font, anchor=anchor)

    label(draw, (16, 14), "Fixed IKEA-store access to the central 7 / 3 km zone", title_font)
    label(draw, (16, 51), "OSRM road segments to the first zone crossing; circles are straight-line 3 km buffers", subtitle_font)
    legend_y = base.height - 58
    label(draw, (16, legend_y), "■ Billingstad", legend_font, fill=COLORS["billingstad"])
    label(draw, (145, legend_y), "■ Furuset", legend_font, fill=COLORS["furuset"])
    label(draw, (257, legend_y), "solid: outward  – –  dashed: return", legend_font)
    attribution = f"{ATTRIBUTION} • routing: OSRM • retrieved 2026-09-08"
    label(draw, (base.width - 12, base.height - 17), attribution, font(14), anchor="ra")

    result = Image.alpha_composite(base, overlay).convert("RGB")
    if result.width > 1200:
        result = result.resize((1200, round(result.height * 1200 / result.width)), Image.Resampling.LANCZOS)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    result.save(output_path, "PNG", optimize=True)
    print(output_path)
    print(result.size)


def main():
    root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--sites",
        type=Path,
        default=root / "outputs/07_analysis_ready/data/pickup_area_coverage/ccny_pickup_points_with_coordinates.csv",
    )
    parser.add_argument(
        "--reference",
        type=Path,
        default=root / "data/metadata/store_zone_access_reference.csv",
    )
    parser.add_argument(
        "--geometry",
        type=Path,
        default=root / "data/metadata/store_zone_access_route_geometry.geojson",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=root / "outputs/11_sensitivity_validation/store_zone_access/figures/store_zone_fixed_crossings_map.png",
    )
    parser.add_argument("--cache-dir", type=Path, default=Path("/tmp/codezero_store_crossing_osm_tiles"))
    parser.add_argument("--zoom", type=int, default=ZOOM_DEFAULT)
    parser.add_argument("--delay-seconds", type=float, default=0.1)
    args = parser.parse_args()
    render_map(
        *read_inputs(args.sites, args.reference, args.geometry),
        args.output,
        args.cache_dir,
        args.zoom,
        args.delay_seconds,
    )


if __name__ == "__main__":
    main()
