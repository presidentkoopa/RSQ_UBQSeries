"""launch(args, cwd, out, env=None): a program on a Windows desktop of its own that nobody is looking at. None of its windows, a crash's either, can come up on his screen. out: the file its words go to."""
import ctypes as C, msvcrt, os, subprocess
from ctypes import wintypes as W
K, U = C.WinDLL('kernel32', use_last_error=True), C.WinDLL('user32', use_last_error=True)
class SI(C.Structure): _fields_ = [('cb', W.DWORD), ('r', W.LPWSTR), ('desk', W.LPWSTR), ('title', W.LPWSTR)] + [(n, W.DWORD) for n in ('x', 'y', 'xs', 'ys', 'xc', 'yc', 'fill', 'flags')] + [('show', W.WORD), ('cb2', W.WORD), ('r2', C.c_void_p), ('i', W.HANDLE), ('o', W.HANDLE), ('e', W.HANDLE)]
class PI(C.Structure): _fields_ = [('p', W.HANDLE), ('t', W.HANDLE), ('pid', W.DWORD), ('tid', W.DWORD)]
U.CreateDesktopW.restype = W.HANDLE; U.CreateDesktopW.argtypes = [W.LPCWSTR, W.LPCWSTR, C.c_void_p, W.DWORD, W.DWORD, C.c_void_p]
K.CreateProcessW.argtypes = [W.LPCWSTR, W.LPWSTR, C.c_void_p, C.c_void_p, W.BOOL, W.DWORD, C.c_void_p, W.LPCWSTR, C.POINTER(SI), C.POINTER(PI)]; K.WaitForSingleObject.argtypes = [W.HANDLE, W.DWORD]; K.TerminateProcess.argtypes = [W.HANDLE, W.UINT]; K.GetExitCodeProcess.argtypes = [W.HANDLE, C.POINTER(W.DWORD)]
NAME = 'forge_test'; DESK = U.CreateDesktopW(NAME, None, None, 0, 0x10000000, None)
if not DESK: raise SystemExit('no hidden desktop: nothing was launched')
class launch:
    def __init__(s, args, cwd, out, env=None):
        f = open(out, 'wb'); h = msvcrt.get_osfhandle(f.fileno()); os.set_handle_inheritable(h, True); si = SI(); si.cb = C.sizeof(si); si.desk = NAME; si.flags = 0x101; si.show = 0; si.o = si.e = h; s.pi = PI()
        e = C.create_unicode_buffer(''.join('%s=%s\0' % kv for kv in env.items()) + '\0') if env else None
        ok = K.CreateProcessW(None, C.create_unicode_buffer(subprocess.list2cmdline(args)), None, None, True, 0x400 | 0x4000, e, cwd, C.byref(si), C.byref(s.pi)); f.close()      # its own words for the settings; below normal
        if not ok: raise OSError(C.get_last_error(), 'could not start')
        s.returncode = None
    def wait(s, t):
        if K.WaitForSingleObject(s.pi.p, int(max(t, 0) * 1000)): raise subprocess.TimeoutExpired('game', t)
        c = W.DWORD(); K.GetExitCodeProcess(s.pi.p, C.byref(c)); s.returncode = c.value; return c.value
    def kill(s): K.TerminateProcess(s.pi.p, 1); s.returncode = 'killed'
