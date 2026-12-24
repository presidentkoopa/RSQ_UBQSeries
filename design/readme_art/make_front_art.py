# make_front_art.py <repo> <out dir>: the front page's banner (DOOM ARCADE VR over the walking monsters) and
# RSQ Vanilla Doom Guns' title and icon. Same panel, lettering and sprites as make_readme_art.py and make_mod_art.py.
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__))
LIB=os.path.join(HERE,'readme_art_lib.py')
exec(open(LIB).read().split("if __name__")[0])
from PIL import ImageDraw
OUT=sys.argv[2]; os.makedirs(OUT+'/mods',exist_ok=True)
RC=ROOT+'/MonsterRecolour/rsrecolour/'
def spr(col,pre):
    four=[pre+x for x in ('A1','B1','C1','D1')]
    if not os.path.exists(RC+col+'/'+four[0]+'.png'): four=[pre+x for x in ('A1D1','B1E1','C1F1','B1E1')]
    return [Image.open(RC+col+'/'+n+'.png').convert('RGBA') for n in four]
# --- the banner
BW,BH=960,300
a=np.zeros((BH,BW,4),np.uint8); y=np.linspace(0,1,BH)[:,None]
a[:,:,0]=14+50*y**3; a[:,:,1]=10+8*y; a[:,:,2]=22+10*(1-y); a[:,:,3]=255
BG=Image.fromarray(a,'RGBA'); d=ImageDraw.Draw(BG)
for x in range(0,BW+140,48): d.line((x,BH-46,x-140,BH),fill=(70,24,30,255))
d.line((0,BH-46,BW,BH-46),fill=(120,40,40,255))
base,hot=word('DOOM ARCADE VR',COL['red'],4),word('DOOM ARCADE VR',WHITE,4)
cast=[('green','TROO'),('blue','SARG'),('purple','HEAD'),('cyan','SPOS'),('brown','SKEL'),('yellow','FATT'),
      ('fireblu','BOSS'),('gray','BSPI'),('red','PAIN'),('black','CYBR')]
seqs=[spr(c,p) for c,p in cast]; gap=BW/len(cast); fr=[]
for f in range(24):
    c=BG.copy(); t=hot if f in (0,1,4,5) else base
    c.alpha_composite(t,((BW-t.width)//2,70))
    for i,s in enumerate(seqs):
        im=s[(f//3+i)%4]; c.alpha_composite(im,(int(i*gap+gap/2-im.width/2),BH-im.height-2))
    fr.append(c.convert('RGB'))
q=[f.quantize(200,method=Image.MEDIANCUT,dither=Image.Dither.NONE) for f in fr]
q[0].save(OUT+'/doom_arcade_vr.gif',save_all=True,append_images=q[1:],duration=90,loop=0,optimize=True)
# --- RSQ Vanilla Doom Guns
def walk(hmax):
    ims=spr('green','SPOS'); k=min(2.0,hmax/max(i.height for i in ims))
    return [i.resize((max(1,int(i.width*k)),max(1,int(i.height*k))),Image.NEAREST) for i in ims]
base,hot=word('VANILLA DOOM GUNS',COL['green'],4),word('VANILLA DOOM GUNS',WHITE,4)
w=walk(72); mw=max(i.width for i in w); Hh=max(base.height,max(i.height for i in w))+8
W=mw*2+base.width+int(base.height*0.5)+60; tx=mw+30; frames=[]
for f in range(36):
    c=Image.new('RGBA',(W,Hh),(0,0,0,0))
    t=smear(hot if f<2 else base,1.0-f*0.25) if f<4 else (hot if (f<10 and f%2==0) else base)
    c.alpha_composite(t.crop((0,0,min(t.width,W-tx),t.height)),(tx,(Hh-base.height)//2))
    s=w[(f//3)%4]; c.alpha_composite(s,((mw-s.width)//2,Hh-s.height-2))
    s=w[(f//3+2)%4].transpose(Image.FLIP_LEFT_RIGHT); c.alpha_composite(s,(W-mw+(mw-s.width)//2,Hh-s.height-2))
    frames.append(c)
save_gif(frames,[110]*36,OUT+'/mods/vanilladoomguns_title.gif')
s=walk(56)[0]; c=Image.new('RGBA',(max(s.width,64),60),(0,0,0,0)); c.alpha_composite(s,((c.width-s.width)//2,60-s.height-2))
c.save(OUT+'/mods/vanilladoomguns_icon.png')
