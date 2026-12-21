# Structure lane: tries the two settings files on a COPY of his ini (a stand-in home folder), and only if they do exactly what they say puts them in Desktop\RSQTEST
import os, shutil, subprocess, tempfile, difflib, ctypes, sys
SL = os.path.dirname(os.path.abspath(__file__)); real = os.path.expanduser(r'~\Documents\My Games\QZDoom\qzdoom.ini'); t = tempfile.mkdtemp(prefix='sl_desk_')
d = os.path.join(t, 'Documents', 'My Games', 'QZDoom'); os.makedirs(d); ini = os.path.join(d, 'qzdoom.ini'); shutil.copyfile(real, ini); m0 = os.path.getmtime(real); a = open(ini, 'rb').read(); ok = True
print('his settings now:', [l for l in a.decode('latin-1').splitlines() if l.startswith(('gl_pipeline_depth=', 'r_ticstability='))])
def go(n):
    r = subprocess.run(['cmd', '/c', os.path.join(SL, n)], env=dict(os.environ, USERPROFILE=t), input='\n\n', capture_output=True, text=True, errors='replace', timeout=90, creationflags=0x08000000); print(n, '->', r.returncode, r.stdout.strip()[-300:], r.stderr.strip()[-300:]); return open(ini, 'rb').read()
b = go('FAST SETTINGS ON.cmd'); df = [l for l in difflib.unified_diff(a.decode('latin-1').splitlines(), b.decode('latin-1').splitlines(), n=0, lineterm='') if not l.startswith(('---', '+++', '@@'))]; print('changed lines:', df)
ok &= sorted(l for l in df if l[0] == '+') == ['+gl_pipeline_depth=2', '+r_ticstability=false'] and len(df) <= 4 and a.count(b'\r\n') in (b.count(b'\r\n'), b.count(b'\r\n') - 1, b.count(b'\r\n') - 2)
c = go('FAST SETTINGS OFF.cmd'); ok &= b'gl_pipeline_depth=0' in c and b'r_ticstability=true' in c; print('back to the same file:', c == a); ok &= open(ini + '.before_rsq_fast', 'rb').read() == a and os.path.getmtime(real) == m0
shutil.rmtree(t); buf = ctypes.create_unicode_buffer(260); ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, buf); desk = os.path.join(buf.value, 'RSQTEST')
if ok:
    for n in ('FAST SETTINGS ON.cmd', 'FAST SETTINGS OFF.cmd'): shutil.copyfile(os.path.join(SL, n), os.path.join(desk, n))
print('tested', 'GOOD, delivered' if ok else 'BAD, not delivered'); [print('  %10d %s' % (os.path.getsize(os.path.join(desk, f)), f)) for f in sorted(os.listdir(desk))]
