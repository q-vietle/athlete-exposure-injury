# Step 10 (Branch A). Reduce the raw WISDM sensor files to one row per stream.
# A stream is one sensor (accel or gyro) on one device (phone or watch) for one subject and activity.
# Input : data/raw/wisdm/unpacked/wisdm-dataset.zip (204 text files, one per subject x device x sensor)
# Output: data/derived/wisdm/stream_summary.csv

suppressPackageStartupMessages(library(data.table))
source(file.path("R", "paths.R"))
source(file.path("R", "fn_sensor.R"))

setDTthreads(2L)

listing <- as.data.table(utils::unzip(WISDM_INNER_ZIP, list = TRUE))
raw_files <- listing[grepl("^wisdm-dataset/raw/(phone|watch)/(accel|gyro)/data_[0-9]+_(accel|gyro)_(phone|watch)\\.txt$", Name)]
stopifnot(nrow(raw_files) == 204L)

tmp_dir <- file.path(DIR_RAW_WISDM, "tmp_extract")
dir.create(tmp_dir, showWarnings = FALSE)

read_raw <- function(name) {
  utils::unzip(WISDM_INNER_ZIP, files = name, exdir = tmp_dir, junkpaths = TRUE)
  f <- file.path(tmp_dir, basename(name))
  on.exit(unlink(f), add = TRUE)
  # Lines look like: 1600,A,252207666810782,-0.36476135,8.793503,1.0550842;
  d <- fread(f, sep = ",", header = FALSE, fill = TRUE, showProgress = FALSE,
             colClasses = c("integer", "character", "numeric", "numeric", "numeric", "character"),
             col.names = c("subject_id", "activity_code", "t_ns", "x", "y", "z_chr"))
  d[, z := suppressWarnings(as.numeric(sub(";", "", z_chr, fixed = TRUE)))]
  d[, z_chr := NULL]
  d
}

t0 <- proc.time()[["elapsed"]]
out <- vector("list", nrow(raw_files))
for (i in seq_len(nrow(raw_files))) {
  name <- raw_files$Name[i]
  parts <- regmatches(name, regexec("data_([0-9]+)_(accel|gyro)_(phone|watch)\\.txt$", name))[[1]]
  d <- read_raw(name)
  n_lines <- nrow(d)
  bad <- is.na(d$subject_id) | is.na(d$t_ns) | is.na(d$x) | is.na(d$y) | is.na(d$z) | !nzchar(d$activity_code)
  n_bad <- sum(bad)
  if (n_bad > 0L) d <- d[!bad]
  # The subject in the rows must match the subject in the file name.
  stopifnot(all(d$subject_id == as.integer(parts[2])))
  s <- d[, summarise_stream(t_ns, x, y, z), by = .(subject_id, activity_code)]
  s[, `:=`(device = parts[4], sensor = parts[3], source_file = basename(name),
           file_lines = n_lines, file_bad_lines = n_bad)]
  out[[i]] <- s
  if (i %% 51L == 0L) say("[wisdm] %d of %d files, %.0f s", i, nrow(raw_files), proc.time()[["elapsed"]] - t0)
}
unlink(tmp_dir, recursive = TRUE)

streams <- rbindlist(out)
setcolorder(streams, c("subject_id", "activity_code", "device", "sensor"))
setorder(streams, subject_id, activity_code, device, sensor)

num_cols <- c("span_s", "median_interval_ms", "max_gap_s", "coverage", "coverage_own", "median_mag", "sd_mag", "mean_mag", "mad")
streams[, (num_cols) := lapply(.SD, signif, digits = 8), .SDcols = num_cols]

write_csv(streams, file.path(DIR_WISDM, "stream_summary.csv"))
say("[wisdm] wrote %d stream rows from %s raw rows in %.0f s",
    nrow(streams), format(sum(streams$n_raw), big.mark = ","), proc.time()[["elapsed"]] - t0)
