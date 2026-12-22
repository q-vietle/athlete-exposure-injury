# Shared paths and constants. All paths are relative to the project root.
# Every script is run with the project root as working directory (run_all.R sets it).

SEED <- 20261220L

DIR_RAW        <- file.path("data", "raw")
DIR_RAW_WISDM  <- file.path(DIR_RAW, "wisdm")
DIR_RAW_SM     <- file.path(DIR_RAW, "soccermon")
DIR_WISDM      <- file.path("data", "derived", "wisdm")
DIR_SM         <- file.path("data", "derived", "soccermon")
DIR_FIG        <- file.path("output", "figures")
DIR_TAB        <- file.path("output", "tables")
DIR_LOG        <- file.path("output", "logs")

for (d in c(DIR_RAW_WISDM, DIR_RAW_SM, DIR_WISDM, DIR_SM, DIR_FIG, DIR_TAB, DIR_LOG)) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
}

# Raw files: URL, local name, size and SHA-256 recorded at first retrieval (2026-12-20).
RAW_FILES <- list(
  soccermon_subjective = list(
    url    = "https://zenodo.org/api/records/10033832/files/subjective.zip/content",
    dest   = file.path(DIR_RAW_SM, "subjective.zip"),
    bytes  = 705770,
    sha256 = "338e9878fbed1f941cfc37b3f012cb356f97cc0f726e80a79aa5c8e67cc2a87c"
  ),
  wisdm_outer = list(
    url    = "https://archive.ics.uci.edu/static/public/507/wisdm+smartphone+and+smartwatch+activity+and+biometrics+dataset.zip",
    dest   = file.path(DIR_RAW_WISDM, "wisdm-dataset.zip"),
    bytes  = 310292805,
    sha256 = "6e0147f181d8f5275918db65eeb9dc842a0185d37cb6b2f30cbf74ee6e205469"
  )
)
# The UCI archive wraps a second archive that holds the raw sensor files.
WISDM_INNER_ZIP    <- file.path(DIR_RAW_WISDM, "unpacked", "wisdm-dataset.zip")
WISDM_INNER_SHA256 <- "1cf32e8d3a0ecc101bd299fba22545273dcb7de1c9565e0b7844abdfbc6b1695"

# Small helpers used by several scripts -------------------------------------

write_csv <- function(x, path) {
  data.table::fwrite(x, path, na = "NA")
  invisible(path)
}

say <- function(...) cat(sprintf(...), "\n", sep = "")
