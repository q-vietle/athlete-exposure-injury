# Counting rules and interval methods, used by steps 10 to 40.

library(data.table)
source(file.path("R", "paths.R"))
setDTthreads(2)

# Monday of the ISO week that contains each date.
week_start <- function(date) {
  as.IDate(date) - ((as.POSIXlt(as.Date(date))$wday + 6L) %% 7L)
}

# One row per training session. Records of a player that agree in date, duration and effort (RPE)
# are repeated recordings of one session.
count_sessions <- function(records) {
  unique(records[duration > 0], by = c("player", "date", "duration", "rpe"))
}

# New injuries: a body part counts as new if the player did not report it in the previous `gap` days.
# Several new body parts on one day are one injury.
find_new_injuries <- function(reports, gap = 14) {
  daily <- reports[, .(major = any(major)), by = .(player, date, site)]
  setorder(daily, player, site, date)
  daily[, is_new := seq_len(.N) == 1 | as.integer(date - shift(date)) > gap, by = .(player, site)]
  daily[is_new == TRUE, .(locations = .N, major = any(major)), by = .(player, date)]
}

# Rate per 1,000 units of exposure with the exact Poisson (Garwood) 95% interval.
exact_poisson <- function(events, exposure) {
  exposure[exposure == 0] <- NA_real_
  data.table(rate = 1000 * events / exposure,
             low  = 500 * qchisq(.025, 2 * events) / exposure,
             high = 500 * qchisq(.975, 2 * events + 2) / exposure)
}

# Pearson dispersion around a common rate in each team. A value of 1 is what a Poisson model expects.
pearson_dispersion <- function(events, exposure, team = rep("all", length(events))) {
  expected <- exposure * ave(events, team, FUN = sum) / ave(exposure, team, FUN = sum)
  sum((events - expected)^2 / pmax(expected, 1e-12)) / (length(events) - uniqueN(team))
}

# Log-scale Wald interval with the standard error inflated by the dispersion.
quasi_poisson <- function(total_events, total_exposure, dispersion) {
  rate <- 1000 * total_events / total_exposure
  if (total_events == 0) return(c(0, NA))
  rate * exp(c(-1, 1) * 1.96 * sqrt(dispersion / total_events))
}

# Percentile interval that resamples whole athletes within each team.
athlete_bootstrap <- function(events, exposure, team = rep("all", length(events)), replicates = 2000L) {
  totals <- Reduce(`+`, lapply(split(seq_along(events), team), function(members) {
    size <- length(members)
    drawn <- matrix(members[sample.int(size, replicates * size, replace = TRUE)], nrow = size)
    rbind(colSums(matrix(events[drawn], nrow = size)), colSums(matrix(exposure[drawn], nrow = size)))
  }))
  quantile(1000 * totals[1, ] / totals[2, ], c(.025, .975), names = FALSE)
}

# The four intervals for one pooled rate. `events` and `exposure` hold one value per athlete.
four_intervals <- function(events, exposure, week_dispersion, team = rep("all", length(events))) {
  total <- sum(events)
  exact <- exact_poisson(total, sum(exposure))
  weeks <- quasi_poisson(total, sum(exposure), week_dispersion)
  athletes <- quasi_poisson(total, sum(exposure), pearson_dispersion(events, exposure, team))
  resampled <- athlete_bootstrap(events, exposure, team)
  data.table(method = c("Exact Poisson", "Quasi-Poisson, weeks", "Quasi-Poisson, athletes", "Bootstrap, athletes"),
             rate = exact$rate,
             low  = c(exact$low, weeks[1], athletes[1], resampled[1]),
             high = c(exact$high, weeks[2], athletes[2], resampled[2]))
}

save_table <- function(x, name) fwrite(x, file.path(DIR_TAB, paste0("B_", name, ".csv")))
