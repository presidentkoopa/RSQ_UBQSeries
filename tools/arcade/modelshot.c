// modelshot.c: a textured, lit triangle drawer with a depth buffer. Used by modelshot.py; not a game tool.
// tri: n*(3 corners * (x,y,z,nx,ny,nz,u,v)), screen x right, y down, z nearer = larger; tex: n texture indices
#include <math.h>
#include <string.h>
#define MN(a,b) ((a)<(b)?(a):(b))
#define MX(a,b) ((a)>(b)?(a):(b))
static float dot(const float*a,const float*b){return a[0]*b[0]+a[1]*b[1]+a[2]*b[2];}
void draw(const float*tri,const int*ti,int n,const unsigned char**tx,const int*tw,const int*th,int W,int H,
          const float*key,const float*keyc,const float*rim,const float*rimc,const float*amb,float spec,float*out,float*zb)
{
  for(int i=0;i<W*H;i++) zb[i]=-1e30f;
  memset(out,0,sizeof(float)*4*W*H);
  for(int t=0;t<n;t++){ const float*A=tri+t*24,*B=A+8,*C=A+16;
    float ar=(B[0]-A[0])*(C[1]-A[1])-(C[0]-A[0])*(B[1]-A[1]); if(fabsf(ar)<1e-7f) continue;
    int x0=MX(0,(int)floorf(MN(A[0],MN(B[0],C[0])))),x1=MN(W-1,(int)ceilf(MX(A[0],MX(B[0],C[0]))));
    int y0=MX(0,(int)floorf(MN(A[1],MN(B[1],C[1])))),y1=MN(H-1,(int)ceilf(MX(A[1],MX(B[1],C[1]))));
    const unsigned char*T=tx[ti[t]]; int w=tw[ti[t]],h=th[ti[t]];
    for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++){ float px=x+.5f,py=y+.5f;
      float b=((px-A[0])*(C[1]-A[1])-(C[0]-A[0])*(py-A[1]))/ar, c=((B[0]-A[0])*(py-A[1])-(px-A[0])*(B[1]-A[1]))/ar, a=1-b-c;
      if(a<-1e-4f||b<-1e-4f||c<-1e-4f) continue;
      float z=a*A[2]+b*B[2]+c*C[2]; if(z<=zb[y*W+x]) continue;
      float N[3]; for(int k=0;k<3;k++) N[k]=a*A[3+k]+b*B[3+k]+c*C[3+k];
      float l=sqrtf(dot(N,N))+1e-9f; for(int k=0;k<3;k++) N[k]/=l; if(N[2]<0) for(int k=0;k<3;k++) N[k]=-N[k];
      float u=a*A[6]+b*B[6]+c*C[6],v=a*A[7]+b*B[7]+c*C[7]; u-=floorf(u); v-=floorf(v);
      const unsigned char*p=T+4*(MN(h-1,(int)(v*h))*w+MN(w-1,(int)(u*w))); if(p[3]<100) continue;
      zb[y*W+x]=z; float kd=MX(0,dot(N,key)), rd=MX(0,dot(N,rim)); rd*=rd;
      float hv[3]={key[0],key[1],key[2]+1}; float hl=sqrtf(dot(hv,hv)); for(int k=0;k<3;k++) hv[k]/=hl; float sp=powf(MX(0,dot(N,hv)),24)*spec;
      float edge=1-N[2]; edge*=edge;
      float*o=out+4*(y*W+x); for(int k=0;k<3;k++) o[k]=p[k]*(amb[k]+kd*keyc[k]+rd*rimc[k]*.6f)+255*(sp*keyc[k]*.5f+rd*edge*rimc[k]*.45f); o[3]=255; }
  }
}
