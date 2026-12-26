# Injury rates in two soccer teams

How precise is an injury rate when a few athletes have most of the injuries? In the training diaries of 50 soccer players there are 47 new injuries in 16,187 sessions, or 2.9 per 1,000. The standard Poisson interval is 2.1 to 3.9. Intervals that take the athlete as the unit are much wider, 1.3 to 5.0 with a bootstrap and 1.7 to 5.1 with a quasi-Poisson model. In simulations with uneven risk they contain the true rate 91% to 93% of the time, and the standard interval 76%.

## Data

The [SoccerMon](https://zenodo.org/records/10033832) players reported their own training sessions and injuries in 2020 and 2021. A new injury is a report for a body part that had no report in the previous 14 days. Several body parts on the same day count once. A window of 7 or 28 days gives 55 or 44 injuries ([sensitivity table](output/tables/B_sensitivity.csv)).

| | Athletes | With an injury | New injuries | Sessions | Rate per 1,000 sessions (95% interval) |
|---|---:|---:|---:|---:|---:|
| Team A | 27 | 11 | 41 | 11,008 | 3.7 (1.4 to 7.1) |
| Team B | 23 | 4 | 6 | 5,179 | 1.2 (0.2 to 2.6) |
| Both | 50 | 15 | 47 | 16,187 | 2.9 (1.3 to 5.0) |

The intervals in this table resample athletes. The two teams overlap, so the data do not settle whether their rates differ. Per 1,000 hours of training, the unit often used in sports medicine, the rate for both teams is 2.4 (1.0 to 4.1).

The injuries are concentrated in a few athletes. One reported 13 of the 47, and 35 of 50 reported none.

<p align="center"><img src="output/figures/athletes.png" width="700" alt="New injuries per athlete, sorted. One athlete has 13, 35 have none"></p>

## Methods

Injuries of the same athlete are not independent, which the standard interval assumes. I compared four intervals for the pooled rate:

- **Exact Poisson:** the standard interval, which treats every session alike.
- **Quasi-Poisson, weeks:** widened by the extra variation between weeks.
- **Quasi-Poisson, athletes:** widened by the extra variation between athletes.
- **Bootstrap, athletes:** resamples whole athletes within each team.

Each was then tested on 2,000 simulated seasons with a known rate, once with the same risk for every athlete and once with a high risk for a few. The definitions and settings are in [methods](docs/methods.md).

## Results

| Method | 95% interval per 1,000 sessions | Coverage, equal risk | Coverage, uneven risk |
|---|---:|---:|---:|
| Exact Poisson | 2.1 to 3.9 | 95% | 76% |
| Quasi-Poisson, weeks | 1.8 to 4.8 | 94% | 74% |
| Quasi-Poisson, athletes | 1.7 to 5.1 | 94% | 93% |
| Bootstrap, athletes | 1.3 to 5.0 | 93% | 91% |

What matters is the unit, not the method. Both athlete-based intervals do well when risk is uneven, and the week-based one does not, although it is almost as wide in these data. With equal risk the exact Poisson interval is the best choice, and the bootstrap is slightly too narrow. The diaries look like the uneven case: the variance between athletes is 3.8 times what a Poisson model expects.

The reports also change over time:

<p align="center"><img src="output/figures/quarters.png" width="780" alt="New injuries and training sessions per quarter. New injuries rise from 12 to 15 in mid-2020 and are between 0 and 4 from the end of 2020, while training reports continue"></p>

The rate is 5.4 per 1,000 sessions in 2020 (athlete bootstrap 2.2 to 9.6) and 1.0 in 2021 (0.2 to 2.2). Two features of the diary matter here. First, 11 of the 47 injuries fall within 14 days of a team's first injury report, when an old problem looks like a new one. Starting the count after those 14 days gives 36 injuries, or 2.3 per 1,000. Second, players do not record injury-free days, so a healthy week and a skipped form look the same. Reporting fatigue is a more likely explanation for the drop than a fivefold improvement in health. None of the intervals accounts for this. A required daily question, "Any injury today?", would separate the two cases.

## Limitations

The injuries are self-reported, without a diagnosis, and 41 of 47 come from one team. The simulation uses one form of uneven risk, so the coverage would differ under another.

## Reproduce

R 4.5 with data.table, jsonlite, MASS, ggplot2 and digest. Step 00 downloads less than 1 MB and checks the file hash. Step 50 rebuilds the figures on this page and [`output/readme_numbers.csv`](output/readme_numbers.csv) from tracked files alone.

```sh
for step in 00_fetch_data 10_prepare 20_rates 30_coverage 40_checks 50_readme; do
  Rscript R/$step.R
done
```

[Methods](docs/methods.md) · [Weekly injuries](output/tables/B_weekly.csv) · [Data source](data/SOURCES.md)
