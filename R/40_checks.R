# Step 40. Tests on hand-made examples, and agreement between the saved tables.

source(file.path("R", "functions.R"))

# A session recorded by two devices counts once. A session of another length on the same day counts separately.
gps <- data.table(player = "A", date = as.IDate("2021-01-01") + 0:1, duration = 90, rpe = 5, sensor = "GPS")
two_devices <- rbind(gps, copy(gps)[, sensor := "HR"])
stopifnot(nrow(count_sessions(two_devices)) == 2,
          nrow(count_sessions(rbind(two_devices, copy(gps[1])[, duration := 60]))) == 3)

# January 1, 2021 belongs to the ISO week that starts on December 28, 2020.
stopifnot(week_start(as.IDate("2021-01-01")) == as.IDate("2020-12-28"))

# Reports of body part "a" on days 0, 14 and 29: day 14 is not new, day 29 is, together with "b".
reports <- data.table(player = "A", date = gps$date[1] + c(0, 14, 29, 29), site = c("a", "a", "a", "b"), major = FALSE)
stopifnot(nrow(find_new_injuries(reports)) == 2, sum(find_new_injuries(reports)$locations) == 3)

# Exact Poisson limits for 0, 1 and 3 events (published limits for 3: 0.6187 and 8.7673).
exact <- exact_poisson(c(0, 1, 3), c(1000, 1000, 1500))
stopifnot(abs(exact$high[1] + log(.025)) < 1e-8, abs(exact$low[2] + log(.975)) < 1e-8,
          abs(exact$low[3] * 1.5 - .6187) < 1e-4, abs(exact$high[3] * 1.5 - 8.7673) < 1e-4,
          is.na(exact_poisson(0, 0)$rate))

# Dispersion by hand: counts 0 and 4 with equal exposure have mean 2, so (4 + 4) / 2 / 1 = 4.
stopifnot(pearson_dispersion(c(0, 4), c(10, 10)) == 4,
          isTRUE(all.equal(quasi_poisson(4, 1000, 4), 4 * exp(c(-1.96, 1.96)))))

# The tables describe the same sessions and injuries.
tab <- function(name) fread(file.path(DIR_TAB, paste0("B_", name, ".csv")))
weekly <- tab("weekly"); teams <- tab("teams"); yearly <- tab("yearly")
stopifnot(all(is.na(weekly$rate) == (weekly$sessions == 0)), !anyDuplicated(weekly, by = c("team", "week")),
          sum(weekly$sessions) == nrow(fread(file.path(DIR_SM, "sessions.csv"))),
          sum(weekly$sessions) == sum(teams$sessions), sum(weekly$events) == sum(teams$events),
          sum(yearly$events, na.rm = TRUE) == sum(teams$events), sum(tab("athlete_counts")$events) == sum(teams$events),
          all.equal(sum(weekly$hours), tab("hours")$hours))
cat("PASS: session, injury, week, interval, dispersion and table checks\n")
