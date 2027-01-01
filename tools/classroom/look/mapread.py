import struct,re
def load(f):
    d=open(f,'rb').read(); n,o=struct.unpack('<ii',d[4:12])
    for i in range(n):
        p,s,nm=struct.unpack('<ii8s',d[o+16*i:o+16*i+16])
        if nm.rstrip(b'\0')==b'TEXTMAP': t=d[p:p+s].decode('latin1')
    G={}
    for k in ('vertex','linedef','sidedef','sector','thing'):
        out=[]
        for m in re.finditer(r'^%s \{([^}]*)\}'%k,t,re.M):
            r={}
            for a,b in re.findall(r'(\w+)\s*=\s*("[^"]*"|[^;]+);',m.group(1)):
                b=b.strip()
                if b[0]=='"': r[a]=b[1:-1]
                elif b in('true','false'): r[a]=b=='true'
                else: r[a]=float(b) if '.' in b else int(b)
            out.append(r)
        G[k]=out
    return G
