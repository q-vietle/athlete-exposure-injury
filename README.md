# Injury rates in two soccer teams

How precise is an injury rate when a few athletes have most of the injuries? In the training diaries of 50 soccer players there are 47 new injuries in 16,187 sessions, or 2.9 per 1,000. Resampling whole athletes gives a 95% interval of 1.3 to 5.0, much wider than the standard Poisson interval of 2.1 to 3.9.

Methods: exact Poisson and quasi-Poisson intervals, a cluster bootstrap, and a simulation of interval coverage. R.

## Data and result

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

## Limitations

The injuries are self-reported, without a diagnosis, and 41 of 47 come from one team.

## Deviations from the plan

The [plan](docs/analysis_plan.md) was committed together with the first results, so the commit history cannot show that it came first. The analysis differs from it as follows:

- The 14-day run-in and the rates by calendar year were added after seeing the injury reports.
- Of the three planned simulation checks, only interval coverage is included. The counting rule is tested on small hand-made tables in `R/40_checks.R`.

## Reproduce

R 4.5 with data.table, jsonlite, MASS, ggplot2 and digest. Step 00 downloads less than 1 MB and checks the file hashes. Step 50 rebuilds the figures on this page and [`output/readme_numbers.csv`](output/readme_numbers.csv) from tracked files alone.

```sh
for step in 00_fetch_data 20_surveillance 30_method 40_checks 50_readme; do
  Rscript R/$step.R
done
```

[Weekly injuries](output/tables/B_weekly.csv) · [Data sources](data/SOURCES.md)

A comparison of phone and watch accelerometers that used to be here is now in [phone-watch-accelerometer](https://github.com/q-vietle/phone-watch-accelerometer).
