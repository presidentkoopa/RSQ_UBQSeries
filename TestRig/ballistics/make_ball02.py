#!/usr/bin/env python3
"""TEST ONLY. ball02.wad: the ballistics lane's baseline room (UDMF, Doom 2 textures).
Room x -256..320, y -320..320, floor 0, ceiling 192, light LIGHT. East wall: north half STARTAN2 (plain wall),
south half COMPBLUE (a computer panel). A water pool (FWATER1) x 96..224, y -192..-64. Player (0,0) facing east."""
import struct, sys
OUT = sys.argv[1]; LIGHT = int(sys.argv[2]) if len(sys.argv) > 2 else 176
verts=[]; lines=[]; sides=[]; sectors=[]
def V(x,y): verts.append((x,y)); return len(verts)-1
def S(sec,tex='STARTAN2',up='-',lo='-'): sides.append((sec,tex,up,lo)); return len(sides)-1
def L(a,b,fr,bk=None): lines.append((a,b,fr,bk))
sectors.append((0,192,'FLOOR0_1','CEIL1_1',LIGHT))
sectors.append((0,192,'FWATER1','CEIL1_1',LIGHT))
sw=V(-256,-320); nw=V(-256,320); ne=V(320,320); em=V(320,0); se=V(320,-320)
# clockwise: the room on the right of every wall
L(sw,nw,S(0,'BRICK7')); L(nw,ne,S(0,'WOOD1')); L(ne,em,S(0,'STARTAN2')); L(em,se,S(0,'COMPBLUE')); L(se,sw,S(0,'METAL2'))
# the pool: counter-clockwise so the ROOM is on the right (front), the pool on the left (back)
s0=V(200,100); s1=V(210,100); s2=V(210,220); s3=V(200,220)
for a,b in ((s0,s1),(s1,s2),(s2,s3),(s3,s0)): L(a,b,S(0,"STARTAN2"))
p0=V(96,-192); p1=V(224,-192); p2=V(224,-64); p3=V(96,-64)
for a,b in ((p0,p1),(p1,p2),(p2,p3),(p3,p0)): L(a,b,S(0,'-'),S(1,'-'))
t=['namespace = "zdoom";']
for x,y in verts: t.append('vertex { x = %d; y = %d; }'%(x,y))
for a,b,fr,bk in lines:
    s='linedef { v1 = %d; v2 = %d; sidefront = %d;'%(a,b,fr)
    s+=(' sideback = %d; twosided = true;'%bk) if bk is not None else ' blocking = true;'
    t.append(s+' }')
for sec,tex,up,lo in sides: t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }'%(sec,tex,up,lo))
for fl,ce,tf,tc,li in sectors: t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d; }'%(fl,ce,tf,tc,li))
t.append('thing { x = 0; y = 0; angle = 0; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
tm=('\n'.join(t)+'\n').encode()
lumps=[('MAP01',b''),('TEXTMAP',tm),('ENDMAP',b'')]
data=b''; d=[]; off=12
for n,b in lumps: d.append((off,len(b),n)); data+=b; off+=len(b)
open(OUT,'wb').write(b'PWAD'+struct.pack('<ii',len(lumps),12+len(data))+data+b''.join(struct.pack('<ii',o,n)+nm.encode().ljust(8,b'\0') for o,n,nm in d))
