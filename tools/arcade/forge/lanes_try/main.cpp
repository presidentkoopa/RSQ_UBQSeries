#include "stub.h"
#include "game.h"
RSQAS_BowlToy*B; RSQAS_SkiToy*K; RSQAS_ToyHands H; PlayerPawn P; PlayerInfo0 PI; long T=0;
void aim(int i,double a,double p){H.ang[i]=a;H.pit[i]=p;H.way[i]=V3(cos(a)*cos(p),sin(a)*cos(p),-sin(p));}
bool chk=true;
void tic(){ for(int i=0;i<2;i++){H.press[i]=H.grip[i]&&!H.wasg[i];H.wasg[i]=H.grip[i];} for(int i=0;i<TOYS->toys.Size();i++)TOYS->toys[i]->Step(&H); T++;
 int n=0; for(int i=0;i<5&&B->laid;i++){auto b=B->ball[i]; if(b->st==0){int f=0;for(int k=0;k<B->rack.Size();k++)f+=B->rack[k]==i;if(f!=1){printf("rack broken ball %d x%d\n",i,f);abort();}} } if(B->rack.Size()>5){puts("rack big");abort();} }
void run(int n){while(n--)tic();}
void at(double x,double y){P.pos=V3(x,y,0);PI.viewz=50;}
bool take(int hand,V3 where){ H.palm[hand]=where; H.grip[hand]=false; tic(); H.grip[hand]=true; tic(); return B->held[hand]>=0||K->heldA[hand]>=0; }
int freeball(){ for(int k=0;k<B->rack.Size();k++) if(B->ball[B->rack[k]]->where==-1) return B->rack[k]; return -1; }
bool bowl(double x,double v,double a,double turn,bool late=false){ int w=0; while(freeball()<0&&w++<600)tic(); int b=freeball(); if(b<0){puts("no ball");return false;} at(x,440); aim(0,90,20);H.rol[0]=0; if(!take(0,V3(B->ball[b]->p.x,B->ball[b]->p.y,B->ball[b]->p.z/1.2+2))){puts("could not take");return false;}
 V3 p(x+0,430,14/1.2); H.palm[0]=p; run(5); for(int k=0;k<9;k++){ double s=v*min(1,(k+2)/6.0); p=p+V3(sin(a)*s,cos(a)*s,0); H.rol[0]+=turn; if(late&&k%3==1){tic();continue;} H.palm[0]=p; if(k==8)H.grip[0]=false; tic(); } return true; }
int lanewait(int n){int w=0; while((B->lane[n]->ph!=0||B->lane[n]->barZ!=37)&&w++<2500)tic(); if(w>=2500)puts("LANE STUCK"); return w;}
void st(const char*w){ printf("%-34s T%ld live %d ",w,T,LIVE); for(int i=0;i<4;i++){auto l=B->lane[i]; printf(" L%d[ph%d %s%s c%d/%d t%d,%d]",i,l->ph,l->shut?"S":"",l->taken?"T":"",l->card[0]->many,l->card[1]->many,l->card[0]->Total(),l->card[1]->Total());} puts(""); }
int main(int c,char**v){ srand(c>1?atoi(v[1]):1); setvbuf(stdout,0,_IONBF,0); P.player=&PI;P.angle=90; H.mo=&P; H.vr=true; H.good[0]=H.good[1]=true; H.grip[0]=H.grip[1]=false; H.palm[1]=V3(0,0,0); aim(0,90,0);aim(1,90,0); at(936,440);
 B=new RSQAS_BowlToy();K=new RSQAS_SkiToy(); TOYS->toys.Push(B);TOYS->toys.Push(K); K->Lay();B->Lay();
 printf("laid %d %d, folk lane %d wild %.1f %.1f\n",B->laid,K->laid,B->folkLane,B->man[0]->wild,B->man[1]->wild);
 run(100);
 { RSQAS_BowlCard c; for(int i=0;i<12;i++)c.Add(10); int f,k;bool u; std::tie(f,k,u)=c.Now(); printf("perfect %d frame %d\n",c.Total(),f); c.Clear(); for(int i=0;i<21;i++)c.Add(5); std::tie(f,k,u)=c.Now(); printf("all fives %d frame %d\n",c.Total(),f); c.Clear(); for(int i=0;i<20;i++)c.Add(i%2?0:9); std::tie(f,k,u)=c.Now(); printf("nine-miss %d frame %d\n",c.Total(),f);}
 for(int g=0;g<3;g++){ for(int t=0;t<21;t++){ int f,k;bool u; std::tie(f,k,u)=B->lane[1]->card[0]->Now(); if(f==10&&t>0)break; int up=B->Standing(B->lane[1]); double tx=2.5; if(up!=1023){for(int i=0;i<10;i++)if(up>>i&1){tx=B->lane[1]->deck->SpotX(i);break;}} bowl(936+tx*.5,frandom(3.5,5),frandom(-4,4)+(tx*.5)/546*57/.3,g==2?-9:0,g==1); int w=lanewait(1); if(g==0&&t<4){printf(" throw: fell -> many %d waits %d standing %d\n",B->lane[1]->card[0]->many,w,__builtin_popcount(B->Standing(B->lane[1])));} } st("game over on lane 1"); printf("   rolls:"); for(int i=0;i<B->lane[1]->card[0]->many;i++)printf(" %d",B->lane[1]->card[0]->got[i]); puts(""); }
 at(700,400); run(20000); st("folks alone 20000 tics");
 int fl=B->folkLane; bowl(B->MidOf(fl),4,0,0); run(700); st("thrown at the folks' lane");
 B->Mark(2,true,false); run(3); bowl(1020,4,0,0); run(700); st("thrown at a shut lane"); B->Mark(2,false,false); run(5);
 printf("Mark on the folks' lane: %d, on 7: %d, -1: %d\n",B->Mark(fl,true,false),B->Mark(7,1,1),B->Mark(-1,1,1));
 { int b=freeball(); take(0,V3(B->ball[b]->p.x,B->ball[b]->p.y,B->ball[b]->p.z/1.2)); H.palm[0]=V3(960,400,30); run(8); H.grip[0]=false; run(600); st("dropped on the floor"); }
 { int b=freeball(); take(0,V3(B->ball[b]->p.x,B->ball[b]->p.y,B->ball[b]->p.z/1.2)); at(980,60); H.palm[0]=V3(980,70,30); run(300); H.grip[0]=false; at(980,440); run(300); st("walked off with it"); }
 // two hands, all five at once, wild
 for(int n=0;n<400;n++){ int b=freeball(); if(b>=0){ int q=n&1; take(q,V3(B->ball[b]->p.x,B->ball[b]->p.y,B->ball[b]->p.z/1.2)); V3 p(frandom(860,1100),frandom(380,480),frandom(3,45)); V3 u(frandom(-4,4),frandom(-3,8),frandom(-3,3)); for(int k=0;k<6;k++){H.palm[q]=p=p+u;aim(q,frandom(0,360),frandom(-80,80));H.rol[q]=frandom(0,360);tic();} H.grip[q]=false; } run(Random(1,60)); } H.grip[0]=H.grip[1]=false; run(2500); st("400 wild throws"); printf("   on the rack %d\n",B->rack.Size());
 // no headset
 H.vr=false; H.good[1]=false; H.palm[1]=V3(); for(int n=0;n<12;n++){ int b=-1,w=0; while((b=freeball())<0&&w++<600)tic(); at(1000,430); P.angle=180; V3 e(1000,430,50),d=V3(B->ball[b]->p.x,B->ball[b]->p.y,B->ball[b]->p.z/1.2)-e; aim(0,atan2(d.y,d.x),-asin(d.z/d.Length())); H.grip[0]=false;tic();H.grip[0]=true;tic();H.grip[0]=false;tic(); if(B->held[0]<0){puts("no take without headset");} at(1020-7,440); P.angle=90; aim(0,90,5); run(3); H.grip[0]=true; run(30); H.grip[0]=false; tic(); lanewait(2);} st("no headset, 12 throws on lane 2");
 // their lane goes dark by hand
 B->lane[B->folkLane]->shut=true; run(3000); st("the folks' lane shut"); printf("   folk lane %d\n",B->folkLane);
 B->Wipe(); printf("after Wipe live %d\n",LIVE); K->Wipe(); printf("both %d\n",LIVE); B->Lay();K->Lay(); run(2000); st("laid again");
 // SKI BALL
 H.vr=true;H.good[1]=true; at(1280,410); H.grip[0]=H.grip[1]=false; double tot=0; int games=0; for(int g=0;g<6;g++){ auto a=K->alley[2]; H.palm[0]=V3(0,0,0);tic(); H.palm[0]=V3(1280+15,435,27.9/1.2); tic(); H.palm[0]=V3(1280,400,30); run(90); int lies=0; for(int k=0;k<9;k++)lies+=a->ball[k]->st==2; if(g==0)printf("ski: down %d left %d\n",lies,a->left); int guard=0; while(a->left>0&&guard++<60){ int b=-1; for(int k=0;k<9;k++)if(a->ball[k]->st==2)b=k; if(b<0){run(20);continue;} aim(0,90,0); if(!take(0,V3(1280+a->ball[b]->go->x,432+3.15,17.05/1.2))){puts("ski no take");break;} V3 p(1280+frandom(-1,1),418,24/1.2); H.palm[0]=p; run(4); double s=2.05+g*.13; for(int k=0;k<8;k++){p=p+V3(0,s*min(1,(k+2)/5.0),0);H.palm[0]=p;if(k==7)H.grip[0]=false;tic();} run(110);} printf("ski game hand %.2f: count %d left %d (tries %d)\n",2.05+g*.13,a->count,a->left,guard); }
 for(int n=0;n<600;n++){ int q=n&1; auto a=K->alley[Random(0,3)]; if(n%40==0)for(int k=0;k<4;k++)K->Mark(k,Random(0,4)==0,Random(0,4)==0); if(a->left<1){H.palm[q]=V3(a->mid+15,435,23.2);tic();H.palm[q]=V3(0,0,0);run(60);} int b=-1; for(int k=0;k<9;k++)if(a->ball[k]->st==2)b=k; if(b>=0&&take(q,V3(a->mid+a->ball[b]->go->x,435.15,14.2))){V3 p(a->mid+frandom(-30,30),frandom(400,470),frandom(5,50)),u(frandom(-3,3),frandom(-3,5),frandom(-2,3));for(int k=0;k<6;k++){H.palm[q]=p=p+u;tic();}H.grip[q]=false;} run(Random(1,40)); }
 H.grip[0]=H.grip[1]=false; for(int k=0;k<4;k++)K->Mark(k,0,0); run(1500); printf("ski wild: "); for(int n=0;n<4;n++){int s[7]={0};for(int k=0;k<9;k++)s[K->alley[n]->ball[k]->st]++; printf("[count %d left %d away%d lies%d other%d] ",K->alley[n]->count,K->alley[n]->left,s[0],s[2],s[1]+s[3]+s[4]+s[5]+s[6]);} puts("");
 H.vr=false;H.good[1]=false; {auto a=K->alley[0]; at(1200,405); auto look=[&](V3 q){V3 d=q-V3(P.pos.x,P.pos.y,50);aim(0,atan2(d.y,d.x),-asin(d.z/d.Length()));}; for(int t=0;t<30&&(!a->begun||a->left>0||t==0);t++){ P.angle=90; H.grip[0]=false;tic(); if(a->left<1){look(V3(1215,435,23.4));H.grip[0]=true;tic();H.grip[0]=false;run(90);} int b=-1;for(int k=0;k<9;k++)if(a->ball[k]->st==2)b=k; if(b<0){run(100);continue;} look(V3(1200+a->ball[b]->go->x,435.15,14.2)); H.grip[0]=true;tic();H.grip[0]=false;tic(); if(K->heldA[0]<0){puts("ski: no take, no headset");break;} aim(0,90,10); run(3);H.grip[0]=true;run(27);H.grip[0]=false;tic();run(120);} printf("no headset ski: count %d left %d\n",a->count,a->left);}
 for(auto&q:SOUNDS)printf("%s %d, ",q.first.c_str(),q.second); puts("");
}
