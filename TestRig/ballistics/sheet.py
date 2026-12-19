import sys, glob
from PIL import Image
d=sys.argv[1]; out=sys.argv[2]; idx=[int(v) for v in sys.argv[3].split(',')]; cols=int(sys.argv[4]); crop=sys.argv[5] if len(sys.argv)>5 else ''
f=sorted(glob.glob(d+'/*.ppm'))
ims=[]
for i in idx:
    im=Image.open(f[i]).convert('RGB')
    if crop:
        a=[int(v) for v in crop.split(',')]; im=im.crop(a)
    ims.append(im)
w,h=ims[0].size; sc=int(sys.argv[6]) if len(sys.argv)>6 else 1
rows=(len(ims)+cols-1)//cols
W=Image.new('RGB',(cols*w*sc+(cols-1)*4,rows*h*sc+(rows-1)*4),(255,255,255))
for k,im in enumerate(ims):
    W.paste(im.resize((w*sc,h*sc),Image.NEAREST),((k%cols)*(w*sc+4),(k//cols)*(h*sc+4)))
W.save(out); print(W.size)
