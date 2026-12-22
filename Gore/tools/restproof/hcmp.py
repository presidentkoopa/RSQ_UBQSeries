import re,sys
for g in sys.argv[3:] or 'cv vent ward gs1 gs2 ae ash1 ash2 ash3'.split():
    H=[{},{}];C=[{},{}]
    for i,t in enumerate(sys.argv[1:3]):
        for l in open(f'logs/{t}.{g}.log',errors='replace'):
            m=re.match(r'GP H (\d+) (\d+) (-?\d+)',l)
            if m: H[i][int(m[1])]=(m[2],m[3])
            m=re.match(r'GP HC (\d+) (\S+) (\d+) (-?\d+)',l)
            if m: C[i].setdefault(int(m[1]),{})[m[2]]=(m[3],m[4])
    T=sorted(set(H[0])&set(H[1])); bad=[t for t in T if H[0][t]!=H[1][t]]
    print(g,'tics compared',len(T),'same',len(T)-len(bad),'first difference',bad[:1])
    if bad:
        for t in sorted(C[0]):
            d=[(c,C[0][t].get(c),C[1].get(t,{}).get(c)) for c in set(C[0][t])|set(C[1].get(t,{})) if C[0][t].get(c)!=C[1].get(t,{}).get(c)]
            if d and t>=bad[0]: print('   at',t,len(d),[(a,(b or ('0',))[0],(c or ('0',))[0]) for a,b,c in d[:9]]); break
