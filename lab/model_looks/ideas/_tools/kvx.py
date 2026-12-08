# Tiny KVX reader + isometric renderer (Ken Silverman's voxel format, as GZDoom reads it).
import struct, numpy as np
from PIL import Image, ImageDraw
def load(path):
    b = open(path, 'rb').read()
    pal = np.frombuffer(b[-768:], np.uint8).reshape(256, 3).astype(np.int32) * 255 // 63
    o = 0; numbytes, xs, ys, zs, xp, yp, zp = struct.unpack_from('<7i', b, 0); o = 28
    xoff = struct.unpack_from('<%di' % (xs + 1), b, o); o += 4 * (xs + 1)
    xyoff = []
    for x in range(xs):
        xyoff.append(struct.unpack_from('<%dH' % (ys + 1), b, o)); o += 2 * (ys + 1)
    base = 28 + 4 * (xs + 1) + 2 * xs * (ys + 1)  # data begins here; xoffset counts from offset 28 + header of offsets
    vox = []
    d0 = xoff[0]
    for x in range(xs):
        for y in range(ys):
            p = 28 + xoff[x] + xyoff[x][y]; e = 28 + xoff[x] + xyoff[x][y + 1]
            while p < e:
                ztop, zl, cull = b[p], b[p + 1], b[p + 2]; p += 3
                for k in range(zl): vox.append((x, y, ztop + k, b[p + k]))
                p += zl
    return vox, pal, (xs, ys, zs)
def render(path, cell=3, yaw_flip=False, recolour=None):
    vox, pal, (xs, ys, zs) = load(path)
    # isometric: screen x = (x - y), screen y = (x + y)/2 - z
    pts = []
    for x, y, z, c in vox:
        if yaw_flip: x = xs - 1 - x
        sx = (x - y) * cell; sy = (x + y) * cell / 2 + z * cell
        pts.append((x + y, sx, sy, c, z))
    pts.sort(key=lambda t: (t[0]))
    minx = min(p[1] for p in pts); maxx = max(p[1] for p in pts); miny = min(p[2] for p in pts); maxy = max(p[2] for p in pts)
    W = int(maxx - minx + cell * 3); H = int(maxy - miny + cell * 3)
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    # draw far-to-near: larger z (lower on screen in KVX z-down) handled by sort on depth then z
    pts.sort(key=lambda t: (t[0], -t[4]))
    for depth, sx, sy, c, z in pts:
        r, g, b_ = pal[c]
        if recolour is not None: r, g, b_ = recolour((r, g, b_))
        X = sx - minx + cell; Y = sy - miny + cell
        top = (min(255, int(r * 1.15)), min(255, int(g * 1.15)), min(255, int(b_ * 1.15)))
        left = (int(r * 0.8), int(g * 0.8), int(b_ * 0.8)); right = (int(r * 0.6), int(g * 0.6), int(b_ * 0.6))
        d.polygon([(X, Y), (X + cell, Y + cell / 2), (X, Y + cell), (X - cell, Y + cell / 2)], fill=top)
        d.polygon([(X - cell, Y + cell / 2), (X, Y + cell), (X, Y + cell * 2), (X - cell, Y + cell * 1.5)], fill=left)
        d.polygon([(X + cell, Y + cell / 2), (X, Y + cell), (X, Y + cell * 2), (X + cell, Y + cell * 1.5)], fill=right)
    return im
if __name__ == '__main__':
    import sys
    for n in sys.argv[1:]:
        im = render(n, 3); print(n, im.size); im.save('/tmp/modellooks/ideas/_src/vox_' + n.split('/')[-1] + '.png')
