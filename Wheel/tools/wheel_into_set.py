#!/usr/bin/env python3
"""RSQ Wheel, put into a weapon set: the wheel, the avatar and the guns ship as one pack (owner 2026-12-28).

    python tools/wheel_into_set.py <set.pk3> <out.pk3> [--theme rest,rim,lit,bright,middle] [--pics <folder>]

1. Every gun of the set (a class with a floor model of its own, MODELDEF "ZOffset 12", that is no loose part) is drawn from that very model, with a clear
   background: Blender, a second or so a gun. --pics keeps the pictures there and uses the ones that are there already.
2. WRSETS.<prefix>: each gun's picture, and how big its model is, for the one that turns in the wedge a hand points at.
3. The wheel's own files, out of this folder. Its lumps go in under names of their own (ZSCRIPT.rsqwheel, MAPINFO.rsqwheel ...), as RSQ Avatar's do.
   DO NOT load RSQ_Wheel.pk3 beside such a pack: the engine refuses the same class twice. A pack that has the wheel gets the newer one.
--theme: five RRGGBB colours for the weapon wheel's wedges (tools/gen_disc.py THEMES says which is which).
Blender: $BLENDER, else the newest in Program Files. Needs numpy and Pillow."""
import argparse, glob, io, json, os, re, struct, subprocess, sys, tempfile, zipfile
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LUMPS = ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'KEYCONF', 'MENUDEF.txt', 'SNDINFO.txt', 'MODELDEF.txt', 'TEXTURES.txt', 'WRPALS.txt', 'WRFONTS.txt', 'WRSETS.txt', 'CREDITS.txt', 'language.rstips']
DIRS = ['zscript', 'sounds', 'models', 'sprites', 'graphics']
STRETCH = 1.2

DRAW = r'''
import bpy, json, math, os, sys, mathutils as M, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
    try: S.render.engine = e; break
    except TypeError: pass
S.eevee.taa_render_samples = 16
S.render.film_transparent = True; S.render.resolution_x = S.render.resolution_y = 420; S.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.8, .85, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
for d, e, c in (((50, 0, 40), 3.2, (1, .95, .85)), ((60, 0, -130), 2.6, (.6, .75, 1))):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(x) for x in d]; S.collection.objects.link(o)
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.clip_end = 4000; C = bpy.data.objects.new('c', cam); S.collection.objects.link(C); S.camera = C
J = json.load(open(sys.argv[-1])); at = os.path.dirname(sys.argv[-1])
for k, surf in J.items():
    obs, P = [], []
    for q in surf:
        Q = np.load(q['m']); v, t, uv = Q['v'].astype('f4'), Q['t'][:, ::-1].astype('i4'), Q['uv'].astype('f4').copy(); uv[:, 1] = 1 - uv[:, 1]
        me = bpy.data.meshes.new(k); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.ravel()); me.loops.add(t.size); me.loops.foreach_set('vertex_index', t.ravel())
        me.polygons.add(len(t)); me.polygons.foreach_set('loop_start', np.arange(len(t), dtype='i4') * 3); me.update(calc_edges=True); ul = me.uv_layers.new(); ul.data.foreach_set('uv', uv[t.ravel()].ravel())
        me.shade_smooth(); mt = bpy.data.materials.new('m'); mt.use_nodes = True; n = mt.node_tree; b = n.nodes['Principled BSDF']; i = n.nodes.new('ShaderNodeTexImage')
        i.image = bpy.data.images.load(q['s'], check_existing=True); n.links.new(i.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .42; b.inputs['Metallic'].default_value = .15
        me.materials.append(mt); o = bpy.data.objects.new(k, me); S.collection.objects.link(o); obs.append(o); P.append(v)
    yaw, pit = math.radians(-72), math.radians(12)              # its side, a little from the front and above; the muzzle to the right
    d = M.Vector((-math.cos(yaw) * -math.cos(pit), math.sin(yaw) * math.cos(pit), math.sin(pit))); R = (-d).to_track_quat('-Z', 'Y'); T = np.vstack(P) @ np.array(R.to_matrix())
    a, z = T.min(0), T.max(0); m = M.Vector([float(q) for q in (a + z) / 2])
    C.rotation_mode = 'QUATERNION'; C.rotation_quaternion = R; C.location = R @ m + d * 900; cam.ortho_scale = 1.04 * float(max(z[0] - a[0], z[1] - a[1]))
    S.render.filepath = os.path.join(at, k + '.png'); bpy.ops.render.render(write_still=True)
    for o in obs: bpy.data.objects.remove(o)
'''


def md3(b):
    n, = struct.unpack_from('<i', b, 84); o, = struct.unpack_from('<i', b, 100); r = []
    for _ in range(n):
        q = struct.unpack_from('<10i', b, o + 68); nv, nt, ot, ost, ox, oe = q[3], q[4], q[5], q[7], q[8], q[9]
        r.append((np.frombuffer(b, '<i4', nt * 3, o + ot).reshape(-1, 3), np.frombuffer(b, '<f4', nv * 2, o + ost).reshape(-1, 2), np.frombuffer(b, '<i2', nv * 4, o + ox).reshape(-1, 4)[:, :3] / 64.))
        o += oe
    return r


def guns(z):
    """{class: (path, [(model, {surface: skin})], scale, z offset)} for everything that lies on the floor and is fired"""
    low = {n.lower(): n for n in z.namelist()}
    defs = '\n'.join(z.read(n).decode('latin1') for n in z.namelist() if re.match(r'(?i)modeldef(\.\w+)?$', n))
    code = '\n'.join(z.read(n).decode('latin1') for n in z.namelist() if n.lower().endswith('.zs'))
    parent = {a.lower(): b.lower() for a, b in re.findall(r'(?im)^\s*class\s+(\w+)\s*:\s*(\w+)', code)}
    def fired(c):
        c = c.lower()
        for _ in range(20):
            if c == 'weapon' or c.endswith('_gun'): return True
            c = parent.get(c)
            if not c: return False
    out = {}
    for m in re.finditer(r'(?ms)^Model (\S+)\s*\{(.*?)^\}', defs):
        c, b = m[1], m[2]
        if not re.search(r'(?im)^\s*ZOffset\s+12\b', b) or c in out or c.lower().endswith('twin') or not fired(c): continue
        path = re.search(r'(?im)^\s*Path\s+"([^"]+)"', b)[1].rstrip('/')
        sk = {}
        for i, s, t in re.findall(r'(?im)^\s*SurfaceSkin\s+(\d+)\s+(\d+)\s+"([^"]+)"', b): sk.setdefault(int(i), {})[int(s)] = t
        for i, t in re.findall(r'(?im)^\s*Skin\s+(\d+)\s+"([^"]+)"', b): sk.setdefault(int(i), {})[-1] = t
        mods = [(low.get((path + '/' + f).lower()), sk.get(int(i), {})) for i, f in re.findall(r'(?im)^\s*Model\s+(\d+)\s+"([^"]+)"', b)]
        out[c] = (path, [q for q in mods if q[0]], float(re.search(r'(?im)^\s*Scale\s+([-\d.]+)', b)[1]), 12.0)
    return out, low


def draw(z, found, low, folder):
    J, size = {}, {}
    for c, (path, mods, scale, zoff) in found.items():
        S, P = [], []
        for f, sk in mods:
            for k, (t, uv, v) in enumerate(md3(z.read(f))):
                P.append(v); s = sk.get(k, sk.get(-1)); s = s and low.get((path + '/' + s).lower())
                if not s: continue
                at = os.path.join(folder, 'skin_' + re.sub(r'\W', '_', s) + os.path.splitext(s)[1])
                if not os.path.exists(at): open(at, 'wb').write(z.read(s))
                mesh = os.path.join(folder, '%s_%d.npz' % (c, len(S))); np.savez(mesh, v=v, t=t, uv=uv); S.append(dict(m=mesh.replace('\\', '/'), s=at.replace('\\', '/')))
        P = np.vstack(P); a, b = P.min(0) * scale, P.max(0) * scale; mid = (a + b) / 2
        size[c] = (float(np.hypot(*(b - a)[:2])), float((b - a)[2] / STRETCH), mid[0], mid[1], mid[2] / STRETCH + zoff)
        if not os.path.exists(os.path.join(folder, c + '.png')): J[c] = S
    if J:
        blender = os.environ.get('BLENDER') or sorted(glob.glob('C:/Program Files/Blender Foundation/*/blender.exe'))[-1]
        names = list(J); jobs = []                                                    # three at a time
        for i in range(3):
            part = {n: J[n] for n in names[i::3]}
            if not part: continue
            p = os.path.join(folder, 'job%d.json' % i); json.dump(part, open(p, 'w')); s = os.path.join(folder, 'draw%d.py' % i); open(s, 'w').write(DRAW)
            jobs.append(subprocess.Popen([blender, '-b', '--factory-startup', '-P', s, '--', os.path.abspath(p).replace('\\', '/')], stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT))
        for j in jobs: j.wait()
        lost = [n for n in names if not os.path.exists(os.path.join(folder, n + '.png'))]
        if lost: sys.exit('not drawn: ' + ', '.join(lost))
    return size


def png(im):
    b = io.BytesIO(); im.save(b, 'PNG', optimize=True); return b.getvalue()


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('set'); a.add_argument('out'); a.add_argument('--theme', default=''); a.add_argument('--pics', default='')
    a = a.parse_args()
    if os.path.abspath(a.set) == os.path.abspath(a.out): sys.exit('write to another name: the set you gave stays as it is')
    z = zipfile.ZipFile(a.set); found, low = guns(z)
    if not found: sys.exit('no guns with floor models of their own in ' + a.set)
    new = {}
    with tempfile.TemporaryDirectory() as tmp:
        folder = os.path.abspath(a.pics or tmp); os.makedirs(folder, exist_ok=True)
        size = draw(z, found, low, folder)
        pre = re.sub(r'_.*', '', next(iter(found))).upper()[:5]; L = ['// written by RSQ Wheel tools/wheel_into_set.py: the guns of this set on the wheel']
        for i, c in enumerate(sorted(found)):
            im = Image.open(os.path.join(folder, c + '.png')).convert('RGBA'); im = im.crop(im.getchannel('A').point(lambda v: 255 * (v > 8)).getbbox()); im.thumbnail((224, 224), Image.LANCZOS)
            n = '%sW%02d' % (pre, i); new['graphics/%s.png' % n] = png(im)
            L += ['pic %s %s' % (c, n), 'model %s %.2f %.2f %.2f %.2f %.2f' % ((c,) + size[c])]
            print('  %-28s %s  %.0f x %.0f units' % (c, n, size[c][0], size[c][1]))
        if a.theme:
            sys.path.insert(0, os.path.join(HERE, 'tools')); import gen_disc
            cols = [tuple(int(h[k:k + 2], 16) for k in (0, 2, 4)) for h in a.theme.split(',')]
            if len(cols) != 5: sys.exit('--theme wants five colours')
            gen_disc.plates({'S': cols}, tmp); L.insert(1, 'theme 0 S')
            for k in 'ILH': new['graphics/WROS%s.png' % k] = open(os.path.join(tmp, 'WROS%s.png' % k), 'rb').read()
        new['WRSETS.' + pre.lower()] = ('\n'.join(L) + '\n').encode()
    for n in LUMPS: new[os.path.splitext(n)[0] + '.rsqwheel' + ('tips' if 'rstips' in n else '')] = open(os.path.join(HERE, n), 'rb').read()
    for d in DIRS:
        for r, _, fs in os.walk(os.path.join(HERE, d)):
            for f in fs: new[os.path.relpath(os.path.join(r, f), HERE).replace(os.sep, '/')] = open(os.path.join(r, f), 'rb').read()
    clash = [n for n in new if n in set(z.namelist()) and not re.search(r'(?i)rsqwheel|^graphics/WR|/wrd?q?/|zscript/wheel|wr_|^WRSETS|graphics/%sW\d\d' % pre, n) and z.read(n) != new[n]]
    if clash: sys.exit('the set has its own: ' + ', '.join(clash[:8]))
    with zipfile.ZipFile(a.out, 'w', zipfile.ZIP_DEFLATED) as o:
        for i in z.infolist():
            if i.filename not in new and not i.is_dir(): o.writestr(i, z.read(i), compress_type=i.compress_type)
        for n in sorted(new): o.writestr(zipfile.ZipInfo(n, (2026, 1, 1, 0, 0, 0)), new[n], compress_type=zipfile.ZIP_DEFLATED)
    print('%s: %d guns, the wheel in it, %.1f MB (it was %.1f)' % (a.out, len(found), os.path.getsize(a.out) / 1e6, os.path.getsize(a.set) / 1e6))


if __name__ == '__main__': main()
