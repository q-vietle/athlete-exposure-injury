# Step 20. Injury rates and their intervals.
# Input : counts from step 10
# Output: output/tables/B_{dispersion,nb,pooled,hours,teams,yearly}.csv

source(file.path("R", "functions.R"))
set.seed(SEED)
weekly <- fread(file.path(DIR_TAB, "B_weekly.csv"))
athletes <- fread(file.path(DIR_SM, "athletes.csv"))
sessions <- fread(file.path(DIR_SM, "sessions.csv"))
injuries <- fread(file.path(DIR_SM, "injuries.csv"))[inside == TRUE]

# ---- Is there more variation than a Poisson model allows, between weeks and between athletes?
# The p-value compares the dispersion with 2,000 datasets simulated from the Poisson model.
test_dispersion <- function(counts, label) {
  counts <- counts[sessions > 0]
  observed <- pearson_dispersion(counts$events, counts$sessions, counts$team)
  model <- glm(events ~ team + offset(log(sessions)), poisson(), data = counts)
  simulated <- replicate(2000, pearson_dispersion(rpois(nrow(counts), fitted(model)), counts$sessions, counts$team))
  data.table(unit = label, dispersion = observed, p = (1 + sum(simulated >= observed)) / 2001)
}
dispersion <- rbind(test_dispersion(weekly, "week"), test_dispersion(athletes, "athlete"))
save_table(dispersion, "dispersion")

# Negative binomial model of the weekly counts, against Poisson.
poisson_fit <- glm(events ~ team + offset(log(sessions)), poisson(), data = weekly[sessions > 0])
nb_fit <- MASS::glm.nb(events ~ team + offset(log(sessions)), data = weekly[sessions > 0])
stopifnot(nb_fit$converged)
lr <- max(0, 2 * as.numeric(logLik(nb_fit) - logLik(poisson_fit)))
save_table(data.table(theta = nb_fit$theta, LR = lr, boundary_p = .5 * pchisq(lr, 1, lower.tail = FALSE)), "nb")

# ---- Pooled rate per 1,000 sessions, four intervals
pooled <- four_intervals(athletes$events, athletes$sessions, dispersion[unit == "week", dispersion], athletes$team)
save_table(pooled, "pooled")

# ---- Pooled rate per 1,000 hours of training
set.seed(SEED + 1L)
hours_ci <- athlete_bootstrap(athletes$events, athletes$hours, athletes$team)
save_table(data.table(events = sum(athletes$events), hours = sum(athletes$hours),
                      rate = 1000 * sum(athletes$events) / sum(athletes$hours), low = hours_ci[1], high = hours_ci[2]), "hours")

# ---- Rate by team
teams <- athletes[, {
  ci <- athlete_bootstrap(events, sessions)
  .(athletes = .N, injured = sum(events > 0), events = sum(events), major = sum(major), sessions = sum(sessions),
    rate = 1000 * sum(events) / sum(sessions), low = ci[1], high = ci[2])
}, by = team]
save_table(teams, "teams")

# ---- Rate by calendar year. Both years use the same resampled athletes, which gives an interval for the ratio.
count_year <- function(y) {
  exposure <- sessions[year(date) == y, .(sessions = .N), by = player]
  events <- injuries[year(date) == y, .(events = .N), by = player]
  counts <- merge(athletes[, .(team, player)], merge(exposure, events, by = "player", all = TRUE), by = "player", all.x = TRUE)
  setnafill(counts, fill = 0L, cols = c("sessions", "events"))
  counts[order(team, player)]
}
by_year <- lapply(c(2020, 2021), count_year)
members <- split(seq_len(nrow(by_year[[1]])), by_year[[1]]$team)
year_rate <- function(counts, rows = seq_len(nrow(counts))) 1000 * sum(counts$events[rows]) / sum(counts$sessions[rows])
set.seed(SEED + 2L)
draws <- replicate(2000, {
  rows <- unlist(lapply(members, function(m) m[sample.int(length(m), replace = TRUE)]))
  vapply(by_year, year_rate, 0, rows = rows)
})
rates <- vapply(by_year, year_rate, 0)
interval <- function(x) as.list(setNames(quantile(x, c(.025, .975), names = FALSE), c("low", "high")))
year_row <- function(i, y) data.table(measure = sprintf("rate per 1,000 sessions, %d", y), events = sum(by_year[[i]]$events),
                                      sessions = sum(by_year[[i]]$sessions), estimate = rates[i], as.data.table(interval(draws[i, ])))
save_table(rbind(year_row(1, 2020), year_row(2, 2021),
                 data.table(measure = "rate ratio, 2021 against 2020", events = NA, sessions = NA, estimate = rates[2] / rates[1],
                            as.data.table(interval(draws[2, ] / draws[1, ])))), "yearly")
print(dispersion); print(pooled); print(teams)
