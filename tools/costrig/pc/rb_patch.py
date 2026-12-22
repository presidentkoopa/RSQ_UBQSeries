# rb_patch.py <overlay.zip> <build folder in structlane>: for each <pack>.pk3/ folder in the overlay, that pack out of Desktop\RSQTEST with those files put in -> the build folder (then rb_put.py). For packs too big to send.
import os, sys, zipfile, ctypes
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"; ov = zipfile.ZipFile(os.path.join(SL, sys.argv[1])); out = os.path.join(SL, sys.argv[2]); os.makedirs(out, exist_ok=True)
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST')
packs = {}
for n in ov.namelist():
    p, _, f = n.partition('/')
    if f and not f.endswith('/'): packs.setdefault(p, {})[f] = ov.read(n)
for p, ch in packs.items():
    zi = zipfile.ZipFile(os.path.join(desk, p)); left = dict(ch)
    with zipfile.ZipFile(os.path.join(out, p), 'w', zipfile.ZIP_DEFLATED) as zo:
        for it in zi.infolist(): zo.writestr(it, left.pop(it.filename, None) or zi.read(it))
        for f, d in left.items(): zo.writestr(f, d)
    print('made', p, len(ch), 'files put in,', len(left), 'of them new')
