# TEST ONLY: rewrites two Doom II maps as UDMF (maps/UDTA.wad, UDTB.wad in a pk3), to check that zscript/rsqas/roomart.zs
# reads both formats to the same drawing. Paths are the cloud rig's.
import struct,zipfile
d=open('/mnt/user-data/uploads/DOOMWork/doom2.wad','rb').read()
n,o=struct.unpack_from('<ii',d,4)
L=[struct.unpack_from('<ii8s',d,o+16*i) for i in range(n)]
nm=[l[2].split(b'\0')[0].decode() for l in L]
z=zipfile.ZipFile('/home/claude/work/udmf.pk3','w')
def g(m,k): i=nm.index(m); j=next(q for q in range(i+1,i+11) if nm[q]==k); return d[L[j][0]:L[j][0]+L[j][1]]
S=lambda b:b.split(b'\0')[0].decode()
for m,t in (('MAP27','UDTA'),('MAP29','UDTB')):
    x=['namespace = "Doom";']
    for a in struct.iter_unpack('<5h',g(m,'THINGS')):
        f=a[4]; x.append('thing // %d\n{\nx = %d.000;\ny = %d.000;\nangle = %d;\ntype = %d;\n%s}\n'%(len(x),a[0],a[1],a[2],a[3],''.join(k+' = true;\n' for k,v in (('skill1',f&1),('skill2',f&1),('skill3',f&2),('skill4',f&4),('skill5',f&4),('single',not f&16),('coop',1),('dm',1)) if v)))
    for a in struct.iter_unpack('<hh',g(m,'VERTEXES')): x.append('vertex\n{\nx = %d.000;\ny = %d.000;\n}\n'%a)
    for a in struct.iter_unpack('<7H',g(m,'LINEDEFS')): x.append('linedef\n{\nv1 = %d;\nv2 = %d;\nsidefront = %d;\n%s%s}\n'%(a[0],a[1],a[5],'' if a[6]==65535 else 'sideback = %d;\ntwosided = true;\n'%a[6],'special = %d;\n'%a[3] if a[3] else 'blocking = true;\n'))
    for a in struct.iter_unpack('<hh8s8s8sH',g(m,'SIDEDEFS')): x.append('sidedef\n{\nsector = %d;\ntexturetop = "%s";\n}\n'%(a[5],S(a[2])))
    for a in struct.iter_unpack('<hh8s8sHHH',g(m,'SECTORS')): x.append('sector\n{\nheightfloor = %d;\nheightceiling = %d;\ntexturefloor = "%s";\ntextureceiling = "%s";\nlightlevel = %d;\nspecial = %d;\nid = %d;\n}\n'%(a[0],a[1],S(a[2]),S(a[3]),a[4],a[5],a[6]))
    t0='\n'.join(x).encode(); ls=[(t,b''),('TEXTMAP',t0),('ENDMAP',b'')]
    b=b'';dirs=b''
    for k,v in ls: dirs+=struct.pack('<ii8s',12+len(b),len(v),k.encode()); b+=v
    z.writestr('maps/%s.wad'%t,b'PWAD'+struct.pack('<ii',3,12+len(b))+b+dirs)
z.writestr('mapinfo.txt','map UDTA "Udmf A" { }\nmap UDTB "Udmf B" { }\n'); z.close()
