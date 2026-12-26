# Step 50. Figures of the README and output/readme_numbers.csv.
# Input : output/tables/*.csv (all tracked, so this step needs no download)
# Output: output/figures/{athletes,quarters}.png, output/readme_numbers.csv

suppressPackageStartupMessages({library(data.table); library(ggplot2)})
source(file.path("R", "paths.R"))
blue <- "#257de0"; orange <- "#f47230"; pale <- "#b9cfe8"; ink <- "#191919"
theme_set(theme_minimal(base_size = 11) + theme(
  panel.grid = element_blank(), axis.line.x = element_line(colour = "#c2c2c2"), text = element_text(colour = ink),
  axis.text = element_text(colour = "#666666"), axis.title = element_text(colour = "#666666"),
  plot.title = element_text(face = "bold", size = 12), plot.title.position = "plot", strip.text = element_text(hjust = 0, colour = ink),
  legend.position = "top", legend.justification = "left", legend.title = element_blank()))
tab <- function(name) fread(file.path(DIR_TAB, paste0(name, ".csv")))
keep <- function(plot, name, width, height) ggsave(file.path(DIR_FIG, paste0(name, ".png")), plot, width = width, height = height, dpi = 200, bg = "white")
numbers <- list()
note <- function(name, value, low = NA, high = NA, source) numbers[[length(numbers) + 1L]] <<-
  data.table(name = name, value = signif(value, 5), low = signif(as.numeric(low), 5), high = signif(as.numeric(high), 5), source = source)

# ---- Injuries and sessions
teams <- tab("B_teams"); pooled <- tab("B_pooled"); hours <- tab("B_hours"); spread <- tab("B_dispersion")
coverage <- tab("B_coverage"); sensitivity <- tab("B_sensitivity"); yearly <- tab("B_yearly")
note("new injuries", sum(teams$events), source = "B_teams")
note("training sessions", sum(teams$sessions), source = "B_teams")
note("hours of training", hours$hours, source = "B_hours")
note("rate per 1,000 hours, athlete bootstrap", hours$rate, hours$low, hours$high, "B_hours")
for (i in seq_len(nrow(teams))) {
  note(paste("new injuries,", teams$team[i]), teams$events[i], source = "B_teams")
  note(paste("rate per 1,000 sessions,", teams$team[i]), teams$rate[i], teams$low[i], teams$high[i], "B_teams, athlete bootstrap")
}
for (i in seq_len(nrow(spread))) note(paste("Pearson dispersion between", c(week = "weeks", athlete = "athletes")[spread$unit[i]]), spread$dispersion[i], source = "B_dispersion")
for (i in seq_len(nrow(pooled))) note(paste("rate per 1,000 sessions,", pooled$method[i]), pooled$rate[i], pooled$low[i], pooled$high[i], "B_pooled")
for (i in seq_len(nrow(coverage))) note(sprintf("coverage of the 95%% interval, %%, risk %s, %s", coverage$risk[i], coverage$method[i]), 100 * coverage$coverage[i], source = "B_coverage")
for (g in c(7, 14, 28)) note(sprintf("new injuries with a gap of %d days", g), sensitivity[gap == g & unit == "distinct sessions", events], source = "B_sensitivity")
run_in <- sensitivity[unit %like% "run-in"]
note("new injuries after a 14-day run-in", run_in$events, source = "B_sensitivity")
note("rate per 1,000 sessions after a 14-day run-in", run_in$rate, run_in$low, run_in$high, "B_sensitivity, exact interval")
for (i in seq_len(nrow(yearly))) note(yearly$measure[i], yearly$estimate[i], yearly$low[i], yearly$high[i], "B_yearly, athlete bootstrap")

# ---- Figure: injuries per athlete
athletes <- tab("B_athlete_counts")
note("athletes", nrow(athletes), source = "B_athlete_counts")
note("athletes without a new injury", sum(athletes$events == 0), source = "B_athlete_counts")
note("new injuries of the most injured athlete", max(athletes$events), source = "B_athlete_counts")
keep(ggplot(athletes, aes(rank, events)) + geom_col(fill = blue, width = .8) + scale_x_continuous(breaks = c(1, 10, 20, 30, 40, 50)) +
  scale_y_continuous(expand = c(0, 0), limits = c(0, 15)) +
  labs(x = "50 athletes, sorted", y = "New injuries", title = "New injuries per athlete"), "athletes", 8, 2.6)

# ---- Figure: reports per quarter
weekly <- tab("B_weekly")
weekly[, quarter := sprintf("%d Q%d", year(as.IDate(week)), quarter(as.IDate(week)))]
quarters <- weekly[, .(`New injuries reported` = sum(events), `Training sessions reported` = sum(sessions)), keyby = quarter]
note("new injuries, first quarter of 2020", quarters$`New injuries reported`[1], source = "B_weekly")
keep(ggplot(melt(quarters, id.vars = "quarter"), aes(quarter, value, fill = variable)) + geom_col(width = .65) +
  geom_text(aes(label = format(value, big.mark = ",", trim = TRUE)), vjust = -.4, size = 3.2, colour = ink) +
  facet_wrap(~variable, scales = "free_y") + scale_fill_manual(values = c(orange, pale), guide = "none") +
  scale_y_continuous(breaks = NULL, expand = expansion(c(0, .15))) +
  labs(x = NULL, y = NULL, title = "Injury reports fall while training reports continue") +
  theme(axis.text.x = element_text(angle = 40, hjust = 1)), "quarters", 8, 3.6)

numbers <- rbindlist(numbers)
write_csv(numbers, file.path("output", "readme_numbers.csv"))
print(numbers, nrows = 200)
