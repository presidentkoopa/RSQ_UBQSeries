import os, sys
from PIL import Image, ImageDraw
run=sys.argv[1]; out=sys.argv[2]; step=int(sys.argv[3]) if len(sys.argv)>3 else 1; cols=int(sys.argv[4]) if len(sys.argv)>4 else 10; w=int(sys.argv[5]) if len(sys.argv)>5 else 190
d='/home/claude/rigdata/shots/%s/'%run; fs=sorted(os.listdir(d))[::step]
rows=(len(fs)+cols-1)//cols
im=Image.new('RGB',(cols*(w+4),rows*(w+4)),'white'); dr=ImageDraw.Draw(im)
for i,f in enumerate(fs):
    im.paste(Image.open(d+f).resize((w,w)),((i%cols)*(w+4),(i//cols)*(w+4))); dr.text(((i%cols)*(w+4)+3,(i//cols)*(w+4)+2),f[2:6],fill=(255,255,0))
im.save(out); print(len(fs), im.size)
