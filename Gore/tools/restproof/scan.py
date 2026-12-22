import zipfile,sys,re,collections
def load(p):
    z=zipfile.ZipFile(p); t={}; maps=0; langs=collections.Counter()
    for i in z.infolist():
        n=i.filename; l=n.lower()
        if l.startswith('maps/') and l.endswith('.wad'): maps+=1
        if i.file_size>3_000_000 or i.is_dir(): continue
        if re.search(r'\.(png|jpg|ogg|mp3|wav|flac|md3|md2|obj|lmp|wad|o|voc|kvx|mid|it|xm|s3m)$',l) and not re.search(r'decorate|zscript',l): continue
        b=z.read(i)
        if b'\0' in b[:2000]: continue
        t[n]=b.decode('latin1')
    return z,t,maps
rx=re.compile(r'^\s*(?:class|actor)\s+"?([\w\-\.\+]+)"?(?:\s*:\s*"?([\w\-\.]+)"?)?',re.I|re.M)
def classes(t):
    c={}
    for n,s in t.items():
        l=n.lower()
        if re.search(r'gldefs|language|sndinfo|mapinfo|textures|modeldef|menudef|animdefs',l): continue
        s=re.sub(r'/\*.*?\*/','',s,flags=re.S); s=re.sub(r'//.*','',s)
        for m in rx.finditer(s):
            c[m.group(1).lower()]=((m.group(2) or '').lower(),n)
    return c
if __name__=='__main__':
    base=None
    for p in sys.argv[1:]:
        z,t,maps=load(p); c=classes(t)
        if base is None: base=set(c)
        zs=sum(1 for v in c.values() if 'zs' in v[1].lower())
        sh=set(c)&base
        print(f"{p.split('/')[-1]}: classes {len(c)} (from zscript-named files {zs}), maps {maps}, shared names with BD22 {len(sh)}")
        fx=[k for k in c if re.search(r'blood|gib|smoke|spark|casing|debris|puff|trail|flare|flame|ember|splash|decal|chunk|meat',k)]
        print('   effect-like names:',len(fx), fx[:14])
        print('   top files:',[n for n in t if '/' not in n][:25])
