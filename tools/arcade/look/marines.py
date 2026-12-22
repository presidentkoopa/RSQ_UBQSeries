from posed import *
def basis(d,up):   # gun: muzzle is -x, up is z
    d=np.array(d,float); d/=np.linalg.norm(d); u=np.array(up,float); u-=d*(u@d); u/=np.linalg.norm(u); x=-d; y=np.cross(u,x); return np.stack([x,y,u],1)
def gun(cls,sp,fr,k): return [(n,V*k,t,st,sk) for n,V,t,st,sk in S.parts('GNRC_Reloaded',cls,sp,fr)]
def rest(k=.40):
    return pose(rx(-22)@ry(24),rx(6)@ry(-128),rx(20)@ry(10),rx(8)@ry(-26),handr='grip',handl='fist',legs=11,head=6,twist=-18,gun=gun('RSQGW_Riotgun','SHTN','A',k),gunR=basis((-.42,-.30,.9),(-1,0,-.3)),gunoff=np.array([-29,0,-5])*k)
def aim(k=.40,cls=('RSQGW_Riotgun','SHTN','A'),off=(-29,0,-5),d=(1,.06,.02)):
    return pose(rx(-14)@ry(38),rx(6)@ry(-74),rx(16)@ry(-46),rx(-18)@ry(-80),handr='grip',handl='grip',legs=13,head=0,twist=0,gun=gun(*cls,k),gunR=basis(d,(0,0,1)),gunoff=np.array(off)*k)
if __name__=='__main__':
    o=Image.new('RGB',(1500,520),(60,64,72)); x=0
    for p,ys in ((rest(),(-90,-65,-115)),(aim(),(0,-25,-50,-90))):
        for y in ys:
            a=Image.fromarray(S.shot(p,height=440,yaw=y)); o.paste(a,(x,20),a); x+=a.width+8
    o.save('mar2.jpg')
