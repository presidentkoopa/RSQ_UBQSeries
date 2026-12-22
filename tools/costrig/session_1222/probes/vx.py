import zipfile,re
for f in open('/home/claude/rig/omain9.txt').read().split():
    try: z=zipfile.ZipFile(f)
    except Exception: continue
    for n in z.namelist():
        l=n.lower()
        if l.split('/')[-1].startswith(('voxeldef','modeldef')) or ('splash' in l and l.endswith(('.kvx','.vox','.voxel','.md3','.obj','.md2'))):
            try: t=z.read(n).decode('latin1')
            except Exception as e: continue
            if l.split('/')[-1].startswith(('voxeldef','modeldef')):
                for m in re.finditer(r'(?im)^.*\b(SPSH|LVAS|splash|BSPL)\w*.*$',t): print(f.split('/')[-1],n,m.group(0)[:140])
            else: print(f.split('/')[-1],n)
