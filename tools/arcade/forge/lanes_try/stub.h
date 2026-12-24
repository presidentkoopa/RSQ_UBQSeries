#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstdarg>
#include <tuple>
#include <string>
#include <vector>
#include <map>
static const double RD=57.29577951308232;
static double sin_(double a){return std::sin(a/RD);} static double cos_(double a){return std::cos(a/RD);} static double atan2_(double a,double b){return std::atan2(a,b)*RD;} static double acos_(double a){return std::acos(a)*RD;} static double asin_(double a){return std::asin(a)*RD;}
#define sin sin_
#define cos cos_
#define atan2 atan2_
#define acos acos_
#define asin asin_
#define abs(x) std::fabs(double(x))
using std::sqrt;
template<class A,class B> static double min(A a,B b){return a<b?a:b;} template<class A,class B> static double max(A a,B b){return a>b?a:b;}
static double clamp(double a,double b,double c){return a<b?b:a>c?c:a;} static double clamp(double a,int b,int c){return a<b?b:a>c?c:a;} static int clamp(int a,int b,int c){return a<b?b:a>c?c:a;}
struct Vector2{double x=0,y=0; Vector2(){} Vector2(double a,double b):x(a),y(b){} double Length()const{return sqrt(x*x+y*y);} Vector2*operator->(){return this;} const Vector2*operator->()const{return this;}};
struct Vector3{double x=0,y=0,z=0; Vector3(){} Vector3(double a,double b,double c):x(a),y(b),z(c){} double Length()const{return sqrt(x*x+y*y+z*z);} Vector3*operator->(){return this;} const Vector3*operator->()const{return this;} Vector3&operator+=(Vector3 b){x+=b.x;y+=b.y;z+=b.z;return*this;} Vector3&operator*=(double k){x*=k;y*=k;z*=k;return*this;}};
#define V3 Vector3
#define V2 Vector2
static V2 xy(V3 a){return V2(a.x,a.y);}
static V3 operator+(V3 a,V3 b){return V3(a.x+b.x,a.y+b.y,a.z+b.z);} static V3 operator-(V3 a,V3 b){return V3(a.x-b.x,a.y-b.y,a.z-b.z);} static V3 operator*(V3 a,double k){return V3(a.x*k,a.y*k,a.z*k);} static V3 operator/(V3 a,double k){return a*(1/k);} static double operator*(V3 a,V3 b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V3 operator%(V3 a,V3 b){return V3(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
static V2 operator+(V2 a,V2 b){return V2(a.x+b.x,a.y+b.y);} static V2 operator-(V2 a,V2 b){return V2(a.x-b.x,a.y-b.y);} static V2 operator*(V2 a,double k){return V2(a.x*k,a.y*k);}
struct String{std::string s; String(){} String(const char*c):s(c){} String(std::string c):s(c){} int Length()const{return s.size();} int ByteAt(int i)const{return s.at(i);} String*operator->(){return this;}}; typedef String S; typedef String StateLabel;
static String operator+(String a,String b){return String(a.s+b.s);}
static String Format(String f,...){char b[300];va_list v;va_start(v,f);vsnprintf(b,300,f.s.c_str(),v);va_end(v);return String(std::string(b));}
template<class T> struct Array{std::vector<T> v; int Size(){return v.size();} void Push(T a){v.push_back(a);} void Clear(){v.clear();} void Delete(int i){v.at(i);v.erase(v.begin()+i);} T&operator[](int i){return v.at(i);} Array*operator->(){return this;}};
static double DeltaAngle(double a,double b){double d=std::fmod(b-a,360);if(d>180)d-=360;if(d<=-180)d+=360;return d;}
static int Random(int a,int b){return a+rand()%(b-a+1);} static double frandom(double a,double b){return a+(b-a)*(rand()/(double)RAND_MAX);}
enum{CHAN_AUTO,CHAN_BODY,CHANF_LOOPING,ATTN_NORM,NO_REPLACE};
static std::map<std::string,int> SOUNDS; static int LIVE=0;
struct TextureID{bool IsValid(){return false;} TextureID*operator->(){return this;}};
struct Actor{ bool dead=false; std::string cls; V3 pos; double angle=0,pitch=0,roll=0; V2 scale; int frame=0; bool bInvisible=false,loop=false; TextureID picnum; virtual ~Actor(){}
 void SetOrigin(V3 p,bool){ if(dead){printf("SetOrigin on dead\n");abort();} if(!(p.x==p.x&&p.y==p.y&&p.z==p.z)||abs(p.x)>4000||abs(p.y)>4000||abs(p.z)>4000){printf("BAD POS %s %f %f %f\n",cls.c_str(),p.x,p.y,p.z);abort();} pos=p;}
 void Destroy(){ if(dead)printf("double destroy %s\n",cls.c_str()); dead=true;LIVE--; }
 void A_StartSound(String s,int ch,int f=0,double v=1,double at=1,double p=1){SOUNDS[s.s]++; if(ch==CHAN_BODY)loop=true; if(p<.3||p>3||v>1.01)printf("odd sound %s vol %.2f pitch %.2f\n",s.s.c_str(),v,p);} void A_StopSound(int){loop=false;} bool IsActorPlayingSound(int){return loop;} void A_SoundVolume(int,double){} void A_SoundPitch(int,double){}
 static Actor*Spawn(String c,V3 p,int=0); };
struct RSQAS_HockeyBuzz:Actor{Actor*feels;bool left;double amp;int total,tleft;};
Actor*Actor::Spawn(String c,V3 p,int){Actor*a=c.s=="RSQAS_HockeyBuzz"?new RSQAS_HockeyBuzz():new Actor();a->cls=c.s;a->pos=p;LIVE++;return a;}
struct PlayerInfo0{double viewz;}; struct PlayerPawn:Actor{bool OverrideAttackPosDir;PlayerInfo0*player;};
#define vr_control_scheme 0
struct Fl{double ZatPoint(V2){return 0;} Fl*operator->(){return this;}}; struct Sector0{Fl floorplane;};
struct Level0{Sector0 s;bool IsPointInLevel(V3){return true;} Sector0*PointInSector(V2){return&s;}} LV,*level=&LV;
struct State{}; struct RSQAS_Person{int id,tier,place,habit;String kind;double wide,high;};
struct RSQAS_Puppet{Actor*mo;bool ended=false;State*cur=0; static RSQAS_Puppet*Make(String k,V3 p,double){auto q=new RSQAS_Puppet;q->mo=Actor::Spawn("pup",p);q->mo->scale=V2(1,1);return q;} State*Of(String){static State s;return&s;} bool Go(State*s){return s;} void Step(){} void Wipe(){mo->Destroy();}};
struct TexMan0{V2 GetScaledSize(TextureID){return V2(40,56);}}TM,*TexMan=&TM;
struct RSQAS_Cast{enum{POOL=4,PLACES=14};Array<RSQAS_Person*>folk; static RSQAS_Cast*Tonight(){static RSQAS_Cast*c=0;if(!c){c=new RSQAS_Cast;for(int i=0;i<32;i++){auto p=new RSQAS_Person;p->id=i;p->tier=i%13+1;p->place=-1;p->wide=p->high=1;p->kind="DoomImp";c->folk.Push(p);}}return c;} int Pick(int,int){for(int n=0;n<200;n++){int i=Random(4,31);if(folk[i]->place<0)return i;}return -1;} static RSQAS_Person*Him(int i){return Tonight()->folk[i];}};
struct RSQAS_HockeyToy{static int KindOf(String){return 3;} static String Kind(int){return "DoomImp";} static bool There(int){return true;} static double Nature(RSQAS_Person*,int w){return w==0||w==2?1:0;} static double Skill(int,int w){static double T[]={2.3,9,8,.85,.35,54};return T[w];}};
struct RSQAS_Page{V3 mid; Actor*Flat(String t,double x,double z,double,double w,double h){auto a=Actor::Spawn("glyph",V3(mid.x+x,mid.y,z)); FILE*f=fopen((std::string(getenv("MOD"))+"/"+t.s).c_str(),"r"); if(!f)printf("no picture %s\n",t.s.c_str()); else fclose(f); a->cls=t.s; return a;}};
struct RSQAS_ToyHands{PlayerPawn*mo;bool vr,good[2],grip[2],press[2],wasg[2]={};V3 palm[2],going[2],way[2];double ang[2],pit[2],rol[2];int holds=0;
 double Off(int i,V3 at){if(!good[i])return 9999;if(vr)return(palm[i]-at).Length(); V3 e(mo->pos.x,mo->pos.y,mo->player->viewz),d=at-e;double f=d*way[i];if(f<0||f>72)return 9999;return(d-way[i]*f).Length();} void Want(int){} void Hold(int,String,V3,bool){holds++;}};
struct RSQAS_Toys; RSQAS_Toys*AllToys(); struct RSQAS_Toy{ virtual void Bowled(int, int, bool) {}RSQAS_Toys*room=AllToys();Array<Actor*>all;RSQAS_Page*page=0;bool shut=0,taken=0; virtual bool Mark(int,bool,bool){return true;} Actor*Put(String c,V3 at,double a=0){auto g=Actor::Spawn(c,at);g->angle=a;all.Push(g);return g;} void Block(double,double,double,double){all.Push(Actor::Spawn("block",V3()));} void Write(V3 at,double){delete page;page=new RSQAS_Page;page->mid=at;} virtual void Lay(){} virtual void Step(RSQAS_ToyHands*){} virtual void Wipe(){for(int i=0;i<all.Size();i++)if(all[i])all[i]->Destroy();all.Clear();}};
struct RSQAS_Toys{Array<RSQAS_Toy*>toys;}; inline RSQAS_Toys*AllToys(){static RSQAS_Toys*t=new RSQAS_Toys;return t;} static RSQAS_Toys*TOYS=AllToys();
