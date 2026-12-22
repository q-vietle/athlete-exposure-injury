# Two ways sports data can mislead

**1. Quality filters can change the answer.** In a real study of 51 people wearing a phone and a watch, the watch recorded 4.0 times as much movement as the phone. After standard sensor checks removed bad recordings, the ratio became 6.5, because only 29 people were left.

**2. Injury rates look more certain than they are.** Two football teams reported 47 new injuries in 16,187 sessions, or 2.9 per 1,000. The usual 95% interval is 2.1 to 3.9. Allowing for repeated reports from the same athletes, it is **1.3 to 5.0**.

![Watch to phone ratio by which recordings are kept](output/figures/fig_A_device_effect_sensitivity.png)

## 1. Phone against watch

| Recordings kept | People | Watch / phone ratio |
|---|---:|---:|
| All | 51 | 4.0 |
| Both devices pass every check | 29 | 6.5 |
| Both pass a check adjusted to each device's own sampling rate | 51 | 4.3 |

Phones failed far more often than watches: 53% of planned phone recordings passed against 85% for watches. Most failures came from one rule about sampling rate. Judging each device against its own rate kept everyone and brought the ratio back near the first value. I added that last comparison after seeing the results, so I treat it as an explanation, not proof.

**What I would tell a team:** report the result with and without the filter, and check who the filter removes.

## 2. Injuries per 1,000 sessions

| Method | 95% interval |
|---|---:|
| Standard Poisson | 2.1 to 3.9 |
| Allowing for extra variation between weeks | 1.8 to 4.8 |
| **Resampling whole athletes** | **1.3 to 5.0** |

The standard interval assumes that every report is independent. Here the counts vary about three times as much as that assumption allows. The teams also differ: 3.7 per 1,000 in one and 1.2 in the other.

I checked the methods on 2,000 generated seasons with a known rate. When risk differs between athletes, the standard interval contained the true rate only 76% of the time and the athlete-based one 91%. So even the wider interval is a little optimistic.

![Weekly reported injuries](output/figures/weekly.png)

Orange marks show weeks with no sessions. Their rate is undefined, so they are shown instead of being counted as zero.

## Limits

The injuries are self-reported and concentrated in one team and one year. They are not diagnoses. The phone and watch study is unrelated to the football teams; the two are never joined. The variance estimate for sessions in the main model is zero, so I treat its intervals as descriptive.

## Files

[Device model](output/tables/A4_mixed_model_device_effect.csv) · [Sensor checks](output/tables/A1_validity_by_device.csv) · [Weekly injuries](output/tables/B_weekly.csv) · [Sensitivity to definitions](output/tables/B_sensitivity.csv) · [Analysis plan](docs/analysis_plan.md) · [Sources](data/SOURCES.md)

## Run it

R 4.5 with data.table, jsonlite, MASS, lme4, ggplot2 and digest. The first step downloads both public datasets ([WISDM](https://archive.ics.uci.edu/dataset/507/), [SoccerMon](https://zenodo.org/records/10033832)) and checks their hashes.

```sh
Rscript R/00_fetch_data.R
Rscript R/10_wisdm_reduce.R
Rscript R/11_wisdm_tables.R
Rscript R/12_wisdm_analysis.R
Rscript R/20_surveillance.R
Rscript R/30_method.R
Rscript R/40_checks.R
```

The plan also described a separate simulated season as an example. I removed it: only the method check above uses generated data.
