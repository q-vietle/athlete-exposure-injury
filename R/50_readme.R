# Step 50. Figures of the README and output/readme_numbers.csv.
# Input : data/derived/wisdm/device_records.csv and output/tables/*.csv (all tracked, so this step needs no download)
# Output: output/figures/{athletes,quarters,people,typing,activities}.png, output/readme_numbers.csv

suppressPackageStartupMessages({library(data.table); library(ggplot2)})
source(file.path("R", "paths.R"))
source(file.path("R", "fn_plot.R"))
blue <- "#257de0"; orange <- "#f47230"; pale <- "#b9cfe8"; grey <- "#9a9a9a"; ink <- "#191919"
theme_set(theme_minimal(base_size = 11) + theme(
  panel.grid = element_blank(), axis.line.x = element_line(colour = "#c2c2c2"), text = element_text(colour = ink),
  axis.text = element_text(colour = "#666666"), axis.title = element_text(colour = "#666666"),
  plot.title = element_text(face = "bold", size = 12), plot.title.position = "plot", strip.text = element_text(hjust = 0, colour = ink),
  legend.position = "top", legend.justification = "left", legend.title = element_blank()))
tab <- function(name) fread(file.path(DIR_TAB, paste0(name, ".csv")))
keep <- function(plot, name, width, height) save_png(plot, file.path(DIR_FIG, paste0(name, ".png")), width, height)
numbers <- list()
note <- function(name, value, low = NA, high = NA, source) numbers[[length(numbers) + 1L]] <<-
  data.table(name = name, value = signif(value, 5), low = signif(as.numeric(low), 5), high = signif(as.numeric(high), 5), source = source)

# ----------------------------------------------------------------------------- injuries
teams <- tab("B_teams"); pooled <- tab("B_pooled"); cover <- tab("B_coverage"); sens <- tab("B_sensitivity"); years <- tab("B_yearly")
note("new injuries", sum(teams$events), source = "B_teams")
note("training sessions", sum(teams$AE), source = "B_teams")
spread <- tab("B_dispersion")
for (i in seq_len(nrow(spread))) note(paste("Pearson dispersion between", c(week = "weeks", athlete = "athletes")[spread$unit[i]]), spread$phi[i], source = "B_dispersion")
for (i in seq_len(nrow(teams))) note(paste("new injuries,", teams$team[i]), teams$events[i], source = "B_teams")
for (i in seq_len(nrow(pooled))) note(paste("rate per 1,000 sessions,", pooled$method[i]), pooled$rate[i], pooled$low[i], pooled$high[i], "B_pooled")
for (i in seq_len(nrow(cover))) note(sprintf("coverage of the 95%% interval, %%, scenario %s, %s", cover$scenario[i], cover$method[i]), 100 * cover$coverage[i], source = "B_coverage")
for (g in c(7, 14, 28)) note(sprintf("new injuries with a gap of %d days", g), sens[gap == g & unit == "distinct sessions", events], source = "B_sensitivity")
run <- sens[unit %like% "run-in"]
note("new injuries after a 14-day run-in", run$events, source = "B_sensitivity")
note("rate per 1,000 sessions after a 14-day run-in", run$rate, run$low, run$high, "B_sensitivity, exact interval")
for (i in seq_len(nrow(years))) note(years$measure[i], years$estimate[i], years$low[i], years$high[i], "B_yearly, athlete bootstrap")

p <- tab("B_athlete_counts")
note("athletes", nrow(p), source = "B_athlete_counts")
note("athletes without a new injury", sum(p$events == 0), source = "B_athlete_counts")
note("new injuries of the most injured athlete", max(p$events), source = "B_athlete_counts")
keep(ggplot(p, aes(rank, events)) + geom_col(fill = blue, width = .8) + scale_x_continuous(breaks = c(1, 10, 20, 30, 40, 50)) +
  scale_y_continuous(expand = c(0, 0), limits = c(0, 15)) +
  labs(x = "50 athletes, sorted", y = "New injuries", title = "New injuries per athlete"), "athletes", 8, 2.6)

w <- tab("B_weekly")
w[, quarter := sprintf("%d Q%d", year(as.IDate(week)), quarter(as.IDate(week)))]
q <- w[, .(`New injuries reported` = sum(events), `Training sessions reported` = sum(AE)), keyby = quarter]
note("new injuries, first quarter of 2020", q$`New injuries reported`[1], source = "B_weekly")
keep(ggplot(melt(q, id.vars = "quarter"), aes(quarter, value, fill = variable)) + geom_col(width = .65) +
  geom_text(aes(label = format(value, big.mark = ",", trim = TRUE)), vjust = -.4, size = 3.2, colour = ink) +
  facet_wrap(~variable, scales = "free_y") + scale_fill_manual(values = c(orange, pale), guide = "none") +
  scale_y_continuous(breaks = NULL, expand = expansion(c(0, .15))) +
  labs(x = NULL, y = NULL, title = "Injury reports fall while training reports continue") +
  theme(axis.text.x = element_text(angle = 40, hjust = 1)), "quarters", 8, 3.6)

# ----------------------------------------------------------------------------- phone and watch
rec <- fread(file.path(DIR_WISDM, "device_records.csv"))[!is.na(log_mad)]
check <- tab("A8_device_swap_check")
swapped <- check[swapped == TRUE, subject_id]
person <- tab("A3c_person_level_ratio")
for (l in unique(person$labels)) for (s in c("S0", "S2")) {
  x <- person[labels == l & set == s]
  note(sprintf("watch / phone ratio, mean over people, %s, %s", x$set_label, l), x$ratio, x$ratio_lo, x$ratio_hi, "A3c_person_level_ratio")
}
model <- tab("A4_mixed_model_device_effect")[model == "M1"]
for (l in unique(model$labels)) for (s in c("S0", "P1", "S2")) {
  x <- model[labels == l & set == s]
  note(sprintf("watch / phone ratio, mixed model, %s, %s", x$set_label, l), x$ratio, x$ratio_lo, x$ratio_hi, "A4_mixed_model_device_effect")
}
note("people in the strict filter", model[labels == "corrected" & set == "S2", n_subjects], source = "A4_mixed_model_device_effect")
rates <- tab("A7_posthoc_device_effect_by_phone_rate")[labels == "corrected"]
for (i in seq_len(nrow(rates))) note(sprintf("watch / phone ratio, phones at %d Hz", rates$phone_rate_hz[i]), rates$ratio[i], rates$ratio_lo[i], rates$ratio_hi[i], "A7_posthoc_device_effect_by_phone_rate")
note("smallest ratio among the other 47 people", check[swapped == FALSE, min(ratio_as_labeled)], source = "A8_device_swap_check")
note("largest ratio among the other 47 people", check[swapped == FALSE, max(ratio_as_labeled)], source = "A8_device_swap_check")
note("largest ratio among the four, as labeled", check[swapped == TRUE, max(ratio_as_labeled)], source = "A8_device_swap_check")
gm <- function(v) exp(mean(log(v), na.rm = TRUE))
for (k in c(FALSE, TRUE)) for (dev in c("phone", "watch"))
  note(sprintf("movement while typing, %s file, %s", dev, if (k) "the four" else "the other 47"), gm(check[swapped == k][[paste0("typing_mad_", dev)]]), source = "A8_device_swap_check, m/s2")
note("other people whose watch file records at 20 Hz", check[swapped == FALSE, sum(accel_rate_hz_watch == 20)], source = "A8_device_swap_check")
note("people of the four whose watch file records at 50 Hz", check[swapped == TRUE, sum(accel_rate_hz_watch == 50)], source = "A8_device_swap_check")

o <- check[order(ratio_as_labeled)][, place := .I]
keep(ggplot(o, aes(place, ratio_as_labeled, colour = swapped)) + geom_hline(yintercept = 1, colour = "#c2c2c2") + geom_point(size = 2.8) +
  scale_y_log10(breaks = c(.2, .5, 1, 2, 5, 10)) + scale_x_continuous(breaks = NULL) + scale_colour_manual(values = c(blue, orange), guide = "none") +
  annotate("text", x = 5.5, y = .25, hjust = 0, size = 3.7, colour = ink, label = "IDs 1637 to 1640") +
  labs(x = "51 people, sorted", y = "Watch / phone movement", title = "Watch to phone ratio per person, files as labeled"), "people", 8, 3.4)

long <- rbind(check[, .(activity = "Typing", phone = typing_mad_phone, watch = typing_mad_watch, swapped)],
              check[, .(activity = "Walking", phone = walking_mad_phone, watch = walking_mad_watch, swapped)])
keep(ggplot(long[!is.na(phone) & !is.na(watch)], aes(phone, watch, colour = swapped)) + geom_abline(colour = "#c2c2c2", linetype = 2) + geom_point(size = 2.2, alpha = .85) +
  facet_wrap(~activity) + scale_x_log10() + scale_y_log10() + scale_colour_manual(values = c(blue, orange), labels = c("47 people", "IDs 1637 to 1640")) +
  labs(x = "Movement in the file labeled phone (m/s²)", y = "Movement in the file labeled watch (m/s²)", title = "Movement by file while typing and walking"), "typing", 8, 3.8)

m <- function(l, s) model[labels == l & set == s, ratio]
note("share of the gap between the strict filter and all recordings that the correction closes, %",
     100 * (m("corrected", "S0") - m("as labeled", "S0")) / (m("as labeled", "S2") - m("as labeled", "S0")), source = "A4_mixed_model_device_effect")

pairs <- dcast(rec, session_id + subject_id + activity + activity_group ~ device, value.var = "log_mad")[!is.na(phone) & !is.na(watch)]
a <- pairs[, .(ratio = exp(mean(watch - phone)), people = .N), by = .(activity, activity_group)]
write_csv(a[order(ratio)], file.path(DIR_TAB, "A3d_ratio_by_activity_all_records.csv"))
for (k in c("walking", "jogging", "stairs", "typing", "clapping")) note(paste("watch / phone ratio,", k), a[activity == k, ratio], source = "A3d_ratio_by_activity_all_records")
keep(ggplot(a, aes(ratio, reorder(activity, ratio), fill = activity_group == "non-hand")) + geom_col(width = .65) + geom_vline(xintercept = 1, colour = "#666666", linewidth = .4) +
  geom_text(aes(label = sprintf("%.1f", ratio)), hjust = -.25, size = 3.3, colour = ink) +
  scale_fill_manual(values = c(blue, pale), labels = c("Hand activities", "Whole-body activities")) + scale_x_continuous(limits = c(0, 34), expand = c(0, 0)) +
  labs(x = "Watch / phone movement", y = NULL, title = "Watch to phone ratio by activity"), "activities", 8, 4.6)

numbers <- rbindlist(numbers)
write_csv(numbers, file.path("output", "readme_numbers.csv"))
print(numbers, nrows = 200)
