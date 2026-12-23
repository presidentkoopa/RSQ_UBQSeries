#include <cmath>
#include <cstdio>
#include <cstdlib>
template<class A,class B> double min(A a,B b){return a<b?a:b;} template<class A,class B> double max(A a,B b){return a>b?a:b;}
static double clamp(double a,double b,double c){return a<b?b:a>c?c:a;} static int clamp(int a,int b,int c){return a<b?b:a>c?c:a;}
#define abs(x) std::fabs(double(x))
using std::sqrt;
#include "core.h"
double rnd(){return rand()/(double)RAND_MAX;} double ga(){return sqrt(-2*log(rnd()+1e-9))*cos(6.2831853*rnd());}
int main(){ RSQAS_SkiRun s; 
 for(double v=2;v<=9;v+=.25){ int c[12]={0};double t=0; for(int i=0;i<200;i++){ s.Send(ga()*1.5,10,20,ga()*.08,v+ga()*.05,0); while(s.run==1)s.Tic(); t+=s.age; if(s.run==2)c[s.hole]++; else c[5+s.run+ (s.run==3?0:0)]++; } printf("v%.2f  10:%3d 20:%3d 30:%3d 40:%3d 50:%3d 100:%3d | back down %d short/past %d floor %d  t%.0f\n",v,c[0],c[1],c[2],c[3],c[4],c[5]+c[6],c[8],c[9],c[10],t/200);}
 for(double v=4;v<=6.5;v+=.25){int c=0,q=0;for(int i=0;i<300;i++){s.Send(8+ga(),10,20,ga()*.05+.12,v+ga()*.05,0);while(s.run==1)s.Tic(); if(s.run==2)(s.hole>=5?c:q)++;}printf("corner v%.2f: 100 %d/300, other holes %d\n",v,c,q);}
 int n=0,to=0,f=0; for(int i=0;i<30000;i++){ s.Send(rnd()*20-10,rnd()*30-20,18+rnd()*25,ga(),2+rnd()*8,ga()*2); while(s.run==1)s.Tic(); if(s.x!=s.x)n++; if(s.age>690)to++; if(s.run==5)f++;} printf("nan %d timeouts %d floor %d\n",n,to,f);
}
