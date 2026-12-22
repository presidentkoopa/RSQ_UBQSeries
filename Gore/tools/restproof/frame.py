# frame.py <samples> <bin>: where the main thread is, whole run after the start: tic, scene, 2D by script function
import sys,collections
exec(open('samp2.py').read().split("sel=[]")[0])
B=collections.Counter(); D=collections.Counter(); E=collections.Counter(); tot=0; ov=collections.Counter()
for (t,st),v in zip(S,V):
    n=[N(x) for x in st]
    if not any('D_DoomLoop' in x for x in n): continue
    if any('G_DoLoadLevel' in x or 'G_InitNew' in x or 'P_SetupLevel' in x for x in n): continue
    tot+=1; j=' '.join(n)
    c='tic' if 'P_Ticker' in j else 'canvas/camera' if ('RenderTextureView' in j or 'UpdateCanvases' in j or 'FCanvas' in j or 'DrawCanvas' in j) else 'overlay' if ('RenderOverlay' in j or 'RenderUnderlay' in j) else 'statusbar' if 'StatusBar' in j else 'draw 2D' if ('Draw2D' in j or '2D' in j) else 'scene' if ('RenderViewpoint' in j or 'RenderView' in j) else 'other display' if 'D_Display' in j else 'rest'
    lib=n and not any(x in n[0] for x in ()) and (n[0] if n[0].endswith('.so') or '.so' in n[0] else '')
    B[c]+=1
    if c in('overlay','statusbar'):
        nm_=[F.get(q,q).split(' ')[0] for q in v]
        for x in dict.fromkeys(nm_): D[c+':'+x]+=1
    if c in ('scene','other display'):
        for x in dict.fromkeys(n): E[x]+=1
print('main thread samples',tot,[(k,round(100*c/tot,1)) for k,c in B.most_common()])
print('  scripts per frame',[(k,round(100*c/tot,1)) for k,c in D.most_common(14)])
print('  scene',[(k,round(100*c/tot,1)) for k,c in E.most_common(46)])
