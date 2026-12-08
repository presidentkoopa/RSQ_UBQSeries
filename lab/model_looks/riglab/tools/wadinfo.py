import struct,sys
f=open('/usr/share/games/doom/freedoom2.wad','rb').read()
n,off=struct.unpack('<ii',f[4:12])
d={}
for i in range(n):
    o,s,name=struct.unpack('<ii8s',f[off+16*i:off+16*i+16]); d.setdefault(name.rstrip(b'\0').decode(),[]).append((o,s))
for t in ['GRAY1','GRAY4','GRAY5','STONE','STARTAN3','FLAT19','FLAT5_4','CEIL5_1','FLOOR0_1','METAL','FLAT1','CEIL3_5','TEXTURE1','PLAYPAL']:
    print(t, t in d)
# textures in TEXTURE1
o,s=d['TEXTURE1'][0]; t=f[o:o+s]; c=struct.unpack('<i',t[:4])[0]
names=[t[struct.unpack('<i',t[4+4*i:8+4*i])[0]:][:8].rstrip(b'\0').decode() for i in range(c)]
print([x for x in names if x.startswith(('GRAY','STONE','METAL','BROWN','PIPE'))])
