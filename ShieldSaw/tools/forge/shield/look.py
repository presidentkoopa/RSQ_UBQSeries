# The ShieldSaw's own colours, old ones, on new metal: it has blocked, cut and been thrown for years.
DARKOIL,BLOOD,RUST=(.0060,.0050,.0042),(.040,.0046,.0026),(.115,.045,.016)
def was(m,k):
    i=m.bs.inputs[k]
    if i.is_linked:return i.links[0].from_socket
    v=i.default_value;return tuple(v)[:3] if hasattr(v,'__len__') else v
def over(m,mask,col,rough=.4,metal=0.0):m.set(Base_Color=m.mix(mask,was(m,'Base Color'),col),Roughness=m.mix_(mask,was(m,'Roughness'),rough),Metallic=m.mix_(mask,was(m,'Metallic'),metal));return m
def last(x):return M.all[-1]
def out_(m):x,y,z=m.xyz();return m.math('SQRT',m.add(m.mul(x,x),m.mul(z,z)))                      # how far from the disc's middle
def nooks(m,much=1.0):return m.mul(m.most(m.rng(m.ao(.9,8),.70,.22),m.rng(m.bend,-.04,-.35)),much)
def runs(m,scale=.55):return m.rng(m.noise(scale,7,.68,dist=.6),.56,.72)
def iron_(name,a,b,rust=.8,r=(.42,.62),rub=(.44,.44,.45),much=1.05):
    """Cast, blacked, and left out in the rain: brown freckles in its low places, pale along every edge."""
    h=M(name);big,mid,fine=h.noise(.35,5,.6),h.noise(2.4,8,.70),h.noise(30,3,.6);c=h.mix(h.rng(mid,.30,.70),a,b);c=h.mix(h.mul(h.rng(fine,.55,.75),.35),c,tuple(x*1.7 for x in b))
    fr=h.mul(h.mul(h.rng(h.noise(3.4,8,.74),.52,.64),h.rng(big,.42,.62)),rust);c=h.mix(fr,c,RUST);w=h.mul(worn(h),much);c=h.mix(w,c,rub);g=grime(h);c=h.mix(h.mul(g,.8),c,(.011,.009,.007))
    h.set(Base_Color=c,Metallic=h.math('SUBTRACT',.92,h.most(h.mul(g,.5),h.mul(fr,.8)),cl=True),Roughness=h.add(h.rng(mid,.3,.7,*r),h.add(h.mul(fr,.25),h.mul(w,-.16))),Normal=h.bump(mid,.35,.022,h.bump(fine,.25,.006)));return h

# ---- the dish: green, paler in the middle where it has been wiped, black toward the claws, the mark brushed on by hand
g=last(painted('green',(.150,.225,.026),(.078,.130,.015),primer=(.150,.060,.026),chips=1.75,gloss=.44,under=(.30,.30,.29)));d=out_(g)
over(g,g.mul(g.rng(d,2,17,.80,0),g.rng(g.noise(.35,4),.18,.50)),(.300,.400,.045),.38)
over(g,g.mul(g.rng(d,11.5,20.5),g.rng(g.noise(.42,7,.66),.30,.62)),(.0135,.0135,.0060),.62)
uv,face=on_board(g,(-36.55,36.25,-37.35,35.45));k=g.mul(g.mul(im(g,uv,'mark_1.png')[0],face),g.rng(g.noise(2.6,8,.72),.66,.55))
over(g,g.mul(k,g.rng(g.noise(9,4,.6,stretch=(1,1,.25)),.18,.40,.55,1.0)),(.330,.0105,.0065),.38)
sc=g.mul(g.most(g.rng(g.noise(1.5,2,.5,stretch=(.20,1,6.0),dist=.4),.690,.712),g.rng(g.noise(1.2,2,.5,stretch=(5.0,1,.35),dist=.5),.705,.727)),g.rng(g.noise(.28,4),.46,.60));over(g,g.mul(sc,.85),(.300,.300,.285),.36,.9)
over(g,g.mul(runs(g,.8),g.mul(g.rng(d,14,21),.6)),RUST,.75);over(g,nooks(g,.75),DARKOIL,.45);MT['dish']=g.m
b=last(painted('brassy',(.400,.215,.028),(.235,.115,.014),primer=(.055,.036,.020),chips=1.25,gloss=.46,under=(.33,.31,.27)));over(b,nooks(b,.9),DARKOIL,.5);over(b,b.mul(runs(b,.9),.45),(.050,.030,.012),.7);MT['ring']=b.m
rr=iron_('rimiron',(.066,.064,.068),(.165,.158,.162),1.9,much=1.35);over(rr,rr.mul(rr.rng(rr.noise(.62,8,.72,dist=.5),.53,.60),.80),(.150,.066,.028),.74,.15);over(rr,rr.mul(rr.rng(rr.noise(1.9,8,.74),.585,.61),.70),(.34,.335,.33),.40,.9);over(rr,nooks(rr,.85),DARKOIL,.5);MT['rim']=rr.m;MT['claw']=iron_('clawiron',(.062,.061,.066),(.145,.141,.146),.80,much=1.2).m
MT['race']=iron_('oilsteel',(.012,.012,.013),(.030,.030,.032),.25,(.26,.42)).m
t=iron_('toothsteel',(.090,.088,.096),(.185,.180,.190),.35,(.28,.46),(.74,.73,.74),1.25);over(t,t.mul(t.rng(t.noise(.9,7,.66),.56,.64),.55),BLOOD,.32);MT['tooth']=t.m
def eye_(name,power):
    e=M(name);n=e.noise(4,4,.5);e.set(Base_Color=e.mix(n,(.16,.003,.002),(.50,.012,.006)),Roughness=.10,Coat_Weight=1.0,Coat_Roughness=.04,Emission_Color=(1.0,.012,.004),Emission_Strength=power*glow);return e.m
MT['eye']=eye_('red',.62);MT['lamp']=eye_('red2',.55);MT['core']=eye_('red3',.50)

# ---- the back, which is what he looks at
r_=last(painted('greyrim',(.082,.092,.082),(.046,.053,.047),primer=(.22,.17,.10),chips=1.65,gloss=.48,under=(.36,.36,.35)));over(r_,r_.mul(r_.mul(r_.rng(r_.noise(1.7,3,.5,stretch=(.25,1,5.0),dist=.4),.675,.70),r_.rng(r_.noise(.30,4),.44,.58)),.85),(.33,.33,.32),.36,.9);over(r_,r_.mul(runs(r_,.7),.38),RUST,.72);over(r_,nooks(r_,.8),DARKOIL,.45);MT['brim']=MT['latch']=MT['cheek']=r_.m
def lathed(name,a,b,r=(.20,.34),dirt=.75):
    """Turned on a lathe: the light runs round it in a fan."""
    h=M(name);q=out_(h);cm=h.n('ShaderNodeCombineXYZ');h.L(h.mul(q,9.0),cm.inputs[0]);ln=h.noise(1.0,3,.6,vec=cm.outputs[0]);mid=h.noise(1.6,7,.66);c=h.mix(h.rng(ln,.3,.7),a,b);c=h.mix(h.mul(h.rng(mid,.50,.72),.5),c,tuple(x*.42 for x in a))
    w=h.mul(worn(h),.8);c=h.mix(w,c,(.78,.72,.64));g=grime(h);c=h.mix(h.mul(g,dirt),c,(.012,.009,.006));h.set(Base_Color=c,Metallic=h.math('SUBTRACT',1.0,h.mul(g,.6)),Roughness=h.add(h.rng(mid,.3,.7,*r),h.mul(g,.35)),Normal=h.bump(ln,.12,.004));return h
c=lathed('copperdrum',(.420,.150,.034),(.640,.265,.075));over(c,c.mul(c.rng(c.noise(.30,6,.62),.50,.66),.55),(.085,.036,.016),.52,.6);over(c,c.mul(runs(c,1.1),.30),(.055,.105,.080),.75);MT['drum']=c.m
MT['hub']=lathed('turnedsteel',(.270,.265,.255),(.480,.475,.460)).m
a=iron_('armsteel',(.150,.148,.143),(.290,.285,.275),.30,(.30,.46),(.70,.69,.66),1.0);ln=a.noise(26,2,.5,stretch=(.05,1,1));a.set(Normal=a.bump(ln,.16,.006,a.bs.inputs['Normal'].links[0].from_socket));over(a,nooks(a,.85),DARKOIL,.40);MT['arm']=MT['motor']=MT['post']=MT['tab']=a.m
o=last(painted('orangegear',(.560,.160,.016),(.330,.080,.009),primer=(.24,.22,.18),chips=1.35,gloss=.42,under=(.40,.38,.35)));over(o,nooks(o,.9),DARKOIL,.4);MT['gear']=o.m
s=iron_('steelbolt',(.200,.198,.190),(.380,.375,.365),.35,(.24,.40),(.80,.79,.77));MT['hubbolt']=MT['rivet']=s.m
bb=iron_('boltbrass',(.150,.085,.026),(.330,.200,.070),.45,(.30,.46),(.72,.52,.24));MT['bolt']=bb.m
l=M('gripleather');big,mid,fine=l.noise(.6,5,.6),l.noise(3.2,8,.70),l.noise(22,4,.62);cc=l.mix(l.rng(mid,.3,.7),(.060,.0175,.0060),(.175,.056,.018));cc=l.mix(l.mul(worn(l),.75),cc,(.36,.165,.070));gg=grime(l);cc=l.mix(l.mul(gg,.85),cc,(.010,.005,.003))
pol=l.rng(big,.46,.62);l.set(Base_Color=cc,Roughness=l.mix_(pol,.62,.33),Normal=l.bump(mid,.35,.018,l.bump(fine,.35,.007)));MT['grip']=l.m
hh=M('hoserubber');mm_=hh.noise(5,6,.6);c2=hh.mix(hh.rng(mm_,.3,.7),(.010,.010,.011),(.030,.029,.028));c2=hh.mix(hh.mul(worn(hh),.6),c2,(.12,.115,.11));hh.set(Base_Color=hh.mix(hh.mul(grime(hh),.7),c2,(.02,.015,.010)),Roughness=.62,Normal=hh.bump(mm_,.2,.008));MT['hose']=hh.m
import re as _re
for n in np.load(W_+('low.npz' if GAMES else 'parts.npz')).files:                                       # the copies wear what the first one wears
    n=n[:-2];s0=_re.sub(r'\d+$','',n)
    if n not in MT and s0 in MT:MT[n]=MT[s0]
SKY='gun'
STAGE=dict(fstop=11,exp=.55,wall=60)
CAM=dict(hero=((-.55,-1,.30),(0,-10,0),158,0,1.0),back=((.50,1,.34),(0,-4,0),158,0,1.0),grip=((.62,1,.42),(7,-1,0),95,0,1.0),edge=((-1,-.55,.25),(-14,-10,6),95,0,1.0))
APART=dict(rivet=(0,40,0))                                                            # the first rivet lies under the top latch, in the dark, and the other 23 wear its picture: lit by itself
