import os,sys,json,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))+'/../'); sys.path.insert(0,'/home/claude/work/av/Avatar/tools')
import modelshot as S, md3io
from PIL import Image
AV='/home/claude/work/av/Avatar/'; C=json.load(open(AV+'tools/consts.json')); HAND={n:i for i,n in enumerate(C['hand_poses'])}; SK=AV+'models/rsqav/rsqav.png'
src=open(os.path.dirname(os.path.abspath(__file__))+'/../pose_avatar.py').read(); import re; TURN=eval(re.search(r'^TURN\s*=\s*(.*?)(?:\s*#.*)?$',src,re.M).group(1))
def rx(d):
    a=math.radians(d);c,s=math.cos(a),math.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(d):
    a=math.radians(d);c,s=math.cos(a),math.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(d):
    a=math.radians(d);c,s=math.cos(a),math.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]])
v=lambda k:np.array(C[k],float); DN=np.array([0,0,-1.])
def pose(armr,forer,arml,forel,handr='grip',handl='fist',legs=9,head=0,twist=0,gun=None,gunR=None,gunoff=(0,0,0),kneel=0,legR=None,shinR=None,legL=None,shinL=None,lean=0):
    """arm*, fore*: rotations (3x3) of upper and lower arm from hanging straight down; gun: parts from modelshot.parts"""
    neck=np.array([0,0,-C['foot_rest_r'][2]+C['ankle_r']]); pl=[('torso',0,ry(lean),neck),('collar',0,ry(lean+head*.2),neck),('head',0,rz(twist)@ry(head),neck)]; wr={}
    for s,sg in (('r',1),('l',-1)):
        L=rx(-sg*legs); Q=L
        if s=='r' and legR is not None: L,Q=legR,shinR
        if s=='l' and legL is not None: L,Q=legL,shinL
        hip=neck+ry(lean)@v('hip_'+s); k=hip+L@DN*C['leg_l1_'+s]; a=k+Q@DN*C['leg_l2_'+s]
        pl+=[('thigh_'+s,0,L,hip),('shin_'+s,0,Q,k),('foot_'+s,0,rz(-sg*14),a)]
    for s,A,F,h in (('r',armr,forer,handr),('l',arml,forel,handl)):
        sh=neck+ry(lean)@v('shoulder_'+s); el=sh+A@DN*C['arm_l1_'+s]; w=el+F@DN*C['arm_l2_'+s]; H=F@ry(90)
        pl+=[('uarm_'+s,0,A,sh),('farm_'+s,0,F,el),('hand_'+s,HAND[h],H,w-H@v('wrist_'+s))]; wr[s]=(w,H)
    out=[]
    for n,f,R,T in pl:
        if n in TURN: R=R@rz(180)
        m=md3io.read_md3(AV+'models/rsqav/%s.md3'%n); out.append((n,m['pos'][f]@R.T+T,np.array(m['tris']),np.array(m['uv']),SK))
    if gun:
        w,H=wr['r']; c=np.array(gunoff,float)
        for n,V,t,st,sk in gun: out.append(('gun',(V-c)@np.array(gunR).T+w,t,st,sk))
    return out
if __name__=='__main__':
    g=S.parts('GNRC_Reloaded','RSQGW_Riotgun','SHTN','A'); A=np.concatenate([p[1] for p in g]); print('gun box',A.min(0),A.max(0),'arm',C['arm_l1_r'],C['arm_l2_r'],'height',C['foot_rest_r'])
    print(TURN)
