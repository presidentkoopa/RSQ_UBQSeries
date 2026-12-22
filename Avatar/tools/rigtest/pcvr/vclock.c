// the rig's clock: it goes a fixed step a frame (vclock_step), and by what is slept. LD_PRELOAD
#define _GNU_SOURCE
#include <time.h>
#include <sys/time.h>
#include <unistd.h>
#include <stdatomic.h>
#include <pthread.h>
static _Atomic long long ns = 1766400000000000000LL;
void vclock_step(double s) { atomic_fetch_add(&ns, (long long)(s * 1e9)); }
static long long now(void) { return atomic_fetch_add(&ns, 50); }
int clock_gettime(clockid_t c, struct timespec *t) { long long n = now(); t->tv_sec = n / 1000000000; t->tv_nsec = n % 1000000000; return 0; }
int gettimeofday(struct timeval *t, void *z) { long long n = now(); t->tv_sec = n / 1000000000; t->tv_usec = (n % 1000000000) / 1000; return 0; }
time_t time(time_t *t) { time_t n = now() / 1000000000; if (t) *t = n; return n; }
