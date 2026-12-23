// triangles -> picture. in: scene.bin; out: raw rgb
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct{float p[9],uv[6];int tex,fl;float light;}Tri; // fl 1 rainbow 2 add 4 alpha-test 8 ball 16 blend .8
typedef struct{int w,h;unsigned char*d;}Tex;
static float fr(float x){return x-floorf(x);}
static void hue(float h,float*o){float k[3]={0,.666667f,.333333f};for(int i=0;i<3;i++){float v=fabsf(fr(h+k[i])*6-3)-1;o[i]=v<0?0:v>1?1:v;}}
int main(int c,char**v){FILE*f=fopen(v[1],"rb");int W,H,nt,n;float cam[3],yaw,pit,fov,T;
 fread(&W,4,1,f);fread(&H,4,1,f);fread(cam,4,3,f);fread(&yaw,4,1,f);fread(&pit,4,1,f);fread(&fov,4,1,f);fread(&T,4,1,f);fread(&nt,4,1,f);
 Tex*t=malloc(nt*sizeof*t);for(int i=0;i<nt;i++){fread(&t[i].w,4,2,f);t[i].d=malloc(t[i].w*t[i].h*4);fread(t[i].d,4,t[i].w*t[i].h,f);}
 fread(&n,4,1,f);Tri*r=malloc(n*sizeof*r);fread(r,sizeof*r,n,f);
 float*z=malloc(W*H*4),*o=calloc(W*H*3,4);for(int i=0;i<W*H;i++)z[i]=0;
 float cy=cosf(yaw),sy=sinf(yaw),cp=cosf(pit),sp=sinf(pit),F=W*.5f/tanf(fov*.5f);
 for(int pass=0;pass<2;pass++)for(int q=0;q<n;q++){Tri*a=r+q;int bl=(a->fl&(2|16))!=0;if(bl!=pass)continue;
  float P[8][5];int m=0;float V[3][5];
  for(int i=0;i<3;i++){float x=a->p[i*3]-cam[0],y=a->p[i*3+1]-cam[1],h=a->p[i*3+2]-cam[2];float fw=x*cy+y*sy,rt=x*sy-y*cy;V[i][0]=rt;V[i][1]=h*cp+fw*-sp;V[i][2]=fw*cp+h*sp;V[i][3]=a->uv[i*2];V[i][4]=a->uv[i*2+1];}
  for(int i=0;i<3;i++){float*A=V[i],*B=V[(i+1)%3];if(A[2]>1){memcpy(P[m++],A,20);}if((A[2]>1)!=(B[2]>1)){float k=(1-A[2])/(B[2]-A[2]);for(int j=0;j<5;j++)P[m][j]=A[j]+(B[j]-A[j])*k;m++;}}
  for(int k=1;k+1<m;k++){float*A=P[0],*B=P[k],*C=P[k+1];float X[3],Y[3],I[3];float*Q[3]={A,B,C};for(int i=0;i<3;i++){I[i]=1/Q[i][2];X[i]=W*.5f+Q[i][0]*F*I[i];Y[i]=H*.5f-Q[i][1]*F*I[i];}
   float ar=(X[1]-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(Y[1]-Y[0]);if(fabsf(ar)<1e-6)continue;if((a->fl&32)&&ar<0)continue;
   int x0=fmaxf(0,floorf(fminf(X[0],fminf(X[1],X[2])))),x1=fminf(W-1,ceilf(fmaxf(X[0],fmaxf(X[1],X[2])))),y0=fmaxf(0,floorf(fminf(Y[0],fminf(Y[1],Y[2])))),y1=fminf(H-1,ceilf(fmaxf(Y[0],fmaxf(Y[1],Y[2]))));
   Tex*tx=t+a->tex;
   for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float w1=((px-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(py-Y[0]))/ar,w2=((X[1]-X[0])*(py-Y[0])-(px-X[0])*(Y[1]-Y[0]))/ar,w0=1-w1-w2;if(w0<0||w1<0||w2<0)continue;
    float iz=w0*I[0]+w1*I[1]+w2*I[2];int at=y*W+x;if(iz<z[at]*(bl?0.9995f:1))continue;
    float g=1/iz,U=(w0*A[3]*I[0]+w1*B[3]*I[1]+w2*C[3]*I[2])*g,S=(w0*A[4]*I[0]+w1*B[4]*I[1]+w2*C[4]*I[2])*g;
    int tu=(int)(fr(U)*tx->w),tv=(int)(fr(S)*tx->h);if(tu>=tx->w)tu=tx->w-1;if(tv>=tx->h)tv=tx->h-1;unsigned char*d=tx->d+(tv*tx->w+tu)*4;
    if((a->fl&4)&&d[3]<128)continue;
    float col[3]={d[0]/255.f,d[1]/255.f,d[2]/255.f};
    float vx=(px-W*.5f)/F*g,vy=-(py-H*.5f)/F*g;float fw=g*cp-vy*sp,hh=g*sp+vy*cp;float wy=cam[1]+fw*sy-vx*cy,wz=cam[2]+hh;
    if(a->fl&(1|8)){float mx=fmaxf(col[0],fmaxf(col[1],col[2])),mn=fminf(col[0],fminf(col[1],col[2])),s=mx>.001f?(mx-mn)/mx:0,u[3];
      if(a->fl&1){hue(wy/360-T*.14f+wz/1400,u);float su=u[0]+u[1]+u[2],k=(su-1.2f)/.8f;k=k<0?0:k>1?1:k;k=1-.28f*k*k*(3-2*k);for(int i=0;i<3;i++)u[i]*=k;s*=1.35f;}
      else{hue(T*.16f+S*.22f,u);}
      if(a->fl&8){float q=col[0]*.35f+col[1]*.5f+col[2]*.15f,k=(q-.55f)/.35f;k=k<0?0:k>1?1:k;k=k*k*(3-2*k);for(int i=0;i<3;i++){float h=(q-.13f)*1.75f;h=h<0?0:h>1?1:h;col[i]=(u[i]*h*2.0f)*(1-k)+k+u[i]*.05f;};}else{
      if(s>1)s=1;for(int i=0;i<3;i++)col[i]=mx*(1+(u[i]-1)*s)*((a->fl&1)?1.12f:1);}}
    float l=a->light;float*O=o+at*3;
    if(a->fl&2){float k=l*d[3]/255.f;for(int i=0;i<3;i++)O[i]+=col[i]*k;}
    else if(a->fl&16){float k=l*d[3]/255.f;for(int i=0;i<3;i++)O[i]=O[i]*(1-k)+col[i]*k;}
    else{z[at]=iz;for(int i=0;i<3;i++)O[i]=col[i]*l;}
   }}}
 f=fopen(v[2],"wb");for(int i=0;i<W*H*3;i++){float q=o[i];q=q<0?0:q>1?1:q;unsigned char b=q*255;fputc(b,f);}fclose(f);}
