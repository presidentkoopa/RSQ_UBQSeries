import sys,re; sys.path.insert(0,'/home/claude/work/bin')
import scan
z,t,m=scan.load(sys.argv[1])
want=[w.lower() for w in sys.argv[2:]]
for n,s in t.items():
    if re.search(r'gldefs|sndinfo|textures|modeldef|menudef|animdefs|language',n,re.I): continue
    for mm in re.finditer(r'(?im)^\s*(?:class|actor)\s+"?([\w\-\.\+]+)"?[^\n{]*',s):
        if mm.group(1).lower() in want:
            i=s.find('{',mm.start()); d=0; j=i
            while j<len(s):
                if s[j]=='{': d+=1
                elif s[j]=='}':
                    d-=1
                    if d==0: break
                j+=1
            print('##',n); print(re.sub(r'\n\s*\n+','\n',s[mm.start():j+1])[:1500])
