# make_retired_art.py <repo> <icon> [<icon> ...]: a red X over a mod's icon, for mods no longer in use.
# Reads design/readme_art/mods/<icon>.png, writes <icon>_retired.png.
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE,'readme_art_lib.py')).read().split("if __name__")[0])
from PIL import ImageDraw
def cross(w,h,cell,arm):
    # drawn small, then blown up: the same chunky pixels as the lettering
    W,H=w//cell,h//cell; im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    for wd,c in ((arm+2,(8,8,10,255)),(arm,(225,24,24,255))):
        i=(arm+2)//2+(0 if wd>arm else 1)
        d.line((i,i,W-1-i,H-1-i),fill=c,width=wd); d.line((W-1-i,i,i,H-1-i),fill=c,width=wd)
    return im.resize((W*cell,H*cell),Image.NEAREST)
def over(im,x):
    im=im.convert('RGBA'); im.alpha_composite(x,((im.width-x.width)//2,(im.height-x.height)//2)); return im
M=HERE+'/mods/'
for n in sys.argv[2:]:
    im=Image.open(f'{M}{n}.png').convert('RGBA'); a=min(im.size)//2*2
    over(im,cross(a,a,2,4)).save(f'{M}{n}_retired.png')
