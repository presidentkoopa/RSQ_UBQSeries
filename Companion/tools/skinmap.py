#!/usr/bin/env python3
"""skinmap.py: what part of his body every pixel of his skin is.

His two bodies are fifteen rigid MD3 pieces each (models/rsqco/av, models/rsqco/dg), every piece one surface drawn from one
sheet. This reads the pieces and draws their triangles into the sheet, so that for every pixel of a skin it is known:
  part   0 nothing, then PARTS below (torso, collar, head, upper arm, forearm, hand, thigh, shin, foot)
  side   -1 his right, +1 his left, 0 the middle pieces
  pos    where on that piece, 0 to 1 along the piece's own box: [0] back to front, [1] his right to his left, [2] bottom to top
  nrm    which way that bit of his surface faces, in the piece's own axes (x front, y his left, z up)
outfits.py paints from these. The pixels between the triangles take the nearest triangle's, so a seam never shows the old colour.
"""
import os, struct
import numpy as np
import cv2

PARTS = ["none", "torso", "collar", "head", "uarm", "farm", "hand", "thigh", "shin", "foot"]
FILES = {   # body sheet -> (folder, [(file, part, side)])
    "m": ("models/rsqco/av", [("torso", 1, 0), ("collar", 2, 0), ("head", 3, 0), ("uarm_r", 4, -1), ("uarm_l", 4, 1), ("farm_r", 5, -1), ("farm_l", 5, 1),
                              ("hand_r", 6, -1), ("hand_l", 6, 1), ("thigh_r", 7, -1), ("thigh_l", 7, 1), ("shin_r", 8, -1), ("shin_l", 8, 1), ("foot_r", 9, -1), ("foot_l", 9, 1)]),
    "d": ("models/rsqco/dg", [("torso", 1, 0), ("collar", 2, 0), ("head", 3, 0), ("uarm_r", 4, -1), ("uarm_l", 4, 1), ("farm_r", 5, -1), ("farm_l", 5, 1),
                              ("thigh_r", 7, -1), ("thigh_l", 7, 1), ("shin_r", 8, -1), ("shin_l", 8, 1), ("foot_r", 9, -1), ("foot_l", 9, 1)]),
    "g": ("models/rsqco/dg", [("gaunt_r", 6, -1), ("gaunt_l", 6, 1)]),
}


def md3(path):
    d = open(path, "rb").read()
    ns, = struct.unpack("<i", d[84:88]); o, = struct.unpack("<i", d[100:104])
    out = []
    for _ in range(ns):
        nfr, nsh, nv, ntr, otr, osh, ost, oxyz, oend = struct.unpack("<9i", d[o + 72:o + 108])
        tri = np.frombuffer(d, "<i4", ntr * 3, o + otr).reshape(-1, 3)
        st = np.frombuffer(d, "<f4", nv * 2, o + ost).reshape(-1, 2)
        v = np.frombuffer(d, "<i2", nv * 4, o + oxyz).reshape(-1, 4)
        xyz = v[:, :3] / 64.0
        lat = ((v[:, 3] >> 8) & 255) * (2 * np.pi / 255); lng = (v[:, 3] & 255) * (2 * np.pi / 255)
        n = np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], -1)
        out.append((tri, st, xyz, n))
        o += oend
    return out


def build(key, size):
    w, h = size
    folder, files = FILES[key]
    part = np.zeros((h, w), np.uint8); side = np.zeros((h, w), np.int8)
    pos = np.zeros((h, w, 3), np.float32); nrm = np.zeros((h, w, 3), np.float32)
    for name, pid, sd in files:
        for tri, st, xyz, n in md3(os.path.join(folder, name + ".md3")):
            lo = xyz.min(0); hi = xyz.max(0); p = (xyz - lo) / np.maximum(hi - lo, 1e-6)
            uv = np.stack([st[:, 0] * w, st[:, 1] * h], -1)
            for a, b, c in tri:
                pa, pb, pc = uv[a], uv[b], uv[c]
                x0 = int(max(np.floor(min(pa[0], pb[0], pc[0])) - 1, 0)); x1 = int(min(np.ceil(max(pa[0], pb[0], pc[0])) + 1, w - 1))
                y0 = int(max(np.floor(min(pa[1], pb[1], pc[1])) - 1, 0)); y1 = int(min(np.ceil(max(pa[1], pb[1], pc[1])) + 1, h - 1))
                if x1 < x0 or y1 < y0: continue
                den = (pb[1] - pc[1]) * (pa[0] - pc[0]) + (pc[0] - pb[0]) * (pa[1] - pc[1])
                if abs(den) < 1e-9: continue
                yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]; px = xx + 0.5; py = yy + 0.5
                l1 = ((pb[1] - pc[1]) * (px - pc[0]) + (pc[0] - pb[0]) * (py - pc[1])) / den
                l2 = ((pc[1] - pa[1]) * (px - pc[0]) + (pa[0] - pc[0]) * (py - pc[1])) / den
                l3 = 1 - l1 - l2
                m = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
                if not m.any(): continue
                ys, xs = yy[m], xx[m]; b1, b2, b3 = l1[m][:, None], l2[m][:, None], l3[m][:, None]
                part[ys, xs] = pid; side[ys, xs] = sd
                pos[ys, xs] = b1 * p[a] + b2 * p[b] + b3 * p[c]
                nrm[ys, xs] = b1 * n[a] + b2 * n[b] + b3 * n[c]
    # between the triangles: the nearest triangle's
    _, lab = cv2.distanceTransformWithLabels((part == 0).astype(np.uint8), cv2.DIST_L2, 3, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(part); idx = np.zeros(lab.max() + 1, np.int64)
    idx[lab[ys, xs]] = np.arange(len(ys))
    near = idx[lab]; ny, nx = ys[near], xs[near]
    covered = part > 0
    part = part[ny, nx]; side = side[ny, nx]; pos = pos[ny, nx]; nrm = nrm[ny, nx]
    nrm /= np.maximum(np.linalg.norm(nrm, axis=-1, keepdims=True), 1e-6)
    return dict(part=part, side=side, pos=pos, nrm=nrm, covered=covered)


if __name__ == "__main__":
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    for k, s in (("m", (1024, 1024)), ("d", (1024, 768)), ("g", (512, 512))):
        m = build(k, s)
        print(k, "covered %.0f%%" % (m["covered"].mean() * 100), {PARTS[i]: int((m["part"][m["covered"]] == i).sum()) for i in range(1, 10)})
        cv2.imwrite("/tmp/skinmap_%s.png" % k, (m["part"].astype(np.float32) * 25).astype(np.uint8))
