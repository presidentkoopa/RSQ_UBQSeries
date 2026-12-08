import sys; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
t=rig.run('vp_boot', [sys.argv[1]], 'wait 60; printinv; echo SLOTS; dumpclasses RSVP_; quit', 150)
L=[l for l in t.splitlines() if not l.startswith('GL_')]
i=[k for k,l in enumerate(L) if 'LoadActors' in l]
print('\n'.join(l for l in L if any(w in l for w in ('rror','arning','Unknown','RSVP','Inventory','#','classes shown','Script'))))
