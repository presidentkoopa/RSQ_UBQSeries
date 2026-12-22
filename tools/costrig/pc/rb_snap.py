# Rebuild lane: python rb_snap.py <folder name> : a COPY of the packs in Desktop\RSQTEST into work\structlane\<folder name>, the "before" of a piece.
# Reads RSQTEST, writes only into work\structlane. Replaces nothing that is already there with the same size and time.
import os, sys, shutil, ctypes, zlib
SL = os.path.dirname(os.path.abspath(__file__)); out = os.path.join(SL, sys.argv[1]); os.makedirs(out, exist_ok=True)
buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST')
def crc(p):
    c = 0
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 22), b''): c = zlib.crc32(b, c)
    return '%08x' % c
n = 0
for f in sorted(os.listdir(desk)):
    s = os.path.join(desk, f)
    if not os.path.isfile(s): continue
    st = os.stat(s); line = '%12d %s %s' % (st.st_size, __import__('time').strftime('%m-%d %H:%M', __import__('time').localtime(st.st_mtime)), f)
    if f.lower().endswith('.pk3'):
        d = os.path.join(out, f)
        if not (os.path.exists(d) and os.path.getsize(d) == st.st_size and int(os.path.getmtime(d)) == int(st.st_mtime)): shutil.copy2(s, d)
        line += '  crc ' + crc(d) + ('  SAME AS RSQTEST' if crc(s) == crc(d) else '  DIFFERS'); n += 1
    print(line)
print('copied', n, 'packs from', desk, 'to', out)
