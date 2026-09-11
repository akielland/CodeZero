# Fixed IKEA-store crossing map -- standalone R script
#
# Save this script in its own folder and run it from that folder.
# It creates: store_zone_fixed_crossings_map.png
#
# Install the packages once if needed:
# install.packages(c("jsonlite", "rosm"))

needed <- c("jsonlite", "rosm")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  stop("Install the missing package(s): ", paste(missing, collapse = ", "))
}

output_file <- "store_zone_fixed_crossings_map.png"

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

map_bounds <- wk::rct(
  mercator(10.44, 59.84)[, "x"],
  mercator(10.44, 59.84)[, "y"],
  mercator(10.93, 59.98)[, "x"],
  mercator(10.93, 59.98)[, "y"],
  crs = rosm::osm_crs_native()
)

basemap <- rosm::osm_raster(
  map_bounds,
  rosm::osm_url_spec(),
  zoom = 12,
  cache_spec = file.path(tempdir(), "osm-{z}-{x}-{y}.png"),
  quiet = TRUE
)

# Draw the map.
grDevices::png(output_file, width = 1200, height = 765, res = 96)
graphics::par(mar = rep(0, 4), xaxt = "n", yaxt = "n", family = "sans")
plot(basemap, bbox = map_bounds, xlab = "", ylab = "")

pickup_xy <- mercator(pickup_points$lon, pickup_points$lat)
store_xy <- mercator(stores$lon, stores$lat)

# The circles are straight-line 3 km buffers around the seven pickup points.
circle_radius <- 3000 / cos(pickup_points$lat * pi / 180)
graphics::symbols(
  pickup_xy[, "x"], pickup_xy[, "y"], circles = circle_radius,
  inches = FALSE, add = TRUE,
  bg = grDevices::adjustcolor("#1969A5", alpha.f = 0.12),
  fg = grDevices::adjustcolor("#16537E", alpha.f = 0.70), lwd = 1.5
)

for (i in seq_along(routes)) {
  route_xy <- mercator(routes[[i]]$lon, routes[[i]]$lat)
  graphics::lines(route_xy, col = "white", lwd = 7, lty = legs$line_type[i])
  graphics::lines(route_xy, col = legs$colour[i], lwd = 3.5,
                  lty = legs$line_type[i])
}

graphics::points(pickup_xy, pch = 21, bg = "#005A91", col = "white",
                 cex = 0.8, lwd = 1)
graphics::points(store_xy, pch = 22, bg = stores$colour, col = "white",
                 cex = 1.3, lwd = 1.2)

crossing_xy <- rbind(
  mercator(legs$to_lon[1], legs$to_lat[1]),
  mercator(legs$to_lon[3], legs$to_lat[3])
)
graphics::points(crossing_xy, pch = 21, bg = "white", col = stores$colour,
                 cex = 1.35, lwd = 2.4)

# Small white boxes keep labels readable over the street map.
map_label <- function(x, y, text, colour = "black", pos = 4,
                      cex = 0.82, font = 1) {
  gap <- 700
  padding <- 350
  width <- graphics::strwidth(text, cex = cex, font = font)
  height <- graphics::strheight(text, cex = cex, font = font)
  text_x <- if (pos == 4) x + gap else x - gap
  left <- if (pos == 4) text_x - padding else text_x - width - padding
  right <- if (pos == 4) text_x + width + padding else text_x + padding
  graphics::rect(
    left, y - height / 2 - padding,
    right, y + height / 2 + padding,
    col = grDevices::adjustcolor("white", alpha.f = 0.84), border = NA
  )
  graphics::text(text_x, y, text, adj = c(if (pos == 4) 0 else 1, 0.5),
                 cex = cex, font = font, col = colour)
}

map_label(store_xy[1, "x"], store_xy[1, "y"], "IKEA Billingstad",
          stores$colour[1], pos = 4, cex = 0.9)
map_label(store_xy[2, "x"], store_xy[2, "y"], "IKEA Furuset",
          stores$colour[2], pos = 2, cex = 0.9)
map_label(crossing_xy[1, "x"], crossing_xy[1, "y"] - 1400,
          "E18 at Sollerud · 10.31 km out / 10.55 km back", pos = 2)
map_label(crossing_xy[2, "x"], crossing_xy[2, "y"] + 4000,
          "Strømsveien at Ulven · 4.19 km out / 4.36 km back", pos = 2)

usr <- graphics::par("usr")
map_label(usr[1] + 1000, usr[4] - 1800,
          "Fixed IKEA-store access to the central 7 / 3 km zone",
          pos = 4, cex = 1.25, font = 2)
map_label(usr[1] + 1000, usr[4] - 4200,
          "Solid: outward · dashed: return · circles: straight-line 3 km buffers",
          pos = 4, cex = 0.85)
map_label(usr[2] - 1000, usr[3] + 1800,
          "© OpenStreetMap contributors · routing: OSRM · fixed references: 2026-09-08",
          pos = 2, cex = 0.64)

grDevices::dev.off()
message("Created: ", normalizePath(output_file))
