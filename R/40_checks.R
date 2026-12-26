source("R/rates.R")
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
w <- fread(file.path(DIR_TAB,"B_weekly.csv"))
stopifnot(all(is.na(w$rate)==(w$AE==0)),!anyDuplicated(w,by=c("team","week")),
          sum(w$AE)==nrow(fread(file.path(DIR_SM,"exposures.csv"))))
cat("PASS: session, onset, interval, ISO week and denominator checks\n")
