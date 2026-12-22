import struct
def wad(name):
    V=[(-256,-256),(-256,256),(256,256),(256,-256)]
    ver=b''.join(struct.pack('<hh',*v) for v in V)
    ld=b''.join(struct.pack('<HHHHHHH',i,(i+1)%4,1,0,0,i,65535) for i in range(4))
    sd=b''.join(struct.pack('<hh8s8s8sh',0,0,b'-',b'-',b'STARTAN3',0) for i in range(4))
    se=struct.pack('<hh8s8shhh',0,160,b'FLOOR4_8',b'CEIL3_5',200,0,0);th=struct.pack('<hhhhh',0,-128,90,1,7)
    L=[(name,b''),('THINGS',th),('LINEDEFS',ld),('SIDEDEFS',sd),('VERTEXES',ver),('SEGS',b''),('SSECTORS',b''),('NODES',b''),('SECTORS',se),('REJECT',b''),('BLOCKMAP',b'')]
    o=12;d=b'';D=b''
    for n,x in L: D+=struct.pack('<II8s',o+len(d),len(x),n.encode());d+=x
    return struct.pack('<4sII',b'PWAD',len(L),12+len(d))+d+D
mi='gameinfo { AddEventHandlers = "ICR_Handler" }\n'
for c in range(0,13):
    n='RSQJ%02d'%c;open('/tmp/probe/p2/maps/%s.wad'%n,'wb').write(wad(n));mi+='map %s "The Fork" { cluster = %d nointermission noclustertext }\n'%(n,c)
open('/tmp/probe/p2/mapinfo.txt','w').write(mi)
