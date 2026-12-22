# Athlete injury rates and wearable-sensor checks

Two analyses of public sports data in R. The first estimates an injury rate from the training diaries of 50 soccer players: 47 new injuries in 16,187 sessions, or 2.9 per 1,000. Resampling whole athletes gives a 95% interval of 1.3 to 5.0, much wider than the standard Poisson interval of 2.1 to 3.9. The second compares phone and watch accelerometers for 51 people. Four people have their two files exchanged in the public release, and correcting them raises the watch-to-phone ratio from 4.0 to 5.1.

Methods: exact Poisson and quasi-Poisson intervals, a cluster bootstrap, a simulation of interval coverage, and linear mixed models.

## 1. Injury rate in two soccer teams

The [SoccerMon](https://zenodo.org/records/10033832) players reported their own training sessions and injuries in 2020 and 2021. A new injury is a report for a body part that had no report in the previous 14 days. Several body parts on the same day count once. A window of 7 or 28 days gives 55 or 44 injuries ([sensitivity table](output/tables/B_sensitivity.csv)).

The injuries are concentrated in a few athletes. One reported 13 of the 47, and 35 of 50 reported none.

<p align="center"><img src="output/figures/athletes.png" width="700" alt="New injuries per athlete, sorted. One athlete has 13, 35 have none"></p>

Injuries of the same athlete are therefore not independent, which the standard interval assumes. I compared three intervals and checked each on 2,000 simulated seasons in which the true rate is known and risk differs between athletes:

| Method | 95% interval per 1,000 sessions | Coverage in the simulation |
|---|---:|---:|
| Exact Poisson | 2.1 to 3.9 | 76% |
| Quasi-Poisson, extra variation between weeks | 1.8 to 4.8 | 74% |
| Bootstrap, resampling athletes | 1.3 to 5.0 | 91% |

The week-based adjustment does not improve coverage, because the extra variation is between athletes. The athlete bootstrap comes closest to 95% and is still slightly too narrow.

The reports also change over time:

<p align="center"><img src="output/figures/quarters.png" width="780" alt="New injuries and training sessions per quarter. Injury reports fall from 15 to between 0 and 4 while training reports continue"></p>

The rate is 5.4 per 1,000 sessions in 2020 (athlete bootstrap 2.2 to 9.6) and 1.0 in 2021 (0.2 to 2.2). Two features of the diary matter here. First, 11 of the 47 injuries fall within 14 days of a team's first injury report, when an old problem looks like a new one. Starting the count after those 14 days gives 36 injuries, or 2.3 per 1,000. Second, players do not record injury-free days, so a healthy week and a skipped form look the same. Reporting fatigue is a more likely explanation for the drop than a fivefold improvement in health. None of the intervals accounts for this. A required daily question, "Any injury today?", would separate the two cases.

## 2. Phone and watch accelerometers

In the [WISDM](https://archive.ics.uci.edu/dataset/507/) study, 51 people did 18 activities with a phone in the trouser pocket and a watch on the wrist. Movement is measured as the mean amplitude deviation of acceleration, and each person gets a ratio of watch to phone.

<p align="center"><img src="output/figures/people.png" width="740" alt="Watch to phone ratio for 51 people with files as labeled. 47 are between 2.9 and 9.4, four are below 0.4"></p>

Four people show the opposite pattern, and their IDs are consecutive: 1637 to 1640. Typing offers a test, since it moves the wrist and leaves the pocket still.

<p align="center"><img src="output/figures/typing.png" width="740" alt="Movement in the phone file against movement in the watch file while typing and walking. Four people sit in the mirrored position"></p>

For these four, the file labeled phone moves during typing and the file labeled watch is still. The sampling rate agrees: the other 47 watches have a median rate of 20 Hz, while the "watch" files of these four run at 50 Hz and their "phone" files at 20 Hz. The data description does not mention an exchange. [Burns and Whyne (2020)](https://arxiv.org/abs/2001.05517) exclude the same four people for absent or duplicated readings.

`R/11_wisdm_tables.R` exchanges the labels back, after which all 51 watches have a median rate of 20 Hz. The original labels are kept as a sensitivity analysis. These ratios come from a mixed model adjusted for activity:

| Recordings kept | Files as labeled | Corrected |
|---|---:|---:|
| All recordings, 51 people | 4.0 (3.7 to 4.4) | 5.1 (4.7 to 5.4) |
| Strict quality filter, 29 people | 6.5 (5.9 to 7.1) | 6.5 (5.9 to 7.1) |

The filter requires 20 Hz from both devices, so it drops the four people under either label. The correction closes about 40% of the gap between the rows. The rest goes with the phone: the ratio is 6.5 for phones at 20 Hz, 4.9 at 25 Hz and 4.5 at 50 Hz. The phone models differ too, so the sampling rate may not be the cause.

A single conversion factor would still be misleading, because the ratio depends on the activity:

<p align="center"><img src="output/figures/activities.png" width="740" alt="Watch to phone ratio by activity. Near one for walking, jogging and stairs, 11 for typing and 30 for clapping"></p>

## Limitations

The injuries are self-reported, without a diagnosis, and 41 of 47 come from one team. The exchange of files is inferred from the recordings. The data authors have not confirmed it. The two studies share no people and are never joined.

## Deviations from the plan

The [plan](docs/analysis_plan.md) was committed together with the first results, so the commit history cannot show that it came first. The analysis differs from it as follows:

- The device labels of subjects 1637 to 1640 are corrected. The planned analysis with the original labels is kept in the tables.
- Three sensor analyses were added after seeing the results: validity judged at each device's own sampling rate, the ratio by phone sampling rate, and the ratio per person.
- The 14-day run-in and the rates by calendar year were added after seeing the injury reports.
- Of the three planned simulation checks, only interval coverage is included. The counting rule is tested on small hand-made tables in `R/40_checks.R`.

## Reproduce

R 4.5 with data.table, jsonlite, MASS, lme4, ggplot2 and digest. Step 00 downloads about 310 MB and checks the file hashes. Step 50 rebuilds the figures on this page and [`output/readme_numbers.csv`](output/readme_numbers.csv) from tracked files alone.

```sh
for step in 00_fetch_data 10_wisdm_reduce 11_wisdm_tables 12_wisdm_analysis 20_surveillance 30_method 40_checks 50_readme; do
  Rscript R/$step.R
done
```

[Mixed models](output/tables/A4_mixed_model_device_effect.csv) · [Evidence for the exchanged files](output/tables/A8_device_swap_check.csv) · [Weekly injuries](output/tables/B_weekly.csv) · [Data sources](data/SOURCES.md)
