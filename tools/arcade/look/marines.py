from posed import *
def basis(d,up):   # gun: muzzle is -x, up is z
    d=np.array(d,float); d/=np.linalg.norm(d); u=np.array(up,float); u-=d*(u@d); u/=np.linalg.norm(u); x=-d; y=np.cross(u,x); return np.stack([x,y,u],1)
def gun(cls,sp,fr,k): return [(n,V*k,t,st,sk) for n,V,t,st,sk in S.parts('GNRC_Reloaded',cls,sp,fr)]
def rest(k=.40):
    return pose(rx(-22)@ry(24),rx(6)@ry(-128),rx(20)@ry(10),rx(8)@ry(-26),handr='grip',handl='fist',legs=11,head=6,twist=-18,gun=gun('RSQGW_Riotgun','SHTN','A',k),gunR=basis((-.42,-.30,.9),(-1,0,-.3)),gunoff=np.array([-29,0,-5])*k)
def aim(k=.40,cls=('RSQGW_Riotgun','SHTN','A'),off=(-29,0,-5),d=(1,.06,.02)):
    return pose(rx(-14)@ry(38),rx(6)@ry(-74),rx(16)@ry(-46),rx(-18)@ry(-80),handr='grip',handl='grip',legs=13,head=0,twist=0,gun=gun(*cls,k),gunR=basis(d,(0,0,1)),gunoff=np.array(off)*k)
def sit(k=.42):
    # on a crate, leaning a little, the shotgun upright in his right hand, the other on his knee
    return pose(rx(-20)@ry(-40),rx(4)@ry(-78),rx(16)@ry(-18),rx(-10)@ry(-62),handr='grip',handl='relax',head=10,twist=14,lean=9,
        legR=rz(-24)@ry(-82),shinR=rx(-4)@ry(-2),legL=rz(24)@ry(-74),shinL=rx(6)@ry(12),gun=gun('RSQGW_Riotgun','SHTN','A',k),gunR=basis((.05,.04,1),(-1,0,0)),gunoff=np.array([-52,0,-1])*k)
if __name__=='__main__':
    o=Image.new('RGB',(1500,520),(60,64,72)); x=0
    for p,ys in ((sit(),(-90,-70,-110,-50,-130)),):
        for y in ys:
            a=Image.fromarray(S.shot(p,height=440,yaw=y)); o.paste(a,(x,20),a); x+=a.width+8
    o.save('mar2.jpg')
