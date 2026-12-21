from c2 import *
_im=cv2.imread('/home/claude/presidentkoopa/rsq_ubqseries/design/readme_art/cards/gnrc_armoury.png')[:,:,::-1].copy()
GP={'fist':(0,0),'saw':(1,0),'beretta':(2,0),'rifle':(3,0),'riot':(0,1),'double':(1,1),'mini':(2,1),'rocket':(3,1),'plasma':(0,2),'bfg':(1,2),'frag':(2,2)}
def gun_(n,w=96,bright=1.9,tint=None):
    cx,cy=GP[n];x=25+cx*212;y=82+cy*170;a=_im[y:y+100,x:x+199].astype(int)
    d=np.abs(a-np.array([28,26,34])).max(2)
    m=(d>5).astype(np.uint8)
    lab=np.zeros_like(m);lab[6:24,4:52]=1
    if n=='fist': m[(lab>0)&((a[:,:,0]-a[:,:,1]>70)|(a[:,:,2]>150))]=0
    else: 
        col=a.max(2)-a.min(2);m[(lab>0)&((col>60)|(a.max(2)>120))]=0
        q=m.copy();q[(lab>0)]=0;m=q
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8));k,l,st,_=cv2.connectedComponentsWithStats(m)
    keep=np.zeros_like(m)
    for i in range(1,k):
        if st[i,4]>(160): keep[l==i]=1
    ys,xs=np.where(keep);a=a[ys.min():ys.max()+1,xs.min():xs.max()+1];keep=keep[ys.min():ys.max()+1,xs.min():xs.max()+1]
    h=max(1,int(a.shape[0]*w/a.shape[1]));s=cv2.resize(a.astype(np.uint8),(w,h),interpolation=cv2.INTER_AREA).astype(float);mm=cv2.resize(keep*255,(w,h),interpolation=cv2.INTER_AREA)
    lum=s.mean(2,keepdims=True)
    s=(s/255)**.62*255*(bright/1.9)
    if tint: 
        t=np.array(C(tint),float);L=np.clip((lum/255)**.55*1.5,0,1.35);s=s*.35+t*L*.75+np.clip(L-.95,0,1)*200
    s=(np.clip(s,0,255)//12*12).astype(np.uint8);return np.dstack([s,(mm>110)*255]).astype(np.uint8)
