# mklight.py <his GlowInTheDark FIELD pack> <out pk3>: the lighting pack as the rebuild lane ships it (2026-12-21).
# His pack as it stands, with the files below taken from the repo, the rows below taken out of its own menu page, and the files in GONE left out.
# (mkfield.sh is the structure lane's full recipe and needs /home/claude/rig/fp; this one needs only his pack.)
import sys, zipfile, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); T = R + '/TextureLights/'; G = R + '/lab/fx_lab/experimental/gitd_experimental/'
REP = {'CVARINFO.rstl': T + 'CVARINFO.txt', 'zscript/rstl/frames.zs': T + 'zscript/rstl/frames.zs', 'zscript/rstl/core.zs': T + 'zscript/rstl/core.zs',
       'CVARINFO.txt': G + 'CVARINFO.txt', 'zscript/rsqne/handler.zs': G + 'zscript/rsqne/handler.zs', 'zscript/rsqne/beacons.zs': G + 'zscript/rsqne/beacons.zs'}
GONE = {'graphics/rsqne/RSNEBEAM.png', 'sprites/rsqne/RSNRA0.png'}
MENU_OUT = [b'tip: Over each door, in red digits: how many monsters wait close behind it.', b'Option "Door Numbers", "rstl_doornums", "OnOff"']
z = zipfile.ZipFile(sys.argv[1]); names = {i.filename for i in z.infolist()}
for k in list(REP) + list(GONE): assert k in names, 'not in his pack: ' + k
with zipfile.ZipFile(sys.argv[2], 'w', zipfile.ZIP_DEFLATED) as o:
    for i in z.infolist():
        if i.is_dir() or i.filename in GONE: continue
        d = z.read(i)
        if i.filename in REP: d = open(REP[i.filename], 'rb').read()
        elif i.filename == 'MENUDEF.txt':
            nl = b'\r\n' if b'\r\n' in d else b'\n'; ls = d.split(nl); out = [l for l in ls if not any(m in l for m in MENU_OUT)]
            assert len(ls) - len(out) == len(MENU_OUT), 'menu rows not found'; d = nl.join(out)
        o.writestr(i.filename, d)
print('wrote', sys.argv[2])
