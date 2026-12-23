import sys; sys.path.insert(0,'/home/claude/f2r'); import numpy as np, importlib
S=importlib.import_module('forge2.forged.mods.saturn1.parts'); T=importlib.import_module('forge2.forged.mods.trailblazer.parts')
for m,n in ((S,'town_fan'),(S,'fan_blades'),(S,'fan_hub'),(T,'last_smoke'),(T,'smoke_filter'),(T,'smoke_ash'),(T,'smoke_coal')):
    try:
        r=getattr(m,n)(); print(n,type(r),len(r)); v,f=r[0],r[1]; print(np.asarray(v).shape,np.asarray(f,dtype=object).shape,np.asarray(v).min(0),np.asarray(v).max(0)); np.savez('/home/claude/plan/parts/%s.npz'%n,v=np.asarray(v),f=np.array([list(x)+[-1]*(4-len(x)) for x in f]))
    except Exception as e: print(n,'ERR',repr(e)[:300])
