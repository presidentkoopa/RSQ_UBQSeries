from ex import *
PC={'COMPENDIUM':'#ff9828','RAMP 2022':'#40c8ff','VALIANT':'#ff4050','UNFAMILIAR':'#c060ff','EDAY':'#60e040'}
def who():
    fr=[];N=72
    ML=['RSQ BOARD CHECK','','1,273 MAPS    OK','168,265 FOES  OK','BOTH HANDS    OK','','READY.']
    HL=[('PAY UP!',4),('AGAIN!',22),('OOH, THAT',40),('LOOKED BAD!',44)]
    for f in range(N):
        c=Cv(W,H,'#000000');w=133
        # machine
        c.rect(0,31,w,H-49,'#020a04');n=int(f*2.6)
        for i,l in enumerate(ML):
            t=l[:max(0,n)];n-=len(l);c.text((t[:-2] if t.endswith('OK') else t),6,62+i*16,'#40ff80',glow=.25)
            if t.endswith('OK') : c.text('OK',w-22,62+i*16,'#ffffff',glow=.3)
        if f%8<4: c.rect(6,178,7,8,'#40ff80',1,.5)
        c.text('THE MACHINE',w//2,40,'#40ff80',al='c');c.text('FACTS ONLY.',w//2,264,'#a0ffc0',al='c')
        # host: nobody has met him yet, so a shape behind a microphone
        d=Cv(w,H);rays(d,w//2,150,['#7a0838','#b81050'],18,ph=f/N*2*math.pi/9);c.a[31:H-18,w:2*w]=d.a[31:H-18]
        s=spr('cyber','Red',fr='ABCD'[(f//6)%4]);blit(c,s,w+w//2,252,1.35,sil='#1a0210',ol=('#ff4090',1,.7))
        c.rect(w+w//2-3,196,6,56,'#c0c0d0');m=np.zeros((H,W),np.uint8);cv2.circle(m,(w+w//2,190),9,255,-1);c.put(m>0,0,0,'#e8e8f0',.2);pix(c,'?',w+w//2,108,3,['#ffffff','#ffd0e8'],'#600028',1,0,.5)
        for t,s0 in HL:
            a=f-s0
            if 0<=a<17 or (t.startswith('OOH') and 0<=a<26) or (t.startswith('LOOK') and 0<=a<22):
                y=66 if not t.startswith('LOOK') else 84;kk=2 if len(t)<8 and a>1 else 1;kk=2 if len(t)<=7 else 1
                pix(c,t,w+w//2,y-(3 if a<2 else 0),kk,GOLD,'#400020',1,1,.6)
        c.text('THE HOST',w+w//2,40,'#ffb0d8',al='c');c.text('ENJOYS THIS.',w+w//2,264,'#ffb0d8',al='c')
        # you
        c.rect(2*w,31,W-2*w,H-49,'#0c0803');X=2*w+(W-2*w)//2;c.text('YOU',X,40,AM,al='c');c.text('YOU GOT 3RD!',X,66,'#ffffff',al='c')
        I='PKO';k=min(3,f//14)
        for i in range(3):
            x=X-42+i*30;on=i==k and f<48;ch=I[i] if i<k or f>=48 else ('ABCDEFGHIJKLMNOPQRSTUVWXYZ'[(f*3+i*5)%26] if on else '_')
            c.rect(x,92,26,34,'#3a2408' if on else '#1a1206');c.box(x,92,26,34,AM if on else '#6a4a18',1,.6 if on else 0);c.text(ch,x+13,101,'#ffffff',2,'c',glow=.4)
        for i,(a,b,q) in enumerate([('XSR','990,000','#ff3020'),('CLD','920,000','#ff6820'),('PKO','884,200','#ffe040'),('IJN','850,000','#b848e0')]):
            if i!=2 or f>=52: c.text(a,2*w+12,150+i*18,q,glow=.3);c.text(b,W-8,150+i*18,'#ffffff',al='r')
        c.text('LEAVES A MARK.',X,264,'#ffe0a0',al='c')
        for x in(w,2*w): c.rect(x-1,31,2,H-49,'#000000')
        fr.append(dress(c,'WHO IS TALKING','THREE VOICES. YOU ALWAYS KNOW WHICH.'))
    gif(fr,'out/33_who_is_talking.gif',80)
def packs():
    R=json.load(open('route5.json'));[m.update(lines=[(*l,0) for l in m['lines']]) for r in R for m in r];pos={}
    for a,row in enumerate(R):
        for b,m in enumerate(row): pos[a,b]=(128+a*61,163+(b-len(row)/2+.5)*41)
    P=[(0,0),(1,1),(2,1),(3,2),(4,3)];fr=[];N=96
    th={}
    for k,m in ((k,R[k[0]][k[1]]) for k in pos):
        t=Cv(50,38,'#000000');drawmap(t,m,(3,3,44,32),PC[m['set']]);th[k]=t.a.max(2)>0
    for f in range(N):
        c=Cv(W,H,'#07050d')
        for i,(s,k) in enumerate(PC.items()):
            y=42+i*46;a=ease((f-i*3)/8);x=int(-100+103*a);c.rect(x,y,93,38,mix('#07050d',k,.22));c.box(x,y,93,38,k,1,.4);c.rect(x,y,6,38,k,1,.4);c.text(s,x+10,y+8,'#ffffff');c.text({'COMPENDIUM':'1,047','RAMP 2022':'120','VALIANT':'32','UNFAMILIAR':'29','EDAY':'45'}[s]+' MAPS',x+10,y+22,mix(k,'#ffffff',.4))
        step=(f-26)/12.
        for (a,b) in pos:
            for d in(0,1):
                if (a+1,b+d) in pos:
                    p,q=pos[a,b],pos[a+1,b+d];on=(a,b) in P and (a+1,b+d) in P and step>=a+1
                    if f>18+a*2: c.line((p[0]+23,p[1]),(q[0]-23,q[1]),'#ffffff' if on else '#352a58',2 if on else 1,.7 if on else 0)
        for (a,b),(x,y) in pos.items():
            if f<16+a*2+b: continue
            m=R[a][b];k=PC[m['set']];on=(a,b) in P and step>=a;now=(a,b) in P and int(step)==a and 0<=step<6
            bg=mix('#07050d',k,.35 if on else .10);c.rect(x-23,y-18,46,36,bg);c.put(th[a,b],x-25,y-19,mix(k,'#ffffff',.5) if on else mix('#07050d',k,.55),.5 if on else 0);c.box(x-23,y-18,46,36,'#ffffff' if on else mix('#07050d',k,.5),2 if now else 1,.8 if on else 0)
        i=max(0,min(4,int(step)));
        if step>=0:
            m=R[i][P[i][1]];k=PC[m['set']];c.rect(102,33,296,24,'#07050d');c.text(m['title'],106,36,'#ffffff');c.text(m['set'],106,47,k,glow=.4);c.text('%d HOSTILES'%m['mon'],394,36,'#ffffff',al='r');c.text(format(m['hp'],',')+' HP',394,47,AM,al='r')
        (c.text('EASY LANES UP TOP',106,252,'#58d838'),c.text('HARD LANES BELOW',106,264,'#ff4030')) if f>40 else None
        fr.append(dress(c,'ONE ROUTE, FIVE PACKS','EVERY MAP YOU OWN BECOMES ONE GAME.',TEAL))
    gif(fr,'out/34_one_route_five_packs.gif',85)
if __name__=='__main__': who();packs()
