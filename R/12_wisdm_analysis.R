# Step 12 (Branch A). Session validity, device difference, mixed models and their sensitivity
# to dropping missing or invalid records.
# Input : data/derived/wisdm/device_records.csv
# Output: output/tables/A*.csv, output/figures/fig_A*.png
# Definitions and thresholds: docs/analysis_plan.md. Post hoc items are marked "post hoc".
# The main results use corrected device labels for subjects 1637 to 1640. Tables A3c, A4, A5 and A7 repeat the
# analysis with the labels of the source files (labels = "as labeled").

suppressPackageStartupMessages({
  library(data.table)
  library(lme4)
  library(ggplot2)
})
source(file.path("R", "paths.R"))
source(file.path("R", "fn_sensor.R"))
source(file.path("R", "fn_plot.R"))

rec  <- fread(file.path(DIR_WISDM, "device_records.csv"))
acts <- wisdm_activities()
grp_levels <- c("non-hand", "hand general", "hand eating")

# ---------------------------------------------------------------------------
# A1. Validity by device and criterion
# ---------------------------------------------------------------------------
a1 <- rec[, .(
  planned          = .N,
  missing          = sum(record_status == "missing"),
  present          = sum(accel_present),
  pass_c1_duration = sum(c1_duration, na.rm = TRUE),
  pass_c2_coverage = sum(c2_coverage, na.rm = TRUE),
  pass_c3_rate     = sum(c3_rate, na.rm = TRUE),
  pass_c4_signal   = sum(c4_signal, na.rm = TRUE),
  valid            = sum(record_status == "valid"),
  invalid          = sum(record_status == "invalid"),
  invalid_only_c3_family = sum(record_status == "invalid" & accel_valid_own_rate),
  valid_own_rate_posthoc = sum(accel_valid_own_rate)
), by = device]
a1[, pct_valid_of_planned := round(100 * valid / planned, 1)]
a1_all <- rec[, .(device = "both", planned = .N, missing = sum(record_status == "missing"),
                  present = sum(accel_present), pass_c1_duration = sum(c1_duration, na.rm = TRUE),
                  pass_c2_coverage = sum(c2_coverage, na.rm = TRUE), pass_c3_rate = sum(c3_rate, na.rm = TRUE),
                  pass_c4_signal = sum(c4_signal, na.rm = TRUE), valid = sum(record_status == "valid"),
                  invalid = sum(record_status == "invalid"),
                  invalid_only_c3_family = sum(record_status == "invalid" & accel_valid_own_rate),
                  valid_own_rate_posthoc = sum(accel_valid_own_rate))]
a1_all[, pct_valid_of_planned := round(100 * valid / planned, 1)]
a1 <- rbind(a1, a1_all)
write_csv(a1, file.path(DIR_TAB, "A1_validity_by_device.csv"))

# Sampling rate actually delivered, by device (accelerometer).
a2 <- rec[accel_present == TRUE, .(
  n_records = .N, n_subjects = uniqueN(subject_id), n_valid = sum(record_status == "valid"),
  median_samples = as.numeric(median(accel_n)), n_fully_duplicated = sum(accel_n_dup_rows >= accel_n)
), by = .(device, accel_rate_hz)][order(device, accel_rate_hz)]
write_csv(a2, file.path(DIR_TAB, "A2_sampling_rate_by_device.csv"))

# Session-level pairing status and where C4 fails.
ses <- fread(file.path(DIR_WISDM, "sessions.csv"))
a1b <- ses[, .N, by = .(phone_status, watch_status)][order(-N)]
write_csv(a1b, file.path(DIR_TAB, "A1b_session_pair_status.csv"))
a1c <- rec[accel_present == TRUE, .(present = .N, fail_c4 = sum(!c4_signal), valid = sum(record_status == "valid")),
           by = .(activity, activity_group, device)][order(device, -fail_c4)]
write_csv(a1c, file.path(DIR_TAB, "A1c_validity_by_activity.csv"))
a1d <- rec[, .(valid = sum(record_status == "valid"), invalid = sum(record_status == "invalid"),
               missing = sum(record_status == "missing")), by = .(subject_id, device)]
write_csv(dcast(a1d, subject_id ~ device, value.var = c("valid", "invalid", "missing")),
          file.path(DIR_TAB, "A1d_validity_by_subject.csv"))

# ---------------------------------------------------------------------------
# Analysis data and inclusion sets
# ---------------------------------------------------------------------------
dat <- rec[accel_present == TRUE & !is.na(log_mad)]
dat[, subject := factor(subject_id)]
dat[, session := factor(session_id)]
dat[, device := factor(device, levels = c("phone", "watch"))]
dat[, activity := factor(activity, levels = acts$activity)]
dat[, activity_group := factor(activity_group, levels = grp_levels)]

complete_pairs <- function(d) d[, if (.N == 2L) .SD, by = session_id]
gyro_ok <- dat[, .(gyro_both = sum(gyro_valid %in% TRUE) == 2L), by = session_id]

make_sets <- function(d) {
  s <- list(S0 = d, S1 = d[record_status == "valid"], S2 = complete_pairs(d[record_status == "valid"]))
  s$S3 <- s$S2[session_id %in% gyro_ok[gyro_both == TRUE, session_id]]
  # Post hoc: validity judged against each stream's own sampling rate (no C3), complete pairs.
  s$P1 <- complete_pairs(d[accel_valid_own_rate == TRUE])
  s
}
label_sets <- list(corrected = make_sets(dat),
                   `as labeled` = make_sets(copy(dat)[, device := factor(device_as_labeled, levels = c("phone", "watch"))]))
sets <- label_sets$corrected
set_labels <- c(
  S0 = "S0 all records with an outcome",
  S1 = "S1 valid records",
  S2 = "S2 complete valid pairs",
  S3 = "S3 complete pairs, gyroscopes also valid",
  P1 = "P1 post hoc: own-rate validity, complete pairs"
)

# ---------------------------------------------------------------------------
# A3. Device difference in paired sessions (S2), with limits of agreement
# ---------------------------------------------------------------------------
paired_diff <- function(d) {
  w <- dcast(d, session_id + subject_id + activity + activity_group ~ device, value.var = "log_mad")
  w[, d := watch - phone]
  w[]
}
loa <- function(w, by = NULL) {
  w[, .(n_sessions = .N, n_subjects = uniqueN(subject_id), mean_log_ratio = mean(d), sd_log_ratio = sd(d),
        gm_ratio = exp(mean(d)), loa_lo = exp(mean(d) - 1.96 * sd(d)), loa_hi = exp(mean(d) + 1.96 * sd(d)),
        gm_mad_phone = exp(mean(phone)), gm_mad_watch = exp(mean(watch))), by = by]
}
w2 <- paired_diff(sets$S2)
a3 <- rbind(cbind(activity_group = "all", loa(w2)), loa(w2, by = "activity_group"))
a3[, set := "S2"]
wp <- paired_diff(sets$P1)
a3p <- rbind(cbind(activity_group = "all", loa(wp)), loa(wp, by = "activity_group"))
a3p[, set := "P1 (post hoc)"]
write_csv(rbind(a3, a3p), file.path(DIR_TAB, "A3_device_difference_paired.csv"))
a3b <- loa(w2, by = c("activity_group", "activity"))[order(activity_group, -gm_ratio)]
write_csv(a3b, file.path(DIR_TAB, "A3b_device_difference_by_activity.csv"))

# Ratio per person, then the mean over people with a t interval (post hoc). The mixed model below has no person-specific
# device effect, so its interval is narrower.
person_ratio <- function(d) {
  p <- paired_diff(complete_pairs(d))[, .(d = mean(d)), by = subject_id]
  h <- qt(0.975, nrow(p) - 1) * sd(p$d) / sqrt(nrow(p))
  p[, .(n_people = .N, ratio = exp(mean(d)), ratio_lo = exp(mean(d) - h), ratio_hi = exp(mean(d) + h),
        smallest = exp(min(d)), largest = exp(max(d)))]
}
a3c <- rbindlist(lapply(names(label_sets), function(l) rbindlist(lapply(c("S0", "S2", "P1"), function(s)
  cbind(data.table(labels = l, set = s, set_label = set_labels[[s]]), person_ratio(label_sets[[l]][[s]]))))))
write_csv(a3c, file.path(DIR_TAB, "A3c_person_level_ratio.csv"))

# A8 (post hoc). Evidence for the exchanged files: typing moves the wrist and leaves the pocket still, and every other
# watch records at 20 Hz. Labels are those of the source files.
a8 <- dat[, .(typing_mad = mad[activity == "typing"][1L], walking_mad = mad[activity == "walking"][1L],
              accel_rate_hz = as.numeric(median(accel_rate_hz))), by = .(subject_id, device_as_labeled)]
gyro_rate <- rec[!is.na(gyro_median_interval_ms), .(gyro_rate_hz = round(1000 / median(gyro_median_interval_ms))), by = .(subject_id, device_as_labeled)]
a8 <- merge(a8, gyro_rate, by = c("subject_id", "device_as_labeled"), all.x = TRUE)
a8 <- dcast(a8, subject_id ~ device_as_labeled, value.var = c("typing_mad", "walking_mad", "accel_rate_hz", "gyro_rate_hz"))
a8 <- merge(a8, paired_diff(label_sets$`as labeled`$S0)[!is.na(d), .(ratio_as_labeled = exp(mean(d))), by = subject_id], by = "subject_id")
a8[, swapped := subject_id %in% SWAPPED_SUBJECTS]
write_csv(a8, file.path(DIR_TAB, "A8_device_swap_check.csv"))

# ---------------------------------------------------------------------------
# A4/A5. Mixed models on each inclusion set
# ---------------------------------------------------------------------------
f_m1 <- log_mad ~ device + activity + (1 | subject) + (1 | subject:activity)
f_m2 <- log_mad ~ activity + activity_group:devicewatch + (1 | subject) + (1 | subject:activity)

fit_quiet <- function(formula, d) {
  msgs <- character()
  fit <- withCallingHandlers(
    lmer(formula, data = d, REML = TRUE),
    warning = function(w) { msgs <<- c(msgs, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") }
  )
  list(fit = fit, msgs = msgs)
}

tidy_fixed <- function(fit, pattern) {
  co <- as.data.table(coef(summary(fit)), keep.rownames = "term")
  setnames(co, c("term", "estimate", "se", "t"))
  co <- co[grepl(pattern, term)]
  co[, `:=`(lo = estimate - qnorm(0.975) * se, hi = estimate + qnorm(0.975) * se)]
  co[, `:=`(ratio = exp(estimate), ratio_lo = exp(lo), ratio_hi = exp(hi))]
  co[]
}

varcomp <- function(fit) {
  v <- as.data.table(VarCorr(fit))
  data.table(sd_subject = v[grp == "subject", sdcor], sd_session = v[grp == "subject:activity", sdcor],
             sd_residual = v[grp == "Residual", sdcor])
}

fixed_rows <- list(); vc_rows <- list()
for (l in names(label_sets)) for (s in names(sets)) {
  key <- paste(l, s)
  d <- droplevels(copy(label_sets[[l]][[s]]))
  n_info <- data.table(labels = l, set = s, set_label = set_labels[[s]], n_records = nrow(d),
                       n_sessions = uniqueN(d$session_id), n_subjects = uniqueN(d$subject_id),
                       n_phone = sum(d$device == "phone"), n_watch = sum(d$device == "watch"),
                       n_complete_pairs = sum(d[, .N, by = session_id]$N == 2L))
  # The activity main effects already span the phone baselines for all groups.
  d[, devicewatch := as.integer(device == "watch")]
  m1 <- fit_quiet(f_m1, d); m2 <- fit_quiet(f_m2, d)
  t1 <- tidy_fixed(m1$fit, "^devicewatch$"); t1[, `:=`(model = "M1", effect = "all activities")]
  t2 <- tidy_fixed(m2$fit, "devicewatch$");  t2[, `:=`(model = "M2", effect = sub("^activity_group(.*):devicewatch$", "\\1", term))]
  stopifnot(nrow(t2) == 3L, setequal(t2$effect, grp_levels))
  fixed_rows[[key]] <- cbind(n_info, rbind(t1, t2))
  vc <- varcomp(m1$fit)
  vc[, icc_subject := sd_subject^2 / (sd_subject^2 + sd_session^2 + sd_residual^2)]
  vc_rows[[key]] <- cbind(n_info, vc, m1_singular = isSingular(m1$fit),
                        m1_messages = paste(m1$msgs, collapse = " | "),
                        m2_singular = isSingular(m2$fit),
                        m2_messages = paste(m2$msgs, collapse = " | "))
}
a4 <- rbindlist(fixed_rows); a5 <- rbindlist(vc_rows)

# Movement relative to S0 with the same labels, in units of the S0 standard error, and the planned sensitivity call.
ref <- a4[set == "S0", .(labels, model, effect, est0 = estimate, se0 = se, lo0 = lo, hi0 = hi)]
a4 <- merge(a4, ref, by = c("labels", "model", "effect"), sort = FALSE)
a4[, `:=`(delta_vs_S0 = estimate - est0, delta_in_S0_se = (estimate - est0) / se0,
          ratio_change_pct = 100 * (exp(estimate - est0) - 1),
          outside_S0_interval = estimate < lo0 | estimate > hi0)]
a4[, c("est0", "se0", "lo0", "hi0") := NULL]
setcolorder(a4, c("labels", "set", "set_label", "model", "effect"))
setorder(a4, -labels, model, effect, set)
write_csv(a4, file.path(DIR_TAB, "A4_mixed_model_device_effect.csv"))

a5[, `:=`(var_subject_change_pct  = 100 * (sd_subject^2  / sd_subject[set == "S0"]^2  - 1),
          var_session_change_pct  = 100 * (sd_session^2  / sd_session[set == "S0"]^2  - 1),
          var_residual_change_pct = 100 * (sd_residual^2 / sd_residual[set == "S0"]^2 - 1)), by = labels]
write_csv(a5, file.path(DIR_TAB, "A5_variance_components.csv"))

# Planned call: S2 estimate outside the S0 interval, or a variance component changed by > 25%.
s2_m1 <- a4[labels == "corrected" & set == "S2" & model == "M1"]; s2_vc <- a5[labels == "corrected" & set == "S2"]
call <- data.table(
  criterion = c("M1 device coefficient in S2 lies outside the S0 95% interval",
                "subject variance changed by more than 25% (S0 to S2)",
                "session variance changed by more than 25% (S0 to S2)",
                "residual variance changed by more than 25% (S0 to S2)"),
  value = c(s2_m1$delta_in_S0_se, s2_vc$var_subject_change_pct, s2_vc$var_session_change_pct,
            s2_vc$var_residual_change_pct),
  value_unit = c("S0 standard errors", "percent", "percent", "percent"),
  met = c(s2_m1$outside_S0_interval, abs(s2_vc$var_subject_change_pct) > 25,
          abs(s2_vc$var_session_change_pct) > 25, abs(s2_vc$var_residual_change_pct) > 25)
)
call <- rbind(call, data.table(criterion = "device estimate called sensitive (any criterion met)",
                               value = NA_real_, value_unit = "", met = any(call$met)))
write_csv(call, file.path(DIR_TAB, "A4b_sensitivity_call.csv"))

# ---------------------------------------------------------------------------
# A7 (post hoc). Does the device ratio depend on the rate the phone actually sampled at?
# ---------------------------------------------------------------------------
a7 <- rbindlist(lapply(names(label_sets), function(l) {
 p1 <- label_sets[[l]]$P1
 ph_rate <- label_sets[[l]]$S0[device == "phone", .(session_id, phone_rate_hz = accel_rate_hz)]
 p1 <- merge(p1, ph_rate, by = "session_id")
 rbindlist(lapply(sort(unique(p1$phone_rate_hz)), function(hz) {
  d <- droplevels(p1[phone_rate_hz == hz])
  if (uniqueN(d$subject_id) < 5L) return(NULL)
  m <- fit_quiet(f_m1, d)
  cbind(data.table(labels = l, phone_rate_hz = hz, n_sessions = uniqueN(d$session_id), n_subjects = uniqueN(d$subject_id)),
        tidy_fixed(m$fit, "^devicewatch$")[, .(estimate, se, lo, hi, ratio, ratio_lo, ratio_hi)],
        singular = isSingular(m$fit))
 }))
}))
write_csv(a7, file.path(DIR_TAB, "A7_posthoc_device_effect_by_phone_rate.csv"))

# ---------------------------------------------------------------------------
# A6. Designed-missingness stress test on S2 (secondary)
# ---------------------------------------------------------------------------
set.seed(SEED + 1L)
base <- droplevels(copy(sets$S2))
beta_full <- fixef(lmer(f_m1, data = base, REML = TRUE))[["devicewatch"]]
wide <- dcast(base, session_id + activity ~ device, value.var = "log_mad")
# Standardise within activity, so the activity mix stays the same and only selection within activity acts.
wide[, z_phone := (phone - mean(phone)) / sd(phone), by = activity]
wide[, z_watch := (watch - mean(watch)) / sd(watch), by = activity]
target <- 0.20; slope <- -1.5
p_from <- function(z) {
  a <- uniroot(function(a) mean(plogis(a + slope * z)) - target, c(-20, 20))$root
  plogis(a + slope * z)
}
probs <- list(MCAR = rep(target, nrow(wide)), MAR = p_from(wide$z_phone), MNAR = p_from(wide$z_watch))
n_rep <- 200L
stress <- rbindlist(lapply(names(probs), function(mech) {
  rbindlist(lapply(seq_len(n_rep), function(r) {
    drop_ids <- wide$session_id[runif(nrow(wide)) < probs[[mech]]]
    d_all <- base[!(device == "watch" & session_id %in% drop_ids)]
    d_cc  <- base[!(session_id %in% drop_ids)]
    b_all <- fixef(suppressMessages(suppressWarnings(lmer(f_m1, data = d_all, REML = TRUE))))[["devicewatch"]]
    b_cc  <- fixef(suppressMessages(suppressWarnings(lmer(f_m1, data = d_cc,  REML = TRUE))))[["devicewatch"]]
    data.table(mechanism = mech, rep = r, share_deleted = length(drop_ids) / nrow(wide),
               all_remaining = b_all - beta_full, complete_pairs = b_cc - beta_full)
  }))
}))
a6 <- melt(stress, id.vars = c("mechanism", "rep", "share_deleted"), variable.name = "analysis", value.name = "delta")
a6 <- a6[, .(replicates = .N, mean_share_deleted = mean(share_deleted), s2_coefficient = beta_full,
             mean_delta = mean(delta), mc_se = sd(delta) / sqrt(.N), sd_delta = sd(delta),
             mean_ratio_change_pct = 100 * (exp(mean(delta)) - 1)), by = .(mechanism, analysis)]
a6[, mechanism := factor(mechanism, levels = c("MCAR", "MAR", "MNAR"))]
setorder(a6, mechanism, analysis)
write_csv(a6, file.path(DIR_TAB, "A6_stress_test.csv"))

# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------
# Figure A (README): device ratio watch / phone by inclusion set.
fa <- a4[labels == "corrected"]
fa[, panel := fifelse(model == "M1", "all activities (M1)", paste0(effect, " (M2)"))]
fa[, panel := factor(panel, levels = c("all activities (M1)", paste0(grp_levels, " (M2)")))]
short <- c(S0 = "S0 all records", S1 = "S1 valid records", S2 = "S2 complete valid pairs",
           S3 = "S3 pairs, gyros valid", P1 = "P1 post hoc, own-rate validity")
fa[, set_short := factor(short[set], levels = rev(short))]
fa[, kind := fifelse(set == "P1", "post hoc", "planned")]
fa[, lab := sprintf("%.2f", ratio)]
pA <- ggplot(fa, aes(x = ratio, y = set_short, colour = kind)) +
  geom_vline(xintercept = 1, colour = INK$axis, linewidth = 0.4) +
  geom_linerange(aes(xmin = ratio_lo, xmax = ratio_hi), linewidth = 0.7) +
  geom_point(size = 2.6) +
  geom_text(aes(label = lab), colour = INK$text, size = 3.1, vjust = -1.0) +
  facet_wrap(~panel, nrow = 1, scales = "free_x") +
  scale_x_continuous(expand = expansion(mult = 0.18)) +
  scale_colour_manual(values = c("planned" = PAL$blue, "post hoc" = INK$muted), name = NULL) +
  labs(
    title = "Watch / phone ratio of movement intensity, by which records are kept",
    subtitle = "Geometric mean ratio of accelerometer MAD (watch on wrist / phone in pocket) with 95% Wald interval, linear mixed model",
    x = "Ratio watch / phone (1 = no device difference)", y = NULL,
    caption = "Real data: WISDM 2019, 51 subjects, 18 activities. Device labels of subjects 1637 to 1640 corrected."
  ) +
  theme_report() + theme(legend.position = "top", legend.justification = "left")
save_png(pA, file.path(DIR_FIG, "fig_A_device_effect_sensitivity.png"), width = 11, height = 4.3)

# Figure A2: what the validity rule keeps, by device and delivered sampling rate.
fb <- rec[accel_present == TRUE, .N, by = .(device, rate = paste0(accel_rate_hz, " Hz"), record_status)]
fb_miss <- rec[accel_present == FALSE, .N, by = .(device, record_status)][, rate := "no rows"]
fb <- rbind(fb, fb_miss, use.names = TRUE)
rate_levels <- c(paste0(sort(unique(rec[accel_present == TRUE, accel_rate_hz])), " Hz"), "no rows")
fb[, rate := factor(rate, levels = rate_levels)]
fb[, record_status := factor(record_status, levels = c("valid", "invalid", "missing"))]
pA2 <- ggplot(fb, aes(x = rate, y = N, fill = record_status)) +
  geom_col(width = 0.62, colour = "white", linewidth = 0.6) +
  geom_label(aes(label = N, group = record_status), position = position_stack(vjust = 0.5),
             colour = INK$text, fill = "white", size = 2.9, linewidth = 0, label.padding = unit(0.12, "lines"),
             show.legend = FALSE) +
  facet_wrap(~device, nrow = 1, labeller = as_labeller(c(phone = "Phone accelerometer", watch = "Watch accelerometer"))) +
  scale_fill_manual(values = c(valid = PAL$blue, invalid = PAL$orange, missing = INK$soft), name = "Device record") +
  labs(
    title = "Device records by delivered sampling rate and validity",
    subtitle = "Nominal protocol rate is 20 Hz. Rate = 1000 / median interval between samples, rounded.",
    x = "Delivered sampling rate", y = "Device records (of 918 planned per device)",
    caption = "Real data: WISDM 2019. Validity rule: docs/analysis_plan.md. Device labels of subjects 1637 to 1640 corrected."
  ) +
  theme_report() + theme(legend.position = "top", legend.justification = "left")
save_png(pA2, file.path(DIR_FIG, "fig_A2_validity_by_rate.png"), width = 9, height = 4.3)

say("[wisdm] M1 device ratio: %s", paste(sprintf("%s %s %.3f", a4[model == "M1", labels], a4[model == "M1", set], a4[model == "M1", ratio]), collapse = "; "))
say("[wisdm] analysis tables and figures written")
