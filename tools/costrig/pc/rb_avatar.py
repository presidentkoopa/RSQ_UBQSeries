# Rebuild lane: python rb_avatar.py  -- RSQ_Avatar.pk3 into Desktop\RSQTEST; RSQ_TacticalRig.pk3 there is MOVED aside (not deleted),
# because the two cannot load together. Nothing else is touched. Never writes into the rotation folder.
import os, shutil, ctypes, zlib, time
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST')
src = os.path.join(SL, 'avatar', 'RSQ_Avatar.pk3'); aside = os.path.join(SL, 'rsqtest_set_aside'); os.makedirs(aside, exist_ok=True)
crc = lambda p: '%08x' % (zlib.crc32(open(p, 'rb').read()) & 0xffffffff)
if not os.path.isdir(desk): raise SystemExit('no RSQTEST folder at ' + desk)
print('source', os.path.getsize(src), crc(src))
tr = os.path.join(desk, 'RSQ_TacticalRig.pk3')
if os.path.exists(tr):
    shutil.move(tr, os.path.join(aside, 'RSQ_TacticalRig.pk3')); print('moved aside: RSQ_TacticalRig.pk3 ->', aside)
else: print('RSQ_TacticalRig.pk3 was not in RSQTEST')
shutil.copyfile(src, os.path.join(desk, 'RSQ_Avatar.pk3')); print('delivered', crc(os.path.join(desk, 'RSQ_Avatar.pk3')))
note = open(os.path.join(SL, 'avatar', 'README_avatar.txt'), encoding='utf-8').read()
rd = os.path.join(desk, 'README.txt'); old = open(rd, encoding='utf-8', errors='replace').read() if os.path.exists(rd) else ''
if 'RSQ AVATAR, new at 22:15' not in old: open(rd, 'w', encoding='utf-8').write(note + '\n' + old)
print(len(os.listdir(desk)), 'files in', desk)
for f in sorted(os.listdir(desk)): print('  ', f)
