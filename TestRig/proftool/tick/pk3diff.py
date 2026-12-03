import zipfile, sys
a, b = zipfile.ZipFile(sys.argv[1]), zipfile.ZipFile(sys.argv[2])
na, nb = set(a.namelist()), set(b.namelist())
for n in sorted(na - nb): print('  only old:', n)
for n in sorted(nb - na): print('  only new:', n)
for n in sorted(na & nb):
    if n.endswith('/'): continue
    x, y = a.read(n), b.read(n)
    if x != y and x.replace(b'\r', b'') != y.replace(b'\r', b''): print('  changed:', n)
