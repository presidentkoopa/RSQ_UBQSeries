from s1 import *
Mx=N['I']['m'];T1,T2='HAND OF THE','HEATHEN'
def shear(m,k=.3):
    h,w=m.shape;o=np.zeros((h,w+int(h*k)+1),bool)
    for y in range(h): d=int((h-1-y)*k);o[y,d:d+w]=m[y]
    return o
def fp(c,P,col,a=1,glow=0): m=np.zeros((c.h,c.w),np.uint8);cv2.fillPoly(m,[np.array(P,np.int32)],255);c.put(m>0,0,0,col,glow,a)
def circ(c,x,y,r,col,t=-1,glow=0): m=np.zeros((c.h,c.w),np.uint8);cv2.circle(m,(int(x),int(y)),int(r),255,t);c.put(m>0,0,0,col,glow)
def pt(c,m,x,y,col,ol='#000000',t=1,glow=0,sh=0):
    o=outline(m,t)
    if sh:c.put(o,x-t+sh,y-t+sh,ol)
    c.put(o,x-t,y-t,ol);c.put(m,x,y,col,glow)
def sky():
    c=Cv(320,240);c.a[:]=ramp(240,[(0,'#0848d8'),(.35,'#38a8ff'),(.55,'#c8f0ff'),(.56,'#38b048'),(1,'#187828')])[:,None]
    rnd=random.Random(4)
    for x,y,sz in((92,42,2),(150,30,2),(300,40,3)):
        for i in range(-3,4): circ(c,x+i*4*sz,y-(3-abs(i))*sz*1.2,(4.6-abs(i)*.7)*sz,'#ffffff')
        c.rect(x-15*sz,y+2*sz,30*sz,240,'#ffffff',0)
    for y in range(134,240):
        k=(y-131)/109;z=1/(y-131.0);b=int(18*z*26+.5)%2;hw=8+150*k;w=.6*hw;u=max(0,(.62-k)/.62);off=.4*hw+u*u*96
        c.rect(0,y,320,1,'#48c858' if b else '#38b048')
        for cx in(160-off,160+off): c.rect(cx-w*1.14,y,w*2.28,1,'#ffffff' if b else '#e82820')
        for cx in(160-off,160+off): c.rect(cx-w,y,2*w,1,'#8c8c94' if b else '#84848c')
        if b:
            if u*u*96<w*.35: c.rect(160-hw*.025,y,max(1,hw*.05),1,'#ffffff')
            else:
                for cx in(160-off,160+off): c.rect(cx-w*.03,y,max(1,w*.06),1,'#ffffff')
    for x in(206,): 
        c.rect(x+8,146,4,40,'#606068');c.rect(x+92,146,4,40,'#606068');c.rect(x-2,60,108,88,'#ffffff');c.rect(x,62,104,84,'#0a7038');c.box(x+2,64,100,80,'#ffffff');drawmap(c,Mx,(x+8,70,88,50),'#ffffff','#58b080');c.text('105 HOSTILE',x+52,126,'#ffe040',al='c');c.text('19,730 HP',x+52,135,'#ffffff',al='c')
    m=shear(big('ZONE I',4,True));pt(c,m,4,58,bands(32,['#ffffff','#ffe860','#ffb020','#ff5a18']),'#081860',2,0,3)
    m=shear(big(T1,2,True));pt(c,m,12,100,'#ffffff','#081860',1,0,2);m=shear(big(T2,2,True));pt(c,m,12,118,'#ffffff','#081860',1,0,2)
    c.text('< LEFT H',40,206,'#ffffff',sh='#000000');c.text('RIGHT I >',282,206,'#ffe040',al='r',sh='#000000');c.text('STAGE 4',12,12,'#ffffff',sh='#081860');return c
def zone():
    c=Cv(320,240,'#020c18')
    for y in range(0,240,12): c.rect(0,y,320,1,'#061c2a')
    for yy in(0,222):
        c.rect(0,yy,320,18,'#5a1008')
        for x in range(-20,330,18): fp(c,[(x,yy),(x+8,yy),(x+2,yy+4),(x-6,yy+4)],AM);fp(c,[(x,yy+14),(x+8,yy+14),(x+2,yy+18),(x-6,yy+18)],AM)
        c.text('ALERT   ZONE I   ALERT   ZONE I   ALERT',4,yy+6,'#ffd8c0')
    c.text('ZONE',14,30,AM,2);m=big('I',12,False);m=big('I',8,True);c.put(m,20,54,RED,.9)
    c.text(T1,14,128,W,2 if False else 1);c.text(T2,14,138,W);c.text('THE WAY ID DID E4',14,150,'#5a8898')
    for i,(a,b) in enumerate((('HOSTILES','105'),('TOTAL HP','19,730'),('HEAVIES','1'))): c.text(a,14,172+i*13,'#5a8898');c.text(b,150,172+i*13,W,al='r')
    c.box(162,30,148,182,TEAL);drawmap(c,Mx,(168,40,136,160),MC['TECH'],dim(MC['TECH'],.3),.9)
    f=fit(Mx,(168,40,136,160))
    for p in Mx['mons']: q=f(p);c.rect(q[0],q[1],1,1,RED,1,.8)
    c.text('STAGE 4',304,202,AM,al='r');return c
def champ():
    c=Cv(320,240,'#1a1060');fp(c,[(0,0),(190,0),(130,240),(0,240)],'#c01828');fp(c,[(190,0),(320,0),(320,240),(130,240)],'#1838b0')
    for y in range(0,240,6):
        for x in range(0,320,6):
            r=2 if (x+y)%12==0 else 0
            if r and y>110: c.rect(x,y,2,2,'#ffffff',.16)
    fp(c,[(186,0),(196,0),(136,240),(126,240)],'#ffffff')
    fp(c,[(196,34),(312,34),(290,160),(166,160)],'#ffffff');fp(c,[(198,37),(308,37),(287,157),(170,157)],'#081040');drawmap(c,Mx,(190,42,96,108),'#ffe860','#4860c0')
    m=big('ZONE',4,True);pt(c,m,10,18,bands(m.shape[0],['#fff8a0','#ffd820','#ff9010','#f03808']),'#000000',3,0,2)
    m=big('I',8,True);m=np.repeat(np.repeat(big('I',8,True),2,0),2,1)[:, :];m=m[:112];pt(c,m,24,58,bands(m.shape[0],['#fff8a0','#ffe850','#ffd020','#ff9010','#ff5808','#e82008']),'#000000',4,0,3)
    fp(c,[(0,178),(320,166),(320,210),(0,222)],'#000000')
    m=big('HAND OF THE HEATHEN',2,True);pt(c,m,10,186,bands(16,['#ffffff','#ffe850','#ff9010']),'#a01000',1)
    c.text('105 FOES',312,214,'#ffe850',al='r',sh='#000000');c.text('19,730 POWER',312,226,'#ffffff',al='r',sh='#000000');c.text('STAGE 4',10,226,'#ffffff',sh='#000000');return c
def serv():
    c=Cv(320,240,'#000000')
    for x in range(0,320,16): c.rect(x,0,1,240,'#303030')
    for y in range(0,240,16): c.rect(0,y,320,1,'#303030')
    for i,k in enumerate(['#ffffff','#ffff00','#00ffff','#00ff00','#ff00ff','#ff0000','#0000ff','#606060']): c.rect(16+i*36,176,36,32,k)
    c.rect(16,16,288,152,'#000000');g='#40ff60'
    for i,(a,b,k) in enumerate([('ZONE TEST','4-I','#ffffff'),('','',''),('NAME','HAND OF THE',g),('','HEATHEN',g),('ROM','E4M7',g),('HOSTILES','0105',g),('TOTAL HP','019730',g),('HEAVY','0001',g),('SECRET','0002',g),('EXIT','OK','#ffffff')]):
        c.text(a,24,24+i*13,k or g);c.text(b,100,24+i*13,k or g)
    drawmap(c,Mx,(196,30,100,124),'#ffffff','#606060');c.text('PRESS TEST TO GO',160,220,'#ff60ff',al='c');return c
def toy():
    c=Cv(320,240,'#ff7ab8')
    for i in range(-3,9): 
        fp(c,[(i*50,0),(i*50+25,0),(i*50+145,240),(i*50+120,240)],'#ff92c8')
    c.rect(0,214,320,26,'#30c0a8');
    for x in range(0,320,20): circ(c,x+10,214,10,'#30c0a8')
    # jointed arm of circles
    P=[(20,224),(34,196),(38,166),(52,138),(78,118),(108,110)]
    for i,(x,y) in enumerate(P): r=17-i*1.6;circ(c,x+2,y+3,r,'#401848');circ(c,x,y,r,'#401848');circ(c,x,y,r-2,['#ffd020','#ff5838'][i%2]);circ(c,x-r*.3,y-r*.3,r*.25,'#ffffff')
    fp(c,[(112,34),(306,22),(314,196),(122,204)],'#401848');fp(c,[(110,30),(304,18),(312,192),(120,200)],'#401848');fp(c,[(114,34),(300,22),(308,188),(124,196)],'#fff8e0')
    drawmap(c,Mx,(134,92,86,92),'#3078f0','#a8c8ff')
    c.text('105',290,104,'#ff5838',3,'r',smooth=False);c.text('BAD GUYS',298,130,'#401848',al='r');c.text('19,730 HP',298,146,'#401848',al='r');c.text('1 BIG ONE!',298,162,'#ff5838',al='r')
    m=big('ZONE I',4,True);pt(c,m,117,40,bands(m.shape[0],['#ffe850','#ffb820','#ff7838']),'#401848',2,0,2)
    c.text(T1+' '+T2,212,78,'#401848',al='c')
    circ(c,112,112,12,'#401848');circ(c,112,112,10,'#ff5838');circ(c,130,106,7,'#401848');circ(c,130,106,5,'#ffd020');circ(c,126,120,7,'#401848');circ(c,126,120,5,'#ffd020')
    c.text('STAGE 4. GO! GO!',160,226,'#ffffff',al='c',sh='#106858');return c
STR={'Z':[(0,0,1,0),(1,0,0,1),(0,1,1,1)],'O':[(0,0,1,0),(1,0,1,1),(1,1,0,1),(0,1,0,0)],'N':[(0,1,0,0),(0,0,1,1),(1,1,1,0)],'E':[(1,0,0,0),(0,0,0,1),(0,1,1,1),(0,.5,.7,.5)],'I':[(.5,0,.5,1),(.1,0,.9,0),(.1,1,.9,1)],'H':[(0,0,0,1),(1,0,1,1),(0,.5,1,.5)],'A':[(0,1,.5,0),(.5,0,1,1),(.22,.62,.78,.62)],'D':[(0,0,.6,0),(.6,0,1,.4),(1,.4,1,.6),(1,.6,.6,1),(.6,1,0,1),(0,1,0,0)],'F':[(0,1,0,0),(0,0,1,0),(0,.5,.7,.5)],'T':[(0,0,1,0),(.5,0,.5,1)],' ':[],'1':[(.5,0,.5,1)],'0':[(0,0,1,0),(1,0,1,1),(1,1,0,1),(0,1,0,0)],'5':[(1,0,0,0),(0,0,0,.5),(0,.5,1,.5),(1,.5,1,1),(1,1,0,1)],'9':[(1,.5,0,.5),(0,.5,0,0),(0,0,1,0),(1,0,1,1)],'7':[(0,0,1,0),(1,0,.4,1)],'3':[(0,0,1,0),(1,0,1,1),(1,1,0,1),(.3,.5,1,.5)],',':[(.4,1,.2,1.2)],'P':[(0,1,0,0),(0,0,1,0),(1,0,1,.5),(1,.5,0,.5)],'S':[(1,0,0,0),(0,0,0,.5),(0,.5,1,.5),(1,.5,1,1),(1,1,0,1)],'L':[(0,0,0,1),(0,1,1,1)],'G':[(1,0,0,0),(0,0,0,1),(0,1,1,1),(1,1,1,.5),(1,.5,.5,.5)],'4':[(0,0,0,.5),(0,.5,1,.5),(1,0,1,1)]}
def vec(c,s,x,y,w,h,col,gap=.4,al='l',gl=.8):
    if al=='r': x-=len(s)*w*(1+gap)-w*gap
    for i,ch in enumerate(s):
        for a,b,d_,e in STR[ch]: c.line((x+i*w*(1+gap)+a*w,y+b*h),(x+i*w*(1+gap)+d_*w,y+e*h),col,1,gl)
def phos():
    c=Cv(320,240,'#000000');P=[p for l in Mx['lines'] for p in l[:2]];cx=(min(p[0] for p in P)+max(p[0] for p in P))/2;cy=(min(p[1] for p in P)+max(p[1] for p in P))/2;S=max(max(p[0] for p in P)-min(p[0] for p in P),1)
    an=.62
    def pr(p,z):
        x=(p[0]-cx)/S;y=(p[1]-cy)/S;x,y=x*math.cos(an)-y*math.sin(an),x*math.sin(an)+y*math.cos(an);ph=.92;Y=-(y*math.sin(ph)+z*math.cos(ph));d=1.5+y*math.cos(ph)-z*math.sin(ph);return 166+x*286/d,146+Y*286/d
    A=np.zeros((240,320),np.uint8);B=A.copy()
    for a,b,one,sp in Mx['lines']:
        if not one:continue
        for z,L in((0,B),(.07,A)): p,q=pr(a,z),pr(b,z);cv2.line(L,(int(p[0]),int(p[1])),(int(q[0]),int(q[1])),255,1)
        p,q=pr(a,0),pr(a,.07);cv2.line(B,(int(p[0]),int(p[1])),(int(q[0]),int(q[1])),255,1)
    c.put(B>0,0,0,'#0a4a60',.2);c.put(A>0,0,0,'#58e8ff',.8)
    for p in Mx['mons']:
        q=pr(p,.02);c.rect(q[0],q[1],2,1,'#ff4848',1,1)
    vec(c,'ZONE I',12,12,18,24,'#ffffff');vec(c,'HAND OF THE HEATHEN',12,48,6,9,'#58e8ff',.5)
    vec(c,'105',306,12,10,16,'#ff5858',al='r');vec(c,'19,730 HP',306,36,6,9,'#ff5858',.5,'r');vec(c,'STAGE 4',12,222,6,9,'#58e8ff',.5);return c
def sheet():
    L=[('BLUE SKY',sky),('ZONE BOARD',zone),('CHAMPION',champ),('SERVICE MODE',serv),('TOY BOX',toy),('PHOSPHOR',phos)]
    k=3;gw,gh=320*k,240*k;pad=24;top=48;W_=3*gw+4*pad;H_=2*(gh+top)+3*pad;o=np.zeros((H_,W_,3),np.uint8);o[:]=(14,12,18)
    for i,(n,f) in enumerate(L):
        c=f();a=c.out(None,k,.85,.08 if n in('ZONE BOARD','SERVICE MODE') else 0);x=pad+(i%3)*(gw+pad);y=pad+(i//3)*(gh+top+pad)
        t=Cv(320,16,'#0e0c12');t.text('%d %s'%(i+1,n),0,4,'#ffffff');o[y:y+48,x:x+gw]=t.out(None,3);o[y+top:y+top+gh,x:x+gw]=a
    cv2.imwrite('out/08_six_looks.png',o[:,:,::-1]);print(o.shape)
if __name__=='__main__': sheet()
