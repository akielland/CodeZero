# Standalone R reproduction of the CodeZero fixed store-zone crossing map.
#
# This file can be copied outside the CodeZero repository. It contains the
# store, crossing, route-anchor, and central-seven pickup-point coordinates.
# It downloads current OSRM road geometry and OpenStreetMap tiles, then writes
# the PNG beside this script unless an output path is supplied.
#
# Install the two required packages once:
#   install.packages(c("jsonlite", "png"))
#
# Run in RStudio by opening this file and clicking Source, or from a terminal:
#   Rscript render_store_zone_fixed_crossings_map.R
#
# Optionally choose the output file:
#   Rscript render_store_zone_fixed_crossings_map.R /path/to/map.png

required_packages <- c("jsonlite", "png")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  stop(
    "Missing package(s): ", paste(missing_packages, collapse = ", "),
    ". Install once with: install.packages(c('jsonlite', 'png'))",
    call. = FALSE
  )
}

script_directory <- function() {
  command_line <- commandArgs(trailingOnly = FALSE)
  file_argument <- grep("^--file=", command_line, value = TRUE)
  if (length(file_argument) > 0) {
    return(dirname(normalizePath(
      sub("^--file=", "", file_argument[[1]]),
      mustWork = TRUE
    )))
  }
  source_files <- vapply(
    sys.frames(),
    function(frame) if (is.null(frame$ofile)) "" else as.character(frame$ofile),
    character(1)
  )
  source_files <- source_files[nzchar(source_files)]
  if (length(source_files) > 0) {
    return(dirname(normalizePath(tail(source_files, 1), mustWork = TRUE)))
  }
  getwd()
}

arguments <- commandArgs(trailingOnly = TRUE)
output_path <- if (length(arguments) >= 1 && nzchar(arguments[[1]])) {
  normalizePath(arguments[[1]], mustWork = FALSE)
} else {
  file.path(script_directory(), "store_zone_fixed_crossings_map.png")
}

tile_size <- 256
zoom <- 12
radius_m <- 3000
tile_url <- "https://tile.openstreetmap.org/{z}/{x}/{y}.png"
user_agent <- "CodeZero-store-zone-access-R/1.0 (research figure)"
tile_cache <- file.path(tempdir(), "codezero_store_zone_osm_tiles")

pickup_points <- data.frame(
  name = c(
    "Bjølsen", "Frognerbadet parkering", "Grønland", "Grünerløkka",
    "Torshov", "Majorstuen", "Stortorvet"
  ),
  longitude = c(
    10.7585277777778, 10.7010277777778, 10.7673333333333,
    10.7596202694526, 10.7651666666667, 10.7234806732079,
    10.7444380406276
  ),
  latitude = c(
    59.9394166666667, 59.9235277777778, 59.9104722222222,
    59.9223803393951, 59.9351666666667, 59.9250875580796,
    59.9130760593423
  ),
  stringsAsFactors = FALSE
)

stores <- data.frame(
  store_id = c("billingstad", "furuset"),
  store_name = c("IKEA Billingstad", "IKEA Furuset"),
  longitude = c(10.49672, 10.873129),
  latitude = c(59.873248, 59.933847),
  color = c("#145DA0", "#C25C0F"),
  stringsAsFactors = FALSE
)

route_anchor <- c(longitude = 10.744671, latitude = 59.913016)

reference <- data.frame(
  leg_id = c(
    "billingstad_store_to_zone", "billingstad_zone_to_store",
    "furuset_store_to_zone", "furuset_zone_to_store"
  ),
  store_id = c("billingstad", "billingstad", "furuset", "furuset"),
  direction = c("store_to_zone", "zone_to_store", "store_to_zone", "zone_to_store"),
  crossing_label = c(
    "E18 at Sollerud", "E18 at Sollerud",
    "Strømsveien at Ulven", "Strømsveien at Ulven"
  ),
  crossing_longitude = c(
    10.6497417519742, 10.6496805754738,
    10.8181371764624, 10.8182048608145
  ),
  crossing_latitude = c(
    59.9153650898740, 59.9154623613509,
    59.9193607159509, 59.9192628517172
  ),
  routed_distance_km = c(
    10.3056036890067, 10.5511854374823,
    4.1934109394905, 4.35592022686725
  ),
  stringsAsFactors = FALSE
)

lonlat_to_pixel <- function(longitude, latitude, zoom_level = zoom) {
  scale <- tile_size * 2^zoom_level
  latitude_radians <- latitude * pi / 180
  cbind(
    x = (longitude + 180) / 360 * scale,
    y = (1 - log(tan(latitude_radians) + 1 / cos(latitude_radians)) / pi) / 2 * scale
  )
}

metres_to_pixels <- function(metres, latitude, zoom_level = zoom) {
  metres_per_pixel <- 156543.03392 * cos(latitude * pi / 180) / 2^zoom_level
  metres / metres_per_pixel
}

download_file <- function(url, destination) {
  utils::download.file(
    url,
    destination,
    method = "libcurl",
    quiet = TRUE,
    mode = "wb",
    headers = c(`User-Agent` = user_agent)
  )
}

read_osrm_route <- function(store_row, direction) {
  store_coordinate <- paste(store_row$longitude, store_row$latitude, sep = ",")
  anchor_coordinate <- paste(route_anchor[["longitude"]], route_anchor[["latitude"]], sep = ",")
  endpoints <- if (direction == "store_to_zone") {
    paste(store_coordinate, anchor_coordinate, sep = ";")
  } else {
    paste(anchor_coordinate, store_coordinate, sep = ";")
  }
  request_url <- paste0(
    "https://router.project-osrm.org/route/v1/driving/",
    endpoints,
    "?overview=full&geometries=geojson&steps=false"
  )
  json_path <- tempfile(fileext = ".json")
  download_file(request_url, json_path)
  response <- jsonlite::fromJSON(json_path, simplifyVector = FALSE)
  if (!identical(response$code, "Ok") || length(response$routes) == 0) {
    stop("OSRM did not return a route for ", store_row$store_name, call. = FALSE)
  }
  coordinates <- do.call(
    rbind,
    lapply(response$routes[[1]]$geometry$coordinates, unlist, use.names = FALSE)
  )
  colnames(coordinates) <- c("longitude", "latitude")
  coordinates
}

clip_route_to_crossing <- function(route, crossing, direction) {
  squared_distance <-
    (route[, "longitude"] - crossing[["longitude"]])^2 +
    (route[, "latitude"] - crossing[["latitude"]])^2
  crossing_index <- which.min(squared_distance)
  if (direction == "store_to_zone") {
    rbind(route[seq_len(crossing_index), , drop = FALSE], crossing)
  } else {
    rbind(crossing, route[crossing_index:nrow(route), , drop = FALSE])
  }
}

routes <- lapply(seq_len(nrow(reference)), function(index) {
  leg <- reference[index, ]
  store <- stores[stores$store_id == leg$store_id, ][1, ]
  full_route <- read_osrm_route(store, leg$direction)
  crossing <- c(
    longitude = leg$crossing_longitude,
    latitude = leg$crossing_latitude
  )
  list(
    leg = leg,
    store = store,
    coordinates = clip_route_to_crossing(full_route, crossing, leg$direction)
  )
})

fetch_tile <- function(tile_x, tile_y) {
  tile_path <- file.path(tile_cache, zoom, tile_x, paste0(tile_y, ".png"))
  if (!file.exists(tile_path)) {
    dir.create(dirname(tile_path), recursive = TRUE, showWarnings = FALSE)
    url <- gsub("\\{z\\}", zoom, tile_url)
    url <- gsub("\\{x\\}", tile_x, url)
    url <- gsub("\\{y\\}", tile_y, url)
    download_file(url, tile_path)
    Sys.sleep(0.1)
  }
  tile <- png::readPNG(tile_path)
  if (dim(tile)[3] == 3) {
    tile <- array(
      c(tile, rep(1, dim(tile)[1] * dim(tile)[2])),
      dim = c(dim(tile)[1], dim(tile)[2], 4)
    )
  }
  tile
}

all_coordinates <- rbind(
  pickup_points[, c("longitude", "latitude")],
  stores[, c("longitude", "latitude")],
  do.call(rbind, lapply(routes, `[[`, "coordinates"))
)
all_pixels <- lonlat_to_pixel(all_coordinates$longitude, all_coordinates$latitude)
circle_padding <- max(metres_to_pixels(radius_m, pickup_points$latitude))
minimum_x <- min(all_pixels[, "x"]) - 55
maximum_x <- max(all_pixels[, "x"]) + 55
minimum_y <- min(all_pixels[, "y"]) - circle_padding - 35
maximum_y <- max(all_pixels[, "y"]) + circle_padding + 35

tile_minimum_x <- floor(minimum_x / tile_size)
tile_maximum_x <- floor(maximum_x / tile_size)
tile_minimum_y <- floor(minimum_y / tile_size)
tile_maximum_y <- floor(maximum_y / tile_size)
mosaic_width <- (tile_maximum_x - tile_minimum_x + 1) * tile_size
mosaic_height <- (tile_maximum_y - tile_minimum_y + 1) * tile_size
mosaic <- array(1, dim = c(mosaic_height, mosaic_width, 4))

for (tile_x in tile_minimum_x:tile_maximum_x) {
  for (tile_y in tile_minimum_y:tile_maximum_y) {
    tile <- fetch_tile(tile_x, tile_y)
    row_start <- (tile_y - tile_minimum_y) * tile_size + 1
    column_start <- (tile_x - tile_minimum_x) * tile_size + 1
    mosaic[
      row_start:(row_start + tile_size - 1),
      column_start:(column_start + tile_size - 1),
      
    ] <- tile
  }
}

output_width <- 1200
output_height <- round(
  output_width * (maximum_y - minimum_y) / (maximum_x - minimum_x)
)
dir.create(dirname(output_path), recursive = TRUE, showWarnings = FALSE)
grDevices::png(output_path, width = output_width, height = output_height, res = 96)
graphics::par(mar = rep(0, 4), xaxs = "i", yaxs = "i", family = "sans")
graphics::plot.new()
graphics::plot.window(
  xlim = c(minimum_x, maximum_x),
  ylim = c(-maximum_y, -minimum_y)
)
graphics::rasterImage(
  mosaic,
  tile_minimum_x * tile_size,
  -(tile_maximum_y + 1) * tile_size,
  (tile_maximum_x + 1) * tile_size,
  -tile_minimum_y * tile_size,
  interpolate = TRUE
)

to_plot <- function(longitude, latitude) {
  pixels <- lonlat_to_pixel(longitude, latitude)
  cbind(x = pixels[, "x"], y = -pixels[, "y"])
}

pickup_pixels <- to_plot(pickup_points$longitude, pickup_points$latitude)
pickup_radii <- metres_to_pixels(radius_m, pickup_points$latitude)
graphics::symbols(
  pickup_pixels[, "x"], pickup_pixels[, "y"],
  circles = pickup_radii,
  inches = FALSE,
  add = TRUE,
  bg = grDevices::adjustcolor("#1969A5", alpha.f = 0.12),
  fg = grDevices::adjustcolor("#16537E", alpha.f = 0.70),
  lwd = 1.5
)

# Draw return routes first (dashed), then outward routes (solid).
route_order <- order(vapply(routes, function(item) item$leg$direction == "store_to_zone", logical(1)))
for (index in route_order) {
  item <- routes[[index]]
  line_pixels <- to_plot(
    item$coordinates[, "longitude"],
    item$coordinates[, "latitude"]
  )
  line_type <- if (item$leg$direction == "store_to_zone") 1 else 2
  graphics::lines(line_pixels, col = grDevices::adjustcolor("white", alpha.f = 0.95), lwd = 7, lty = line_type)
  graphics::lines(line_pixels, col = item$store$color, lwd = 3.5, lty = line_type)
}

graphics::points(
  pickup_pixels[, "x"], pickup_pixels[, "y"],
  pch = 21, bg = "#005A91", col = "white", cex = 0.8, lwd = 1
)

store_pixels <- to_plot(stores$longitude, stores$latitude)
graphics::points(
  store_pixels[, "x"], store_pixels[, "y"],
  pch = 22, bg = stores$color, col = "white", cex = 1.3, lwd = 1.2
)

box_label <- function(x, y, text, position = c("left", "right"), cex = 0.85,
                      font = 1, text_color = "black") {
  position <- match.arg(position)
  width <- graphics::strwidth(text, cex = cex, font = font)
  height <- graphics::strheight(text, cex = cex, font = font)
  padding_x <- 5
  padding_y <- 3
  if (position == "left") {
    x_left <- x
    x_right <- x + width + 2 * padding_x
    text_x <- x + padding_x
    adjustment <- c(0, 0.5)
  } else {
    x_left <- x - width - 2 * padding_x
    x_right <- x
    text_x <- x - padding_x
    adjustment <- c(1, 0.5)
  }
  graphics::rect(
    x_left, y - height / 2 - padding_y,
    x_right, y + height / 2 + padding_y,
    col = grDevices::adjustcolor("white", alpha.f = 0.88),
    border = NA,
    xpd = NA
  )
  graphics::text(
    text_x, y, labels = text, adj = adjustment, cex = cex, font = font,
    col = text_color, xpd = NA
  )
}

box_label(store_pixels[1, "x"] + 10, store_pixels[1, "y"] + 12, "IKEA Billingstad", "left", cex = 0.9)
box_label(store_pixels[2, "x"] - 10, store_pixels[2, "y"] + 18, "IKEA Furuset", "right", cex = 0.9)

for (store_id in c("billingstad", "furuset")) {
  legs <- reference[reference$store_id == store_id, ]
  center_longitude <- mean(legs$crossing_longitude)
  center_latitude <- mean(legs$crossing_latitude)
  crossing_pixel <- to_plot(center_longitude, center_latitude)
  store <- stores[stores$store_id == store_id, ][1, ]
  outward <- legs$routed_distance_km[legs$direction == "store_to_zone"]
  inward <- legs$routed_distance_km[legs$direction == "zone_to_store"]
  crossing_text <- sprintf(
    "%s • %.2f km out / %.2f km back",
    legs$crossing_label[[1]], outward, inward
  )
  graphics::points(
    crossing_pixel[, "x"], crossing_pixel[, "y"],
    pch = 21, bg = "white", col = store$color, cex = 1.35, lwd = 2.4
  )
  if (store_id == "billingstad") {
    box_label(crossing_pixel[, "x"] + 13, crossing_pixel[, "y"] - 24, crossing_text, "left", cex = 0.83)
  } else {
    box_label(crossing_pixel[, "x"] - 13, crossing_pixel[, "y"] + 22, crossing_text, "right", cex = 0.83)
  }
}

box_label(
  minimum_x + 14, -minimum_y - 20,
  "Fixed IKEA-store access to the central 7 / 3 km zone",
  "left", cex = 1.35, font = 2
)
box_label(
  minimum_x + 14, -minimum_y - 51,
  "OSRM road segments to the first zone crossing; circles are straight-line 3 km buffers",
  "left", cex = 0.92
)
box_label(
  minimum_x + 14, -maximum_y + 42, "■ Billingstad", "left", cex = 0.78,
  text_color = stores$color[stores$store_id == "billingstad"]
)
box_label(
  minimum_x + 118, -maximum_y + 42, "■ Furuset", "left", cex = 0.78,
  text_color = stores$color[stores$store_id == "furuset"]
)
box_label(
  minimum_x + 204, -maximum_y + 42,
  "solid: outward  – –  dashed: return", "left", cex = 0.78
)
box_label(
  maximum_x - 9, -maximum_y + 13,
  "© OpenStreetMap contributors • routing: OSRM • fixed references retrieved 2026-09-08",
  "right", cex = 0.66
)

grDevices::dev.off()
message("PNG written to: ", output_path)
