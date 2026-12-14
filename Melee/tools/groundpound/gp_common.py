"""Shared bits of the Ground Pound art tools (Melee/tools/groundpound): PNG with a grAb offset, the output folder."""
import io, os, struct, zlib

HERE = os.path.dirname(os.path.abspath(__file__))
MELEE = os.path.normpath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(MELEE, 'sprites', 'rsqml', 'pound')
HUB = os.path.normpath(os.path.join(MELEE, '..'))


def _chunk(t, d):
    return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)


def with_grab(png_bytes, ox, oy):
    """png_bytes with its grAb chunk (Doom offsets) set to (ox, oy), right after IHDR; any old grAb dropped."""
    sig, rest = png_bytes[:8], png_bytes[8:]
    out = [sig]
    i = 0
    while i < len(rest):
        n = struct.unpack('>I', rest[i:i + 4])[0]
        t = rest[i + 4:i + 8]
        whole = rest[i:i + 12 + n]
        i += 12 + n
        if t == b'grAb':
            continue
        out.append(whole)
        if t == b'IHDR':
            out.append(_chunk(b'grAb', struct.pack('>ii', int(ox), int(oy))))
    return b''.join(out)


def save(img, path, ox, oy):
    """a PIL image to path with Doom offsets (ox, oy)"""
    b = io.BytesIO()
    img.save(b, 'PNG', optimize=True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'wb').write(with_grab(b.getvalue(), ox, oy))


def grab_of(path):
    d = open(path, 'rb').read()
    g = d.find(b'grAb')
    return struct.unpack('>ii', d[g + 4:g + 12]) if g > 0 else None


LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]'
