# Shared paths and constants. All paths are relative to the project root.
# Run every script with the project root as working directory.

SEED <- 20261220L

DIR_RAW        <- file.path("data", "raw")
DIR_RAW_SM     <- file.path(DIR_RAW, "soccermon")
DIR_SM         <- file.path("data", "derived", "soccermon")
DIR_FIG        <- file.path("output", "figures")
DIR_TAB        <- file.path("output", "tables")
DIR_LOG        <- file.path("output", "logs")

for (d in c(DIR_RAW_SM, DIR_SM, DIR_FIG, DIR_TAB, DIR_LOG)) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
}

# Raw files: URL, local name, size and SHA-256 recorded at first retrieval (2026-12-20).
RAW_FILES <- list(
  soccermon_subjective = list(
    url    = "https://zenodo.org/api/records/10033832/files/subjective.zip/content",
    dest   = file.path(DIR_RAW_SM, "subjective.zip"),
    bytes  = 705770,
    sha256 = "338e9878fbed1f941cfc37b3f012cb356f97cc0f726e80a79aa5c8e67cc2a87c"
  )
)
# Small helpers used by several scripts -------------------------------------

write_csv <- function(x, path) {
  data.table::fwrite(x, path, na = "NA")
  invisible(path)
}

say <- function(...) cat(sprintf(...), "\n", sep = "")
