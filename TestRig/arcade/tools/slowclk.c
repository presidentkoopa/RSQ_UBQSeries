#define _GNU_SOURCE
#include <time.h>
#include <sys/time.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <stdlib.h>
static double S=0; static struct timespec b[16]; static int have[16];
static double sp(void){ if(S==0){ const char*e=getenv("SLOWCLK"); S=e?atof(e):1; } return S; }
int clock_gettime(clockid_t c, struct timespec*t){
  int r=syscall(SYS_clock_gettime,c,t); if(r||c<0||c>=16||sp()==1) return r;
  if(!have[c]){ b[c]=*t; have[c]=1; return 0; }
  long long d=(t->tv_sec-b[c].tv_sec)*1000000000LL+(t->tv_nsec-b[c].tv_nsec); d=(long long)(d/S);
  long long n=b[c].tv_sec*1000000000LL+b[c].tv_nsec+d; t->tv_sec=n/1000000000LL; t->tv_nsec=n%1000000000LL; return 0; }
int gettimeofday(struct timeval*restrict v, void*restrict z){ struct timespec t; clock_gettime(CLOCK_REALTIME,&t); v->tv_sec=t.tv_sec; v->tv_usec=t.tv_nsec/1000; return 0; }
