import numpy as np, os
from PIL import Image, ImageFilter
import pick
W='/tmp/mw/Companion/'
M={0:'RQCICM',40:'RQCIST',27:'RQCIGO',33:'RQCITG',14:'RQCIFG',37:'RQCIFR',5:'RQCIGN',21:'RQCIVS',39:'RQCIHU',34:'RQCIAG'}
sheet=Image.new('RGB',(5*260,2*260),(20,30,28))
for i,(n,lump) in enumerate(M.items()):
    a=np.asarray(Image.open(pick.out[n][1]).convert('RGB')).astype(int); r,g,b=a[...,0],a[...,1],a[...,2]
    key=(g>150)&(r<g*.45)&(b<g*.45)

    al=Image.fromarray((~key*255).astype('uint8'))
    # the biggest piece only
    import scipy.ndimage as nd
    lab,c=nd.label(~key); sz=nd.sum(~key,lab,range(1,c+1)); keep=lab==(1+int(np.argmax(sz))); keep=nd.binary_erosion(keep,iterations=1)
    g2=np.minimum(g,np.maximum(r,b)*1.35+12)              # no green light left on the edge
    im=Image.fromarray(np.dstack([np.clip(r*1.35,0,255),np.clip(g2*1.35,0,255),np.clip(b*1.35,0,255),keep*255]).astype('uint8'),'RGBA')
    im=im.crop(im.getbbox())
    if n==14:
        gr=Image.open(os.environ['GREN']).convert('RGBA'); gr=Image.eval(gr,lambda v:min(255,int(v*1.5))) if 0 else gr.resize((int(gr.width*110/gr.height),110),Image.LANCZOS); pad=Image.new('RGBA',(im.width,im.height+70)); pad.alpha_composite(im,(0,70)); al=np.asarray(im)[...,3]; ys,xs=np.nonzero(al); hx=int(xs[ys<ys.min()+20].mean()); pad.alpha_composite(gr,(max(0,hx-gr.width//2),0)); im=pad
    # premultiplied down to 240 high
    k=min(240/im.height,240/im.width); im=im.convert('RGBa').resize((int(im.width*k),int(im.height*k)),Image.LANCZOS).convert('RGBA')
    out=Image.new('RGBA',(256,256)); out.alpha_composite(im,((256-im.width)//2,(256-im.height)//2))
    out.save(W+'graphics/%s.png'%lump,optimize=True); sheet.paste(out,(i%5*260,i//5*260),out)
sheet.save('/tmp/p.jpg',quality=92)
