# Step 10. From the raw diaries to counts of sessions and new injuries.
# Input : data/raw/soccermon (step 00)
# Output: data/derived/soccermon/{sessions,injuries,athletes}.csv (individual records, not tracked)
#         output/tables/B_{weekly,athlete_counts,sensitivity}.csv

source(file.path("R", "functions.R"))
folder <- file.path(DIR_RAW_SM, "unpacked", "subjective")

# ---- Training sessions
diary <- jsonlite::fromJSON(file.path(folder, "training-load", "session.json"), simplifyVector = FALSE)
records <- rbindlist(lapply(diary, function(player) rbindlist(lapply(player, as.data.table), fill = TRUE)),
                     idcol = "player", fill = TRUE)
records[, date := as.IDate(date, "%d.%m.%Y")]
records[, team := sub("-.*", "", player)]
records[, week := week_start(date)]
stopifnot(!anyNA(records[, .(date, player, duration, rpe)]))
sessions <- count_sessions(records)

# ---- Injury reports: one row per body part
raw_reports <- read.csv(file.path(folder, "injury", "injury.csv"))
reports <- rbindlist(lapply(seq_len(nrow(raw_reports)), function(i) {
  sites <- unlist(jsonlite::fromJSON(raw_reports$type[i]))
  data.table(player = raw_reports$player_name[i], date = as.IDate(raw_reports$timestamp[i], "%d.%m.%Y"),
             site = names(sites), major = sites == "major")
}))
stopifnot(!anyNA(reports), all(reports$player %in% records$player))

# Weeks from the first to the last session of each team. Injuries outside them do not enter a rate.
team_weeks <- sessions[, .(week = seq(min(week), max(week), by = "week")), by = team]
label_injuries <- function(gap) {
  injuries <- find_new_injuries(reports, gap)
  injuries[, c("team", "week") := .(sub("-.*", "", player), week_start(date))]
  injuries[, inside := FALSE]
  injuries[team_weeks, on = .(team, week), inside := TRUE]
  injuries
}
injuries <- label_injuries(14)

# ---- Counts by week and by athlete
count_by <- function(keys, frame) {
  exposure <- sessions[, .(sessions = .N, hours = sum(duration) / 60), by = keys]
  events <- injuries[inside == TRUE, .(events = .N, major = sum(major)), by = keys]
  counts <- merge(merge(frame, exposure, by = keys, all = TRUE), events, by = keys, all = TRUE)
  setnafill(counts, fill = 0, cols = c("sessions", "hours", "events", "major"))
  stopifnot(sum(counts$events) == sum(injuries$inside), sum(counts$sessions) == nrow(sessions))
  counts
}
weekly <- count_by(c("team", "week"), team_weeks)
weekly[, iso_week := sprintf("%d-W%02d", year(week + 3L), isoweek(week))]
athletes <- count_by(c("team", "player"), unique(sessions[, .(team, player)]))

# ---- Sensitivity to the counting rules
sensitivity <- rbindlist(lapply(c(7, 14, 28), function(gap) {
  counted <- label_injuries(gap)
  data.table(gap = gap, unit = c("all positive rows", "distinct sessions", "athlete days"),
             sessions = c(nrow(records[duration > 0]), nrow(sessions), uniqueN(sessions, by = c("player", "date"))),
             events = sum(counted$inside))
}))
# The first reports of a team may describe problems that began before the diary did.
# This row starts counting 14 days after the first injury report of the team.
run_in_end <- reports[, .(run_in_end = min(date) + 14L), by = .(team = sub("-.*", "", player))]
after_run_in <- function(x) x[run_in_end, on = "team", nomatch = NULL][date > run_in_end]
sensitivity <- rbind(sensitivity, data.table(
  gap = 14, unit = "distinct sessions, after a 14-day run-in",
  sessions = nrow(after_run_in(sessions)), events = nrow(after_run_in(injuries[inside == TRUE]))))

fwrite(sessions, file.path(DIR_SM, "sessions.csv"))
fwrite(injuries, file.path(DIR_SM, "injuries.csv"))
fwrite(athletes, file.path(DIR_SM, "athletes.csv"))
save_table(cbind(weekly, exact_poisson(weekly$events, weekly$sessions)), "weekly")
save_table(cbind(sensitivity, exact_poisson(sensitivity$events, sensitivity$sessions)), "sensitivity")
# Injuries per athlete without the player codes, for the figure.
save_table(athletes[order(-events, sessions), .(rank = .I, events)], "athlete_counts")
say("[prepare] %d sessions, %d new injuries, %d athletes", nrow(sessions), sum(athletes$events), nrow(athletes))
