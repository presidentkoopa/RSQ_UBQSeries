"""Shared layout for the RS Model Looks test assets (original art).

Object space is map units, GL axes: x = muzzle direction, y = up, z = right.
UV: u right, v DOWN (v = 0 is the top row of the image, as GZDoom samples it;
the OBJ writer stores 1 - v because the OBJ loader flips it back,
models_obj.cpp FixUV).
"""
import numpy as np

SKIN = 256

# UV atlas rectangles (u0, v0, u1, v1) used by the gun parts.
ATLAS = {
    "body":   (0.00, 0.50, 0.50, 1.00),
    "barrel": (0.50, 0.00, 1.00, 0.50),
    "grip":   (0.00, 0.00, 0.25, 0.50),
    "rail":   (0.25, 0.00, 0.50, 0.25),
    "cell":   (0.25, 0.25, 0.50, 0.50),
}

# Gun parts. Boxes: center, half extents, roll (deg about z). Cylinders along x.
GUN_BOXES = {
    "body": dict(c=(0.0, 0.0, 0.0), h=(13.0, 4.5, 3.0), roll=0.0),
    "grip": dict(c=(-7.0, -8.0, 0.0), h=(2.5, 5.5, 2.2), roll=-15.0),
    "rail": dict(c=(2.0, 5.5, 0.0), h=(8.0, 1.0, 1.2), roll=0.0),
    "cell": dict(c=(12.0, -3.2, 0.0), h=(5.0, 1.8, 2.4), roll=0.0),
}
# barrel: main tube and a heat-sink shroud, both mapped to the barrel atlas
GUN_CYLS = {
    "barrel": dict(cy=1.5, cz=0.0, r=2.0, x0=10.0, x1=34.0),
    "shroud": dict(cy=1.5, cz=0.0, r=2.8, x0=13.0, x1=22.0),
}
BARREL_X0, BARREL_X1 = 10.0, 34.0
GUN_CENTER = np.array([10.5, -3.0, 0.0])  # rotate around roughly the middle


def rect_uv(rect, a, b):
    """Map local coords a,b in [0,1] into an atlas rect."""
    u0, v0, u1, v1 = rect
    return u0 + (u1 - u0) * a, v0 + (v1 - v0) * b


def box_uv(name, lp, ln):
    """Planar projection per dominant local normal axis. lp: local point (...,3)
    relative to box center, ln: local normal. Returns u, v arrays."""
    h = np.array(GUN_BOXES[name]["h"])
    rect = ATLAS[name]
    ax = np.argmax(np.abs(ln), axis=-1)
    x = (lp[..., 0] / h[0]) * 0.5 + 0.5
    y = 0.5 - (lp[..., 1] / h[1]) * 0.5   # v down = -y
    z = (lp[..., 2] / h[2]) * 0.5 + 0.5
    # sides (z dominant): x,y ; top/bottom (y dominant): x,z ; ends (x dominant): z,y
    a = np.where(ax == 2, x, np.where(ax == 1, x, z))
    b = np.where(ax == 2, y, np.where(ax == 1, z, y))
    a = np.clip(a, 0.0, 1.0)
    b = np.clip(b, 0.0, 1.0)
    return rect_uv(rect, a, b)


def cyl_uv(p):
    """Barrel atlas: u along the barrel (breech->muzzle), v around it."""
    rect = ATLAS["barrel"]
    a = np.clip((p[..., 0] - BARREL_X0) / (BARREL_X1 - BARREL_X0), 0.0, 1.0)
    ang = np.arctan2(p[..., 2] - 0.0, p[..., 1] - 1.5)  # -pi..pi, 0 = top
    b = (ang / (2 * np.pi)) % 1.0
    return rect_uv(rect, a, b)


def sphere_uv(n):
    """Lat-long; front of the sphere (+z) is u = 0.5, seam at the back."""
    u = 0.5 + np.arctan2(n[..., 0], n[..., 2]) / (2 * np.pi)
    v = np.arccos(np.clip(n[..., 1], -1, 1)) / np.pi
    return u, v
