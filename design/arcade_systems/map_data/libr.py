import json,collections
o=json.load(open('/tmp/ca/lib.json'))
for s in ['COMPENDIUM','RAMP 2022','VALIANT','UNFAMILIAR','EDAY',None]:
    q=[m for m in o if s in(None,m['set'])]
    line=[m for m in q if m['k']];none=[m for m in q if not m['k']]
    v=sorted(m['room'] for m in q if m['room'])
    print('##',s or 'ALL',len(q),collections.Counter(m['fmt'] for m in q).most_common(),'mon',sum(m['mon'] for m in q),'hp',sum(m['hp'] for m in q))
    print('  kinds',collections.Counter('+'.join(m['k']) or '-' for m in q).most_common(9))
    print('  no exit line',len(none),'boss/kill/brain',sum(m['kill'] or m['brain'] or m['big'] for m in none),'acs',sum(bool(m['acs']) for m in none),'neither',[(m['map'],m['mon']) for m in none if not(m['kill'] or m['brain'] or m['big'] or m['acs'])][:14])
    print('  jump by line',sum(any('jump' in k for k in m['k']) for m in q),'jump by acs',sum(any('jump' in k for k in m['acs']) for m in q),'2+ exit spots',sum(m['spots']>1 for m in q),'secret exit',sum(m['secret'] for m in q))
    if v: print('  room side median',round(v[len(v)//2]),'under128 %d of %d'%(sum(x<128 for x in v),len(v)),'under 256',sum(x<256 for x in v),'512+',sum(x>=512 for x in v))
n=collections.Counter(m['map'].upper() for m in o);print('names',len(n),'of',len(o),'lost',len(o)-len(n),[k for k,c in n.items() if c>1][:50])
print([ (m['set'],m['map'],m['k'],m['acs']) for m in o if any('jump' in k for k in m['k']+m['acs'])][:30])
