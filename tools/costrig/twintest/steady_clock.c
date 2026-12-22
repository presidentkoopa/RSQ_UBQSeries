#define _GNU_SOURCE
#include <time.h>
#include <sys/time.h>
#include <stdatomic.h>
#include <pthread.h>
#include <unistd.h>
#include <sys/syscall.h>
/* the main thread's clock goes 40 microseconds a look; the others see it standing */
static _Atomic long long t = 1000000000000LL;
static long long now(void){ if (syscall(SYS_gettid)==getpid()) return (t += 1000); return t; }
int clock_gettime(clockid_t c, struct timespec *s){ long long n=now(); s->tv_sec=n/1000000000LL; s->tv_nsec=n%1000000000LL; return 0; }
int gettimeofday(struct timeval *s, void *z){ long long n=now(); s->tv_sec=n/1000000000LL; s->tv_usec=(n%1000000000LL)/1000; return 0; }
time_t time(time_t *p){ time_t v=1700000000; if(p)*p=v; return v; }
int nanosleep(const struct timespec *a, struct timespec *b){ if (syscall(SYS_gettid)==getpid()) { t += a->tv_sec*1000000000LL+a->tv_nsec; return 0; } return syscall(SYS_nanosleep,a,b); }
int clock_nanosleep(clockid_t c,int f,const struct timespec *a, struct timespec *b){ if (syscall(SYS_gettid)==getpid()) { if (f) { long long w=a->tv_sec*1000000000LL+a->tv_nsec; if (w>t) t=w; } else t += a->tv_sec*1000000000LL+a->tv_nsec; return 0; } return syscall(SYS_nanosleep,a,b)?-1:0; }
int usleep(useconds_t u){ if (syscall(SYS_gettid)==getpid()) { t += u*1000LL; return 0; } struct timespec a={u/1000000,(u%1000000)*1000}; return syscall(SYS_nanosleep,&a,0); }
