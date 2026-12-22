# Rebuild lane build R4 -> Desktop\RSQTEST. Packs = the rotation's own (READ ONLY) with the changed files put in; each must match the tested pack
# file for file or NOTHING is copied. What RSQTEST holds now is copied to work\structlane\rsqtest_before_R4 first.
import os, json, zipfile, shutil, ctypes, sys, zlib
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"; ROT = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST')
ov = zipfile.ZipFile(os.path.join(SL, 'overlay_R4.zip')); idx = json.loads(ov.read('index.json')); want = json.loads(ov.read('want.json')); out = os.path.join(SL, 'newR4'); os.makedirs(out, exist_ok=True); bad = 0
crcs = lambda p: {i.filename: i.CRC for i in zipfile.ZipFile(p).infolist() if not i.is_dir()}
for b, d in idx.items():
    src = zipfile.ZipFile(os.path.join(ROT, b)); ch = set(d['changed']); gone = set(d['gone'])
    with zipfile.ZipFile(os.path.join(out, b), 'w', zipfile.ZIP_DEFLATED) as z:
        for i in src.infolist():
            if i.is_dir() or i.filename in ch or i.filename in gone: continue
            z.writestr(i, src.read(i), compress_type=i.compress_type if i.compress_type != 14 else 8)
        for k in sorted(ch): z.writestr(k, ov.read(b + '/' + k))
    n = crcs(os.path.join(out, b)); w = want[b]; diff = [k for k in set(n) | set(w) if n.get(k) != w.get(k)]
    print('%-44s %6d files, %d not as tested %s' % (b, len(n), len(diff), diff[:4])); bad += bool(diff)
if bad: print('STOPPED: nothing copied'); sys.exit(4)
shutil.copyfile(os.path.join(SL, 'avatar', 'RSQ_Avatar_R4.pk3'), os.path.join(out, 'RSQ_Avatar.pk3'))
print('on the desktop:', [f for f in os.listdir(buf.value) if 'RSQ' in f.upper() or 'TEST' in f.upper()]); os.makedirs(desk, exist_ok=True)      # 00:55: he had taken the folder away; he asked for it there
back = os.path.join(SL, 'rsqtest_before_R4'); os.makedirs(back, exist_ok=True); names = list(idx) + ['RSQ_Avatar.pk3']
for f in names + ['README.txt']:
    p = os.path.join(desk, f)
    if os.path.exists(p) and not os.path.exists(os.path.join(back, f)): shutil.copyfile(p, os.path.join(back, f))
for f in names:
    try: shutil.copyfile(os.path.join(out, f), os.path.join(desk, f)); ok = zlib.crc32(open(os.path.join(out, f), 'rb').read()) == zlib.crc32(open(os.path.join(desk, f), 'rb').read()); print('delivered' if ok else 'BAD COPY', f)
    except OSError as e: print('NOT REPLACED (in use?):', f, e)
if os.path.exists(os.path.join(desk, 'RSQ_TacticalRig.pk3')): print('NOTE: RSQ_TacticalRig.pk3 is in RSQTEST too')
rd = os.path.join(desk, 'README.txt'); old = open(rd, encoding='utf-8', errors='replace').read() if os.path.exists(rd) else ''
if 'BUILD R4' not in old: open(rd, 'w', encoding='utf-8').write(open(os.path.join(SL, 'README_R4.txt'), encoding='utf-8').read() + '\n' + old)
print(len([f for f in os.listdir(desk) if f.endswith('.pk3')]), 'pk3 files in', desk)
