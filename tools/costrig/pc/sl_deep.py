# Structure lane: python sl_deep.py <tag> <swap folder or -> <script name> : one ordinary timed run (sl_job.py), and while it runs, where the game's main
# thread is, ~400 times a second: in the engine, in compiled scripts, in the graphics driver, or waiting. Reads only the test game this job started.
# As sl_samp.py, but keeps every return address on the thread's whole stack with its place, so the call chain from the main loop down can be read (tools/costrig/deep.py).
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
tag, swap, script = sys.argv[1:4]; before = set(procs())
job = subprocess.Popen([sys.executable, os.path.join(SL, 'sl_job.py'), tag, 'time', swap, script] + sys.argv[4:], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
pid = None; t0 = time.time()
while not pid and time.time() - t0 < 1800 and job.poll() is None:
    pid = next((p for p, n in procs().items() if p not in before and 'zdoom' in n), None); time.sleep(0.3)
print('game process', pid)
ph = k.OpenProcess(0x410, False, pid); logf = None; pos = 0; phase = 'load'; S = []; marks = []; cpu = []; th = None
buf = ctypes.create_string_buffer(1232 + 16); al = (ctypes.addressof(buf) + 15) & ~15; lastlog = 0
class MBI(ctypes.Structure): _fields_ = [('BaseAddress', ctypes.c_uint64), ('AllocationBase', ctypes.c_uint64), ('AllocationProtect', W.DWORD), ('PartitionId', W.WORD), ('RegionSize', ctypes.c_uint64), ('State', W.DWORD), ('Protect', W.DWORD), ('Type', W.DWORD)]
k.VirtualQueryEx.restype = ctypes.c_size_t; k.VirtualQueryEx.argtypes = [W.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t]; big = ctypes.create_string_buffer(262144); top = 0; EB = ES = 0; import array
while job.poll() is None:
    now = time.time()
    if now - lastlog > 0.25:
        lastlog = now
        if not logf:
            g = [x for x in glob.glob(os.path.join(OL, 'run_sl_%s_*.stdout.txt' % tag)) if os.path.getmtime(x) > t0 - 5]
            if g: logf = open(max(g, key=os.path.getmtime), 'rb')
        if logf:
            d = logf.read()
            for m in re.finditer(rb'OPTB PHASE (\w+)|OPTB t\d+ fps', d):
                if m[1]: phase = m[1].decode(); marks.append((now, phase))
                elif phase == 'load': phase = 'pre'; marks.append((now, phase))
                if th: cpu.append((now, phase, times(th)[1]))
    if phase == 'load': time.sleep(0.2); continue
    if not th:
        c = []
        for t in threads(pid):
            h = k.OpenThread(0x5A, False, t)
            if h: c.append((times(h)[0], t, h))
        c.sort(); th = c[0][2]; print('threads', len(c), 'main', c[0][1])
        mods = (ctypes.c_void_p * 1024)(); need = W.DWORD(); psapi.EnumProcessModulesEx(ph, mods, ctypes.sizeof(mods), ctypes.byref(need), 3); M = []
        for i in range(need.value // 8):
            n = ctypes.create_unicode_buffer(300); psapi.GetModuleFileNameExW(ph, mods[i], n, 300); mi = MI(); psapi.GetModuleInformation(ph, mods[i], ctypes.byref(mi), ctypes.sizeof(mi)); M.append((mi.base, mi.size, n.value))
        e_ = next(m for m in M if 'zdoom' in os.path.basename(m[2]).lower() and m[2].lower().endswith('.exe')); EB, ES = e_[0], e_[0] + e_[1]
    if k.SuspendThread(th) == 0xFFFFFFFF: break
    ctypes.memmove(al + 0x30, struct.pack('<I', 0x100003), 4); ok = k.GetThreadContext(th, al)
    rip, rsp = (ctypes.c_uint64.from_address(al + 0xF8).value, ctypes.c_uint64.from_address(al + 0x98).value) if ok else (0, 0)
    if rsp and not top:
        mb = MBI(); k.VirtualQueryEx(ph, rsp, ctypes.byref(mb), ctypes.sizeof(mb)); top = mb.BaseAddress + mb.RegionSize
    n = min(top - rsp, 262144) & ~7 if rsp and top > rsp else 0; got = n and k.ReadProcessMemory(ph, rsp, big, n, None)
    k.ResumeThread(th)
    st = []
    if got:
        q = array.array('Q'); q.frombytes(memoryview(big)[:n]); st = [(top - rsp - 8 * i, v - EB) for i, v in enumerate(q) if EB <= v < ES]
    if rip: S.append((now, phase, rip, st))
    time.sleep(0.001)
print(job.stdout.read()[-2500:]); print('samples', len(S), 'in', '%.0f s' % (S[-1][0] - S[0][0]) if S else '')
M.sort(); exe = next(m for m in M if m[2].lower().endswith(('zdoom.exe', 'zdoom_vr.exe')) or 'zdoom' in os.path.basename(m[2]).lower())
print('exe', exe[2], os.path.getsize(exe[2]), 'pdb next to it:', [x for x in os.listdir(os.path.dirname(exe[2])) if x.lower().endswith('.pdb')])
def mod(a):
    for b, s, n in M:
        if b <= a < b + s: return os.path.basename(n).lower(), a - b
    return None, a
P = collections.defaultdict(collections.Counter); out = []
for t, p, rip, st in S:
    m, off = mod(rip); P[p][m or 'compiled scripts / other memory'] += 1
    out.append((round(t - S[0][0], 3), p, m, off, st))
for p, c in P.items(): n = sum(c.values()); print(p, n, ', '.join('%s %.1f%%' % (a, 100 * b / n) for a, b in c.most_common(9)))
seg = collections.defaultdict(lambda: [0, 0]); 
for (a, p, c1), (b, q, c2) in zip(cpu, cpu[1:]):
    if p == q: seg[p][0] += b - a; seg[p][1] += c2 - c1
for p, (w, c) in seg.items(): print('%-10s main thread on the processor %.0f%% of the time' % (p, 100 * c / max(w, .001)))
import gzip; json.dump({'exe': exe[2], 'mods': M, 'samples': out}, gzip.open(os.path.join(SL, 'deep_%s.json.gz' % tag), 'wt'))
