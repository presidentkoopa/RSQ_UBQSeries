#!/bin/bash
# mkov.sh <dir> <zip>: overlay for his PC; the BD22 VR scripts under both pack names
cd /home/claude/rig; python3 overlay.py $1 $2 | grep -v "changed; not script: \[\]"; python3 - $2 <<'P'
import zipfile,json,sys,shutil
p=sys.argv[1]; z=zipfile.ZipFile(p); idx=json.loads(z.read('index.json')); a='1.2_BD22_VR-Reloaded_3.0.6.6.pk3'; b='1.2_BD22_VR-Reloaded_3.0.6.16.pk3'
if a in idx: idx[b]=idx[a]
o=zipfile.ZipFile('/tmp/o.zip','w',zipfile.ZIP_DEFLATED)
for i in z.infolist():
    if i.filename=='index.json': continue
    d=z.read(i); o.writestr(i.filename,d)
    if i.filename.startswith(a+'/'): o.writestr(b+i.filename[len(a):],d)
o.writestr('index.json',json.dumps(idx)); o.close(); shutil.copy('/tmp/o.zip',p)
P
