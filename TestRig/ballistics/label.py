import sys, glob, json
from PIL import Image, ImageDraw, ImageFont
def font(sz):
    try: return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', sz)
    except: return ImageFont.load_default()
def grid(spec, out, cols, title, crop=None, scale=1, cellw=None):
    # spec: list of (dir, frameindex, label)
    ims=[]
    for d,i,lab in spec:
        f=sorted(glob.glob(d+'/*.ppm'))
        im=Image.open(f[i]).convert('RGB')
        if crop: im=im.crop(crop)
        if scale!=1: im=im.resize((im.width*scale, im.height*scale), Image.NEAREST)
        ims.append((im,lab))
    w,h=ims[0][0].size; rows=(len(ims)+cols-1)//cols; pad=6; top=46; lh=30
    W=Image.new('RGB',(cols*w+(cols+1)*pad, top+rows*(h+lh+pad)+pad),(24,24,24)); dr=ImageDraw.Draw(W)
    dr.text((pad,10),title,fill=(255,255,255),font=font(22))
    for k,(im,lab) in enumerate(ims):
        x=pad+(k%cols)*(w+pad); y=top+(k//cols)*(h+lh+pad)
        dr.text((x,y+4),lab,fill=(255,214,140),font=font(18)); W.paste(im,(x,y+lh))
    W.save(out); print(out, W.size)
if __name__=='__main__':
    cfg=json.load(open(sys.argv[1])); grid([tuple(s) for s in cfg['spec']], cfg['out'], cfg['cols'], cfg['title'], tuple(cfg['crop']) if cfg.get('crop') else None, cfg.get('scale',1))
