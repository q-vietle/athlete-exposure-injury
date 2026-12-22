# Two sports data sets, person by person

One study compares a phone with a watch. The other counts football injuries. In both, the average hides something that only shows up one person at a time.

## 1. Phone against watch

51 people did 18 activities with a phone in the trouser pocket and a watch on the wrist. On average the watch recorded 4.0 times as much movement. Here is each person:

<p align="center"><img src="output/figures/people-1.png" width="760" alt="Ratio of watch to phone movement for 51 people. 47 are between 3 and 10, four are below 0.4"></p>

Four people are upside down, and they have neighbouring numbers: 1637 to 1640. Typing makes a good test of what is going on, because the wrist moves and the pocket does not.

<p align="center"><img src="output/figures/typing-1.png" width="760" alt="Movement in the phone file against movement in the watch file while typing and walking. Four people sit in the mirrored position"></p>

For these four the "phone" is busy and the "watch" lies still. **Their two files look swapped.** The recording speed says the same. The data description does not mention it, but [another paper](https://arxiv.org/abs/2001.05517) leaves out exactly these four people because of errors in data collection.

That also explains part of another puzzle. A strict quality filter raises the ratio from 4.0 to 6.5, while a softer one barely moves it.

<p align="center"><img src="output/figures/filters-1.png" width="760" alt="Watch to phone ratio under three filters, before and after swapping four people back"></p>

With the four swapped back, all recordings give 5.0. About 40% of the jump comes from them: the strict filter drops them and the softer one keeps them. What is left of the gap goes with the phones: the filter keeps only those that record 20 times a second, and they have the largest ratio.

One number is not enough in any case:

<p align="center"><img src="output/figures/activities-1.png" width="760" alt="Ratio by activity. Near one for walking, jogging and stairs, above ten for clapping, brushing teeth and typing"></p>

A team that wants to replace the watch with a phone needs the ratio for its own sport.

## 2. Injuries per 1,000 training sessions

Two football teams reported 47 new injuries in 16,187 sessions, or 2.9 per 1,000. How certain is that? The usual interval assumes that every report is independent:

| Method | 95% interval |
|---|---:|
| Standard | 2.1 to 3.9 |
| Allowing for extra variation between weeks | 1.8 to 4.8 |
| **Resampling whole athletes** | **1.3 to 5.0** |

The last one fits these data best, because one athlete reported 13 of the 47 injuries and 35 of 50 reported none.

<p align="center"><img src="output/figures/athletes-1.png" width="700" alt="New injuries per athlete, sorted. One athlete has 13, 35 have none"></p>

The reports are just as uneven over time:

<p align="center"><img src="output/figures/quarters-1.png" width="800" alt="New injuries and training sessions reported per quarter. Injury reports fall from 15 to between 0 and 4 while training reports continue"></p>

In 2020 there are 5.4 injuries per 1,000 sessions, in 2021 only 1.0, while the players go on reporting their training. Perhaps both teams became much healthier. More likely they got tired of the injury form. Nobody has to write "no injury today", so the file cannot tell. None of the intervals above covers that.

## What I would ask the teams

- One required question a day: "Any injury? Yes or no." Then silence means something.
- Ten seconds of typing at the start of a sensor study, to check which file is which device.

## How far this goes

The injuries are self-reported and come from two teams, mostly from one. They are not diagnoses. The two studies are unrelated and never joined.

The interval methods were also tried on 2,000 generated seasons with a known rate. When risk differs between athletes, the standard interval contained the true rate only 76% of the time and the athlete-based one 91%, so even the wide interval is a little optimistic. The generated data are used nowhere else.

<details>
<summary>Files and how to run it</summary>

[Device model](output/tables/A4_mixed_model_device_effect.csv) (files as labelled) · [Sensor checks](output/tables/A1_validity_by_device.csv) · [Weekly injuries](output/tables/B_weekly.csv) · [Sensitivity to definitions](output/tables/B_sensitivity.csv) · [Analysis plan](docs/analysis_plan.md) · [Sources](data/SOURCES.md)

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

The plan also described a simulated season as an example. I removed it.

</details>
