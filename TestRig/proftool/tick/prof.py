import sys,re
# prof.py log [filter-regex]: the last RSQPROF table, rows matching filter; per-call µs
txt=open(sys.argv[1],errors='replace').read().split('\n')
flt=re.compile(sys.argv[2] if len(sys.argv)>2 else '.')
last=max(i for i,l in enumerate(txt) if l.startswith('RSQPROF ===='))
hdr=txt[last]; tics=int(re.search(r'over (\d+) tics',hdr).group(1))
print(hdr)
tot=0;totc=0
for l in txt[last+1:]:
    m=re.match(r'RSQPROF\s+(\d+)\s+([\d.]+)\s+([\d.]+)\s+(\d+)\s+(\S+)',l)
    if not m: break
    ms,mpt,calls,key=float(m.group(2)),float(m.group(3)),int(m.group(4)),m.group(5)
    if flt.search(key):
        tot+=ms
        print('%8.3f ms/tic %8d calls %6.2f us/call  %s'%(ms/tics,calls,1000*ms/max(1,calls),key))
print('sum %.3f ms/tic'%(tot/tics))
