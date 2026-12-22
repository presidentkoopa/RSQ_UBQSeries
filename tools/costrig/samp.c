#define _GNU_SOURCE
#include <signal.h>
#include <time.h>
#include <execinfo.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#define MAXD 40
static void *buf[400000][MAXD]; static int dep[400000]; static double tm[400000]; static void* fn[400000][14]; static char* tlsv; static volatile int n; static timer_t T;
static double now(void){struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec+t.tv_nsec*1e-9;}
static void fin(void); static void h(int s,siginfo_t*i,void*u){ int k=n; if(k>=400000)return; dep[k]=backtrace(buf[k],MAXD); tm[k]=now();
 /* the script functions running: GlobalVMStack.Blocks->LastFrame, then ParentFrame, Func */
 { int j=0; char*bl=*(char**)tlsv; char*fr=bl?*(char**)(bl+8):0; while(fr&&j<14){ fn[k][j++]=*(void**)(fr+8); fr=*(char**)fr; } if(j<14)fn[k][j]=0; }
 n=k+1; if(k==1500) atexit(fin); }
static void fin(void){ static int once; if(once++)return; const char*o=getenv("SAMP_OUT"); if(!o||!n)return; struct itimerspec z={0}; timer_settime(T,0,&z,0);
 FILE*f=fopen(o,"w"); for(int k=0;k<n;k++){ fprintf(f,"%.3f",tm[k]); for(int d=0;d<dep[k];d++) fprintf(f," %lx",(long)buf[k][d]); fputc('\n',f);} 
 for(int k=0;k<n;k++){ fprintf(f,"V"); for(int d=0;d<14&&fn[k][d];d++) fprintf(f," %lx",(long)fn[k][d]); fputc('\n',f);} 
 /* names: every distinct function's first 24 words, and what they point to if it reads as text */
 { static void* seen[200000]; int c=0; int pfd[2]; pipe(pfd); fcntl(pfd[0],F_SETFL,O_NONBLOCK);
  for(int k=0;k<n;k++)for(int d=0;d<14&&fn[k][d];d++){ void*p=fn[k][d]; unsigned long hh=((unsigned long)p>>4)%199999; while(seen[hh]&&seen[hh]!=p)hh=(hh+1)%199999; if(seen[hh])continue; seen[hh]=p; c++;
   fprintf(f,"F %lx",(long)p); for(int w=0;w<24;w++){ long v=((long*)p)[w]; char b[97]={0}; if(v>4096&&write(pfd[1],(void*)v,96)==96){ read(pfd[0],b,96); int q=0; while(q<95&&b[q]>32&&b[q]<127)q++; if(q>3&&b[q]==0)fprintf(f," %d=%s",w,b);} } fputc('\n',f);} }
 { unsigned long b0=0; FILE*q=fopen("/proc/self/maps","r"); char ln[512]; while(fgets(ln,512,q)) if(strstr(ln,"/qzdoom\n")){ sscanf(ln,"%lx",&b0); break; } fclose(q);
  char*nd=(char*)b0+0x10bc700; char*arr=*(char**)(nd+8); int num=*(int*)(nd+16); char pn[300]; snprintf(pn,300,"%s.names",o); FILE*g=fopen(pn,"w"); for(int i=0;i<num;i++) fprintf(g,"%d %u %s\n",i,*(unsigned*)(arr+i*16+8)&1023,*(char**)(arr+i*16)); fclose(g); }
 FILE*m=fopen("/proc/self/maps","r"); char l[512]; while(fgets(l,512,m)) fprintf(f,"MAP %s",l); fclose(f); }
__attribute__((constructor)) static void st(void){ if(!getenv("SAMP_OUT"))return; char c[64]={0}; FILE*f=fopen("/proc/self/comm","r"); if(f){fgets(c,63,f);fclose(f);} if(strncmp(c,"qzdoom",6))return;
 tlsv=(char*)__builtin_thread_pointer()-0x88+0x70; void*x[4]; backtrace(x,4); struct sigaction a={0}; a.sa_sigaction=h; a.sa_flags=SA_RESTART|SA_SIGINFO; sigaction(SIGRTMIN+5,&a,0);
 struct sigevent e={0}; e.sigev_notify=SIGEV_THREAD_ID; e._sigev_un._tid=syscall(SYS_gettid); e.sigev_signo=SIGRTMIN+5; timer_create(CLOCK_THREAD_CPUTIME_ID,&e,&T);
 long ns=1000000; struct itimerspec t={{0,ns},{0,ns}}; timer_settime(T,0,&t,0); }
