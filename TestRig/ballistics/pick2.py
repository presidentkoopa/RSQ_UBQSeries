import sys, glob, json
from PIL import Image, ImageChops, ImageStat
d=sys.argv[1]
f=sorted(glob.glob(d+'/*.ppm'))
prev=None; diffs=[]
for x in f:
    im=Image.open(x).convert('RGB').resize((160,160))
    diffs.append(0 if prev is None else sum(ImageStat.Stat(ImageChops.difference(im,prev)).mean)/3)
    prev=im
warps=[i for i,v in enumerate(diffs) if v>12]
# merge adjacent
W=[]
for i in warps:
    if not W or i-W[-1]>8: W.append(i)
shots=[]
for w in W:
    j=None
    for k in range(w+5, min(w+40,len(diffs))):
        if diffs[k]>0.5: j=k; break
    shots.append((w,j))
print(len(f), shots)
json.dump(shots, open(d+'/shots.json','w'))
