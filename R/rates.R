library(data.table)
source("R/paths.R")
setDTthreads(2)
monday <- function(date) as.IDate(date)-((as.POSIXlt(as.Date(date))$wday+6L)%%7L)
exposures <- function(d) unique(d[duration>0],by=c("player","date","duration","rpe"))
onsets <- function(x,gap=14) {
  z <- x[,.(major=any(major)),by=.(player,date,site)]
  setorder(z,player,site,date)
  z[,first:=seq_len(.N)==1 | as.integer(date-shift(date))>gap,by=.(player,site)]
  z[first==TRUE,.(locations=.N,major=any(major)),by=.(player,date)]
}
exact <- function(x,n) {
  n[n==0] <- NA_real_
  data.table(rate=1000*x/n,low=500*qchisq(.025,2*x)/n,high=500*qchisq(.975,2*x+2)/n)
}
disp <- function(y,n) {
  mu <- n*sum(y)/sum(n)
  if(!sum(y)) return(0)
  sum((y-mu)^2/mu)/(length(n)-1)
}
intervals <- function(y,n,phi,team=rep("all",length(n)),B=2000L) {
  x <- sum(y)
  r <- 1000*x/sum(n)
  q <- if(x) r*exp(c(-1,1)*1.96*sqrt(phi/x)) else c(0,NA)
  boot <- Reduce("+",lapply(split(seq_along(y),team),function(i) {
    idx <- matrix(i[sample.int(length(i),B*length(i),replace=TRUE)],nrow=length(i))
    rbind(colSums(matrix(y[idx],nrow=length(i))),colSums(matrix(n[idx],nrow=length(i))))
  }))
  ci <- quantile(1000*boot[1,]/boot[2,],c(.025,.975),names=FALSE)
  e <- exact(x,sum(n))
  data.table(method=c("Poisson","quasi","athlete bootstrap"),rate=r,
             low=c(e$low,q[1],ci[1]),high=c(e$high,q[2],ci[2]))
}
save_result <- function(x,name) fwrite(x,file.path(DIR_TAB,paste0("B_",name,".csv")))
