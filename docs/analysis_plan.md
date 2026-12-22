# Analysis plan

Date written: 2026-12-20. The plan and the first results entered the repository in the same commit.

**What had been seen when this plan was fixed.**
The dataset descriptions of both sources had been read.
For SoccerMon, the file layout and basic field distributions of the subjective files had been inspected
(row counts, number of players, records per player-day, number of exactly repeated records,
number of injury report rows per team and year, the list of injury report strings).
This was needed to define the unit of analysis.
No WISDM sensor file had been opened.
No validity proportion, device difference, model estimate, exposure total by week, or injury rate had been computed.

Anything changed after this point is listed in the section "Deviations from the plan" in the README.

The two branches use different datasets. They are never joined. A third, simulated dataset is used only as a method check for Branch B.

---

## Branch A. Sensor sessions (WISDM 2019, real data)

### Units

| Term | Definition |
|---|---|
| Subject | One of the 51 participants (source IDs 1600 to 1650). |
| Session | One subject performing one activity code. The protocol plans 51 x 18 = 918 sessions of 3 minutes. |
| Device | Smartphone (in pocket) or smartwatch (dominant wrist). |
| Stream | One sensor (accelerometer or gyroscope) on one device in one session. Up to 4 streams per session. |
| Device record | One device in one session. Its validity is judged on its accelerometer stream. |

Protocol values used for the thresholds: 180 s per session, nominal 20 Hz (50 ms between samples), so 3,600 samples and 36 five-second epochs per stream.

### Stream processing

1. Timestamps are treated as nanoseconds, as in the documented example. Rows are sorted by timestamp within a stream.
2. Rows that repeat an earlier row exactly (same timestamp and same x, y, z) are counted and removed.
3. Epochs are 5 s long and start at the first timestamp of the stream.
4. An epoch is **complete** if it holds 80 to 120 samples (80% to 120% of the nominal 100).

### Valid device record (all criteria must hold for the accelerometer stream)

| Code | Criterion | Threshold |
|---|---|---|
| C1 | Minimum duration | At least 30 complete epochs (150 s of usable data, 5/6 of the protocol). |
| C2 | Coverage | Complete epochs / epochs spanned from first to last sample >= 0.90. |
| C3 | Sampling rate | Median interval between consecutive samples within 50 ms +/- 10% (45 to 55 ms). |
| C4 | Signal plausibility | Median vector magnitude within 9.81 m/s^2 +/- 30% (6.87 to 12.75), and the magnitude is not constant (SD > 0). |

C4 stands in for a wear check. A supervised 3-minute task has no non-wear periods to detect, so the check asks only whether the stream looks like a working accelerometer under gravity.

A device record with no rows at all is **missing**.
Gyroscope streams get the same C1 to C3 checks. They are reported but are not required for the primary outcome.

### Outcome

Mean amplitude deviation (MAD) of the accelerometer vector magnitude r = sqrt(x^2 + y^2 + z^2).
In each 5-s epoch that holds at least 20 samples, MAD = mean(|r - mean(r)|).
The stream summary is the mean of the epoch MADs, in m/s^2.
The outcome is computed the same way for valid and invalid records, so the sensitivity analysis changes only which records are included.
Models use the natural log of MAD.

### Device difference

For sessions in which both device records are valid: d = log(MAD watch) - log(MAD phone).
Report the geometric mean ratio exp(mean d) and the 95% limits of agreement exp(mean d +/- 1.96 SD d), overall and by activity group.
Activity groups follow the dataset description: non-hand-oriented (walking, jogging, stairs, standing, kicking), hand-oriented general (dribbling, catch, typing, writing, clapping, brushing teeth, folding clothes), hand-oriented eating (pasta, soup, sandwich, chips, drinking).
Sitting is not assigned in the description. It is placed in the non-hand-oriented group.

### Mixed models (lme4, REML)

- M1: `log(MAD) ~ device + activity + (1 | subject) + (1 | subject:activity)`.
  The device coefficient is the mean log ratio watch / phone averaged over the 18 activities.
- M2: `log(MAD) ~ activity + activity_group:device + (1 | subject) + (1 | subject:activity)`.
  It gives one device effect per activity group.

The session random intercept is identified because a session has two device records.
95% intervals are Wald intervals from the model standard errors.

### Sensitivity to dropping records

| Set | Records included |
|---|---|
| S0 | Every device record that has an outcome. No validity filter. |
| S1 | Valid device records only. A session may keep one device. |
| S2 | Sessions in which both device records are valid (complete pairs). |
| S3 | As S2, and both gyroscope streams also pass C1 to C3. |

For each set: number of records, sessions and subjects; the M1 device coefficient with its interval; the M2 group effects; the three variance components.
The device estimate is called **sensitive** if the S2 estimate falls outside the S0 95% interval, or if a variance component changes by more than 25% from S0 to S2.

### Designed-missingness stress test (secondary)

Start from S2. Delete 20% of watch records on average under three mechanisms, 200 replicates each, fixed seed:

- MCAR: every watch record has the same deletion probability.
- MAR: deletion probability depends on the phone value of the same session (lower phone MAD, more deletion; logit slope -1.5 per SD of log MAD).
- MNAR: deletion probability depends on the watch value itself (same slope).

Refit M1 on (i) all remaining records and (ii) complete pairs only.
Report the mean change in the device coefficient relative to the S2 fit, with its Monte Carlo standard error.

---

## Branch B. Injury surveillance (SoccerMon subjective reports, real data)

### Units

| Term | Definition |
|---|---|
| Athlete | One anonymised player ID in `training-load/session.json`. |
| Session record | One entry in a player's list: date, duration (min), RPE. The source has no session ID and no time of day. |
| Athlete-exposure (AE) | One athlete taking part in one session (training or match), as self-reported with duration > 0. |
| Injury report | One row of `injury/injury.csv`: athlete, date, one or more body locations each marked minor or major. |

### Exposure counting rule

An AE is one distinct (athlete, date, duration, RPE) combination with duration > 0.
Records of the same athlete and date that are identical in duration and RPE are treated as repeated recordings of one session and count once.
Different records on the same date count as different sessions.
The same rule applies to any table that has several recordings of one session, for example one row per sensor: recordings are collapsed to the session before counting.

Sensitivity definitions for the denominator:

- every record counts (upper bound);
- at most one exposure per athlete-day (lower bound).

### Injury onset rule

Reports repeat while a problem lasts, so report rows are not events.
For an athlete and a body location, a report is a **new location onset** if the athlete's previous report of that location is more than 14 days earlier, or if there is none.
The primary event is the **injury-onset event**: an athlete-date with at least one new location onset. It counts once, whatever the number of locations.
Secondary counts: location onsets; onset events that include a location marked major.
Sensitivity: gaps of 7 and 28 days.

### Rates

- Week: ISO 8601 week, Monday to Sunday.
- Surveillance window per team: first to last ISO week with at least one AE.
- Weekly rate = 1,000 x onset events in the week / AEs in the week. It is undefined when the week has no AE.
- Pooled rate = 1,000 x onset events in the window / AEs in the window. Onset events outside the window are counted and listed but enter no rate.
- Interval: exact Poisson (Garwood) 95% interval, lower = qchisq(0.025, 2x) / 2 and upper = qchisq(0.975, 2x + 2) / 2 for a count x, divided by AEs and multiplied by 1,000. Lower limit 0 when x = 0.

### Overdispersion checks

1. Weekly counts: Poisson GLM with team as covariate and offset log(AE). Pearson statistic / residual df, with a p-value from 2,000 parametric simulations under the fitted Poisson model (fixed seed), because the counts are sparse.
2. Athlete counts: Poisson GLM with team and offset log(AE per athlete). Same statistic and simulated p-value.
3. Negative binomial fit to the weekly counts (MASS::glm.nb) with a likelihood-ratio test against Poisson, if it converges.

If either Pearson dispersion exceeds 1.5, two further intervals for the pooled rate are shown next to the exact one and the README says that the Poisson interval is too narrow:

- quasi-Poisson: log-scale Wald interval with the standard error inflated by the square root of the weekly dispersion;
- athlete-cluster bootstrap: athletes resampled with replacement within team, 2,000 replicates, percentile interval, fixed seed.

### Interpretation

Numerator and denominator are both voluntary self-reports.
There is no diagnosis, no time-loss information and no link from an injury to a session.
Injury report rows are unevenly spread (139 of 162 rows come from Team A in 2020).
The result is a reported-onset rate per reported exposure. It is not an estimate of true injury incidence and it is not used to predict injury.

---

## Method check for Branch B (simulated data, fixed seed)

Purpose: a dataset with a known answer, with device records, to check the counting rule and the intervals.
It has its own IDs (prefix `SIM-`), its own provenance file, and no key in common with either real dataset.

Design: 40 athletes, 30 weeks, 5 team sessions per week, attendance probability 0.85.
Every attended athlete-session is recorded by a GPS unit. A heart-rate strap also records it with probability 0.60.
So a session has one or two sensor rows and still one exposure.
True rate: 8 injuries per 1,000 AEs.
Two scenarios: (P) every AE has the same risk; (O) each athlete has a gamma frailty with mean 1 and shape 0.5, which gives overdispersion between athletes.

Checks:

1. The exposure count from the device-record table equals the number of attended athlete-sessions. The naive row count is larger by the known factor.
2. The pipeline's pooled rate and interval on the saved dataset, next to the true rate.
3. Coverage of the nominal 95% intervals (exact Poisson, quasi-Poisson, athlete-cluster bootstrap) over 2,000 simulated seasons per scenario, with Monte Carlo standard errors.

---

## Tests

- Exposure rule on a hand-made table: a session with two sensors counts once; adding a second sensor to every session leaves the count unchanged; adding a new session raises it by one.
- Rate and exact interval on hand-calculated cases: x = 0 (upper limit -log(0.025)), x = 1 (lower limit -log(0.975)), x = 3 with 1,500 AEs (published table limits 0.6187 and 8.7673 for the count).
- Session validity on hand-made streams: a clean 180 s stream passes; streams that are too short, have dropped samples, have a long gap, run at the wrong rate, or are flat fail on the intended criterion; boundary cases at the thresholds.
- Injury onset rule on hand-made reports at the 14-day boundary.
- ISO week assignment across a year boundary.
- Separation: ID sets of the three datasets are disjoint and no derived table mixes sources.
