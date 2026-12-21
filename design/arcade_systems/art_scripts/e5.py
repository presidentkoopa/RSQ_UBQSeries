from ex import *
from c2 import rays,halftone
def typed(t,n): return t[:max(0,n)]
def stamp(c,x,y,t,a,k='#ff3050'):
    s=1+max(0,(4-a))*.35;m=big(t,2,True);w=int(m.shape[1]*s);h=int(m.shape[0]*s);m=cv2.resize(m.astype(np.uint8),(w,h),interpolation=cv2.INTER_NEAREST)>0
    c.rect(x-w//2-7,y-h//2-6,w+14,h+12,'#000000',.75);c.box(x-w//2-7,y-h//2-6,w+14,h+12,k,2,.8 if a<6 else .4);c.put(m,x-w//2,y-h//2,'#ffffff' if a<2 else k,.7 if a<6 else .35)
FIGHTS=[dict(spr=('cyber','Red'),pal=('Hellfire','hell'),name='RED BOSS',l=[('BREAK ITS FRIENDS FIRST.','THE FIGHT'),('YOUR LEFT HAND IS LAZY.','YOU'),('WAVE TO IT.','???')],took=[1,0,1],said='IT WAVED BACK.'),
        dict(spr=('baron','FireBlu'),pal=('Synthwave','tech'),name='FIREBLU BOSS',l=[('SAVE AMMO. IT GETS UP TWICE.','THE FIGHT'),('TRY A DIFFERENT GUN.','YOU'),('THINK OF SOUP.','???')],took=[1,1,0],said='WERE YOU THINKING OF SOUP?')]
L=84
def advice():
    fr=[]
    for fi,F in enumerate(FIGHTS):
        pr=PROF[F['pal'][0]];base=corridor(W,H,pr[0],pr[1],F['pal'][1],hz=H*.5,end=1400);K=TC[F['spr'][1]]
        if F['spr'][1]=='FireBlu': K='#ff7050'
        for f in range(L):
            c=Cv(W,H);won=f>=54;d=.42 if f<48 else .8;c.a=(base.a*d).astype(np.uint8);c.gl=(base.gl*d).astype(np.uint8)
            z=ease(f/50);k=(.78+.34*z)*(1.0 if F['spr'][0]=='cyber' else 1.35)
            if not won: blit(c,spr(*F['spr'],fr='ABCD'[(f//5)%4] if f<48 else 'A'),296,262,k,mul=.45+.55*z,ol=('#000000',1))
            else:
                a=f-54
                for i in range(26):
                    r=random.Random(i+fi*50);x=296+(r.uniform(-70,70))*ease(a/8);y=200+r.uniform(-70,50)*ease(a/8)+a*a*.12;s=r.choice([3,4,6]);c.rect(int(x),int(y),s,s,r.choice([K,'#ffe060','#ffffff']),max(0,1-a/16),max(0,.8-a/16))
            c.gl[34:250,0:212]=(c.gl[34:250,0:212]*.25).astype(np.uint8);c.rect(0,34,212,216,'#000000',.62)
            c.text(F['name'],12,42,K,glow=.5);c.text('A WORD BEFORE WE START.' if not won else 'AND HOW DID YOU DO?',12,56,'#c8b8e8')
            for i,(t,who) in enumerate(F['l']):
                y=80+i*54;n=int((f-6-i*13)*2.4)
                if n<=0: continue
                pix(c,str(i+1),22,y,3,GOLD,'#301018',2,2,.4)
                words=typed(t,n).split(' ');ln=[''];
                full=t.split(' ');rows=[''];
                for w_ in full:
                    if len(rows[-1])+len(w_)+1>18: rows.append('')
                    rows[-1]=(rows[-1]+' '+w_).strip()
                left=n
                for r_,row in enumerate(rows): c.text(row[:max(0,left)],44,y+r_*12+(0 if len(rows)>1 else 5),'#ffffff',glow=.25);left-=len(row)+1
                if won and f>=58+i*4:
                    a=f-58-i*4
                    if F['took'][i]: stamp(c,172,y+34,'YES',a,'#40ff80')
                    elif a>2: c.text('NO' if i<2 else 'WE CANNOT TELL.',194,y+32,'#8a7aa8',al='r')
            if won and f>=72: c.rect(214,196,184,30,'#000000',.7);c.text(F['said'][:int((f-71)*2.6)],306,207,'#ffe860',al='c',glow=.5) if len(F['said'])<=22 else [c.text(p,306,200+j*12,'#ffe860',al='c',glow=.5) for j,p in enumerate(['WERE YOU','THINKING OF SOUP?'])]
            fr.append(dress(c,'THREE PIECES OF ADVICE','ONE IS TRUE. ONE IS ABOUT YOU. ONE IS ODD.',GOLD))
    fr=fr[44:]+fr[:44];gif(fr,'out/49_three_pieces_of_advice.gif',85,hold=0)
advice()
