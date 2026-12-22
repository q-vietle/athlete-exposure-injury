# Step 11 (Branch A). Correct four exchanged device labels, build the tidy tables and apply the validity rule.
# Input : data/derived/wisdm/stream_summary.csv
# Output: data/derived/wisdm/{people,sessions,devices,device_records,person_sessions}.csv
# Source: WISDM 2019 (real data). Nothing here is simulated. Nothing is joined to any other dataset.

suppressPackageStartupMessages(library(data.table))
source(file.path("R", "paths.R"))
source(file.path("R", "fn_sensor.R"))

streams <- fread(file.path(DIR_WISDM, "stream_summary.csv"))
# stream_summary.csv keeps the label of the source file. Everything from here on uses the corrected label.
streams[, device_as_labeled := device]
streams[, device := swap_device(subject_id, device_as_labeled)]
acts <- wisdm_activities()

acc <- apply_validity(streams[sensor == "accel"], check_gravity = TRUE)
gyr <- apply_validity(streams[sensor == "gyro"],  check_gravity = FALSE)

# Planned design: 51 subjects x 18 activities x 2 devices.
planned <- CJ(subject_id = 1600:1650, activity_code = acts$activity_code, device = c("phone", "watch"))

keep_acc <- c("subject_id", "activity_code", "device", "n_raw", "n_dup_rows", "n_out_of_order", "n", "span_s",
              "median_interval_ms", "max_gap_s", "n_epochs_spanned", "n_complete_epochs", "coverage",
              "n_complete_epochs_own", "coverage_own", "median_mag", "sd_mag", "mad",
              "c1_duration", "c2_coverage", "c3_rate", "c4_signal", "valid")
rec <- merge(planned, acc[, ..keep_acc], by = c("subject_id", "activity_code", "device"), all.x = TRUE)
setnames(rec, c("n_raw", "n_dup_rows", "n_out_of_order", "n", "span_s", "median_interval_ms", "max_gap_s",
                "n_epochs_spanned", "n_complete_epochs", "coverage", "n_complete_epochs_own", "coverage_own",
                "median_mag", "sd_mag", "mad", "valid"),
         c("accel_n_raw", "accel_n_dup_rows", "accel_n_out_of_order", "accel_n", "accel_span_s",
           "accel_median_interval_ms", "accel_max_gap_s", "accel_n_epochs_spanned", "accel_n_complete_epochs",
           "accel_coverage", "accel_n_complete_epochs_own", "accel_coverage_own",
           "accel_median_mag", "accel_sd_mag", "mad", "accel_valid"))

g2 <- gyr[, .(subject_id, activity_code, device, gyro_n = n, gyro_median_interval_ms = median_interval_ms,
              gyro_coverage = coverage, gyro_valid = valid)]
rec <- merge(rec, g2, by = c("subject_id", "activity_code", "device"), all.x = TRUE)

rec[, device_as_labeled := swap_device(subject_id, device)]     # exchanging twice gives the original label
rec[, accel_present := !is.na(accel_n)]
rec[, gyro_present := !is.na(gyro_n)]
rec[, record_status := fifelse(!accel_present, "missing", fifelse(accel_valid, "valid", "invalid"))]
rec[, log_mad := fifelse(!is.na(mad) & mad > 0, log(mad), NA_real_)]
# Sampling rate class from the stream's own median interval (descriptive).
rec[, accel_rate_hz := round(1000 / accel_median_interval_ms)]
# Post hoc alternative (not in the plan): the same C1, C2, C4 with completeness judged against the
# stream's own sampling rate, and no C3. See "Deviations from the plan" in the README.
rec[, accel_valid_own_rate := accel_present &
      accel_n_complete_epochs_own >= PROTOCOL$min_complete_epochs &
      accel_coverage_own >= PROTOCOL$min_coverage & c4_signal]
rec[, session_id := sprintf("W-%d-%s", subject_id, activity_code)]
rec[, device_record_id := sprintf("%s-%s", session_id, device)]
rec <- merge(rec, acts, by = "activity_code")
setcolorder(rec, c("device_record_id", "session_id", "subject_id", "activity_code", "activity", "activity_group",
                   "device", "device_as_labeled", "record_status"))
setorder(rec, subject_id, activity_code, device)

# Sessions: one row per subject x activity.
ses <- rec[, .(
  n_device_records_present = sum(accel_present),
  n_streams_present        = sum(accel_present) + sum(gyro_present),
  phone_status             = record_status[device == "phone"],
  watch_status             = record_status[device == "watch"],
  n_valid_device_records   = sum(record_status == "valid")
), by = .(session_id, subject_id, activity_code, activity, activity_group)]
ses[, pair_status := fcase(n_valid_device_records == 2L, "both valid",
                           n_valid_device_records == 1L, "one valid",
                           default = "none valid")]

# Person-sessions: the exposure analogue. One row per session that has at least one device record,
# however many devices or sensors recorded it.
ps <- ses[n_device_records_present > 0L,
          .(session_id, subject_id, activity_code, n_device_records = n_device_records_present,
            n_streams = n_streams_present, person_sessions = 1L)]

people <- ses[, .(n_sessions_planned = .N,
                  n_sessions_recorded = sum(n_device_records_present > 0L),
                  n_sessions_both_valid = sum(pair_status == "both valid")), by = subject_id]
people[, data_origin := "real (WISDM 2019)"]

devices <- data.table(
  device = c("phone", "phone", "watch", "watch"),
  sensor = c("accel", "gyro", "accel", "gyro"),
  placement = c("trouser pocket", "trouser pocket", "dominant wrist", "dominant wrist"),
  hardware_per_documentation = c(rep("Google Nexus 5/5X or Samsung Galaxy S5 (unit not identified per subject)", 2),
                                 rep("LG G Watch", 2)),
  units = c("m/s^2", "rad/s", "m/s^2", "rad/s"),
  nominal_hz = 20L,
  n_streams_present = c(nrow(acc[device == "phone"]), nrow(gyr[device == "phone"]),
                        nrow(acc[device == "watch"]), nrow(gyr[device == "watch"])),
  data_origin = "real (WISDM 2019)"
)

rec[, data_origin := "real (WISDM 2019)"]
ses[, data_origin := "real (WISDM 2019)"]
ps[, data_origin := "real (WISDM 2019)"]

write_csv(rec, file.path(DIR_WISDM, "device_records.csv"))
write_csv(ses, file.path(DIR_WISDM, "sessions.csv"))
write_csv(ps, file.path(DIR_WISDM, "person_sessions.csv"))
write_csv(people, file.path(DIR_WISDM, "people.csv"))
write_csv(devices, file.path(DIR_WISDM, "devices.csv"))

say("[wisdm] device records: %d planned, %d present, %d valid", nrow(rec), sum(rec$accel_present), sum(rec$record_status == "valid"))
say("[wisdm] sessions: %d planned, %d recorded, %d with both devices valid",
    nrow(ses), nrow(ps), sum(ses$pair_status == "both valid"))
