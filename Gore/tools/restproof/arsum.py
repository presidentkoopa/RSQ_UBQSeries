import re,sys
for g in sys.argv[2:]:
    o=[]
    for v in 'AB':
        F=[]
        for r in '01':
            for l in open(f'logs/{sys.argv[1]}.{v}{r}.{g}.log',errors='replace'):
                m=re.match(r'GP \d+ t(\d+) ms avg ([\d.]+) max ([\d.]+)',l)
                if m and int(m[1])<=300: F.append((float(m[2]),float(m[3])))
        o.append((sum(x[0] for x in F)/len(F),max(x[1] for x in F)))
    print(g,'avg %.3f -> %.3f (%+.0f%%)  worst tic %.2f -> %.2f'%(o[0][0],o[1][0],100*(o[1][0]/o[0][0]-1),o[0][1],o[1][1]))
