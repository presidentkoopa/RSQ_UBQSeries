# Structure lane: python sl_load.py <tag> <swap folder or -> [- name=value,...] : where a START goes. One start and quit (sl_job.py, script "load"); every line the game
# prints is timed, and ~200 times a second where its main thread is: in the engine, the graphics driver, Windows (which call), a file read. Reads only the test game this job started.
import sys, os, ctypes, ctypes.wintypes as W, subprocess, time, struct, collections, json, glob, re
SL = os.path.dirname(os.path.abspath(__file__)); OL = os.path.join(os.path.dirname(SL), 'optlane', 'runs')
k = ctypes.WinDLL('kernel32', use_last_error=True); psapi = ctypes.WinDLL('psapi')
for f, r, a in (('OpenProcess', W.HANDLE, [W.DWORD, W.BOOL, W.DWORD]), ('OpenThread', W.HANDLE, [W.DWORD, W.BOOL, W.DWORD]), ('SuspendThread', W.DWORD, [W.HANDLE]), ('ResumeThread', W.DWORD, [W.HANDLE]),
                ('CreateToolhelp32Snapshot', W.HANDLE, [W.DWORD, W.DWORD]), ('GetThreadContext', W.BOOL, [W.HANDLE, ctypes.c_void_p]), ('CloseHandle', W.BOOL, [W.HANDLE]), ('GetThreadTimes', W.BOOL, [W.HANDLE] + [ctypes.c_void_p] * 4),
                ('ReadProcessMemory', W.BOOL, [W.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p])):
    g = getattr(k, f); g.restype = r; g.argtypes = a
psapi.EnumProcessModulesEx.argtypes = [W.HANDLE, ctypes.c_void_p, W.DWORD, ctypes.c_void_p, W.DWORD]; psapi.GetModuleFileNameExW.argtypes = [W.HANDLE, ctypes.c_void_p, W.LPWSTR, W.DWORD]
class MI(ctypes.Structure): _fields_ = [('base', ctypes.c_void_p), ('size', W.DWORD), ('entry', ctypes.c_void_p)]
psapi.GetModuleInformation.argtypes = [W.HANDLE, ctypes.c_void_p, ctypes.POINTER(MI), W.DWORD]
class PE(ctypes.Structure): _fields_ = [('dwSize', W.DWORD), ('cntUsage', W.DWORD), ('pid', W.DWORD), ('heap', ctypes.c_size_t), ('mod', W.DWORD), ('threads', W.DWORD), ('ppid', W.DWORD), ('pri', W.LONG), ('flags', W.DWORD), ('exe', ctypes.c_char * 260)]
class TE(ctypes.Structure): _fields_ = [('dwSize', W.DWORD), ('cntUsage', W.DWORD), ('tid', W.DWORD), ('pid', W.DWORD), ('pri', W.LONG), ('d', W.LONG), ('flags', W.DWORD)]
def procs():
    h = k.CreateToolhelp32Snapshot(2, 0); e = PE(); e.dwSize = ctypes.sizeof(e); out = {}
    ok = k.Process32First(W.HANDLE(h), ctypes.byref(e))
    while ok: out[e.pid] = e.exe.decode('latin-1').lower(); ok = k.Process32Next(W.HANDLE(h), ctypes.byref(e))
    k.CloseHandle(h); return out
def threads(pid):
    h = k.CreateToolhelp32Snapshot(4, 0); e = TE(); e.dwSize = ctypes.sizeof(e); out = []; ok = k.Thread32First(W.HANDLE(h), ctypes.byref(e))
    while ok:
        if e.pid == pid: out.append(e.tid)
        ok = k.Thread32Next(W.HANDLE(h), ctypes.byref(e))
    k.CloseHandle(h); return out
def times(h):
    t = [W.FILETIME() for _ in range(4)]; k.GetThreadTimes(h, *[ctypes.byref(x) for x in t]); f = lambda x: (x.dwHighDateTime << 32 | x.dwLowDateTime) / 1e7
    return f(t[0]), f(t[2]) + f(t[3])
tag, swap = sys.argv[1:3]; before = set(procs()); t0 = time.time()
job = subprocess.Popen([sys.executable, os.path.join(SL, 'sl_job.py'), tag, 'time', swap, 'load'] + sys.argv[3:], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
pid = None
while not pid and time.time() - t0 < 1800 and job.poll() is None:
    pid = next((p for p, n in procs().items() if p not in before and 'zdoom' in n), None); time.sleep(0.05)
if not pid: print('the game never started:', job.stdout.read()[-1500:]); sys.exit(1)
ph = k.OpenProcess(0x410, False, pid); T0 = time.time(); logf = None; S = []; L = []; th = None; lastlog = lastio = 0; IO = []; part = b''
buf = ctypes.create_string_buffer(1232 + 16); al = (ctypes.addressof(buf) + 15) & ~15; stk = (ctypes.c_uint64 * 128)()
k.GetProcessIoCounters.argtypes = [W.HANDLE, ctypes.c_void_p]; io = (ctypes.c_uint64 * 6)()
while job.poll() is None:
    now = time.time()
    if now - lastlog > 0.05:
        lastlog = now
        if not logf:
            g = [x for x in glob.glob(os.path.join(OL, 'run_sl_%s_*.stdout.txt' % tag)) if os.path.getmtime(x) > t0 - 5]
            if g: logf = open(max(g, key=os.path.getmtime), 'rb')
        if logf:
            d = part + logf.read(); q = d.split(b'\n'); part = q.pop(); L += [(round(now - T0, 2), x.decode('latin-1')[:110]) for x in q]
    if now - lastio > 1: lastio = now; k.GetProcessIoCounters(ph, io); IO.append((round(now - T0, 1), io[3] / 1e6, th and times(th)[1]))
    if not th:
        c = []
        for t in threads(pid):
            h = k.OpenThread(0x5A, False, t)
            if h: c.append((times(h)[0], t, h))
        if not c: time.sleep(0.05); continue
        c.sort(); th = c[0][2]
    if k.SuspendThread(th) == 0xFFFFFFFF: break
    ctypes.memmove(al + 0x30, struct.pack('<I', 0x100003), 4); ok = k.GetThreadContext(th, al)
    rip, rsp = (ctypes.c_uint64.from_address(al + 0xF8).value, ctypes.c_uint64.from_address(al + 0x98).value) if ok else (0, 0)
    k.ReadProcessMemory(ph, rsp, stk, ctypes.sizeof(stk), None) if rsp else None
    k.ResumeThread(th)
    if rip: S.append((now - T0, rip, [x for x in stk]))
    if len(S) % 1500 == 1:
        mods = (ctypes.c_void_p * 1024)(); need = W.DWORD(); psapi.EnumProcessModulesEx(ph, mods, ctypes.sizeof(mods), ctypes.byref(need), 3); M2 = []
        for i in range(need.value // 8):
            n = ctypes.create_unicode_buffer(300); psapi.GetModuleFileNameExW(ph, mods[i], n, 300); mi = MI(); psapi.GetModuleInformation(ph, mods[i], ctypes.byref(mi), ctypes.sizeof(mi)); M2.append((mi.base, mi.size, n.value))
        if len(M2) > 5: M = M2
    time.sleep(0.003)
print(job.stdout.read()[-1500:]); M.sort(); en = 'qzdoom.exe'
def mod(a):
    for b, s, n in M:
        if b and b <= a < b + s: return os.path.basename(n).lower(), a - b
    return None, a
out = []
for t, rip, st in S:
    m, off = mod(rip); fr = [o for a, o in map(mod, st) if a == en]; out.append((round(t, 3), 'load', m, off, fr[:40]))
import gzip; json.dump({'exe': en, 'mods': M, 'samples': out, 'lines': L, 'io': IO}, gzip.open(os.path.join(SL, 'load_%s.json.gz' % tag), 'wt'))
print('start sampled:', len(S), 'samples,', len(L), 'lines,', '%.0f s, %.0f MB read' % (S[-1][0], IO[-1][1])); last = 0; gaps = []
for (t1, a), (t2, b) in zip(L, L[1:]):
    if t2 - t1 > 1: gaps.append((t2 - t1, t1, a, b))
for g, t1, a, b in sorted(gaps, reverse=True)[:14]:
    c = collections.Counter(m or 'script' for t, _, m, o, f in out if t1 <= t < t1 + g); n = sum(c.values()) or 1
    print('%6.1f s from %6.1f  after "%s" before "%s": %s' % (g, t1, a[:60], b[:50], ', '.join('%s %.0f%%' % (x, 100 * y / n) for x, y in c.most_common(4))))
