# =============================================================================
# test_tidy_page.R
# Checks that tidy_page() in 01_data_collection.R turns an X API v2 response
# into the columns 02_data_cleaning.R needs. Uses a fake response, no token.
# Run from the project root:  Rscript Sustainable-coffee/scripts/test_tidy_page.R
# =============================================================================

suppressPackageStartupMessages({ library(dplyr); library(jsonlite) })

# Load only tidy_page() from script 01, without running the collection
exprs <- parse(here::here("Sustainable-coffee/scripts/01_data_collection.R"))
for (e in exprs) if (is.call(e) && identical(e[[2]], as.name("tidy_page"))) eval(e)

body <- fromJSON('{
  "data": [
    {"id": "1", "text": "fair trade coffee in Paris", "created_at": "2026-11-20T10:15:00.000Z",
     "geo": {"place_id": "p1"}},
    {"id": "2", "text": "exact point tweet", "created_at": "2026-11-21T08:00:00.000Z",
     "geo": {"place_id": "p1", "coordinates": {"type": "Point", "coordinates": [2.35, 48.86]}}},
    {"id": "3", "text": "no location at all", "created_at": "2026-11-22T12:00:00.000Z"}
  ],
  "includes": {"places": [
    {"id": "p1", "country": "France", "country_code": "FR", "full_name": "Paris, France",
     "geo": {"bbox": [2.0, 48.0, 3.0, 49.0]}}
  ]}
}', simplifyVector = FALSE)

out <- tidy_page(body)

stopifnot(
  identical(names(out), c("tweet_id", "text", "created_at", "country",
                          "country_code", "latitude", "longitude", "is_mock")),
  nrow(out) == 3,
  out$country_code[1] == "FR", out$longitude[1] == 2.5, out$latitude[1] == 48.5,  # bbox centre
  out$longitude[2] == 2.35, out$latitude[2] == 48.86,                             # exact point wins
  is.na(out$country[3]), is.na(out$latitude[3]),                                  # no place → NA
  !any(out$is_mock)
)

# A page with no places at all must not error
stopifnot(all(is.na(tidy_page(list(data = body$data[3]))$country)))

cat("✅ tidy_page tests passed\n")
