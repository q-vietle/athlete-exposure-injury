source("R/rates.R")
source("R/fn_sensor.R")
d <- data.table(player="A",date=as.IDate("2021-01-01")+0:1,duration=90,rpe=5,sensor="GPS")
both <- rbind(d,copy(d)[,sensor:="HR"])
stopifnot(nrow(exposures(both))==2,nrow(exposures(rbind(both,d[1][,duration:=60])))==3,
          monday(d$date[1])==as.IDate("2020-12-28"))
z <- data.table(player="A",date=d$date[1]+c(0,14,29,29),site=c("a","a","a","b"),major=FALSE)
stopifnot(nrow(onsets(z))==2,sum(onsets(z)$locations)==3)
ci <- exact(c(0,1,3),c(1000,1000,1500))
stopifnot(abs(ci$high[1]+log(.025))<1e-8,abs(ci$low[2]+log(.975))<1e-8,
          abs(ci$low[3]*1.5-.6187)<.0001,abs(ci$high[3]*1.5-8.7673)<.0001,
          is.na(exact(0,0)$rate))
sensor <- function(i=0:3599,ms=50,flat=FALSE) {
  apply_validity(summarise_stream(i*ms*1e6,sin(i)*(!flat),i*0,9.81+i*0))
}
stopifnot(sensor()$valid,sensor(0:2999)$valid,!sensor(0:2899)$c1_duration,
          !sensor(seq(0,3599,2))$c2_coverage,!sensor(c(0:1599,2200:3599))$c2_coverage,
          !sensor(ms=60)$c3_rate,!sensor(flat=TRUE)$c4_signal)
for(ms in c(45,55)) stopifnot(apply_validity(sensor()[,":="(median_interval_ms=ms,coverage=.90)])$valid)
# Exchanged device files: only subjects 1637 to 1640 are relabeled, and afterwards every watch records at 20 Hz.
r <- fread(file.path(DIR_WISDM,"device_records.csv"))
stopifnot(setequal(r[device!=device_as_labeled,unique(subject_id)],1637:1640),
          r[device=="watch" & accel_present==TRUE & accel_valid==TRUE,all(accel_rate_hz==20)],
          identical(swap_device(c(1636,1637),c("phone","phone")),c("phone","watch")))
m <- fread(file.path(DIR_TAB,"A4_mixed_model_device_effect.csv"))[model=="M1" & set=="S2"]
stopifnot(diff(m$ratio)<1e-6)          # the strict filter drops the four subjects under either label
a <- fread(file.path(DIR_WISDM,"people.csv"))$subject_id
b <- fread(file.path(DIR_SM,"athlete.csv"))$player
stopifnot(!length(intersect(a,b)),all(startsWith(b,"Team")))
w <- fread(file.path(DIR_TAB,"B_weekly.csv"))
stopifnot(all(is.na(w$rate)==(w$AE==0)),!anyDuplicated(w,by=c("team","week")),
          sum(w$AE)==nrow(fread(file.path(DIR_SM,"exposures.csv"))))
cat("PASS: session, onset, interval, ISO week, sensor, device label, separation and denominator checks\n")
