# Methods

## Definitions

| Term | Definition |
|---|---|
| Session | One combination of athlete, date, duration and effort rating (RPE) with a duration above zero. Records that agree in all four are repeated recordings and count once. The source has no session ID and no time of day. |
| Injury report | One row of the injury file: athlete, date and one or more body parts, each marked minor or major. |
| New injury | A day on which an athlete reports at least one body part that the same athlete did not report in the previous 14 days. Several new body parts on one day count once. |
| Week | ISO 8601 week, Monday to Sunday. |
| Study period of a team | From the week of its first session to the week of its last session. |

Reports repeat while a problem lasts, so the rows of the injury file are not separate injuries.

## Rates

A rate is 1,000 times the number of new injuries divided by the number of sessions, or by the hours of training. For the pooled rate per 1,000 sessions there are four 95% intervals:

- **Exact Poisson:** the Garwood interval, from chi-squared quantiles.
- **Quasi-Poisson:** a Wald interval on the log scale, with the standard error multiplied by the square root of the Pearson dispersion. The dispersion is computed once between weeks and once between athletes, around a common rate in each team.
- **Bootstrap:** athletes are drawn with replacement within each team, 2,000 times, with percentile limits.

The rates by team, by year and per 1,000 hours have bootstrap intervals only. For the ratio of the two years, both years use the same drawn athletes.

The p-value of a dispersion compares it with 2,000 datasets simulated from the Poisson model. A negative binomial model of the weekly counts is a second check on extra variation.

## Coverage simulation

Each simulated season has 40 athletes, 30 weeks and five sessions a week, with an 85% chance of attending. The true rate is 8 per 1,000 sessions, which gives about as many injuries as the diaries have. There are 2,000 seasons in each of two settings:

- **Equal risk:** every session of every athlete has the same risk.
- **Uneven risk:** the risk of an athlete is multiplied by a draw from a gamma distribution with mean 1 and shape 0.5.

Coverage is the share of seasons in which the interval contains the true rate. Its Monte Carlo standard error is at most one percentage point.

## Sensitivity

The number of injuries is repeated with gaps of 7 and 28 days. The number of sessions is repeated with every record counted, and with at most one session per athlete and day. One more row starts counting 14 days after the first injury report of each team.

## Analyses chosen after seeing the data

The 14-day start, the rates by year, by team and per 1,000 hours, and the quasi-Poisson interval between athletes were added after the first results. They describe the data and are not tests of hypotheses set in advance.

## Tests

`R/40_checks.R` tests the counting rules, the ISO weeks, the exact interval and the dispersion on small examples with known answers. It also checks that the saved tables describe the same sessions and injuries.
