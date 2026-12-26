# Step 30. How often does each interval contain the true rate?
# Seasons are simulated in memory with a known rate of 8 per 1,000 sessions. No athlete records are used.
# Output: output/tables/B_coverage.csv

source(file.path("R", "functions.R"))
set.seed(SEED)
TRUE_RATE <- 8; ATHLETES <- 40; WEEKS <- 30; SESSIONS_PER_WEEK <- 5; SEASONS <- 2000

simulate_season <- function(risk_differs) {
  attended <- matrix(runif(ATHLETES * WEEKS * SESSIONS_PER_WEEK) < .85, nrow = ATHLETES)
  # Gamma distribution with mean 1: most athletes have a low risk and a few a high one.
  relative_risk <- if (risk_differs) rgamma(ATHLETES, shape = .5, rate = .5) else rep(1, ATHLETES)
  injuries <- matrix(rpois(length(attended), TRUE_RATE / 1000 * relative_risk), nrow = ATHLETES) * attended
  by_week <- function(x) colSums(matrix(x, nrow = ATHLETES * SESSIONS_PER_WEEK))
  result <- four_intervals(rowSums(injuries), rowSums(attended), pearson_dispersion(by_week(injuries), by_week(attended)))
  setNames(result$low <= TRUE_RATE & result$high >= TRUE_RATE, result$method)
}
coverage <- rbindlist(lapply(c(FALSE, TRUE), function(risk_differs) {
  share <- rowMeans(replicate(SEASONS, simulate_season(risk_differs)))
  data.table(risk = if (risk_differs) "differs between athletes" else "equal", method = names(share),
             seasons = SEASONS, coverage = share, mcse = sqrt(share * (1 - share) / SEASONS))
}))
save_table(coverage, "coverage")
print(coverage)
