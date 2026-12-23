#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <chrono>
#include <map>
#include <string>
using std::sqrt; 
template<class A,class B> double min(A a,B b){return a<b?a:b;} template<class A,class B> double max(A a,B b){return a>b?a:b;}
double clamp(double a,double b,double c){return a<b?b:a>c?c:a;} int clamp(int a,int b,int c){return a<b?b:a>c?c:a;}
#define abs(x) std::fabs(double(x))
#include "core.h"
double rnd(){return rand()/(double)RAND_MAX;} double ga(){return sqrt(-2*log(rnd()+1e-9))*cos(6.2831853*rnd());}
int one(RSQAS_BowlDeck&d,double x,double v,double ang,double turn,int&tics,int&mask){ d.Throw1(x,-546,3.6,v*sin(ang*M_PI/180),v*cos(ang*M_PI/180),0,turn); tics=0; int after=0; while(tics<900){ d.Tic(); tics++; if(d.ballSt>=3||d.struck) after++; if(after>20&&!d.Busy()) break; if(after>170) break;} int n=0;mask=0; for(int i=0;i<10;i++) if(d.Up(i)){n++;mask|=1<<i;} return 10-n;}
int main(){ int t,m; RSQAS_BowlDeck d;
 printf("straight ball by where it meets the head pin (v 7.5): mean pins, strikes%%\n");
 for(double o=-16;o<=16;o+=1){ double s=0,k=0,tt=0;int N=60; for(int i=0;i<N;i++){ d.Rack(); int p=one(d,o+ga()*.25,7.5+ga()*.3,ga()*.02,0,t,m); s+=p; k+=p==10; tt+=t;} printf("%5.0f %5.1f %4.0f  t%.0f\n",o,s/N,100*k/N,tt/N);}
 printf("hook: turn 0.5,1 at v7.5 lateral at pins:"); for(double w:{0.25,0.5,1.0,1.5}){ d.Rack(); d.Throw1(0,-546,3.6,0,7.5,0,w); while(d.by<-8&&d.ballSt==1)d.Tic(); printf(" w%.2f x%.1f vx%.2f vy%.2f st%d",w,d.bx,d.bvx,d.bvy,d.ballSt);} puts("");
 for(double v:{3.0,5.0,7.5,10.0}) for(double tr:{0.0,.8}){ double s=0,k=0;int N=200,left[11]={0}; for(int i=0;i<N;i++){ d.Rack(); double a=tr>0?-1.0:0.2; int p=one(d,(tr>0?0:1.8)+ga()*1.5,v,a+ga()*.15,tr,t,m); s+=p;k+=p==10;left[p]++;} printf("v%.0f turn%.1f: mean %.1f strikes %.0f%%  by pins:",v,tr,s/N,100*k/N); for(int i=0;i<11;i++)printf(" %d",left[i]); puts("");}
 std::map<int,int> L; for(int i=0;i<2000;i++){ d.Rack(); int p=one(d,1.8+ga()*3,7+ga(),ga()*.3,0,t,m); if(p>=7) L[m]++; } for(auto&q:L) if(q.second>12){ printf("%d x ",q.second); for(int i=0;i<10;i++) if(q.first>>i&1) printf("%d ",i+1); puts("");}
 int nan=0,to=0; auto c0=std::chrono::steady_clock::now(); for(int i=0;i<10000;i++){ d.Rack(); one(d,rnd()*34-17,2.5+rnd()*9,ga(),ga()*.8,t,m); if(t>=890)to++; for(int k=0;k<10;k++) if(d.qx[k]!=d.qx[k])nan++; } printf("10000 throws: nan %d, timeouts %d, %.2f ms a throw\n",nan,to,std::chrono::duration<double>(std::chrono::steady_clock::now()-c0).count()/10);
 // tottering
 int wob=0,back=0; for(int i=0;i<2000;i++){ d.Rack(); one(d,rnd()*30-15,4+rnd()*6,0,0,t,m);  }
 // a pin tipped by hand
 for(double tip:{2.,5.,8.,9.5,10.5,12.}){ d.Rack(); for(int i=1;i<10;i++)d.pst[i]=3; double a=tip*M_PI/180; d.pst[0]=1; d.ux[0]=sin(a); d.uz[0]=cos(a); d.qz[0]=5.6*cos(a)+.98*sin(a); int k=0; while(d.Busy()&&k<600){d.Tic();k++;} printf("tipped %.1f: %s after %d tics (x %.2f z %.2f)\n",tip,d.Up(0)?"stands":"down",k,d.qx[0],d.qz[0]); }
}
