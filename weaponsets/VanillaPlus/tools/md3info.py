"""per-frame centroid of each surface of an md3: md3info.py file.md3"""
import struct,sys
def surfaces(p):
    d=open(p,'rb').read()
    nf,nt,ns=struct.unpack('<iii',d[76:88]); osurf=struct.unpack('<i',d[100:104])[0]
    o=osurf; out=[]
    for i in range(ns):
        name=d[o+4:o+68].split(b'\0')[0].decode(errors='replace')
        fl,snf,nsh,nv,ntri,otri,osh,ost,oxyz,send=struct.unpack('<iiiiiiiiii',d[o+68:o+108])
        frames=[]
        for f in range(snf):
            b=o+oxyz+f*nv*8; xs=ys=zs=0
            for v in range(nv):
                x,y,z,n=struct.unpack('<hhhH',d[b+v*8:b+v*8+8]); xs+=x;ys+=y;zs+=z
            frames.append((xs/nv/64,ys/nv/64,zs/nv/64))
        out.append((name,frames)); o+=send
    return out
if __name__=='__main__':
    for name,fr in surfaces(sys.argv[1]):
        print(name, ' '.join('%d:(%.1f,%.1f,%.1f)'%((i,)+c) for i,c in enumerate(fr)))

def verts(p, frame=0):
    """all vertices of one frame, every surface, as a list of (x,y,z)"""
    d=open(p,'rb').read()
    ns=struct.unpack('<i',d[84:88])[0]; o=struct.unpack('<i',d[100:104])[0]; out=[]
    for i in range(ns):
        fl,snf,nsh,nv,ntri,otri,osh,ost,oxyz,send=struct.unpack('<iiiiiiiiii',d[o+68:o+108])
        b=o+oxyz+frame*nv*8
        for v in range(nv):
            x,y,z,n=struct.unpack('<hhhH',d[b+v*8:b+v*8+8]); out.append((x/64,y/64,z/64))
        o+=send
    return out
