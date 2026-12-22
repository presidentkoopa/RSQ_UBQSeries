from PIL import Image
import glob,sys
fs=sorted(glob.glob('/home/claude/pcrig/dump_%s/*.ppm'%sys.argv[1])); o=Image.new('RGB',(2000,980))
for i,k in enumerate(range(-14,-6)):
    im=Image.open(fs[k]).convert('RGB'); w=im.width; o.paste(im.crop((0,int(w*.3),w,w)).resize((500,350)),((i%4)*500,(i//4)*360))
o.crop((0,0,2000,720)).save('/tmp/lay_%s.png'%sys.argv[1])
