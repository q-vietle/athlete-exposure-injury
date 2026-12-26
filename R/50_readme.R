# Step 50. Figures of the README and output/readme_numbers.csv.
# Input : output/tables/*.csv (all tracked, so this step needs no download)
# Output: output/figures/{athletes,quarters}.png, output/readme_numbers.csv

suppressPackageStartupMessages({library(data.table); library(ggplot2)})
source(file.path("R", "paths.R"))
source(file.path("R", "fn_plot.R"))
blue <- "#257de0"; orange <- "#f47230"; pale <- "#b9cfe8"; grey <- "#9a9a9a"; ink <- "#191919"
theme_set(theme_minimal(base_size = 11) + theme(
  panel.grid = element_blank(), axis.line.x = element_line(colour = "#c2c2c2"), text = element_text(colour = ink),
  axis.text = element_text(colour = "#666666"), axis.title = element_text(colour = "#666666"),
  plot.title = element_text(face = "bold", size = 12), plot.title.position = "plot", strip.text = element_text(hjust = 0, colour = ink),
  legend.position = "top", legend.justification = "left", legend.title = element_blank()))
tab <- function(name) fread(file.path(DIR_TAB, paste0(name, ".csv")))
keep <- function(plot, name, width, height) save_png(plot, file.path(DIR_FIG, paste0(name, ".png")), width, height)
numbers <- list()
note <- function(name, value, low = NA, high = NA, source) numbers[[length(numbers) + 1L]] <<-
  data.table(name = name, value = signif(value, 5), low = signif(as.numeric(low), 5), high = signif(as.numeric(high), 5), source = source)

# ----------------------------------------------------------------------------- injuries
teams <- tab("B_teams"); pooled <- tab("B_pooled"); cover <- tab("B_coverage"); sens <- tab("B_sensitivity"); years <- tab("B_yearly")
note("new injuries", sum(teams$events), source = "B_teams")
note("training sessions", sum(teams$AE), source = "B_teams")
spread <- tab("B_dispersion")
for (i in seq_len(nrow(spread))) note(paste("Pearson dispersion between", c(week = "weeks", athlete = "athletes")[spread$unit[i]]), spread$phi[i], source = "B_dispersion")
for (i in seq_len(nrow(teams))) note(paste("new injuries,", teams$team[i]), teams$events[i], source = "B_teams")
for (i in seq_len(nrow(pooled))) note(paste("rate per 1,000 sessions,", pooled$method[i]), pooled$rate[i], pooled$low[i], pooled$high[i], "B_pooled")
for (i in seq_len(nrow(cover))) note(sprintf("coverage of the 95%% interval, %%, scenario %s, %s", cover$scenario[i], cover$method[i]), 100 * cover$coverage[i], source = "B_coverage")
for (g in c(7, 14, 28)) note(sprintf("new injuries with a gap of %d days", g), sens[gap == g & unit == "distinct sessions", events], source = "B_sensitivity")
run <- sens[unit %like% "run-in"]
note("new injuries after a 14-day run-in", run$events, source = "B_sensitivity")
note("rate per 1,000 sessions after a 14-day run-in", run$rate, run$low, run$high, "B_sensitivity, exact interval")
for (i in seq_len(nrow(years))) note(years$measure[i], years$estimate[i], years$low[i], years$high[i], "B_yearly, athlete bootstrap")

p <- tab("B_athlete_counts")
note("athletes", nrow(p), source = "B_athlete_counts")
note("athletes without a new injury", sum(p$events == 0), source = "B_athlete_counts")
note("new injuries of the most injured athlete", max(p$events), source = "B_athlete_counts")
keep(ggplot(p, aes(rank, events)) + geom_col(fill = blue, width = .8) + scale_x_continuous(breaks = c(1, 10, 20, 30, 40, 50)) +
  scale_y_continuous(expand = c(0, 0), limits = c(0, 15)) +
  labs(x = "50 athletes, sorted", y = "New injuries", title = "New injuries per athlete"), "athletes", 8, 2.6)

w <- tab("B_weekly")
w[, quarter := sprintf("%d Q%d", year(as.IDate(week)), quarter(as.IDate(week)))]
q <- w[, .(`New injuries reported` = sum(events), `Training sessions reported` = sum(AE)), keyby = quarter]
note("new injuries, first quarter of 2020", q$`New injuries reported`[1], source = "B_weekly")
keep(ggplot(melt(q, id.vars = "quarter"), aes(quarter, value, fill = variable)) + geom_col(width = .65) +
  geom_text(aes(label = format(value, big.mark = ",", trim = TRUE)), vjust = -.4, size = 3.2, colour = ink) +
  facet_wrap(~variable, scales = "free_y") + scale_fill_manual(values = c(orange, pale), guide = "none") +
  scale_y_continuous(breaks = NULL, expand = expansion(c(0, .15))) +
  labs(x = NULL, y = NULL, title = "Injury reports fall while training reports continue") +
  theme(axis.text.x = element_text(angle = 40, hjust = 1)), "quarters", 8, 3.6)

numbers <- rbindlist(numbers)
write_csv(numbers, file.path("output", "readme_numbers.csv"))
print(numbers, nrows = 200)
