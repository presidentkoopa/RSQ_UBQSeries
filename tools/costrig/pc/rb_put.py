# rb_put.py <build folder in structlane> <note file>: every pk3 of that folder -> Desktop\RSQTEST, what it replaces kept in <build>_before, copies read back, the note put on top of README.txt
import os, shutil, ctypes, sys, zlib, zipfile
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"; b = os.path.join(SL, sys.argv[1]); back = b + '_before'; os.makedirs(back, exist_ok=True)
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST'); print('RSQTEST there:', os.path.isdir(desk)); os.makedirs(desk, exist_ok=True)
crc = lambda p: '%08x' % zlib.crc32(open(p, 'rb').read())
for f in sorted(x for x in os.listdir(b) if x.endswith('.pk3')):
    s = os.path.join(b, f); d = os.path.join(desk, f); assert zipfile.ZipFile(s).testzip() is None
    if os.path.exists(d) and not os.path.exists(os.path.join(back, f)): shutil.copyfile(d, os.path.join(back, f))
    try: shutil.copyfile(s, d); print('delivered' if crc(s) == crc(d) else 'BAD COPY', f, crc(d))
    except OSError as e: print('NOT REPLACED (in use?):', f, e)
note = open(os.path.join(SL, sys.argv[2]), encoding='utf-8').read(); rd = os.path.join(desk, 'README.txt'); old = open(rd, encoding='utf-8', errors='replace').read() if os.path.exists(rd) else ''
if note.splitlines()[0] not in old: open(rd, 'w', encoding='utf-8').write(note + '\n' + old)
print(sorted(f for f in os.listdir(desk) if f.endswith('.pk3')))
