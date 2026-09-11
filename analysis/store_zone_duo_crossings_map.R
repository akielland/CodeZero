# IKEA-store crossing map - standalone R script
#
# It creates two PNG files:
#   store_zone_crossings_map.png
#   store_zone_crossings_map_combined_zone.png
#
# Install the packages:
# install.packages(c("jsonlite", "rosm", "polyclip"))

needed <- c("jsonlite", "rosm", "polyclip")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  stop("Install the missing package(s): ", paste(missing, collapse = ", "))
}

output_file <- "store_zone_crossings_map.png"
combined_output_file <- "store_zone_crossings_map_combined_zone.png"

# Locations used in the analysis
pickup_points <- data.frame(
  name = c("Bjølsen", "Frognerbadet", "Grønland", "Grünerløkka",
           "Torshov", "Majorstuen", "Stortorvet"),
  lon = c(10.75853, 10.70103, 10.76733, 10.75962,
          10.76517, 10.72348, 10.74444),
  lat = c(59.93942, 59.92353, 59.91047, 59.92238,
          59.93517, 59.92509, 59.91308)
)

stores <- data.frame(
  store = c("IKEA Billingstad", "IKEA Furuset"),
  lon = c(10.496720, 10.873129),
  lat = c(59.873248, 59.933847),
  colour = c("#145DA0", "#C25C0F")
)

# Separate outward and return crossing coordinates reflect the two carriageways.
legs <- data.frame(
  store = c("IKEA Billingstad", "IKEA Billingstad",
            "IKEA Furuset", "IKEA Furuset"),
  direction = c("Outward", "Return", "Outward", "Return"),
  from_lon = c(10.496720, 10.649681, 10.873129, 10.818205),
  from_lat = c(59.873248, 59.915462, 59.933847, 59.919263),
  to_lon   = c(10.649742, 10.496720, 10.818137, 10.873129),
  to_lat   = c(59.915365, 59.873248, 59.919361, 59.933847),
  distance_km = c(10.3056, 10.5512, 4.1934, 4.3559),
  crossing = c("E18 at Sollerud", "E18 at Sollerud",
               "Strømsveien at Ulven", "Strømsveien at Ulven"),
  colour = c("#145DA0", "#145DA0", "#C25C0F", "#C25C0F"),
  line_type = c(1, 2, 1, 2)
)

# Download the four road routes from the public OSRM service.
get_route <- function(row) {
  coordinates <- paste0(
    row$from_lon, ",", row$from_lat, ";",
    row$to_lon, ",", row$to_lat
  )
  url <- paste0(
    "https://router.project-osrm.org/route/v1/driving/", coordinates,
    "?overview=full&geometries=geojson"
  )
  response <- jsonlite::fromJSON(url, simplifyVector = FALSE)
  if (!identical(response$code, "Ok")) stop("OSRM route request failed.")
  route <- do.call(rbind, lapply(
    response$routes[[1]]$geometry$coordinates,
    unlist, use.names = FALSE
  ))
  data.frame(lon = route[, 1], lat = route[, 2])
}

routes <- lapply(seq_len(nrow(legs)), function(i) get_route(legs[i, ]))

# Convert longitude/latitude to the Web Mercator coordinates used by OSM tiles.
earth_radius <- 6378137
mercator <- function(lon, lat) {
  cbind(
    x = earth_radius * lon * pi / 180,
    y = earth_radius * log(tan(pi / 4 + lat * pi / 360))
  )
}

zoom <- 12
pixel_size <- 156543.03392 / 2^zoom
pickup_xy <- mercator(pickup_points$lon, pickup_points$lat)
store_xy <- mercator(stores$lon, stores$lat)
route_xy <- lapply(routes, function(route) mercator(route$lon, route$lat))
circle_radius <- 3000 / cos(pickup_points$lat * pi / 180)

# Use the same fitted map extent and padding as the original figure.
all_xy <- rbind(pickup_xy, store_xy, do.call(rbind, route_xy))
map_xmin <- min(all_xy[, "x"]) - 55 * pixel_size
map_xmax <- max(all_xy[, "x"]) + 55 * pixel_size
map_ymin <- min(all_xy[, "y"]) - max(circle_radius) - 35 * pixel_size
map_ymax <- max(all_xy[, "y"]) + max(circle_radius) + 35 * pixel_size
map_bounds <- wk::rct(
  map_xmin, map_ymin, map_xmax, map_ymax,
  crs = rosm::osm_crs_native()
)

basemap <- rosm::osm_raster(
  map_bounds,
  rosm::osm_url_spec(),
  zoom = zoom,
  cache_spec = file.path(tempdir(), "osm-{z}-{x}-{y}.png"),
  quiet = TRUE
)

crossing_xy <- rbind(
  mercator(mean(c(legs$to_lon[1], legs$from_lon[2])),
           mean(c(legs$to_lat[1], legs$from_lat[2]))),
  mercator(mean(c(legs$to_lon[3], legs$from_lon[4])),
           mean(c(legs$to_lat[3], legs$from_lat[4])))
)

# Merge the seven circles into one polygon for the combined-zone version.
angles <- seq(0, 2 * pi, length.out = 361)[-361]
circle_polygons <- lapply(seq_len(nrow(pickup_xy)), function(i) {
  list(
    x = pickup_xy[i, "x"] + circle_radius[i] * cos(angles),
    y = pickup_xy[i, "y"] + circle_radius[i] * sin(angles)
  )
})
combined_zone <- Reduce(
  function(a, b) polyclip::polyclip(a, b, op = "union"),
  circle_polygons
)

# Small white boxes keep labels readable over the street map.
map_label <- function(x, y, text, colour = "black", pos = 4,
                      cex = 0.82, font = 1) {
  gap <- 12 * pixel_size
  padding_x <- 5 * pixel_size
  padding_y <- 3 * pixel_size
  width <- graphics::strwidth(text, cex = cex, font = font)
  height <- graphics::strheight(text, cex = cex, font = font)
  text_x <- if (pos == 4) x + gap else x - gap
  left <- if (pos == 4) text_x - padding_x else text_x - width - padding_x
  right <- if (pos == 4) text_x + width + padding_x else text_x + padding_x
  graphics::rect(
    left, y - height / 2 - padding_y,
    right, y + height / 2 + padding_y,
    col = grDevices::adjustcolor("white", alpha.f = 0.88), border = NA
  )
  graphics::text(text_x, y, text, adj = c(if (pos == 4) 0 else 1, 0.5),
                 cex = cex, font = font, col = colour)
}

render_map <- function(file, show_combined_zone = FALSE) {
  grDevices::png(file, width = 1200, height = 766, res = 96)
  graphics::par(
    mar = rep(0, 4), xaxt = "n", yaxt = "n",
    xaxs = "i", yaxs = "i", family = "sans"
  )
  plot(basemap, bbox = map_bounds, xlab = "", ylab = "")

  if (show_combined_zone) {
    for (polygon in combined_zone) {
      graphics::polygon(
        polygon$x, polygon$y,
        col = grDevices::adjustcolor("#1969A5", alpha.f = 0.12),
        border = grDevices::adjustcolor("#16537E", alpha.f = 0.65),
        lwd = 1.5
      )
    }
  } else {
    graphics::symbols(
      pickup_xy[, "x"], pickup_xy[, "y"], circles = circle_radius,
      inches = FALSE, add = TRUE,
      bg = grDevices::adjustcolor("#1969A5", alpha.f = 0.12),
      fg = grDevices::adjustcolor("#16537E", alpha.f = 0.65), lwd = 1.5
    )
  }

  # Draw dashed return routes first so the solid outward routes remain complete.
  for (i in order(legs$direction == "Outward")) {
    graphics::lines(route_xy[[i]], col = "white", lwd = 7,
                    lty = legs$line_type[i])
    graphics::lines(route_xy[[i]], col = legs$colour[i], lwd = 3.5,
                    lty = legs$line_type[i])
  }

  graphics::points(pickup_xy, pch = 21, bg = "#005A91", col = "white",
                   cex = 0.8, lwd = 1)
  graphics::points(store_xy, pch = 22, bg = stores$colour, col = "white",
                   cex = 1.3, lwd = 1.2)
  graphics::points(crossing_xy, pch = 21, bg = "white", col = stores$colour,
                   cex = 1.35, lwd = 2.4)

  map_label(store_xy[1, "x"], store_xy[1, "y"] + 12 * pixel_size,
            "IKEA Billingstad", stores$colour[1], pos = 4, cex = 1.1)
  map_label(store_xy[2, "x"], store_xy[2, "y"] + 12 * pixel_size,
            "IKEA Furuset", stores$colour[2], pos = 2, cex = 1.1)
  map_label(crossing_xy[1, "x"], crossing_xy[1, "y"] - 23 * pixel_size,
            "E18 at Sollerud · 10.31 km out / 10.55 km back",
            pos = 4, cex = 1.1)
  map_label(crossing_xy[2, "x"], crossing_xy[2, "y"] + 20 * pixel_size,
            "Strømsveien at Ulven · 4.19 km out / 4.36 km back",
            pos = 2, cex = 1.1)

  subtitle <- if (show_combined_zone) {
    "OSRM road segments to the first zone crossing; shading is the combined 3 km zone"
  } else {
    "OSRM road segments to the first zone crossing; circles are straight-line 3 km buffers"
  }
  usr <- graphics::par("usr")
  map_label(usr[1] + 4 * pixel_size, usr[4] - 28 * pixel_size,
            "Fixed IKEA-store access to the central 7 / 3 km zone",
            pos = 4, cex = 1.65, font = 2)
  map_label(usr[1] + 4 * pixel_size, usr[4] - 66 * pixel_size,
            subtitle, pos = 4, cex = 1.15)
  map_label(usr[1] + 4 * pixel_size, usr[3] + 48 * pixel_size,
            "■ Billingstad", stores$colour[1], pos = 4, cex = 0.95)
  map_label(usr[1] + 132 * pixel_size, usr[3] + 48 * pixel_size,
            "■ Furuset", stores$colour[2], pos = 4, cex = 0.95)
  map_label(usr[1] + 242 * pixel_size, usr[3] + 48 * pixel_size,
            "solid: outward  – –  dashed: return", pos = 4, cex = 0.95)
  map_label(usr[2] - 4 * pixel_size, usr[3] + 16 * pixel_size,
            "© OpenStreetMap contributors · routing: OSRM · fixed references: 2026-09-08",
            pos = 2, cex = 0.82)

  grDevices::dev.off()
}

render_map(output_file)
render_map(combined_output_file, show_combined_zone = TRUE)
message("Created: ", normalizePath(output_file))
message("Created: ", normalizePath(combined_output_file))
