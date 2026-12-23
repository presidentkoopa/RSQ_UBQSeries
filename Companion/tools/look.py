#!/usr/bin/env python3
"""look.py: draw the companion's body WITHOUT the engine, from the same models, measures and pose rules.
Not a rig run. It checks where the pieces go; it cannot check what the engine draws."""
import math, re, struct, sys
from PIL import Image, ImageDraw
import os
C = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D2R = math.pi / 180
def sin(d): return math.sin(d * D2R)
def cos(d): return math.cos(d * D2R)
class V:
    def __init__(s, x=0, y=0, z=0): s.x, s.y, s.z = x, y, z
    def __add__(s, o): return V(s.x + o.x, s.y + o.y, s.z + o.z)
    def __sub__(s, o): return V(s.x - o.x, s.y - o.y, s.z - o.z)
    def __mul__(s, k): return V(s.x * k, s.y * k, s.z * k)
    def __neg__(s): return V(-s.x, -s.y, -s.z)
    def dot(s, o): return s.x * o.x + s.y * o.y + s.z * o.z
    def cross(s, o): return V(s.y * o.z - s.z * o.y, s.z * o.x - s.x * o.z, s.x * o.y - s.y * o.x)
    def len(s): return math.sqrt(s.dot(s))
    def unit(s): l = s.len(); return s * (1 / l) if l > 1e-9 else V(0, 0, 0)
def AxX(a, p): pm = -p; return V(cos(pm) * cos(a), cos(pm) * sin(a), sin(pm))
def AxY(a, p, r):
    pm = -p; y0 = V(-sin(a), cos(a), 0); z0 = V(-sin(pm) * cos(a), -sin(pm) * sin(a), cos(pm)); return y0 * cos(r) + z0 * sin(r)
def AxZ(a, p, r):
    pm = -p; y0 = V(-sin(a), cos(a), 0); z0 = V(-sin(pm) * cos(a), -sin(pm) * sin(a), cos(pm)); return z0 * cos(r) - y0 * sin(r)

def measures(kind):
    t = open(C + "/zscript/rsqco/gen_avatar.zs").read()
    cls = "RSQCO_C_Doomguy" if kind else "RSQCO_C"
    i = t.index("class " + cls + "\n"); j = t.find("\nclass ", i + 10); t = t[i:j if j > 0 else None]
    m = {"EYEHEIGHT": float(re.search(r"EYEHEIGHT = ([\d.]+)", t).group(1))}
    for name in ["Eye", "Shoulder", "Hip", "FootRest", "Wrist", "HandHinge", "ArmL1", "ArmL2", "LegL1", "LegL2", "Ankle"]:
        b = t[t.index("%s(" % name):]; b = b[:b.index("\n\t}") if "\n\t}" in b[:400] else 200]
        vals = re.findall(r"return \(?([-\d.]+)(?:, ([-\d.]+), ([-\d.]+)\))?;", b)
        out = [V(float(a), float(bb), float(c)) if bb else float(a) for a, bb, c in vals]
        m[name] = out if len(out) > 1 else [out[0], out[0]]
    return m

def md3(path, frame=0):
    d = open(path, "rb").read()
    nfr, ntag, nsurf, nskin, ofr, otag, osurf, oeof = struct.unpack_from("<8i", d, 76)
    pts = []; o = osurf
    for _ in range(nsurf):
        snf, nsh, nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from("<9i", d, o + 72)
        f = min(frame, snf - 1)
        for k in range(0, nv, max(1, nv // 700)):
            x, y, z = struct.unpack_from("<3h", d, o + oxyz + (f * nv + k) * 8)
            pts.append(V(x / 64, y / 64, z / 64))
        o += oend
    return pts

class Limb:
    def __init__(s, l1, l2, th): s.l1, s.l2, s.th = l1, l2, th
    def solve(s, root, target, hint, sc, twist):
        a1, a2 = s.l1 * sc, s.l2 * sc
        w = target - root; d = w.len()
        dmax = (a1 + a2) * 0.9995; dmin = math.sqrt(a1 * a1 + a2 * a2 - 2 * a1 * a2 * cos(s.th))
        dc = min(max(d, dmin), dmax); wn = w * (1 / d) if d > 1e-6 else V(0, 0, -1)
        b = (hint - wn * hint.dot(wn)).unit()
        al = math.acos(min(1, max(-1, (a1 * a1 + dc * dc - a2 * a2) / (2 * a1 * dc)))) / D2R
        s.mid = root + (b * sin(al) + wn * cos(al)) * a1; s.end = root + wn * dc
        up1 = (s.mid - root).unit(); s.fore = (s.end - s.mid).unit(); s.hinge = wn.cross(b)
        s.upper = (s.hinge, s.hinge.cross(up1), -up1)
        h2 = s.hinge * cos(twist) + s.fore.cross(s.hinge) * sin(twist)
        s.lower = (h2, h2.cross(s.fore), -s.fore)
    def handtwist(s, k):
        h = -s.hinge; kp = k - s.fore * k.dot(s.fore); hp = h - s.fore * h.dot(s.fore)
        if kp.len() < 1e-4 or hp.len() < 1e-4: return 0
        kp, hp = kp.unit(), hp.unit(); return math.atan2(hp.cross(kp).dot(s.fore), hp.dot(kp)) / D2R

def pose(kind, chestYaw, speed, phase, doing, air=0.0, headYaw=None, headPitch=0.0):
    """the same rules as body.zs Pose, at a settled speed. returns [(piece file, origin, (X,Y,Z), scale, hand frame)]"""
    M = measures(kind); EYE, STRIDE, ps = 41.0, 11.0, 1.2
    sc = EYE * ps / M["EYEHEIGHT"]; M0 = measures(0); hs = EYE * ps / M0["EYEHEIGHT"]      # both wear the first body's hands
    fw = V(cos(chestYaw), sin(chestYaw), 0); lf = V(-fw.y, fw.x, 0); up = V(0, 0, 1)
    gaitAmp = min(speed * 1.5, STRIDE) * sc if air < 0.5 else 0
    run = min(1, max(0, gaitAmp / (STRIDE * sc))); lean = min(7, max(-3, run * 7.0))
    e = M["Eye"][0]
    sink = (run * 1.6 + abs(sin(phase)) * run * 1.1) * sc
    feet = V(0, 0, 0); under = feet - fw * (1.1 * sc)
    neck = under + up * ((M["EYEHEIGHT"] - e.z) * sc - sink) + fw * (sin(lean) * 23.0 * sc)
    tx, ty, tz = AxX(chestYaw, lean), AxY(chestYaw, lean, 0), AxZ(chestYaw, lean, 0)
    hy = chestYaw if headYaw is None else headYaw
    out = [("torso", neck, (tx, ty, tz), 0), ("collar", neck, (tx, ty, tz), 0), ("head", neck, (AxX(hy, headPitch), AxY(hy, headPitch, 0), AxZ(hy, headPitch, 0)), 0)]
    joints = {"neck": neck}
    for sd in (0, 1):
        sign = -1.0 if sd == 0 else 1.0; sfx = "_r" if sd == 0 else "_l"
        shc = M["Shoulder"][sd]; sh = neck + (tx * shc.x + ty * shc.y + tz * shc.z) * sc
        ph = phase + (0 if sd == 0 else 180); sw = -sin(ph) * run
        handAt = sh + (fw * (2.0 + 3.0 * run + sw * 7.0) + lf * (sign * (3.5 + air * 5.0)) - up * (21.0 - 5.0 * run - abs(sw) * 2.5 - air * 6.0)) * sc
        ha, hpi, hr = chestYaw, 80.0 - sw * 25.0 - run * 15.0, 0; fr = 3 if run > 0.5 else 1
        if doing == 2 and sd == 1 and run < 0.2:
            handAt = sh + (fw * 11.0 + lf * 3.0 - up * 1.0) * sc; hpi = -72.0; fr = 0
        ax, ay, az = AxX(ha, hpi), AxY(ha, hpi, hr), AxZ(ha, hpi, hr)
        wr = M0["Wrist"][sd]; wrist = handAt + (ax * wr.x + ay * wr.y + az * wr.z) * hs
        hint = lf * (sign * 0.55) - up - fw * 0.35 - az * 0.45
        L = Limb(M["ArmL1"][sd], M["ArmL2"][sd], 22.0); L.solve(sh, wrist, hint, sc, 0)
        kh = M0["HandHinge"][sd]; tw = min(120, max(-120, L.handtwist(ax * kh.x + ay * kh.y + az * kh.z))); L.solve(sh, wrist, hint, sc, tw * 0.5)
        out += [("uarm" + sfx, sh, L.upper, 0), ("farm" + sfx, L.mid, L.lower, 0), (("gaunt" if kind else "hand") + sfx, handAt, (ax, ay, az), fr, hs)]
        joints["sh%d" % sd], joints["el%d" % sd], joints["wr%d" % sd] = sh, L.mid, L.end
    way = fw
    for sd in (0, 1):
        sign = -1.0 if sd == 0 else 1.0; sfx = "_r" if sd == 0 else "_l"
        hc = M["Hip"][sd]; hip = neck + (tx * hc.x + ty * hc.y + tz * hc.z) * sc
        f = M["FootRest"][sd]; rest = under + (fw * f.x + lf * f.y) * sc
        ph = phase + (0 if sd == 0 else 180); swing = gaitAmp * sin(ph); lift = max(0, cos(ph)) * gaitAmp * 0.45 + air * 6.0 * sc
        ankle = V(rest.x, rest.y, feet.z + M["Ankle"][sd] * sc + lift) + way * swing
        fyaw = chestYaw + sign * 7.0; ff = V(cos(fyaw), sin(fyaw), 0); knee = ff + fw * 0.25 + lf * (sign * 0.12)
        L = Limb(M["LegL1"][sd], M["LegL2"][sd], 30.0); L.solve(hip, ankle, knee, sc, 0)
        out += [("thigh" + sfx, hip, L.upper, 0), ("shin" + sfx, L.mid, L.lower, 0), ("foot" + sfx, L.end, (AxX(fyaw, 0), AxY(fyaw, 0, 0), AxZ(fyaw, 0, 0)), 0)]
        joints["hip%d" % sd], joints["kn%d" % sd], joints["an%d" % sd] = hip, L.mid, L.end
    return out, sc, joints

COL = {"torso": (120, 200, 120), "collar": (90, 160, 90), "head": (230, 230, 120), "uarm": (120, 170, 255), "farm": (80, 120, 230), "hand": (255, 140, 140),
       "thigh": (255, 180, 90), "shin": (220, 140, 60), "foot": (200, 200, 200)}
def draw(img, ox, kind, title, **kw):
    d = ImageDraw.Draw(img); folder = C + "/models/rsqco/" + ("dg" if kind else "av") + "/"
    pieces, sc, J = pose(kind, 0.0, **kw)
    for view, vx in ((0, ox), (1, ox + 170)):       # 0 from its right side (x forward to the right), 1 from the front
        d.line([(vx - 70, 330), (vx + 70, 330)], fill=(90, 90, 90))
        for pc in pieces:
            name, at, (X, Y, Z), fr = pc[:4]; psc = pc[4] if len(pc) > 4 else sc
            col = COL[name.split("_")[0].replace("gaunt", "hand")]
            for p in md3(folder + name + ".md3", fr):
                w = at + (X * p.x + Y * p.y + Z * p.z) * psc
                px = vx + (w.x if view == 0 else -w.y) * 5.0; py = 330 - w.z * 5.0
                img.putpixel((int(px), int(py)), col) if 0 <= px < img.width and 0 <= py < img.height else None
    d.text((ox - 60, 8), title, fill=(255, 255, 255)); d.text((ox - 60, 340), "from its right", fill=(160, 160, 160)); d.text((ox + 120, 340), "from the front", fill=(160, 160, 160))
    return J, sc

if __name__ == "__main__":
    shots = [("standing", dict(speed=0, phase=0, doing=0)), ("waiting: hand up", dict(speed=0, phase=0, doing=2)),
             ("running, right foot forward", dict(speed=12, phase=90, doing=1)), ("running, feet passing", dict(speed=12, phase=180, doing=1)),
             ("in the air", dict(speed=0, phase=0, doing=0, air=1.0)), ("head turned and down", dict(speed=0, phase=0, doing=0, headYaw=60, headPitch=25))]
    for kind in (0, 1):
        img = Image.new("RGB", (360 * 3, 360 * 2), (24, 24, 28))
        for n, (title, kw) in enumerate(shots):
            sub = Image.new("RGB", (360, 360), (24, 24, 28))
            J, sc = draw(sub, 90, kind, title, **kw)
            img.paste(sub, ((n % 3) * 360, (n // 3) * 360))
            if n == 0: print("kind", kind, "scale %.3f" % sc, " ".join("%s z=%.1f" % (k, v.z / 1.2) for k, v in J.items() if k in ("neck", "sh0", "wr0", "hip0", "kn0", "an0")))
        img.save(os.path.join(C, "docs", "body_drawn_%d.png" % kind))
