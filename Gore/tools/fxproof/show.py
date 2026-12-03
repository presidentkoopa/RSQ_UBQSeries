import sys, fx_proof as F, collections
tag, cls, case = sys.argv[1], sys.argv[2].lower(), int(sys.argv[3])
tm = F.texmap()
for v in '01':
    o, r = F.parse('work/pf_%s_%s.log' % (tag, v), tm)
    inst = F.assign(o, r)
    keys = sorted(k for k in inst if k[1] == cls and k[2] == case)
    for k in keys[:int(sys.argv[4]) if len(sys.argv) > 4 else 1]:
        print('== side', v, k, [x for x in o if x[1].lower() == cls and x[2] == case and x[3] == k[3]][:1])
        for rr in sorted(inst[k])[:int(sys.argv[5]) if len(sys.argv) > 5 else 60]:
            print('  ', rr)
