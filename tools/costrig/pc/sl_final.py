# Structure lane: python sl_final.py <build> [own|joined] : Desktop\RSQTEST = that build's packs, his own Tier Lights pack (a copy; mine there was slower), the README. Says what is there.
import os, sys, shutil, ctypes, zipfile
SL = os.path.dirname(os.path.abspath(__file__)); ROT = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"; J = len(sys.argv) > 2 and sys.argv[2] == 'joined'; T = 'RSQ_TierLights_FIELD_EXPERIMENTAL.pk3'
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST'); b = os.path.join(SL, sys.argv[1])
for f in sorted(os.listdir(b)):
    if (f == T and not J) or f.endswith('3.0.6.6.pk3'): continue
    shutil.copyfile(os.path.join(b, f), os.path.join(desk, f))
if not J: shutil.copyfile(os.path.join(ROT, T), os.path.join(desk, T))
shutil.copyfile(os.path.join(SL, 'RSQTEST_README.txt'), os.path.join(desk, 'README.txt'))
for f in sorted(os.listdir(desk)):
    p = os.path.join(desk, f); r = os.path.join(ROT, f); w = 'as in %s' % sys.argv[1] if os.path.exists(os.path.join(b, f)) else ("your own, unchanged" if f == T else ''); bad = zipfile.ZipFile(p).testzip() if f.endswith('.pk3') else None
    print('%-46s %10d %s%s%s' % (f, os.path.getsize(p), w, '' if os.path.exists(r) or not f.endswith('.pk3') else ' NOT IN THE ROTATION', ' BROKEN ' + bad if bad else ''))
