# Structure lane: python sl_make.py <overlay zip in structlane> <build folder name> [desktop]
# A pack = the rotation's own pack (READ-ONLY source) with only the changed script files put in. "desktop": also to Desktop\RSQTEST.
import sys, os, json, zipfile, shutil, time, ctypes
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"; ROT = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"
ov = zipfile.ZipFile(os.path.join(SL, sys.argv[1])); idx = json.loads(ov.read('index.json')); out = os.path.join(SL, sys.argv[2]); os.makedirs(out, exist_ok=True)
for b, d in idx.items():

    if not os.path.exists(os.path.join(ROT, b)): print('not in the rotation:', b); continue
    src = zipfile.ZipFile(os.path.join(ROT, b)); ch = set(d['changed']); gone = set(d['gone'])
    with zipfile.ZipFile(os.path.join(out, b), 'w', zipfile.ZIP_DEFLATED) as z:
        for i in src.infolist():
            if i.is_dir() or i.filename in ch or i.filename in gone: continue
            z.writestr(i, src.read(i), compress_type=i.compress_type if i.compress_type != 14 else 8)   # LZMA models: deflated, quicker to write
        for k in sorted(ch): z.writestr(k, ov.read(b + '/' + k))
    t = zipfile.ZipFile(os.path.join(out, b)); n = {i.filename: i.CRC for i in t.infolist()}; o = {i.filename: i.CRC for i in src.infolist() if not i.is_dir()}
    same = sum(1 for k in o if n.get(k) == o[k]); print('%-44s %6d files, %d from your pack untouched, %d changed' % (b, len(n), same, len(ch)))
if 'desktop' in sys.argv:
    buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST'); os.makedirs(desk, exist_ok=True)
    for b in idx:
        if b.endswith('3.0.6.6.pk3'): continue      # the test plan's older BD22 VR; the folder gets the newest one's
        try: shutil.copyfile(os.path.join(out, b), os.path.join(desk, b))
        except OSError as e: print('NOT REPLACED (in use?):', b, e)
    rd = os.path.join(SL, 'RSQTEST_README.txt')
    if os.path.exists(rd): shutil.copyfile(rd, os.path.join(desk, 'README.txt'))
    print('delivered to', desk, len(os.listdir(desk)), 'files')
