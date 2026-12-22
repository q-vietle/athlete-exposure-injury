# Stream-level quality checks and summaries for inertial sensor streams.
# Thresholds: docs/analysis_plan.md.

PROTOCOL <- list(
  nominal_hz          = 20,     # nominal sampling rate
  session_s           = 180,    # planned session length
  epoch_s             = 5,      # epoch length
  epoch_min_n         = 80,     # complete epoch: 80% ...
  epoch_max_n         = 120,    # ... to 120% of the nominal 100 samples
  min_complete_epochs = 30,     # C1: at least 150 s of usable data
  min_coverage        = 0.90,   # C2: complete epochs / epochs spanned
  interval_lo_ms      = 45,     # C3: median sampling interval within 50 ms +/- 10%
  interval_hi_ms      = 55,
  g                   = 9.81,   # C4: median magnitude within g +/- 30%
  mag_tol             = 0.30,
  outcome_min_n       = 20      # epochs with at least 20 samples enter the MAD summary
)

# Subjects whose phone and watch files are exchanged in the public release. For these four the "phone" file moves
# while the wrist moves (typing) and records at the watch rate of 20 Hz, and the "watch" file does the opposite.
# output/tables/A8_device_swap_check.csv holds the evidence. The correction is applied in R/11_wisdm_tables.R.
SWAPPED_SUBJECTS <- 1637:1640
swap_device <- function(subject_id, device) {
  data.table::fifelse(subject_id %in% SWAPPED_SUBJECTS, ifelse(device == "phone", "watch", "phone"), device)
}

# Summarise one stream (one sensor on one device in one session).
# t_ns: timestamps in nanoseconds; x, y, z: sensor axes.
# Returns a one-row data.table of sampling metrics and signal summaries.
summarise_stream <- function(t_ns, x, y, z, p = PROTOCOL) {
  stopifnot(length(t_ns) == length(x), length(x) == length(y), length(y) == length(z))
  n_raw <- length(t_ns)
  empty <- data.table::data.table(
    n_raw = n_raw, n_out_of_order = NA_integer_, n_dup_rows = NA_integer_, n = 0L,
    span_s = NA_real_, median_interval_ms = NA_real_, max_gap_s = NA_real_,
    n_dup_timestamps = NA_integer_, n_epochs_spanned = NA_integer_,
    n_complete_epochs = 0L, coverage = NA_real_,
    n_complete_epochs_own = 0L, coverage_own = NA_real_, n_outcome_epochs = 0L,
    median_mag = NA_real_, sd_mag = NA_real_, mean_mag = NA_real_, mad = NA_real_
  )
  if (n_raw == 0L) return(empty)

  n_out_of_order <- if (n_raw > 1L) sum(diff(t_ns) < 0) else 0L
  o <- order(t_ns)
  t_ns <- t_ns[o]; x <- x[o]; y <- y[o]; z <- z[o]

  # Exact repeats of an earlier row (same timestamp and same values) are removed.
  dup <- duplicated(data.table::data.table(t_ns, x, y, z))
  n_dup_rows <- sum(dup)
  if (n_dup_rows > 0L) {
    t_ns <- t_ns[!dup]; x <- x[!dup]; y <- y[!dup]; z <- z[!dup]
  }
  n <- length(t_ns)

  t_s <- (t_ns - t_ns[1L]) / 1e9
  span_s <- t_s[n]
  if (n > 1L) {
    iv <- diff(t_s)
    median_interval_ms <- stats::median(iv) * 1000
    max_gap_s <- max(iv)
    n_dup_timestamps <- sum(iv == 0)
  } else {
    median_interval_ms <- NA_real_; max_gap_s <- NA_real_; n_dup_timestamps <- 0L
  }

  epoch <- as.integer(floor(t_s / p$epoch_s)) + 1L
  n_epochs <- max(epoch)
  cnt <- tabulate(epoch, nbins = n_epochs)
  complete <- cnt >= p$epoch_min_n & cnt <= p$epoch_max_n
  n_complete <- sum(complete)
  # Descriptive only: completeness judged against the stream's own median sampling rate.
  # Not part of the planned validity rule; used in a post hoc sensitivity set.
  if (!is.na(median_interval_ms) && median_interval_ms > 0) {
    own_expected <- p$epoch_s * 1000 / median_interval_ms
    lo_frac <- p$epoch_min_n / (p$epoch_s * p$nominal_hz)
    hi_frac <- p$epoch_max_n / (p$epoch_s * p$nominal_hz)
    n_complete_own <- sum(cnt >= lo_frac * own_expected & cnt <= hi_frac * own_expected)
  } else {
    n_complete_own <- 0L
  }

  r <- sqrt(x^2 + y^2 + z^2)
  # Mean amplitude deviation per epoch, then averaged over epochs with enough samples.
  sum_r <- as.numeric(rowsum(r, epoch, reorder = TRUE))
  present <- which(cnt > 0L)
  mean_r <- numeric(n_epochs); mean_r[present] <- sum_r / cnt[present]
  dev <- abs(r - mean_r[epoch])
  mad_e <- numeric(n_epochs); mad_e[] <- NA_real_
  mad_e[present] <- as.numeric(rowsum(dev, epoch, reorder = TRUE)) / cnt[present]
  use <- cnt >= p$outcome_min_n
  mad <- if (any(use)) mean(mad_e[use]) else NA_real_

  data.table::data.table(
    n_raw = n_raw, n_out_of_order = as.integer(n_out_of_order), n_dup_rows = as.integer(n_dup_rows),
    n = n, span_s = span_s, median_interval_ms = median_interval_ms, max_gap_s = max_gap_s,
    n_dup_timestamps = as.integer(n_dup_timestamps), n_epochs_spanned = n_epochs,
    n_complete_epochs = as.integer(n_complete), coverage = n_complete / n_epochs,
    n_complete_epochs_own = as.integer(n_complete_own), coverage_own = n_complete_own / n_epochs,
    n_outcome_epochs = as.integer(sum(use)),
    median_mag = stats::median(r), sd_mag = stats::sd(r), mean_mag = mean(r), mad = mad
  )
}

# Apply the validity criteria to a table of stream summaries.
# check_gravity = TRUE applies C4 (accelerometer only).
# Adds c1..c4 (logical, NA where not applicable) and valid.
apply_validity <- function(dt, check_gravity = TRUE, p = PROTOCOL) {
  dt <- data.table::copy(dt)
  has_rows <- !is.na(dt$n) & dt$n > 0
  dt[, c1_duration := has_rows & n_complete_epochs >= p$min_complete_epochs]
  dt[, c2_coverage := has_rows & !is.na(coverage) & coverage >= p$min_coverage]
  dt[, c3_rate := has_rows & !is.na(median_interval_ms) &
       median_interval_ms >= p$interval_lo_ms & median_interval_ms <= p$interval_hi_ms]
  if (check_gravity) {
    lo <- p$g * (1 - p$mag_tol); hi <- p$g * (1 + p$mag_tol)
    dt[, c4_signal := has_rows & !is.na(median_mag) & median_mag >= lo & median_mag <= hi &
         !is.na(sd_mag) & sd_mag > 0]
    dt[, valid := c1_duration & c2_coverage & c3_rate & c4_signal]
  } else {
    dt[, c4_signal := NA]
    dt[, valid := c1_duration & c2_coverage & c3_rate]
  }
  dt[]
}

# Activity codes and groups from the dataset description (Table 2 and section 2).
# Sitting is not assigned to a group there; it is placed with the non-hand-oriented activities.
wisdm_activities <- function() {
  data.table::data.table(
    activity_code = c("A","B","C","D","E","F","G","H","I","J","K","L","M","O","P","Q","R","S"),
    activity = c("walking","jogging","stairs","sitting","standing","typing","brushing teeth",
                 "eating soup","eating chips","eating pasta","drinking","eating sandwich",
                 "kicking","catch","dribbling","writing","clapping","folding clothes"),
    activity_group = c("non-hand","non-hand","non-hand","non-hand","non-hand","hand general","hand general",
                       "hand eating","hand eating","hand eating","hand eating","hand eating",
                       "non-hand","hand general","hand general","hand general","hand general","hand general")
  )
}
