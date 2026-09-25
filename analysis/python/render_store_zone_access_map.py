#!/usr/bin/env python3
"""Render the fixed IKEA-store access legs and central-seven 3 km zone."""

from __future__ import annotations

import argparse
import csv
import json
import math
import os
import shutil
import subprocess
import tempfile
import time
from pathlib import Path
import requests
from PIL import Image, ImageDraw, ImageFont


TILE_SIZE = 256
ZOOM_DEFAULT = 12
RADIUS_M = 3000
MAP_WIDTH = 1200
MAP_HEIGHT = 766
OSM_TILE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png"
VECTOR_STYLE_URL = "https://tiles.openfreemap.org/styles/liberty"
MAPLIBRE_VERSION = "5.7.1"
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


def geodesic_circle(lon: float, lat: float, radius_m: float, points: int = 120):
    earth_radius_m = 6371008.8
    angular_distance = radius_m / earth_radius_m
    lon1 = math.radians(lon)
    lat1 = math.radians(lat)
    coordinates = []
    for index in range(points + 1):
        bearing = 2 * math.pi * index / points
        lat2 = math.asin(
            math.sin(lat1) * math.cos(angular_distance)
            + math.cos(lat1) * math.sin(angular_distance) * math.cos(bearing)
        )
        lon2 = lon1 + math.atan2(
            math.sin(bearing) * math.sin(angular_distance) * math.cos(lat1),
            math.cos(angular_distance) - math.sin(lat1) * math.sin(lat2),
        )
        coordinates.append([math.degrees(lon2), math.degrees(lat2)])
    return coordinates


def browser_runtime():
    bundled_root = Path.home() / ".cache/codex-runtimes/codex-primary-runtime/dependencies"
    bundled_node = bundled_root / "node/bin/node"
    node = shutil.which("node") or (str(bundled_node) if bundled_node.exists() else None)
    if not node:
        raise RuntimeError("Node.js is required to render the label-free vector basemap.")

    chrome_candidates = [
        Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"),
        Path("/Applications/Chromium.app/Contents/MacOS/Chromium"),
        Path("/usr/bin/google-chrome"),
        Path("/usr/bin/chromium"),
        Path("/usr/bin/chromium-browser"),
    ]
    chrome = next((path for path in chrome_candidates if path.exists()), None)
    if chrome is None:
        raise RuntimeError("Google Chrome or Chromium is required to render the label-free vector basemap.")

    environment = os.environ.copy()
    bundled_modules = bundled_root / "node/node_modules"
    if bundled_modules.exists():
        environment["NODE_PATH"] = str(bundled_modules)
    return node, chrome, environment


def render_label_free_vector_map(sites, reference, geometry, output_path):
    stores = {}
    crossings = {}
    for row in reference:
        stores[row["store_id"]] = {
            "name": row["store_name"],
            "coordinates": [float(row["store_longitude"]), float(row["store_latitude"])],
        }
        crossings[(row["store_id"], row["direction"])] = [
            float(row["crossing_longitude"]),
            float(row["crossing_latitude"]),
        ]

    zone_features = []
    extent_points = []
    for site in sites:
        ring = geodesic_circle(site["lon"], site["lat"], RADIUS_M)
        zone_features.append(
            {
                "type": "Feature",
                "properties": {"name": site["name"]},
                "geometry": {"type": "Polygon", "coordinates": [ring]},
            }
        )
        extent_points.extend(ring)

    route_features = []
    for feature in geometry:
        route_features.append(
            {
                "type": "Feature",
                "properties": {
                    "store_id": feature["properties"]["store_id"],
                    "direction": feature["properties"]["direction"],
                },
                "geometry": feature["geometry"],
            }
        )
        extent_points.extend(feature["geometry"]["coordinates"])

    store_features = []
    crossing_features = []
    for store_id, store in stores.items():
        store_features.append(
            {
                "type": "Feature",
                "properties": {"store_id": store_id},
                "geometry": {"type": "Point", "coordinates": store["coordinates"]},
            }
        )
        extent_points.append(store["coordinates"])
        outbound = crossings[(store_id, "store_to_zone")]
        inbound = crossings[(store_id, "zone_to_store")]
        crossing = [(outbound[0] + inbound[0]) / 2, (outbound[1] + inbound[1]) / 2]
        crossing_features.append(
            {
                "type": "Feature",
                "properties": {"store_id": store_id},
                "geometry": {"type": "Point", "coordinates": crossing},
            }
        )

    pickup_features = [
        {
            "type": "Feature",
            "properties": {"name": site["name"]},
            "geometry": {"type": "Point", "coordinates": [site["lon"], site["lat"]]},
        }
        for site in sites
    ]
    min_lon = min(point[0] for point in extent_points)
    max_lon = max(point[0] for point in extent_points)
    min_lat = min(point[1] for point in extent_points)
    max_lat = max(point[1] for point in extent_points)
    lon_pad = (max_lon - min_lon) * 0.035
    lat_pad = (max_lat - min_lat) * 0.035

    payload = {
        "bounds": [[min_lon - lon_pad, min_lat - lat_pad], [max_lon + lon_pad, max_lat + lat_pad]],
        "zones": {"type": "FeatureCollection", "features": zone_features},
        "routes": {"type": "FeatureCollection", "features": route_features},
        "pickups": {"type": "FeatureCollection", "features": pickup_features},
        "stores": {"type": "FeatureCollection", "features": store_features},
        "crossings": {"type": "FeatureCollection", "features": crossing_features},
    }
    payload_json = json.dumps(payload, separators=(",", ":"))
    html = f"""<!doctype html>
<html><head><meta charset=\"utf-8\">
<style>html,body,#map{{margin:0;width:100%;height:100%;overflow:hidden}} .maplibregl-control-container{{display:none}}</style>
<link rel=\"stylesheet\" href=\"https://unpkg.com/maplibre-gl@{MAPLIBRE_VERSION}/dist/maplibre-gl.css\">
<script src=\"https://unpkg.com/maplibre-gl@{MAPLIBRE_VERSION}/dist/maplibre-gl.js\"></script>
</head><body><div id=\"map\"></div><script>
const data={payload_json};
fetch('{VECTOR_STYLE_URL}').then(r=>r.json()).then(style=>{{
  style.layers=style.layers.filter(layer=>layer.type!=='symbol');
  const fillColors={{
    background:'#f2efe9', park:'#c8facc', landuse_residential:'#e0dfdf',
    landcover_wood:'#add19e', landcover_grass:'#cdebb0', landcover_wetland:'#d3e5d0',
    landuse_cemetery:'#aacbaf', landuse_hospital:'#fde', landuse_school:'#f0e8f8',
    water:'#aad3df', landcover_sand:'#f5e9c6', building:'#d9d0c9'
  }};
  for (const layer of style.layers) {{
    if (fillColors[layer.id]) {{
      const property=layer.type==='background'?'background-color':layer.type==='fill-extrusion'?'fill-extrusion-color':'fill-color';
      layer.paint={{...(layer.paint||{{}}),[property]:fillColors[layer.id]}};
      if (layer.id==='landcover_wood' || layer.id==='landuse_residential') layer.paint['fill-opacity']=1;
    }}
    if (layer.type==='line' && layer['source-layer']==='waterway') layer.paint['line-color']='#8bbbd0';
    if (layer.type==='line' && layer['source-layer']==='transportation') {{
      const id=layer.id;
      const casing=id.includes('casing');
      if (id.includes('motorway')) layer.paint['line-color']=casing?'#dc6b75':'#e892a2';
      else if (id.includes('trunk_primary')) layer.paint['line-color']=casing?'#d6a044':'#f9cf8d';
      else if (id.includes('secondary_tertiary')) layer.paint['line-color']=casing?'#c8b96b':'#f7fabf';
      else if (id.includes('minor') || id.includes('street')) layer.paint['line-color']=casing?'#c8c8c8':'#ffffff';
    }}
  }}
  const map=new maplibregl.Map({{container:'map',style,bounds:data.bounds,fitBoundsOptions:{{padding:0}},interactive:false,attributionControl:false,preserveDrawingBuffer:true}});
  window.renderMap=map;
  window.renderData=data;
  map.once('idle',()=>requestAnimationFrame(()=>{{document.body.dataset.ready='true'}}));
}}).catch(error=>{{document.body.dataset.error=String(error)}});
</script></body></html>"""

    node, chrome, environment = browser_runtime()
    node_script = """const {chromium}=require('playwright');
const fs=require('fs');
const [htmlPath,pngPath,projectionPath,width,height]=process.argv.slice(2);
(async()=>{const browser=await chromium.launch({headless:true,executablePath:process.env.CHROME_PATH});
const page=await browser.newPage({viewport:{width:Number(width),height:Number(height)},deviceScaleFactor:1});
await page.goto('file://'+htmlPath,{waitUntil:'domcontentloaded'});
await page.waitForFunction(()=>document.body.dataset.ready==='true',null,{timeout:120000});
const projected=await page.evaluate(()=>{const project=c=>{const p=window.renderMap.project(c);return [p.x,p.y]};return {
zones:window.renderData.zones.features.map(f=>f.geometry.coordinates[0].map(project)),
routes:window.renderData.routes.features.map(f=>({properties:f.properties,points:f.geometry.coordinates.map(project)})),
pickups:window.renderData.pickups.features.map(f=>project(f.geometry.coordinates)),
stores:window.renderData.stores.features.map(f=>({properties:f.properties,point:project(f.geometry.coordinates)})),
crossings:window.renderData.crossings.features.map(f=>({properties:f.properties,point:project(f.geometry.coordinates)}))};});
fs.writeFileSync(projectionPath,JSON.stringify(projected));
await page.screenshot({path:pngPath});await browser.close();})().catch(error=>{console.error(error);process.exit(1);});
"""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="codezero_label_free_map_") as temp_dir_name:
        temp_dir = Path(temp_dir_name)
        html_path = temp_dir / "map.html"
        node_path = temp_dir / "render.js"
        screenshot_path = temp_dir / "map.png"
        projection_path = temp_dir / "projection.json"
        html_path.write_text(html, encoding="utf-8")
        node_path.write_text(node_script, encoding="utf-8")
        environment["CHROME_PATH"] = str(chrome)
        subprocess.run(
            [
                node,
                str(node_path),
                str(html_path),
                str(screenshot_path),
                str(projection_path),
                str(MAP_WIDTH),
                str(MAP_HEIGHT),
            ],
            check=True,
            timeout=180,
            env=environment,
        )
        base = Image.open(screenshot_path).convert("RGBA")
        projected = json.loads(projection_path.read_text(encoding="utf-8"))
        overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
        draw = ImageDraw.Draw(overlay)

        for points in projected["zones"]:
            draw.polygon(points, fill=(25, 105, 165, 32))
            draw.line(points, fill=(22, 83, 126, 165), width=2, joint="curve")

        ordered_routes = sorted(
            projected["routes"],
            key=lambda route: route["properties"]["direction"] == "store_to_zone",
        )
        for route in ordered_routes:
            properties = route["properties"]
            points = route["points"]
            color = COLORS[properties["store_id"]]
            if properties["direction"] == "store_to_zone":
                draw.line(points, fill=(255, 255, 255, 235), width=10, joint="curve")
                draw.line(points, fill=color, width=5, joint="curve")
            else:
                dashed_line(draw, points, fill=(255, 255, 255, 235), width=9, dash=14, gap=7)
                dashed_line(draw, points, fill=color, width=4, dash=14, gap=7)

        for x, y in projected["pickups"]:
            draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(0, 90, 145, 255), outline=(255, 255, 255, 255), width=2)
        for feature in projected["stores"]:
            x, y = feature["point"]
            color = COLORS[feature["properties"]["store_id"]]
            draw.rectangle((x - 7, y - 7, x + 7, y + 7), fill=color, outline=(255, 255, 255, 255), width=2)
        for feature in projected["crossings"]:
            x, y = feature["point"]
            color = COLORS[feature["properties"]["store_id"]]
            draw.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(255, 255, 255, 255), outline=color, width=4)

        attribution = "© OpenStreetMap contributors • OpenFreeMap • routing: OSRM • 2026-09-08"
        label(draw, (base.width - 12, base.height - 17), attribution, font(14), anchor="ra")
        result = Image.alpha_composite(base, overlay).convert("RGB")
        result.save(output_path, "PNG", optimize=True)
    print(output_path)
    print(result.size)


def render_map(
    sites,
    reference,
    geometry,
    output_path,
    cache_dir,
    zoom,
    delay_seconds,
    show_annotations=True,
):
    if not show_annotations:
        render_label_free_vector_map(sites, reference, geometry, output_path)
        return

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

    for store_id, (store_name, lon, lat) in stores.items():
        x, y = local(lon, lat)
        color = COLORS[store_id]
        draw.rectangle((x - 7, y - 7, x + 7, y + 7), fill=color, outline=(255, 255, 255, 255), width=2)
        if show_annotations:
            anchor = "ra" if store_id == "furuset" else "la"
            label(
                draw,
                (x - 12 if anchor == "ra" else x + 12, y - 12),
                store_name,
                font(18),
                anchor=anchor,
            )

    for store_id in ("billingstad", "furuset"):
        outbound = crossings[(store_id, "store_to_zone")]
        inbound = crossings[(store_id, "zone_to_store")]
        center_lon = (outbound[1] + inbound[1]) / 2
        center_lat = (outbound[2] + inbound[2]) / 2
        x, y = local(center_lon, center_lat)
        color = COLORS[store_id]
        draw.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(255, 255, 255, 255), outline=color, width=4)
        if show_annotations:
            anchor = "la" if store_id == "billingstad" else "ra"
            offset_x = 14 if anchor == "la" else -14
            offset_y = 23 if store_id == "billingstad" else -20
            text = f"{outbound[0]} • {outbound[3]:.2f} km out / {inbound[3]:.2f} km back"
            label(draw, (x + offset_x, y + offset_y), text, font(18), anchor=anchor)

    if show_annotations:
        label(draw, (16, 14), "Fixed IKEA-store access to the central 7 / 3 km zone", font(27, bold=True))
        label(draw, (16, 51), "OSRM road segments to the first zone crossing; circles are straight-line 3 km buffers", font(19))
        legend_y = base.height - 58
        label(draw, (16, legend_y), "■ Billingstad", font(16), fill=COLORS["billingstad"])
        label(draw, (145, legend_y), "■ Furuset", font(16), fill=COLORS["furuset"])
        label(draw, (257, legend_y), "solid: outward  – –  dashed: return", font(16))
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
    parser.add_argument(
        "--cache-dir",
        type=Path,
        default=Path("/tmp/codezero_store_crossing_osm_tiles"),
    )
    parser.add_argument("--zoom", type=int, default=ZOOM_DEFAULT)
    parser.add_argument("--delay-seconds", type=float, default=0.1)
    parser.add_argument(
        "--no-text",
        action="store_true",
        help="Omit the title, legend, store names, and crossing labels.",
    )
    args = parser.parse_args()
    render_map(
        *read_inputs(args.sites, args.reference, args.geometry),
        args.output,
        args.cache_dir,
        args.zoom,
        args.delay_seconds,
        show_annotations=not args.no_text,
    )


if __name__ == "__main__":
    main()
