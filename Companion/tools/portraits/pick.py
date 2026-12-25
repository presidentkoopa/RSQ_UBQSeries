import re,glob
L=[0,5,14,21,27,37,33,34,39,40,41]
fr=[int(m) for m in re.findall(r'QZSTATE t\d+ frame (\d+)',open('f.log',errors='replace').read())]
seen=[]; [seen.append(f) for f in fr if f not in seen]; seen.sort()
fs={int(re.search(r'f(\d+)\.ppm',f)[1]):f for f in glob.glob('f/*.ppm')}
out={n:(str(n),fs[max(q for q in fs if q<=f-1)]) for n,f in zip(L,seen)}
