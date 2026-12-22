from guns import *
import zlib
TY={3004:'zombie',9:'shotgun',65:'chain',3001:'imp',3002:'demon',58:'demon',3006:'soul',3005:'caco',71:'pain',69:'knight',3003:'baron',66:'rev',67:'fatso',68:'arach',64:'vile',16:'cyber',7:'master',84:'zombie'}
HPN={3004:20,9:30,65:70,3001:60,3002:150,58:150,3006:100,3005:400,71:400,69:500,3003:1000,66:300,67:600,68:500,64:700,16:4000,7:3000,84:50}
PAL={'TECH':['Synthwave','Neon Arcade','Cyberpunk','Deep Ocean','Arctic','Matrix Green','Glacier'],'HELL':['Hellfire','Blood Moon','Lava Lamp','Inferno','Corruption'],'KEEP':['Gothic Candle','Holy','Sunset','Witching Hour'],'WILD':['Toxic Waste','Aurora','Biohazard','Radioactive','Martian'],'WORKS':['Ember','Vaporwave','Toxic Rainbow','Ultraviolet','Cyberpunk'],'UNKNOWN':['Monochrome']}
av=collections.Counter()
for m in MAPS:
    c=collections.Counter()
    for _,_,t in m['mons']: c[TY[t]]+=HPN[t]
    s=sum(c.values()) or 1;m['share']={k:v/s for k,v in c.items()}
    for k,v in m['share'].items(): av[k]+=v/len(MAPS)
rk={id(m):i for i,m in enumerate(sorted(MAPS,key=lambda m:m['hp']))}
order=['Common','Green','Blue','Purple','Cyan','Brown','Yellow','FireBlu','Gray','Red','Abyss','Black','White']
def pick(m):
    star=max(m['share'],key=lambda k:m['share'][k]/(av[k]+.03)) if m['share'] else 'imp'
    tier=order[min(12,int(rk[id(m)]/len(MAPS)*13))]
    L=PAL[m['motif']];prof=L[zlib.crc32((m['set']+m['map']).encode())%len(L)];return star,tier,prof
def mini(m,w=108,h=162):
    star,tier,prof=pick(m);F,Cl=PROF[prof];A=F[0];B=F[1%len(F)];D=F[2%len(F)] if max(C(F[2%len(F)]))>90 else F[0]
    c=Cv(w,h);vgrad(c,mix(Cl[0],'#000000',.45),mix(A,'#000000',.2));c2_=Cv(w,h);rays(c2_,w//2,h*.5,[A,B],16);cut=int(h*.77);c.a[:cut]=(c.a[:cut]*.5+c2_.a[:cut]*.5).astype(np.uint8);halftone(c,mix(A,'#000000',.75),h*.5,cut,5)
    drawmap(c,m,(5,16,w-10,h*.50),mix(D,'#ffffff',.55),None,.3)
    s=spr(star,tier);k=min((w-10)/s.shape[1],h*.56/s.shape[0],1.7);k=k if k<1 else max(1,k)
    blit(c,s,w//2,cut-(14 if star in('caco','pain','soul') else 0),k,ol=('#000000',1))
    c.rect(0,cut,w,h-cut,'#08060c');c.rect(0,cut,w,1,D,1,.6)
    t=m['title'] or m['map'];L=lines(t,13)[:2]
    for i,q in enumerate(L): c.text(q[:13],w//2,cut+5+i*9,'#ffffff',al='c',sh=mix(A,'#000000',.45))
    c.text('%dK'%round(m['hp']/1000),w-5,h-10,mix(D,'#ffffff',.4),al='r');c.text(m['map'],5,h-10,mix(D,'#ffffff',.4))
    c.box(0,0,w,h,mix(D,'#ffffff',.3));return c
def wall():
    ms=sorted(MAPS,key=lambda m:m['hp']);cols=17;rows=10;k=2;g=4;w,h=108,162;o=np.zeros((((h+g)*rows+g+40)*k,((w+g)*cols+g)*k,3),np.uint8);o[:]=(6,5,10)
    t=Cv((w+g)*cols+g,40,'#06050a');pix(t,'166 MAPS. 166 POSTERS. NOBODY DREW THEM.',t.w//2,8,3,['#ff40a0','#ffb020','#40ff80','#40c0ff','#a060ff'],'#ffffff',1,0,.3);o[:40*k]=t.out(None,k,.4)
    for i,m in enumerate(ms):
        a=mini(m).out(None,k,.45);x=(g+(i%cols)*(w+g))*k;y=(40+g+(i//cols)*(h+g))*k;o[y:y+h*k,x:x+w*k]=a
    cv2.imwrite('out/20_166_posters.png',o[:,:,::-1]);print(o.shape)
    p=[pick(m) for m in MAPS];print(collections.Counter(q[0] for q in p),collections.Counter(q[2] for q in p))
if __name__=='__main__':
    wall()
    c=Cv(640,360,'#403060')
    for i,n in enumerate(GP): blit(c,gun_(n),60+(i%5)*125,70+(i//5)*110,1,'cc',ol=('#000000',1))
    blit(c,gun_('rifle',150,tint='#b848e0'),500,300,1,'cc',ol=('#000000',1));c.out('guns.png',2)
