# Turns the downloaded map files into the SVG paths that report.Rmd draws.
#
#   Rscript map/prepare_map.R <folder with the two downloads>
#
# edinburgh_neighbourhoods.geojson: City of Edinburgh Council, "Natural neighbourhoods"
#   https://edinburghcouncilmaps.info/arcgis/rest/services/Misc/INSPIRE/MapServer/27
#   (query all features as GeoJSON in EPSG:4326)
# edinburgh_osm.json: OpenStreetMap through https://overpass-api.de, "out geom" for the
#   box 55.920,-3.260,55.995,-3.120: natural=coastline, natural=water, waterway=river,
#   leisure=park|golf_course, and highway=motorway|trunk|primary|secondary|tertiary
library(jsonlite)

raw <- commandArgs(TRUE)[1]
council <- read_json(file.path(raw, "edinburgh_neighbourhoods.geojson"))$features
osm <- read_json(file.path(raw, "edinburgh_osm.json"))$elements

# The map covers this box at 87.5 units per kilometre
west <- -3.26; east <- -3.125; north <- 55.993; south <- 55.920
scale <- 87.5
project <- \(lon, lat) cbind((lon - west) * 62.3 * scale, (north - lat) * 111.3 * scale)
size <- round(project(east, south))

# Douglas-Peucker line simplification
simplify <- function(p, tol = 0.7) {
  n <- nrow(p)
  if (n < 3) return(p)
  a <- p[1, ]; d <- p[n, ] - a; len <- sqrt(sum(d^2))
  q <- sweep(p, 2, a)
  dist <- if (len == 0) sqrt(rowSums(q^2)) else abs(q[, 1] * d[2] - q[, 2] * d[1]) / len
  i <- which.max(dist)
  if (dist[i] <= tol) return(p[c(1, n), ])
  rbind(simplify(p[1:i, , drop = FALSE], tol), simplify(p[i:n, , drop = FALSE], tol)[-1, , drop = FALSE])
}
path <- function(p, close = FALSE) {
  p <- round(simplify(p), 1)
  paste0("M", paste(p[, 1], p[, 2], sep = ",", collapse = " "), if (close) "Z")
}
visible <- \(p) max(p[, 1]) > 0 && min(p[, 1]) < size[1] && max(p[, 2]) > 0 && min(p[, 2]) < size[2]
area <- function(p) { q <- p[c(2:nrow(p), 1), ]; sum(p[, 1] * q[, 2] - q[, 1] * p[, 2]) / 2 }
centroid <- function(p) {
  q <- p[c(2:nrow(p), 1), ]; k <- p[, 1] * q[, 2] - q[, 1] * p[, 2]
  colSums((p + q) * k) / (3 * sum(k))
}

line <- function(geometry) {
  geometry <- Filter(Negate(is.null), geometry)
  project(vapply(geometry, \(g) g$lon, 0), vapply(geometry, \(g) g$lat, 0))
}
# Joins lines that share an end point into longer ones
stitch <- function(lines) {
  same <- \(a, b) all(abs(a - b) < 1e-6)
  out <- list()
  while (length(lines)) {
    cur <- lines[[1]]; lines <- lines[-1]
    repeat {
      hit <- FALSE
      for (i in seq_along(lines)) {
        l <- lines[[i]]
        if (same(cur[nrow(cur), ], l[1, ])) cur <- rbind(cur, l[-1, , drop = FALSE])
        else if (same(cur[1, ], l[nrow(l), ])) cur <- rbind(l, cur[-1, , drop = FALSE])
        else next
        lines <- lines[-i]; hit <- TRUE; break
      }
      if (!hit) break
    }
    out <- c(out, list(cur))
  }
  out
}
is <- \(key, values) Filter(\(e) isTRUE(e$tags[[key]] %in% values), osm)
rings <- function(elements) {
  lines <- unlist(lapply(elements, \(e) if (e$type == "way") list(line(e$geometry)) else
    stitch(lapply(Filter(\(m) m$type == "way" && m$role != "inner", e$members), \(m) line(m$geometry)))), recursive = FALSE)
  Filter(\(p) visible(p) && nrow(p) > 3 && abs(area(p)) > 25, lines)
}
areas <- \(elements) paste(vapply(rings(elements), path, "", close = TRUE), collapse = "")
roads <- function(...) {
  lines <- Filter(visible, stitch(lapply(is("highway", c(...)), \(e) line(e$geometry))))
  paste(vapply(lines, path, ""), collapse = "")
}

# The main coastline runs from the east edge to the west edge; close it off to the north
coast <- stitch(lapply(is("natural", "coastline"), \(e) line(e$geometry)))
main <- coast[[which.max(vapply(coast, nrow, 0L))]]
message("Coastline pieces: ", length(coast), "; x from ", round(main[1, 1]), " to ", round(main[nrow(main), 1]))
stopifnot(main[1, 1] > size[1], main[nrow(main), 1] < 0)
sea <- rbind(main, c(main[nrow(main), 1], -100), c(main[1, 1], -100))

# The council spells it Canonmills; the Airbnb data has Cannonmills
wanted <- c("Bruntsfield", "Canonmills", "Haymarket", "Leith", "Marchmont", "Morningside", "New Town",
            "Newington", "Old Town", "Southside", "Stockbridge", "Tollcross", "West End")
hoods <- lapply(wanted, \(w) {
  g <- Filter(\(f) f$properties$NATURALCOM == w, council)[[1]]$geometry
  polys <- if (g$type == "Polygon") list(g$coordinates) else g$coordinates
  outer <- lapply(polys, \(p) project(vapply(p[[1]], \(c) c[[1]], 0), vapply(p[[1]], \(c) c[[2]], 0)))
  mid <- round(centroid(outer[[which.max(vapply(outer, \(p) abs(area(p)), 0))]]))
  list(neighbourhood = if (w == "Canonmills") "Cannonmills" else w, x = mid[1], y = mid[2],
       d = paste(vapply(outer, path, "", close = TRUE), collapse = ""))
})

write_json(list(width = size[1], height = size[2], sea = path(sea, TRUE),
                parks = areas(is("leisure", c("park", "golf_course"))),
                water = areas(is("natural", "water")),
                river = paste(vapply(stitch(lapply(is("waterway", "river"), \(e) line(e$geometry))), path, ""), collapse = ""),
                major = roads("motorway", "trunk", "primary"), minor = roads("secondary", "tertiary"),
                hoods = hoods),
           "map/edinburgh_map.json", auto_unbox = TRUE)
