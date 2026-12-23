# The owner's PC, through his bridge: runs work\forge\f2_hk\airhockey.py (or look.py) in his Blender on his graphics card.
#   blender --background --factory-startup --python hk_forge.py -- <script> <args>
# His Blender has numpy alone. The Forge's painter wants three small things more; they are made here, and the Forge itself is left as it is.
import bpy, sys, os, types, time, traceback
import numpy as np
a = sys.argv[sys.argv.index('--') + 1:]; job = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'work', 'forge', 'f2_hk'))
def gaussian_filter(v, s):
    r = int(4 * s + .5); k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k = (k / k.sum()).astype(np.float32); v = np.asarray(v, np.float32)
    for ax in (0, 1):
        n = v.shape[ax]; p = np.pad(v, [(r, r) if i == ax else (0, 0) for i in range(2)], mode='symmetric'); o = np.zeros_like(v)
        for i, q in enumerate(k): o += q * (p[i:i + n] if ax == 0 else p[:, i:i + n])
        v = o
    return v
def zoom(v, f, order=1):
    for ax in (0, 1):
        n = v.shape[ax]; t = np.linspace(0, n - 1, n * f); i = np.minimum(t.astype(int), n - 2); w = (t - i).astype(np.float32); w = w[:, None] if ax == 0 else w[None]
        v = np.take(v, i, ax) * (1 - w) + np.take(v, i + 1, ax) * w
    return v
class Pic:
    def __init__(s, a): s.a = a
    def save(s, f):
        h, w = s.a.shape[:2]; im = bpy.data.images.new('out', w, h, alpha=False); q = np.ones((h, w, 4), np.float32); q[..., :3] = s.a[::-1, :, :3] / 255.; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f; im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im)
nd = types.ModuleType('scipy.ndimage'); nd.gaussian_filter, nd.zoom = gaussian_filter, zoom; sp = types.ModuleType('scipy'); sp.ndimage = nd; pil = types.ModuleType('PIL'); im = types.ModuleType('PIL.Image'); im.fromarray = Pic; im.Image = Pic; pil.Image = im
sc_ = types.ModuleType('scipy.spatial'); sc_.cKDTree = None; sys.modules['scipy.spatial'] = sc_; sys.modules.update({'scipy': sp, 'scipy.ndimage': nd, 'PIL': pil, 'PIL.Image': im})
def gpu(sc):
    p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
    for d in p.devices: d.use = d.type == 'OPTIX'
    sc.cycles.device = 'GPU'; print('HK gpu:', [d.name for d in p.devices if d.use], flush=True)
def life(patina, shop, ob, picture, loose, keys):        # what the surface is like everywhere, for grime.py
    R = patina.raw(shop, ob, 2048, 48, loose); R['keys'] = np.array(keys); np.savez_compressed(picture.replace('_raw.png', '_life.npz'), **R)
import builtins; builtins.hk_gpu = gpu; builtins.hk_life = life
os.environ['WORK'] = os.environ['FORGE2'] = job; sys.path.insert(0, job)
def run(f, name, extra=''):
    s = open(f, encoding='utf-8').read(); H = "sc.render.engine = 'CYCLES'"; Q = "            self._paint(ob, picture, size, samples, keys, wear, maps, [i for i, p in enumerate(parts) if p in LOOSE])\n"; s = s.replace(Q, Q + "            from . import patina\n            hk_life(patina, self, ob, picture, [i for i, p in enumerate(parts) if p in LOOSE], keys)\n"); m = types.ModuleType(name); m.__file__ = f; m.__package__ = name.rpartition('.')[0]; sys.modules[name] = m; exec(compile(s.replace(H, H + extra), f, 'exec'), m.__dict__); return m
t = time.time()
try:
    import forge2
    forge2.smooth = run(os.path.join(job, 'forge2', 'smooth.py'), 'forge2.smooth', '; hk_gpu(sc)')
    sys.argv = a; main = run(os.path.join(job, a[0]), 'hk_main')
    main.main(); print('HK done', a, round(time.time() - t, 1), 's', flush=True)
except Exception: traceback.print_exc(); print('HK FAILED', flush=True); sys.exit(1)
