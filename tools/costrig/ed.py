import sys
def edit(path, pairs):
    s=open(path,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    for a,b,*n in pairs:
        c=s.count(a); want=n[0] if n else 1
        if c!=want: sys.exit(f'{path}: {c} matches (wanted {want}) for: {a[:90]!r}')
        s=s.replace(a,b)
    if crlf: s=s.replace('\n','\r\n')
    open(path,'w',encoding='utf-8',newline='').write(s); print('edited',path)
