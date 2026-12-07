# makes the lip assist's test arena (rig only, 2026-12-07): MAP01 of a PWAD, floor 0, ceiling 256, with free-standing
# platforms -- L40 (top 40: within LIP of feet on the floor), L64 (top 64: out of reach of a floor fling), LC (top 40 under
# a ceiling 84: no room to stand), L40B (top 40, for a thing on the spot)
import struct, sys
verts=[]; lines=[]; sides=[]; secs=[]
def vert(x,y): verts.append((x,y)); return len(verts)-1
def sec(f,c,tf='FLOOR4_8',tc='CEIL5_1'): secs.append((f,c,tf,tc)); return len(secs)-1
def side(s,mid=None,low=None,up=None): sides.append((s,mid,low,up)); return len(sides)-1
main=sec(0,256)
outer=[(-1024,-1024),(-1024,1024),(1024,1024),(1024,-1024)]   # clockwise: the right side is inside
o=[vert(x,y) for x,y in outer]
for i in range(4): lines.append((o[i],o[(i+1)%4],side(main,'STARTAN2'),None))
def island(x0,y0,x1,y1,f,c):
    s=sec(f,c,'FLAT5_4')
    v=[vert(x0,y0),vert(x1,y0),vert(x1,y1),vert(x0,y1)]                # counter-clockwise: the right side is outside
    for i in range(4): lines.append((v[i],v[(i+1)%4],side(main,None,'STARTAN2','STARTAN2'),side(s)))
island(-900,300,-600,700,40,256)    # L40
island(-300,300,0,700,64,256)       # L64
island(300,300,600,700,40,84)       # LC
island(-900,-700,-600,-300,40,256)  # L40B
out=['namespace = "zdoom";','thing { x = 0.0; y = 0.0; type = 1; angle = 90; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }']
for x,y in verts: out.append('vertex { x = %.1f; y = %.1f; }'%(x,y))
for v1,v2,f,b in lines:
    s='linedef { v1 = %d; v2 = %d; sidefront = %d; '%(v1,v2,f)
    s+=('sideback = %d; twosided = true; '%b) if b is not None else 'blocking = true; '
    out.append(s+'}')
for s_,mid,low,up in sides:
    s='sidedef { sector = %d; '%s_
    if mid: s+='texturemiddle = "%s"; '%mid
    if low: s+='texturebottom = "%s"; '%low
    if up: s+='texturetop = "%s"; '%up
    out.append(s+'}')
for f,c,tf,tc in secs: out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = 200; }'%(f,c,tf,tc))
tm='\n'.join(out).encode()
lumps=[('MAP01',b''),('TEXTMAP',tm),('ENDMAP',b'')]
data=b'';dirs=[];off=12
for n,d in lumps: dirs.append((off,len(d),n));data+=d;off+=len(d)
w=struct.pack('<4sii',b'PWAD',len(lumps),off)+data+b''.join(struct.pack('<ii8s',o_,l,n.encode()) for o_,l,n in dirs)
open(sys.argv[1],'wb').write(w); print('map', len(w))
