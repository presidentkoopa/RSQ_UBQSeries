#!/usr/bin/env python3
"""Build the drop-in test pk3 folder (unzipped) at ../pk3src.

Layout:
  GLDEFS.rslooks            one HardwareShader block per skin (looks.py)
  MODELDEF.rslooks          a sphere actor and a gun actor per skin
  zscript.zs                RSLook* test actors, per-actor demos, RSLookGallery spawner
  shaders/rslooks/*.fp      the shaders
  models/rslooks/*.obj      test meshes (original, generated here)
  models/rslooks/skins/     one copy of the test skin per look (a hardware shader binds to a texture)
  models/rslooks/fx/        noise, masks, flow, matcap
  sprites/RSLKA0.png        placeholder sprite the model frames hang on
Zip the folder's contents (not the folder) to get a loadable pk3.
"""
import os, sys, shutil, math
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rsgeom as G
from looks import ALL, LOOKS, EXTRA, gldefs_block, DISSOLVE_STEPS, HEAT_STEPS

ROOT = os.path.join(HERE, "..")
PK = os.path.join(ROOT, "pk3src")
if os.path.isdir(PK):
    shutil.rmtree(PK)
for d in ("shaders/rslooks", "models/rslooks/skins", "models/rslooks/fx", "sprites"):
    os.makedirs(os.path.join(PK, d), exist_ok=True)

# ---------------------------------------------------------------- files
for lk in {l["shader"] for l in ALL}:
    shutil.copy(os.path.join(ROOT, "shaders", lk + ".fp"), os.path.join(PK, "shaders/rslooks", lk + ".fp"))
fx = set()
for l in ALL:
    fx |= set(l["textures"].values())
for f in sorted(fx):
    shutil.copy(os.path.join(ROOT, "textures", f + ".png"), os.path.join(PK, "models/rslooks/fx", f + ".png"))
base = os.path.join(ROOT, "textures", "RSL_BASE.png")
shutil.copy(base, os.path.join(PK, "models/rslooks/skins/RSL_BASE.png"))
for l in ALL:
    shutil.copy(base, os.path.join(PK, "models/rslooks/skins", l["skin"] + ".png"))
spr = np.zeros((16, 16, 4), np.uint8)
spr[4:12, 4:12] = (255, 0, 255, 255)
Image.fromarray(spr, "RGBA").save(os.path.join(PK, "sprites", "RSLKA0.png"))

# ---------------------------------------------------------------- OBJ meshes
class Mesh:
    def __init__(self):
        self.v, self.vt, self.vn, self.f = [], [], [], []

    def vert(self, p, uv, n):
        self.v.append(p); self.vt.append(uv); self.vn.append(n)
        return len(self.v)

    def tri(self, a, b, c):
        # keep CCW-from-outside winding (right-handed OBJ, y up), checked against the normals
        pa, pb, pc = (np.array(self.v[i - 1]) for i in (a, b, c))
        fn = np.cross(pb - pa, pc - pa)
        avg = np.array(self.vn[a - 1]) + np.array(self.vn[b - 1]) + np.array(self.vn[c - 1])
        if fn @ avg < 0:
            b, c = c, b
        self.f.append((a, b, c))

    def write(self, path, header):
        with open(path, "w") as fh:
            fh.write(header)
            for p in self.v:
                fh.write("v %.4f %.4f %.4f\n" % tuple(p))
            for u, v in self.vt:
                fh.write("vt %.5f %.5f\n" % (u, 1.0 - v))   # loader flips v back (models_obj.cpp FixUV)
            for n in self.vn:
                fh.write("vn %.4f %.4f %.4f\n" % tuple(n))
            fh.write("s 1\n")
            for a, b, c in self.f:
                fh.write("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % (a, a, a, b, b, b, c, c, c))


def sphere_mesh(r=16.0, cy=24.0, nu=40, nv=20):
    m = Mesh()
    idx = {}
    for j in range(nv + 1):
        th = math.pi * j / nv
        for i in range(nu + 1):
            u = i / nu
            ph = (u - 0.5) * 2 * math.pi       # inverse of rsgeom.sphere_uv
            n = np.array([math.sin(th) * math.sin(ph), math.cos(th), math.sin(th) * math.cos(ph)])
            idx[(i, j)] = m.vert((n * r + [0, cy, 0]).tolist(), (u, j / nv), n.tolist())
    for j in range(nv):
        for i in range(nu):
            a, b, c, d = idx[(i, j)], idx[(i + 1, j)], idx[(i + 1, j + 1)], idx[(i, j + 1)]
            if j > 0:
                m.tri(a, b, c)
            if j < nv - 1:
                m.tri(a, c, d)
    return m


def gun_mesh(lift=32.0, shift=-10.5, nseg=24):
    m = Mesh()
    off = np.array([shift, lift, 0.0])
    for k, b in G.GUN_BOXES.items():
        h = np.array(b["h"]); c = np.array(b["c"])
        a = math.radians(b["roll"]); R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
        for axis in range(3):
            for sgn in (-1, 1):
                ln = np.zeros(3); ln[axis] = sgn
                o1, o2 = [x for x in range(3) if x != axis]
                corners = []
                for s1, s2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    lp = np.zeros(3); lp[axis] = sgn * h[axis]; lp[o1] = s1 * h[o1]; lp[o2] = s2 * h[o2]
                    u, v = G.box_uv(k, lp[None], ln[None])
                    p = R @ lp + c + off
                    corners.append(m.vert(p.tolist(), (float(u[0]), float(v[0])), (R @ ln).tolist()))
                m.tri(corners[0], corners[1], corners[2]); m.tri(corners[0], corners[2], corners[3])
    for k, cy in G.GUN_CYLS.items():
        ring0, ring1 = [], []
        for i in range(nseg + 1):
            b = i / nseg
            ang = b * 2 * math.pi                 # inverse of rsgeom.cyl_uv: 0 = top (+y), toward +z
            n = np.array([0.0, math.cos(ang), math.sin(ang)])
            for x, ring in ((cy["x0"], ring0), (cy["x1"], ring1)):
                p = np.array([x, cy["cy"], cy["cz"]]) + n * cy["r"]
                uu, _ = G.cyl_uv(p[None])
                ring.append(m.vert((p + off).tolist(), (float(uu[0]), G.ATLAS["barrel"][1] + 0.5 * b), n.tolist()))
        for i in range(nseg):
            m.tri(ring0[i], ring1[i], ring1[i + 1]); m.tri(ring0[i], ring1[i + 1], ring0[i + 1])
        for x, sgn in ((cy["x0"], -1.0), (cy["x1"], 1.0)):
            cn = [sgn, 0.0, 0.0]
            uu, _ = G.cyl_uv(np.array([[x, cy["cy"], cy["cz"]]]))
            ctr = m.vert((np.array([x, cy["cy"], cy["cz"]]) + off).tolist(), (float(uu[0]), 0.25), cn)
            rim = []
            for i in range(nseg + 1):
                ang = i / nseg * 2 * math.pi
                p = np.array([x, cy["cy"] + cy["r"] * math.cos(ang), cy["cz"] + cy["r"] * math.sin(ang)])
                rim.append(m.vert((p + off).tolist(), (float(uu[0]), 0.5 * i / nseg), cn))
            for i in range(nseg):
                m.tri(ctr, rim[i], rim[i + 1])
    return m


HDR = "# RS Model Looks test mesh (procedural, original). OBJ axes: x = forward/muzzle, y = up, z = right.\n"
sphere_mesh().write(os.path.join(PK, "models/rslooks/RSLOOK_SPHERE.obj"), HDR)
gun_mesh().write(os.path.join(PK, "models/rslooks/RSLOOK_GUN.obj"), HDR)

# ---------------------------------------------------------------- GLDEFS
def cname(l):
    return "".join(w.capitalize() for w in l["key"].split("_"))


g = ["// RS Model Looks: QZD 17.3 material shaders. One HardwareShader block per skin texture;",
     "// a shader binds to a texture, so every look (and every define set) gets its own skin copy.",
     "// Each distinct shader+defines pair is one more GL program compiled at startup.", ""]
for l in ALL:
    g.append("// %s" % l["title"])
    g.append(gldefs_block(l))
    g.append("")
open(os.path.join(PK, "GLDEFS.rslooks"), "w").write("\n".join(g))

# ---------------------------------------------------------------- MODELDEF
md = ["// RS Model Looks test models. RSLook_<Look> = sphere, RSLookGun_<Look> = gun.", ""]


def model_block(cls, obj, skin):
    return "\n".join(["Model %s" % cls, "{", '\tPath "models/rslooks"', '\tModel 0 "%s"' % obj,
                      '\tSkin 0 "skins/%s.png"' % skin, "\tScale 1.0 1.0 1.0", "\tFrameIndex RSLK A 0 0", "}", ""])


classes = []
for l in [{"key": "plain", "skin": "RSL_BASE", "title": "Plain (engine default shader)"}] + ALL:
    c = cname(l)
    classes.append((c, l))
    md.append(model_block("RSLook_" + c, "RSLOOK_SPHERE.obj", l["skin"]))
    md.append(model_block("RSLookGun_" + c, "RSLOOK_GUN.obj", l["skin"]))
md.append(model_block("RSLookFlashDummy", "RSLOOK_SPHERE.obj", "RSL_BASE"))
md.append(model_block("RSLookDissolveDemo", "RSLOOK_SPHERE.obj", "RSL_BASE"))
md.append(model_block("RSLookHeatDemo", "RSLOOK_GUN.obj", "RSL_BASE"))
open(os.path.join(PK, "MODELDEF.rslooks"), "w").write("\n".join(md))

# ---------------------------------------------------------------- ZScript
z = ['version "4.10"', "",
     "// RS Model Looks test actors (QZD 17.3). In a map:  summon RSLookGallery",
     "// Each look is a sphere (RSLook_<Look>) and a gun (RSLookGun_<Look>) that turn slowly.",
     "// RSLookFlashDummy flashes white for 2 tics when shot; RSLookDissolveDemo and RSLookHeatDemo",
     "// step through fixed-progress skins with A_ChangeModel, the per-actor way to drive a shader.", "",
     "class RSLookBase : Actor", "{", "\tDefault", "\t{", "\t\tRadius 16;", "\t\tHeight 48;",
     "\t\t+NOGRAVITY", "\t\t+NOBLOCKMAP", "\t}", "\tStates", "\t{", "\tSpawn:",
     "\t\tRSLK A 1 { angle += 2.0; }", "\t\tLoop;", "\t}", "}", ""]
for c, l in classes:
    z.append("class RSLook_%s : RSLookBase {}    // %s" % (c, l["title"]))
    z.append("class RSLookGun_%s : RSLookBase {}" % c)
z += ["",
      "// Shoot it: the skin swaps to the RS_HitFlash variant for 2 tics, then back to the MODELDEF skin.",
      "class RSLookFlashDummy : RSLookBase", "{", "\tDefault", "\t{", "\t\t-NOBLOCKMAP", "\t\t+SHOOTABLE",
      "\t\t+NOBLOOD", "\t\tHealth 1000000;", "\t\tPainChance 256;", "\t}", "\tStates", "\t{", "\tPain:",
      '\t\tRSLK A 0 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_FLASH.png");',
      "\t\tRSLK A 2;",
      '\t\tRSLK A 0 A_ChangeModel("", 0, "", "", 0, "", "");',
      "\t\tGoto Spawn;", "\t}", "}", "",
      "// Per-actor dissolve: one fixed-progress skin per step (shaders get no per-actor data).",
      "class RSLookDissolveDemo : RSLookBase", "{", "\tStates", "\t{", "\tSpawn:", "\t\tRSLK A 35;"]
for i in range(1, len(DISSOLVE_STEPS) + 1):
    z.append('\t\tRSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS%d.png");' % i)
z += ['\t\tRSLK A 20 A_ChangeModel("", 0, "", "", 0, "", "");', "\t\tLoop;", "\t}", "}", "",
      "// Per-actor overheat: heat level steps up while 'firing', then cools.",
      "class RSLookHeatDemo : RSLookBase", "{", "\tStates", "\t{", "\tSpawn:", "\t\tRSLK A 35;"]
for i in range(1, len(HEAT_STEPS) + 1):
    z.append('\t\tRSLK A 10 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH%d.png");' % i)
for i in range(len(HEAT_STEPS) - 1, 0, -1):
    z.append('\t\tRSLK A 12 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH%d.png");' % i)
z += ['\t\tRSLK A 1 A_ChangeModel("", 0, "", "", 0, "", "");', "\t\tLoop;", "\t}", "}", ""]

z += ["// Lines every look up in front of whoever summons it: guns in the near row, spheres behind.",
      "class RSLookGallery : Actor", "{", "\tDefault", "\t{", "\t\t+NOINTERACTION", "\t}",
      "\tvoid RSL_Place(class<Actor> cls, double col, double row, double cols)", "\t{",
      "\t\tdouble fwd = 112.0 + row * 72.0;", "\t\tdouble side = (col - (cols - 1.0) * 0.5) * 52.0;",
      "\t\tvector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);",
      "\t\tActor a = Spawn(cls, p, ALLOW_REPLACE);", "\t\tif (a) a.angle = angle + 180.0;", "\t}", "",
      "\toverride void PostBeginPlay()", "\t{", "\t\tSuper.PostBeginPlay();"]
gal = [cname(l) for l in [{"key": "plain"}] + LOOKS]
n = len(gal)
for i, c in enumerate(gal):
    z.append('\t\tRSL_Place("RSLookGun_%s", %d, 0, %d);' % (c, i, n))
    z.append('\t\tRSL_Place("RSLook_%s", %d, 1, %d);' % (c, i, n))
z += ['\t\tRSL_Place("RSLookFlashDummy", 0, 2, 3);', '\t\tRSL_Place("RSLookDissolveDemo", 1, 2, 3);',
      '\t\tRSL_Place("RSLookHeatDemo", 2, 2, 3);', "\t\tDestroy();", "\t}", "",
      "\tStates", "\t{", "\tSpawn:", "\t\tTNT1 A -1;", "\t\tStop;", "\t}", "}", ""]
open(os.path.join(PK, "zscript.zs"), "w").write("\n".join(z))

cnt = sum(len(fs) for _, _, fs in os.walk(PK))
print("pk3src built:", cnt, "files; looks", len(ALL), "; programs", len({(l['shader'], tuple(sorted(l['defines'].items()))) for l in ALL}))
