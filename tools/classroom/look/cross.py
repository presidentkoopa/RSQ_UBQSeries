import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mapread import load
from shapely.geometry import LineString
from shapely.strtree import STRtree
for f in sys.argv[1:]:
    G=load(f); V=[(v['x'],v['y']) for v in G['vertex']]; L=[LineString([V[l['v1']],V[l['v2']]]) for l in G['linedef']]; t=STRtree(L); n=[]
    for i,l in enumerate(L):
        for j in t.query(l):
            if j>i and l.crosses(L[j]): n.append((i,int(j)))
    ids={l.get('id') for l in G['linedef'] if l.get('id')}; tids=sorted(x['id'] for x in G['thing'] if x.get('id'))
    print(f.split('/')[-4:][0],'lines crossing each other:',len(n),[tuple(round(c) for c in L[a].coords[0]) for a,_ in n[:4]],'| line ids',len(ids),'| places',len(tids)); S=(ids,tids); 
    if 'P' in globals(): print('same line ids and places:',P==S)
    P=S
