source("R/rates.R")
set.seed(SEED)
# Method check only: how often do the three intervals contain a rate that is known because we set it?
# Seasons are generated in memory and nothing here enters the results for real athletes.
# P: every athlete has the same risk. O: risk differs between athletes (gamma frailty).
season <- function(scenario) {
  attendance <- matrix(runif(40*150)<.85,40,150)
  frailty <- if(scenario=="O") rgamma(40,shape=.5,rate=.5) else rep(1,40)
  y <- matrix(rpois(length(attendance),.008*frailty),40)*attendance
  by_week <- function(x) colSums(matrix(x,nrow=200))
  ci <- intervals(rowSums(y),rowSums(attendance),disp(by_week(y),by_week(attendance)))
  setNames(ci$low<=8 & ci$high>=8, ci$method)
}
coverage <- rbindlist(lapply(c("P","O"),function(k) {
  p <- rowMeans(replicate(2000,season(k)))
  data.table(scenario=k,method=names(p),seasons=2000,coverage=p,mcse=sqrt(p*(1-p)/2000))
}))
print(coverage)
save_result(coverage,"coverage")
