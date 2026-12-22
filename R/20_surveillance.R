source("R/rates.R")
set.seed(SEED)
root <- file.path(DIR_RAW_SM,"unpacked/subjective")
js <- jsonlite::fromJSON(file.path(root,"training-load/session.json"),simplifyVector=FALSE)
raw <- rbindlist(lapply(js,function(x) rbindlist(lapply(x,as.data.table),fill=TRUE)),
                 idcol="player",fill=TRUE)
raw[,date:=as.IDate(date,"%d.%m.%Y")]
raw[,team:=sub("-.*","",player)]
raw[,week:=monday(date)]
stopifnot(!anyNA(raw[,.(date,player,duration,rpe)]))
inj <- read.csv(file.path(root,"injury/injury.csv"))
reports <- rbindlist(lapply(seq_len(nrow(inj)),function(i) {
  sites <- unlist(jsonlite::fromJSON(inj$type[i]))
  data.table(player=inj$player_name[i],date=as.IDate(inj$timestamp[i],"%d.%m.%Y"),
             site=names(sites),major=sites=="major")
}))
stopifnot(!anyNA(reports),all(reports$player %in% raw$player))
ae <- exposures(raw)
window <- ae[,.(week=seq(min(week),max(week),by="week")),by=team]
make_events <- function(gap) {
  out <- onsets(reports,gap)
  out[,c("team","week"):=.(sub("-.*","",player),monday(date))]
  out[,inside:=FALSE]
  out[window,on=.(team,week),inside:=TRUE]
  out
}
ev <- make_events(14)
fwrite(ev,file.path(DIR_SM,"onsets.csv"))
fwrite(ae,file.path(DIR_SM,"exposures.csv"))
fwrite(ev[inside==FALSE],file.path(DIR_SM,"outside.csv"))
counts <- function(keys,frame) {
  den <- ae[,.(AE=.N),by=keys]
  num <- ev[inside==TRUE,.(events=.N,locations=sum(locations),major=sum(major)),by=keys]
  z <- merge(merge(frame,den,by=keys,all=TRUE),num,by=keys,all=TRUE)
  setnafill(z,fill=0L,cols=c("AE","events","locations","major"))
  stopifnot(sum(z$events)==sum(ev$inside),sum(z$AE)==nrow(ae))
  cbind(z,exact(z$events,z$AE))
}
w <- counts(c("team","week"),window)
w[,iso_week:=sprintf("%d-W%02d",year(week+3L),isoweek(week))]
p <- counts(c("team","player"),unique(ae[,.(team,player)]))
save_result(w,"weekly")
fwrite(p,file.path(DIR_SM,"athlete.csv"))
t <- w[,.(events=sum(events),AE=sum(AE),zero_weeks=sum(AE==0),major=sum(major)),by=team]
save_result(cbind(t,exact(t$events,t$AE)),"teams")
sens <- rbindlist(lapply(c(7,14,28),function(g) {
  e <- make_events(g)
  data.table(gap=g,unit=c("all positive rows","distinct sessions","athlete days"),
    AE=c(nrow(raw[duration>0]),nrow(ae),uniqueN(ae,by=c("player","date"))),
    events=sum(e$inside),outside=sum(!e$inside))
}))
# Post hoc: the first reports of a team may describe problems that began before the diary did. This row starts counting
# 14 days after the team's first injury report.
start <- reports[,.(start=min(date)+14L),by=.(team=sub("-.*","",player))]
run_in <- function(x) x[start,on="team",nomatch=NULL][date>start]
sens <- rbind(sens,data.table(gap=14,unit="distinct sessions, after a 14-day run-in",AE=nrow(run_in(ae)),
                              events=nrow(run_in(ev[inside==TRUE])),outside=0L))
save_result(cbind(sens,exact(sens$events,sens$AE)),"sensitivity")
# Team-specific intercepts have a closed-form Poisson MLE, including bootstrap refits.
diagnose <- function(x,label) {
  a <- x[AE>0]
  m <- glm(events~team+offset(log(AE)),poisson(),data=a)
  df <- df.residual(m)
  phi <- sum(residuals(m,type="pearson")^2)/df
  sim <- replicate(2000,{
    y <- rpois(nrow(a),fitted(m))
    mu <- a$AE*ave(y,a$team,FUN=sum)/ave(a$AE,a$team,FUN=sum)
    sum((y-mu)^2/pmax(mu,1e-12))/df
  })
  data.table(unit=label,phi=phi,p=(1+sum(sim>=phi))/2001,excluded_events=sum(x[AE==0,events]))
}
diagnostics <- rbind(diagnose(w,"week"),diagnose(p,"athlete"))
m <- glm(events~team+offset(log(AE)),poisson(),data=w[AE>0])
nb <- try(MASS::glm.nb(events~team+offset(log(AE)),data=w[AE>0]),silent=TRUE)
if(!inherits(nb,"try-error") && nb$converged && is.null(nb$th.warn)) {
  lr <- max(0,2*as.numeric(logLik(nb)-logLik(m)))
  save_result(data.table(theta=nb$theta,LR=lr,boundary_p=if(lr==0) 1 else .5*pchisq(lr,1,lower.tail=FALSE)),"nb")
}
pool <- intervals(p$events,p$AE,diagnostics$phi[1],p$team)
save_result(diagnostics,"dispersion")
save_result(pool,"pooled")
# By calendar year, with intervals that resample athletes within team, and the ratio of the two rates.
by_year <- function(y) merge(unique(ae[,.(team,player)]),
  merge(ae[year(date)==y,.(AE=.N),by=player],ev[inside==TRUE & year(date)==y,.(events=.N),by=player],by="player",all=TRUE),by="player",all.x=TRUE)
years <- lapply(c(2020,2021),function(y) setnafill(by_year(y)[order(team,player)],fill=0L,cols=c("AE","events")))
set.seed(SEED+2L)
draws <- replicate(2000,{
  i <- unlist(lapply(split(seq_len(nrow(years[[1]])),years[[1]]$team),function(k) k[sample.int(length(k),replace=TRUE)]))
  vapply(years,function(x) 1000*sum(x$events[i])/sum(x$AE[i]),0)
})
rates <- vapply(years,function(x) 1000*sum(x$events)/sum(x$AE),0)
q <- function(v) quantile(v,c(.025,.975),names=FALSE)
save_result(rbind(
  data.table(measure="rate per 1,000 sessions, 2020",events=sum(years[[1]]$events),AE=sum(years[[1]]$AE),estimate=rates[1],low=q(draws[1,])[1],high=q(draws[1,])[2]),
  data.table(measure="rate per 1,000 sessions, 2021",events=sum(years[[2]]$events),AE=sum(years[[2]]$AE),estimate=rates[2],low=q(draws[2,])[1],high=q(draws[2,])[2]),
  data.table(measure="rate ratio, 2021 against 2020",events=NA,AE=NA,estimate=rates[2]/rates[1],low=q(draws[2,]/draws[1,])[1],high=q(draws[2,]/draws[1,])[2])),"yearly")
# Counts behind the athlete figure, without player codes.
setorder(p,-events,AE)
save_result(p[,.(rank=.I,events)],"athlete_counts")
print(t)
print(diagnostics)
print(pool)
png(file.path(DIR_FIG,"weekly.png"),width=1900,height=1100,res=200)
par(mfrow=c(2,1),mar=c(3,4,2,1),las=1)
for(g in unique(w$team)) {
  x <- w[team==g]
  plot(as.Date(x$week),x$rate,type="h",lwd=2,col="#257de0",ylab="Per 1,000 sessions",
       main=paste0(sub("Team","Team ",g),": new injuries per 1,000 reported sessions, by week"),xlab="",bty="l",adj=0)
  points(as.Date(x$week),x$rate,pch=16,cex=.55,col="#257de0")
  rug(as.numeric(x[AE==0,week]),col="#f47230")
}
dev.off()
