from guns import *
from c2 import rays,halftone
AM='#ffb83c'
def radio():
    pr=PROF['Vaporwave'];c=corridor(640,480,pr[0],pr[1]);c.a=(c.a*.5).astype(np.uint8);c.gl=(c.gl*.5).astype(np.uint8)
    pix(c,'PICK A STATION',320,14,4,['#ffffff','#ffe860','#ff9820','#ff4828'],'#30104a',2,3,.5)
    c.gl[62:430,30:610]=0;c.rect(30,62,580,368,'#000000');
    for y in range(362): c.rect(33,65+y,574,1,mix('#3a3450','#14101e',y/362))
    c.box(33,65,574,362,'#8078a8',2)
    # the dial window
    c.rect(48,80,544,70,'#120804');c.box(48,80,544,70,AM,2,.5)
    for i in range(65):
        x=62+i*8;h=14 if i%8==0 else 7;c.rect(x,122-h,1,h,'#ffce70' if i%8==0 else '#a06820',1,.25)
    for i,t in enumerate(['88','92','96','100','104','108']): c.text(t,int(63+i*102.4),130,'#ffce70',al='c')
    c.rect(248,103,3,45,'#ff3020',1,1);c.text('NOW PLAYING  SONG 100   FSCHR, L\'EMPEREUR',62,88,'#ffffff',glow=.3)
    S=[('SYNTHDOOM','350 SONGS','NEON AND SPEED','#ff50b0','caco','Purple'),('YAMAHA','3,245 SONGS','GENESIS CHIP TUNES','#40a0ff','cyber','Blue'),('COSMIC HORROR','20 SOUNDSCAPES','NO BEAT. JUST DREAD.','#9060ff','vile','Abyss'),('THE WAD ITSELF','857 IN THE COMPENDIUM','WHAT THE MAPPER PICKED','#60e040','imp','Green')]
    for i,(a,b,d,k,n,t) in enumerate(S):
        x=48+(i%2)*276;y=162+(i//2)*96;on=i==0
        for r in range(86): c.rect(x,y+r,268,1,mix('#0c0814',k,(.42 if on else .16)*(1-r/130)))
        c.box(x,y,268,86,k,3 if on else 1,.9 if on else .1);s=spr(n,t);q=min(70/s.shape[0],70/s.shape[1]);blit(c,s,x+40,y+80,q,ol=('#000000',1))
        c.text(a,x+82,y+14,'#ffffff',2 if len(a)<=11 else 1,sh='#000000');c.text(b,x+82,y+40,mix(k,'#ffffff',.45));c.text(d,x+82,y+56,'#c8c0e0')
    for x,t in((92,'VOLUME'),(548,'TUNE')):
        m=np.zeros((480,640),np.uint8);cv2.circle(m,(x,384),25,255,-1);c.put(m>0,0,0,'#08060c');m[:]=0;cv2.circle(m,(x,384),21,255,-1);c.put(m>0,0,0,'#70688c');m[:]=0;cv2.circle(m,(x,384),14,255,-1);c.put(m>0,0,0,'#3c3650')
        a=-.9 if t=='TUNE' else .7;c.line((x+6*math.sin(a),384-6*math.cos(a)),(x+19*math.sin(a),384-19*math.cos(a)),'#ff4030',3,.6);c.text(t,x,414,'#c8c0e0',al='c')
    c.rect(140,362,360,46,'#06040a');c.box(140,362,360,46,'#5a5278')
    rr=random.Random(4)
    for i in range(44):
        h=int(6+30*abs(math.sin(i*.5))*rr.uniform(.4,1));
        for q in range(0,h,4): c.rect(146+i*8,402-q,6,3,'#40ff60' if q<18 else ('#ffe040' if q<27 else '#ff4030'),1,.35)
    c.text('TURN THE KNOB WITH YOUR HAND. IT REMEMBERS WHERE YOU LEFT IT.',320,446,'#ffffff',al='c',sh='#000000')
    c.out('out/32_the_radio.png',3,.55)
radio()
