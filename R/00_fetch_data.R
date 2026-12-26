# Step 00. Download the raw files if they are not cached, and verify SHA-256.
# Raw files are not tracked by git (see .gitignore). Sources and terms: data/SOURCES.md.

source(file.path("R", "paths.R"))

sha256_file <- function(path) {
  if (exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE)) {
    unname(tools::sha256sum(path))
  } else {
    digest::digest(path, algo = "sha256", file = TRUE)
  }
}

fetch_one <- function(item, label) {
  if (!file.exists(item$dest)) {
    say("[fetch] %s: downloading", label)
    old <- options(timeout = 3600); on.exit(options(old), add = TRUE)
    utils::download.file(item$url, item$dest, mode = "wb", quiet = TRUE,
                         headers = c("User-Agent" = "Mozilla/5.0 (research data client)"))
  } else {
    say("[fetch] %s: using cached file", label)
  }
  got <- sha256_file(item$dest)
  if (!identical(got, item$sha256)) {
    stop(sprintf("SHA-256 mismatch for %s: expected %s, got %s", label, item$sha256, got))
  }
  say("[fetch] %s: SHA-256 ok (%s bytes)", label, format(file.size(item$dest), big.mark = ","))
  invisible(got)
}

checks <- data.table::data.table(
  file = character(), bytes = numeric(), sha256 = character()
)
for (nm in names(RAW_FILES)) {
  h <- fetch_one(RAW_FILES[[nm]], nm)
  checks <- rbind(checks, data.table::data.table(
    file = basename(RAW_FILES[[nm]]$dest), bytes = file.size(RAW_FILES[[nm]]$dest), sha256 = h))
}

# Unpack the SoccerMon subjective archive.
sm_dir <- file.path(DIR_RAW_SM, "unpacked")
if (!file.exists(file.path(sm_dir, "subjective", "training-load", "session.json"))) {
  utils::unzip(RAW_FILES$soccermon_subjective$dest, exdir = sm_dir)
}

write_csv(checks, file.path(DIR_LOG, "raw_file_checksums.csv"))
say("[fetch] done")
