import sys,re; sys.path.insert(0,"/home/claude/rsq_ubqseries/Gore/tools")
import gen_parent_blood, decorate as D
w=D.World([(sys.argv[1],'P')])
for k in sys.argv[3:]:
    for c in w.chain(k.lower())[:3]:
        a=w.cls[c]; print('##',a.source,a.name,':',a.parent,{f:v for f,v in a.flags.items()},a.props)
        if a.states: print('   ',[(s['sprite'],s['frame'],s['tics'][0],s['action'][:150]) for s in a.states.S][:14],a.states.labels,a.states.nxt[:14])
