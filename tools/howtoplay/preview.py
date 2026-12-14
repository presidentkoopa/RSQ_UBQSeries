#!/usr/bin/env python3
"""Draw the How To Play page as the game would, for the owner to look at before a headset does.

    python3 tools/howtoplay/preview.py            writes design/howtoplay_preview/*.png

    python3 tools/howtoplay/preview.py --iwad /path/doom2.wad   the sprites from that IWAD (default: Freedoom 2)

Every number comes from the code: the layout constants and the figure's chips from tools/howtoplay/howto_template.zs,
the rows, the controller picture's words and parts, the body's MOVES and the section pictures from RSQ Controls'
generated howto_data.zs (Controls/zscript/rsqct) and graphics/RSQCTTL.png / RSQCTTR.png (Meta's controllers), the letters from RSQ Score's own fonts
(RSSCFON / RSSCFN2, FON2) and Visual Rewards' (RSQVRBF1), the colours from Score's TEXTCOLO and RSQ Monsters' TRNSLATE.
It follows the page's Drawer step by step. The game's sprites come from an IWAD read here (never copied into the repo
or a pk3; the pictures in design/howtoplay_preview are made with it). Assumed for the pictures: every series mod loaded,
RSQ Tactical Rig on with a hand (so every Show row is listed), right-handed (the CONTROLS tab also left-handed).
"""
import os
import re
import struct
import sys

from PIL import Image, ImageDraw

HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_howtoplay as gen  # noqa: E402

OUT = os.path.join(HUB, "design", "howtoplay_preview")
S = 2.0   # 640 x 400 virtual -> 1280 x 800


# ---------------------------------------------------------------------------------------------------- the code's numbers
TPL = open(gen.TEMPLATE, encoding="utf-8").read()
MENU = TPL[TPL.find("class @P@_HowToMenu"):TPL.find("class OptionMenuItem@P@HowToLink")]
C = {m.group(1): float(m.group(2)) for m in re.finditer(r"const (\w+) = ([\d.]+);", MENU)}
def arr(name, kind=str):
    m = re.search(r"static const \w+ %s\[\] = \{([^}]*)\}" % name, MENU)
    items = re.findall(r'"([^"]*)"', m.group(1)) if kind is str else [int(x) for x in re.findall(r"-?\d+", m.group(1))]
    return items
PLACES, PLACENAME = arr("PLACES"), arr("PLACENAME")
CHIPX, CHIPY, CHIPW = arr("CHIPX", int), arr("CHIPY", int), arr("CHIPW", int)
FIG = arr("FIG", int)
PTX = [float(x) for x in re.findall(r"-?[\d.]+", re.search(r"static const double PTX\[\] = \{([^}]*)\}", MENU).group(1))]
PTY = [float(x) for x in re.findall(r"-?[\d.]+", re.search(r"static const double PTY\[\] = \{([^}]*)\}", MENU).group(1))]
CONSTS = {m.group(1): m.group(2) for m in re.finditer(r'const (\w+) = "([^"]*)";', MENU)}


# ---------------------------------------------------------------------------------------------------- fonts and colours
class Fon2:
    def __init__(self, path):
        d = open(path, "rb").read()
        self.h = struct.unpack("<H", d[4:6])[0]
        first, last, const, flags, pal = d[6], d[7], d[8], d[11], d[10]
        p, self.kern = 12, 0
        if flags & 1:
            self.kern = struct.unpack("<h", d[p:p + 2])[0]; p += 2
        n = last - first + 1
        if const:
            w = [struct.unpack("<H", d[p:p + 2])[0]] * n; p += 2
        else:
            w = list(struct.unpack("<%dH" % n, d[p:p + 2 * n])); p += 2 * n
        palette = [tuple(d[p + 3 * i:p + 3 * i + 3]) for i in range(pal + 1)]; p += 3 * (pal + 1)
        lum = [0.299 * r + 0.587 * g + 0.114 * b for r, g, b in palette]
        lo, hi = min(lum[1:]), max(lum[1:])
        self.lum = [int(255 * (l - lo) / max(1, hi - lo)) for l in lum]
        self.w, self.g, self.first = {}, {}, first
        for i in range(n):
            c = first + i
            self.w[c] = w[i]
            if w[i] == 0:
                continue
            size, out = w[i] * self.h, bytearray()
            while len(out) < size:
                code = struct.unpack("b", d[p:p + 1])[0]; p += 1
                if code >= 0:
                    out += d[p:p + code + 1]; p += code + 1
                elif code != -128:
                    out += bytes([d[p]]) * (-code + 1); p += 1
            self.g[c] = bytes(out[:size])

    def cw(self, ch):
        return self.w.get(ord(ch), self.w.get(32, 4))

    def width(self, t):
        return sum(self.cw(ch) + self.kern for ch in t)

    def lines(self, t, maxw):
        words, out, cur = t.split(" "), [], ""
        for wd in words:
            test = (cur + " " + wd) if cur else wd
            if self.width(test) <= maxw or not cur:
                cur = test
            else:
                out.append(cur); cur = wd
        if cur:
            out.append(cur)
        return out


def textcolo():
    t = open(os.path.join(HUB, "Score", "TEXTCOLO.txt")).read()
    t = re.sub(r"//[^\n]*", "", t)
    cols = {}
    for m in re.finditer(r"(\w+)\s*\{([^}]*)\}", t):
        segs = []
        for mm in re.finditer(r"#([0-9A-Fa-f]{6})\s+#([0-9A-Fa-f]{6})\s+(\d+)\s+(\d+)", m.group(2)):
            a, b = [tuple(int(x[i:i + 2], 16) for i in (0, 2, 4)) for x in (mm.group(1), mm.group(2))]
            segs.append((int(mm.group(3)), int(mm.group(4)), a, b))
        cols[m.group(1)] = segs
    return cols


COLS = textcolo()
BIG = Fon2(os.path.join(HUB, "Score", "RSSCFON.fon2"))
SMALL = Fon2(os.path.join(HUB, "Score", "RSSCFN2.fon2"))


def shade(colname, l):
    for lo, hi, a, b in COLS.get(colname, COLS["RSScore_White"]):
        if lo <= l <= hi:
            f = (l - lo) / max(1, hi - lo)
            return tuple(int(a[i] + (b[i] - a[i]) * f) for i in range(3))
    return (255, 255, 255)


class Page:
    def __init__(self):
        self.im = Image.new("RGB", (int(640 * S), int(400 * S)), (8, 8, 8))
        self.dr = ImageDraw.Draw(self.im)

    def box(self, rgb, a, x, y, w, h):
        c = tuple(int(((rgb >> s) & 255) * a) for s in (16, 8, 0))
        self.dr.rectangle([int(x * S), int(y * S), int((x + w) * S) - 1, int((y + h) * S) - 1], fill=c)

    def txt(self, f, col, x, y, t, k=1.0, alpha=1.0, kx=0):
        kx = kx or k
        cx = x
        for ch in t:
            c = ord(ch)
            if c in f.g:
                w = f.w[c]
                g = Image.new("RGBA", (w, f.h), (0, 0, 0, 0))
                px = g.load()
                for yy in range(f.h):
                    for xx in range(w):
                        v = f.g[c][yy * w + xx]
                        if v:
                            r, gg, b = shade(col, f.lum[v])
                            px[xx, yy] = (r, gg, b, int(255 * alpha))
                gw, gh = max(1, round(w * S * kx)), max(1, round(f.h * S * k))
                g = g.resize((gw, gh), Image.BILINEAR)
                self.im.paste(g, (round(cx * S), round(y * S)), g)
            cx += (f.cw(ch) + f.kern) * kx

    def fit(self, f, col, x, y, w, t, k, least=0.6, alpha=1.0):
        tw = f.width(t) * k
        if tw <= w:
            return self.txt(f, col, x, y, t, k, alpha)
        kx = k * w / max(1, tw)
        if kx >= k * least:
            return self.txt(f, col, x, y, t, k, alpha, kx)
        kx = k * least
        c = t
        while len(c) > 1 and f.width(c + "..") * kx > w:
            c = c[:-1]
        self.txt(f, col, x, y, c + "..", k, alpha, kx)

    def para(self, f, col, x, y, w, t, k, draw=True):
        lh = f.h * k + 3
        for l in f.lines(t, w / k):
            if draw:
                self.txt(f, col, x, y, l, k)
            y += lh
        return y

    def labeled(self, f, lc, vc, x, y, w, label, val, k, draw=True):
        lw = f.width(label + " ") * k
        if draw:
            self.txt(f, lc, x, y, label, k)
        lh = f.h * k + 3
        ls = f.lines(val, max(w - lw, 40) / k)
        for l in ls:
            if draw:
                self.txt(f, vc, x + lw, y, l, k)
            y += lh
        return y if ls else y + lh


# ---------------------------------------------------------------------------------------------------- sprites, as the game has them
# The page draws sprites from the game that is loaded (PLAYA1, the section pictures): here they are read from an IWAD
# (--iwad PATH; default Freedoom 2 where Debian puts it), and a series mod's own PNG sprites from its folder. Only for
# these pictures: nothing of the IWAD goes into the pk3 or the repo.
IWAD = "/usr/share/games/doom/freedoom2.wad"


class Wad:
    def __init__(self, path):
        d = open(path, "rb").read()
        n, at = struct.unpack("<ii", d[4:12])
        self.d, self.lumps = d, {}
        for i in range(n):
            off, size, name = struct.unpack("<ii8s", d[at + 16 * i:at + 16 * i + 16])
            self.lumps[name.rstrip(b"\0").decode("ascii", "replace").upper()] = (off, size)
        o, s = self.lumps["PLAYPAL"]
        self.pal = [tuple(d[o + 3 * i:o + 3 * i + 3]) for i in range(256)]

    def patch(self, name):
        """(the picture as palette indices, its width, height), or None"""
        if name not in self.lumps:
            return None
        o, s = self.lumps[name]
        d = self.d[o:o + s]
        w, h = struct.unpack("<hh", d[:4])
        cols = struct.unpack("<%di" % w, d[8:8 + 4 * w])
        px = [[None] * w for _ in range(h)]
        for x, c in enumerate(cols):
            p = c
            while d[p] != 255:
                top, ln = d[p], d[p + 1]
                for k in range(ln):
                    if 0 <= top + k < h:
                        px[top + k][x] = d[p + 3 + k]
                p += ln + 4
        return px, w, h


_WAD = []


def wad():
    if not _WAD:
        _WAD.append(Wad(IWAD) if os.path.exists(IWAD) else None)
    return _WAD[0]


def translations():
    """RSQ Monsters' TRNSLATE: name -> [(lo, hi, start, end)] for its '%' (desaturated) ranges (values 0..2, 2 = full)"""
    t = open(os.path.join(HUB, "Monsters", "TRNSLATE.txt"), encoding="utf-8", errors="replace").read()
    out = {}
    for m in re.finditer(r"^(\w+)\s*=\s*(.*)$", t, re.M):
        rs = []
        for mm in re.finditer(r'"(\d+):(\d+)=%\[([\d.]+),([\d.]+),([\d.]+)\]:\[([\d.]+),([\d.]+),([\d.]+)\]"', m.group(2)):
            g = [float(x) for x in mm.groups()]
            rs.append((int(g[0]), int(g[1]), g[2:5], g[5:8]))
        out[m.group(1).lower()] = rs
    return out


TRN = translations()


def sprite(name, tint="-"):
    """name as the game finds it: a series mod's PNG of that name, else the IWAD's lump; RGBA, or None"""
    for root, dirs, files in os.walk(HUB):
        if "/." in root or "/pk3" in root.replace(HUB, "") or "/weaponsets" in root:
            continue
        if ("sprites" in root or "graphics" in root) and name + ".png" in files:   # (graphics/: F1_CORE.md's graphic art)
            return Image.open(os.path.join(root, name + ".png")).convert("RGBA")
    w = wad()
    got = w.patch(name) if w else None
    if not got:
        return None
    px, wd, ht = got
    pal = list(w.pal)
    for lo, hi, a, b in TRN.get(tint.lower(), []):
        for i in range(lo, hi + 1):
            r, g, bb = w.pal[i]
            v = (r * 77 + g * 143 + bb * 37) / 255 / 255
            pal[i] = tuple(int(max(0, min(255, (a[k] + (b[k] - a[k]) * v) * 127.5))) for k in range(3))
    im = Image.new("RGBA", (wd, ht), (0, 0, 0, 0))
    p = im.load()
    for y in range(ht):
        for x in range(wd):
            if px[y][x] is not None:
                p[x, y] = pal[px[y][x]] + (255,)
    return im


def first_sprite(names, tint="-"):
    for n in names.split("/"):
        im = sprite(n, tint)
        if im is not None:
            return im
    return None


def paste(P, im, x, y, w, h, alpha=1.0, ang=0):
    im = im.resize((max(1, round(w * S)), max(1, round(h * S))), Image.NEAREST)
    if alpha < 1:
        a = im.split()[3].point(lambda v: int(v * alpha))
        im.putalpha(a)
    if ang:
        cx, cy = (x + w / 2) * S, (y + h / 2) * S
        im = im.rotate(ang, expand=True, resample=Image.NEAREST)
        P.im.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)), im)
    else:
        P.im.paste(im, (round(x * S), round(y * S)), im)


# ---------------------------------------------------------------------------------------------------- the rows, as Build makes them
def unz(s):
    return s.replace('\\"', '"').replace("\\\\", "\\")


DATA = os.path.join(HUB, gen.CTL_ZSDIR, "howto_data.zs")


def data_text():
    return open(DATA, encoding="utf-8").read()


def str_array(t, name):
    m = re.search(r"static const String %s\[\] =\s*\{(.*?)\};" % name, t, re.S)
    return [unz(x) for x in re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1))]


def int_array(t, name):
    return [int(x) for x in re.search(r"static const int %s\[\] = \{([^}]*)\}" % name, t).group(1).split(",")]


def int_const(t, name):
    return int(re.search(r"const %s = (-?\d+);" % name, t).group(1))


def mod_tabs():
    """(tab, colour, rows) per tab in the data file's order, as Build reads them"""
    t = data_text()
    tabs, cols = str_array(t, "TAB"), str_array(t, "COLOUR")
    fns = re.findall(r"case \d+: (Rows\w+)\(r\); break;", t)
    out = []
    for tab, col, fn in zip(tabs, cols, fns):
        body = re.search(r"static void %s\(out Array<String> r\)\s*\{(.*?)\n\t\}" % fn, t, re.S).group(1)
        rows = [unz(m.group(1)) for m in re.finditer(r'r\.Push\("((?:[^"\\]|\\.)*)"\);', body)]
        out.append((tab, col, rows))
    return out


def phys(b, handed):
    return {"A": "X", "B": "Y", "X": "A", "Y": "B"}.get(b, b) if handed else b


def button_words(hand, button, view, handed):
    """ButtonWords"""
    if not button:
        return ""
    side = "R" if (hand == "MAIN") != handed else "L"
    b = phys(button, handed)
    if b.startswith("STICK") or b in ("TRIGGER", "GRIP"):
        b = side + " " + b
    if view == 1:
        b = ("L GRIP + " if handed else "R GRIP + ") + b
    elif view == 2:
        b += " 2X"
    return b


def build(handed=False):
    """as Build: CONTROLS, BODY (its MOVES, then the places), the move tabs, TRAINING; every mod loaded, the Rig with a
    hand (every Show row listed)"""
    tabs = mod_tabs()
    T = ([dict(name="CONTROLS", col="RSScore_Gold", body=False, ctl=True), dict(name="BODY", col="RSScore_Counter", body=True)]
         + [dict(name=t[0], col=t[1], body=False) for t in tabs] + [dict(name="TUTORIAL", col="RSScore_Gold", body=False)])
    R = []
    def add(**kw):
        R.append(kw)
    for ti, t in enumerate(tabs, start=2):
        for raw in t[2]:
            f = raw.split("|") + [""] * 8
            col = f[1] or T[ti]["col"]
            add(tab=ti, kind=0, sec=f[0], col=col, label=f[2], value=f[3], places=f[4], demo=f[5], para=f[6], pairs=f[7])
            if f[5]:
                add(tab=ti, kind=1, sec=f[0], col=col, label=CONSTS["SHOWME"], value="", places="", demo=f[5],
                    para=CONSTS["SHOWME_TEXT"], pairs="")
    for raw in str_array(data_text(), "BODYMOVES"):
        f = raw.split("|")
        add(tab=1, kind=0, sec=CONSTS["MOVESSEC"], col="RSScore_Counter", label=f[0], value=button_words(f[3], f[4], int(f[5]), handed),
            places="", demo=f[2], para="", pairs="DO:~" + f[1])
    n = len(R)
    hand = {"MSH": "LSH" if handed else "RSH", "OSH": "RSH" if handed else "LSH", "MHIP": "LHIP" if handed else "RHIP", "OHIP": "RHIP" if handed else "LHIP"}
    for pl in PLACES:
        first = len(R)
        for i in range(n):
            r = R[i]
            if r["kind"] or pl not in [hand.get(q, q) for q in r["places"].split()]:
                continue
            add(tab=1, kind=0, sec=pl, col=r["col"], label=r["label"], value=T[r["tab"]]["name"], places=r["places"], demo=r["demo"], para="", pairs="")
            if r["demo"]:
                add(tab=1, kind=1, sec=pl, col=r["col"], label=CONSTS["SHOWME"], value=T[r["tab"]]["name"], places="", demo=r["demo"],
                    para=CONSTS["SHOWME_TEXT"], pairs="")
        if len(R) > first:
            R.insert(first, dict(tab=1, kind=2, sec=pl, col="RSScore_Counter", label=CONSTS["SHOWBODY"], value="", places=pl, demo="",
                                 para=CONSTS["SHOWBODY_TEXT"], pairs=""))
    tt = len(T) - 1
    add(tab=tt, kind=3, sec="", col="RSScore_Gold", label=CONSTS["TRAINING"], value=CONSTS["TRAINING_MAP"], places="", demo="",
        para=CONSTS["TRAINING_TEXT"], pairs="DO:~WALK IN. SHOOT YES. WATCH. DO IT.~GET:~A SCORE AND A HIGH SCORE")
    stops = []
    for ti in range(len(T)):
        secs = []
        for r in R:
            if r["tab"] == ti and r["sec"] not in secs:
                secs.append(r["sec"])
        for s in secs or [""]:
            stops.append((ti, s))
    return T, R, stops


VRFONT = Fon2(os.path.join(HUB, "VisualRewards", "pk3", "RSQVRBF1.fon2"))


# ---------------------------------------------------------------------------------------------------- the Drawer
def draw(T, R, stops, stop, sel, handed=False, view=0):
    P = Page()
    VW, VH = C["VW"], C["VH"]
    LISTX, LISTW, DX, ROWH, LS, TS, TSMIN = C["LISTX"], C["LISTW"], C["DX"], C["ROWH"], C["LS"], C["TS"], C["TSMIN"]
    TABY, TABH, TABSHOWN, ARROW, SECY, SECH, PANELB = C["TABY"], C["TABH"], int(C["TABSHOWN"]), C["ARROW"], C["SECY"], C["SECH"], C["PANELB"]
    BODYROWH, BODYROWS = C["BODYROWH"], int(C["BODYROWS"])
    ct, sec = stops[stop]
    shown = [i for i, r in enumerate(R) if r["tab"] == ct and r["sec"] == sec]
    nsec = sum(1 for s in stops if s[0] == ct)
    body = T[ct]["body"]
    rows = BODYROWS if body else (8 if nsec > 1 else 9)
    rowh = BODYROWH if body else ROWH
    ly = 118 if body else (124 if nsec > 1 else 100)
    top = max(0, min(sel - rows + 1, len(shown) - rows)) if sel >= rows else 0
    first = max(0, min(ct - TABSHOWN + 1, len(T) - TABSHOWN)) if ct >= TABSHOWN else 0

    P.txt(BIG, "RSScore_Gold", (VW - BIG.width("HOW TO RIP AND TEAR") * 1.4) / 2, 12, "HOW TO RIP AND TEAR", 1.4)
    nt = len(T)
    if nt > TABSHOWN:
        x0, tw = LISTX + ARROW, (VW - 2 * LISTX - 2 * ARROW) / TABSHOWN
    else:
        x0, tw = LISTX, (VW - 2 * LISTX) / max(nt, 1)
    for i in range(min(nt, TABSHOWN)):
        t = first + i
        tx = x0 + i * tw
        on = t == ct
        if on:
            P.box(0x606060, 0.6, tx + 2, TABY, tw - 4, TABH); P.box(0xFFFFFF, 0.8, tx + 2, TABY + TABH - 2, tw - 4, 2)
        else:
            P.box(0x303030, 0.6, tx + 2, TABY, tw - 4, TABH)
        nm = T[t]["name"]
        k = min(1.25, (tw - 12) / max(1, SMALL.width(nm)))
        P.txt(SMALL, T[t]["col"], tx + (tw - SMALL.width(nm) * k) / 2, TABY + TABH / 2 - SMALL.h * k / 2, nm, k, 1.0 if on else 0.55)

    def detail(e, x, y, w, notitle):
        r = R[e]
        nm = r["label"]
        nk = min(1.0, (w - 4) / max(1, BIG.width(nm)))
        if not notitle and nk >= 0.75:
            P.txt(BIG, r["col"], x, y, nm, nk); y += BIG.h * nk + 10
        p = r["pairs"].split("~") if r["pairs"] else []
        k = TS
        while k > TSMIN:
            yy = y
            if r["para"]:
                yy = P.para(SMALL, "RSScore_White", x, yy, w, r["para"], k, False) + 10
            for i in range(0, len(p) - 1, 2):
                yy = P.labeled(SMALL, "RSScore_Gold", "RSScore_White", x, yy, w, p[i], p[i + 1], k, False) + 6
            if yy <= PANELB - 2:
                break
            k -= 0.1
        k = max(k, TSMIN)
        if r["para"]:
            y = P.para(SMALL, "RSScore_White", x, y, w, r["para"], k) + 10
        for i in range(0, len(p) - 1, 2):
            y = P.labeled(SMALL, "RSScore_Gold", "RSScore_White", x, y, w, p[i], p[i + 1], k) + 6

    def core_detail(e, x, y, w, bottom):
        """CoreDetail"""
        r = R[e]
        sk = min(1.6, (w - 4) / max(1, VRFONT.width(r["sec"])))
        P.txt(VRFONT, r["col"], x, y, r["sec"], sk)
        y += VRFONT.h * sk + 10
        mk = 1.0
        bl = BIG.lines(r["label"], w / mk)
        while len(bl) > 2 and mk > 0.65:
            mk -= 0.05; bl = BIG.lines(r["label"], w / mk)
        for l in bl:
            P.txt(BIG, "RSScore_White", x, y, l, mk); y += BIG.h * mk + 4
        hand = {"MSH": "RSH", "OSH": "LSH", "MHIP": "RHIP", "OHIP": "LHIP"}
        pls = [hand.get(q, q) for q in r["places"].split()]
        where = ", ".join(PLACENAME[i] for i, p in enumerate(PLACES) if p in pls)
        if where:
            y = P.labeled(SMALL, "RSScore_Gold", "RSScore_White", x, y + 6, w, "WHERE:", where, 1.2)
        room = bottom - y - 14
        ah = min(room, C["ARTH"])
        draw_art(P, r["sec"], x, y + 8 + (room - ah) / 2, w, ah)

    def scrollbar(x, y):
        if len(shown) <= rows:
            return
        bh = rows * rowh
        th = max(12.0, bh * rows / len(shown))
        tyb = y + (bh - th) * top / (len(shown) - rows)
        P.box(0x404040, 1.0, x, y, 5, bh); P.box(0xC0C0C0, 1.0, x, tyb, 5, th)

    if T[ct].get("ctl"):
        draw_controls(P, handed, view)
    elif not body:
        if nsec > 1:
            f0 = [i for i, s in enumerate(stops) if s[0] == ct][0]
            sw = (VW - 2 * LISTX) / nsec
            for k in range(nsec):
                sx = LISTX + k * sw
                on = f0 + k == stop
                if on:
                    P.box(0x606060, 0.6, sx + 2, SECY, sw - 4, SECH); P.box(0xFFFFFF, 0.8, sx + 2, SECY + SECH - 2, sw - 4, 2)
                else:
                    P.box(0x303030, 0.6, sx + 2, SECY, sw - 4, SECH)
                nm = stops[f0 + k][1]
                col = next((r["col"] for r in R if r["tab"] == ct and r["sec"] == nm), "RSScore_White")
                kk = min(1.1, (sw - 10) / max(1, SMALL.width(nm)))
                P.txt(SMALL, col, sx + (sw - SMALL.width(nm) * kk) / 2, SECY + SECH / 2 - SMALL.h * kk / 2, nm, kk, 1.0 if on else 0.55)
        P.box(0x202020, 0.7, LISTX, ly - 6, LISTW, rows * ROWH + 12)
        lh = SMALL.h * LS
        for rr in range(rows):
            if top + rr >= len(shown):
                break
            i = shown[top + rr]; r = R[i]
            ry = ly + rr * ROWH
            if top + rr == sel:
                P.box(0x707070, 0.55, LISTX + 2, ry - 2, LISTW - 14, ROWH - 2)
            fc = "RSScore_Gold" if r["kind"] else r["col"]
            vw = SMALL.width(r["value"]) * 1.0 if r["value"] else 0
            room = LISTW - 30 - (vw + 8 if vw > 0 else 0)
            nw = SMALL.width(r["label"]) * LS
            if nw * 0.75 <= room or r["kind"]:
                P.fit(SMALL, fc, LISTX + 8, ry + (ROWH - 2 - lh) / 2 - 2, room, r["label"], LS, 0.75)
            else:
                k2 = 1.0; h2 = SMALL.h * k2
                bl = SMALL.lines(r["label"], room / k2)
                ty = ry + (ROWH - 2 - (2 * h2 + 2)) / 2 - 1
                P.fit(SMALL, fc, LISTX + 8, ty, room, bl[0], k2, 0.8)
                if len(bl) > 1:
                    P.fit(SMALL, fc, LISTX + 8, ty + h2 + 2, room, " ".join(bl[1:]), k2, 0.8)
            if vw > 0:
                P.txt(SMALL, "RSScore_White", LISTX + LISTW - 20 - vw, ry + (ROWH - 2 - SMALL.h) / 2 - 2, r["value"], 1.0)
        scrollbar(LISTX + LISTW - 9, ly)
        dw = VW - LISTX - DX
        P.box(0x202020, 0.7, DX - 6, ly - 6, dw + 6, PANELB - ly + 6)
        e = shown[sel]
        if R[e]["kind"] == 0 and not R[e]["para"] and not R[e]["pairs"]:
            core_detail(e, DX + 4, ly + 2, dw - 12, PANELB - 4)
        else:
            detail(e, DX + 4, ly + 2, dw - 12, False)
    else:
        here = sec
        P.box(0x202020, 0.7, LISTX, 94, LISTW, PANELB - 94)
        if here == CONSTS["MOVESSEC"]:
            draw_moves(P, R, shown, sel)
        else:
            draw_figure(P, stops, ct, here)
        dw = VW - LISTX - DX
        P.box(0x202020, 0.7, DX - 6, 94, dw + 6, PANELB - 94)
        moves = sum(1 for i in shown if R[i]["kind"] == 0)
        name = "YOUR BODY" if here == CONSTS["MOVESSEC"] else PLACENAME[PLACES.index(here)]
        head = "%s: %d %s" % (name, moves, "MOVE" if moves == 1 else "MOVES")
        P.fit(SMALL, T[ct]["col"], DX + 2, 98, dw - 8, head, 1.25)
        for rr in range(rows):
            if top + rr >= len(shown):
                break
            i = shown[top + rr]; r = R[i]
            ry = ly + rr * BODYROWH
            if top + rr == sel:
                P.box(0x707070, 0.55, DX - 4, ry - 2, dw - 6, BODYROWH - 2)
            vw = SMALL.width(r["value"]) * 0.9 if r["value"] else 0
            room = dw - 16 - (vw + 8 if vw > 0 else 0)
            P.fit(SMALL, "RSScore_Gold" if r["kind"] else r["col"], DX + 2, ry + (BODYROWH - 2 - SMALL.h * 1.2) / 2 - 1, room, r["label"], 1.2, 0.6)
            if vw > 0:
                P.txt(SMALL, "RSScore_White", DX + dw - 12 - vw, ry + (BODYROWH - 2 - SMALL.h * 0.9) / 2 - 1, r["value"], 0.9, 0.8)
        scrollbar(DX + dw - 7, ly)
        dy = ly + rows * BODYROWH + 6
        P.box(0x404040, 1.0, DX, dy - 4, dw - 8, 1)
        detail(shown[sel], DX + 2, dy + 2, dw - 10, True)

    show = bool(shown) and R[shown[sel]]["kind"] not in (0, 3)
    play = bool(shown) and R[shown[sel]]["kind"] == 3
    hint = ("LEFT/RIGHT: TAB     SELECT: PLAY     BACK: CLOSE" if play
            else "UP/DOWN: CHOOSE     LEFT/RIGHT: TAB     SELECT: SHOW     BACK: CLOSE" if show
            else ("UP/DOWN: PRESS, GRIP, 2X     LEFT/RIGHT: TAB     BACK: CLOSE" if T[ct].get("ctl") else "UP/DOWN: CHOOSE     LEFT/RIGHT: TAB     BACK: CLOSE"))
    P.txt(SMALL, "RSScore_White", (VW - SMALL.width(hint) * 1.1) / 2, VH - 22, hint, 1.1, 0.75)
    return P.im


def draw_figure(P, stops, ct, here):
    """DrawFigure"""
    mar = first_sprite("PLAYA1")
    MS, MX, MY = C["MARS"], C["MARX"], C["MARY"]
    if mar is not None:
        paste(P, mar.transpose(Image.FLIP_LEFT_RIGHT), MX, MY, mar.width * MS, mar.height * MS)
    for pl in range(len(PLACES)):
        on = PLACES[pl] == here
        for at in ([7, 8] if PLACES[pl] == "BOTH" else [pl]):
            px, py = MX + PTX[at] * MS, MY + PTY[at] * MS
            P.dr.line([(CHIPX[pl] * S, CHIPY[pl] * S), (px * S, py * S)], fill=(255, 208, 48) if on else (96, 96, 96), width=1)
            P.box(0xFFD030 if on else 0x969696, 1.0, px - 2, py - 2, 4, 4)
    for pl in range(len(PLACES)):
        has = any(s == (ct, PLACES[pl]) for s in stops)
        on = PLACES[pl] == here
        cx, cy, cw = CHIPX[pl], CHIPY[pl], CHIPW[pl]
        P.box(0x909090 if on else 0x505050, 1.0, cx - cw / 2 - 1, cy - 11, cw + 2, 22)
        if on:
            P.box(0x606060, 0.9, cx - cw / 2, cy - 10, cw, 20); P.box(0xFFFFFF, 0.8, cx - cw / 2, cy + 8, cw, 2)
        else:
            P.box(0x101010, 1.0, cx - cw / 2, cy - 10, cw, 20)
        nm = PLACENAME[pl]
        kk = min(1.0, (cw - 6) / max(1, SMALL.width(nm)))
        P.txt(SMALL, "RSScore_Gold" if on else "RSScore_White", cx - SMALL.width(nm) * kk / 2, cy - SMALL.h * kk / 2, nm, kk, 1.0 if on else (0.8 if has else 0.25))
    mx, my, mw, ms = C["MOVESCHIPX"], C["MOVESCHIPY"], C["MOVESCHIPW"], CONSTS["MOVESSEC"]
    P.box(0x806020, 1.0, mx - mw / 2 - 1, my - 11, mw + 2, 22)
    P.box(0x101010, 1.0, mx - mw / 2, my - 10, mw, 20)
    kk = min(1.0, (mw - 6) / max(1, SMALL.width(ms)))
    P.txt(SMALL, "RSScore_Gold", mx - SMALL.width(ms) * kk / 2, my - SMALL.h * kk / 2, ms, kk, 0.9)


def draw_moves(P, R, shown, sel):
    """DrawMoves / MoveCell / DrawPose"""
    n = len(shown)
    LISTX, LISTW, PANELB = C["LISTX"], C["LISTW"], C["PANELB"]
    for r, e in enumerate(shown):
        rowsN = max(1, (n + 1) // 2)
        cw, ch = (LISTW - 12) / 2.0, (PANELB - 94 - 12) / rowsN
        cx, cy = LISTX + 6 + (r % 2) * cw, 100 + (r // 2) * ch
        on = r == sel
        if on:
            P.box(0xD6A230, 1.0, cx + 2, cy + 2, cw - 4, ch - 4)
        P.box(0x2A2A2A if on else 0x161616, 1.0, cx + 4, cy + 4, cw - 8, ch - 8)
        foot = cy + ch - 26
        P.box(0x404040, 1.0, cx + 16, foot, cw - 32, 1)
        pose(P, R[e]["demo"], cx + cw / 2, foot, min(ch - 62, 80.0))
        nk = 1.3 * 0.7
        nm = R[e]["label"]
        P.txt(BIG, "RSScore_Gold" if on else "RSScore_White", cx + (cw - BIG.width(nm) * nk) / 2, cy + ch - 20, nm, nk, 1.0 if on else 0.7)


def pose(P, kind, cx, foot, ht):
    front = first_sprite("PLAYA1")
    if front is None:
        return
    side = first_sprite("PLAYB3B7/PLAYA3A7/PLAYA1" if kind == "kick" else "PLAYA3A7/PLAYA1")
    t = side if kind in ("kick", "dive") else front
    sc = ht / front.height
    w, h = t.width * sc, t.height * sc
    if kind == "crouch":
        h *= 0.55
        paste(P, t, cx - w / 2, foot - h, w, h)
    elif kind == "jump":
        P.box(0x0A0A0A, 1.0, cx - w * 0.35, foot - 2, w * 0.7, 4)
        paste(P, t, cx - w / 2, foot - h, w, h, 0.18)
        paste(P, t, cx - w / 2, foot - h - ht * 0.26, w, h)
    elif kind == "dive":
        for g in (2, 1, 0):
            paste(P, t, cx - w / 2 + g * w * 0.3, foot - h - ht * 0.15 + g * ht * 0.1, w, h, 1.0 if g == 0 else 0.25 / g, 60)
    else:
        paste(P, t, cx - w / 2, foot - h, w, h)


def draw_art(P, sec, x, y, w, h):
    """DrawArt"""
    if h < 24:
        return
    rows = [r.split("|") for r in str_array(data_text(), "SECART")]
    row = next((r for r in rows if r[0] == sec), None)
    if not row:
        return
    pics, tints, wds = row[1].split(), row[2].split(), row[3].split()
    # a "#WORD" picture (2026-12-14): the word itself, in Score's big font here (the game: its SOTN font, ArtFont)
    def art(p, t):
        n0 = p.split("/")[0]
        if n0.startswith("#"):
            return n0[1:].replace("_", " ")
        return first_sprite(p, t)
    got = [(art(p, tints[i] if i < len(tints) else "-"), wds[i] if i < len(wds) else "-") for i, p in enumerate(pics)]
    words = [("" if w == "-" else w) for g, w in got if g is not None]
    got = [g for g, w in got if g is not None]
    if not got:
        return
    if any(words):
        h -= 12
    n = len(got)
    cw, sc = w / n, 3.0
    size = lambda g: (BIG.width(g), BIG.h) if isinstance(g, str) else (g.width, g.height)
    for g in got:
        gw, gh = size(g)
        sc = min(sc, (cw - 8) / max(1, gw), (h - 4) / max(1, gh))
    foot = y + h
    P.box(0x404040, 1.0, x, foot + 1, w, 1)
    for i, g in enumerate(got):
        gw, gh = size(g)
        dw, dh = gw * sc, gh * sc
        if isinstance(g, str):
            P.txt(BIG, "RSScore_Gold", x + cw * (i + 0.5) - dw / 2, foot - dh, g, sc)
        else:
            paste(P, g, x + cw * (i + 0.5) - dw / 2, foot - dh, dw, dh)
        if words[i]:
            wk = min(1.0, (cw - 4) / max(1, SMALL.width(words[i])))
            P.txt(SMALL, "RSScore_White", x + cw * (i + 0.5) - SMALL.width(words[i]) * wk / 2, foot + 5, words[i], wk, 0.85)


# the CONTROLS tab, as DrawControls / CtlSide draw it
PADS = {s: os.path.join(HUB, gen.PAD_PNGS[s]) for s in "LR"}


def draw_controls(P, handed, view):
    VW, LISTX, PANELB = C["VW"], C["LISTX"], C["PANELB"]
    t = data_text()
    pw0, ph0 = int_const(t, "PAD_W"), int_const(t, "PAD_H")
    AX = {s: int_array(t, "PAD%s_AX" % s) for s in "LR"}
    AY = {s: int_array(t, "PAD%s_AY" % s) for s in "LR"}
    calls = str_array(t, "CTL_CALL")
    notes = [unz(re.search(r'const %s = "((?:[^"\\]|\\.)*)";' % n, t).group(1)) for n in ("CTL_NOTE", "CTL_NOTE2")]
    CTLY, STRIPH, NV = C["CTLY"], C["CTLSTRIPH"], int(C["CTLVIEWS"])
    sw = (VW - 2 * LISTX) / NV
    names = ["PRESS", "LEFT GRIP + PRESS" if handed else "RIGHT GRIP + PRESS", "DOUBLE PRESS"]
    for v in range(NV):
        sx = LISTX + v * sw
        on = v == view
        if on:
            P.box(0x606060, 0.6, sx + 2, CTLY, sw - 4, STRIPH); P.box(0xFFFFFF, 0.8, sx + 2, CTLY + STRIPH - 2, sw - 4, 2)
        else:
            P.box(0x303030, 0.6, sx + 2, CTLY, sw - 4, STRIPH)
        kk = min(1.1, (sw - 10) / max(1, SMALL.width(names[v])))
        P.txt(SMALL, "RSScore_Gold" if on else "RSScore_White", sx + (sw - SMALL.width(names[v]) * kk) / 2, CTLY + STRIPH / 2 - SMALL.h * kk / 2, names[v], kk, 1.0 if on else 0.55)
    P.box(0x202020, 0.7, LISTX, CTLY + STRIPH + 4, VW - 2 * LISTX, PANELB - CTLY - STRIPH - 4)
    PADY, PADVH, PADLX, PADRX = C["PADY"], C["PADVH"], C["PADLX"], C["PADRX"]
    kv = PADVH / ph0
    pw = pw0 * kv
    for s, x0 in (("L", PADLX), ("R", PADRX)):
        pad = Image.open(PADS[s]).convert("RGBa").resize((round(pw * S), round(PADVH * S)), Image.LANCZOS).convert("RGBA")
        P.im.paste(pad, (round(x0 * S), round(PADY * S)), pad)

    def part(left, p):
        s = "L" if left else "R"
        return (PADLX if left else PADRX) + AX[s][p] * kv, PADY + AY[s][p] * kv
    LR, RL, CW = C["CALLLR"], C["CALLRL"], C["CALLW"]
    TOP, BOT, NH, LH, GAP = C["CALLTOP"], C["CALLBOT"], C["CALLNAMEH"], C["CALLLINEH"], C["CALLGAP"]

    def text(col, left, y, s, k):
        tw = min(CW, SMALL.width(s) * k)
        P.fit(SMALL, col, LR - tw if left else RL, y, CW, s, k, 0.6)
    for left in (True, False):
        is_main = handed if left else not handed
        hand = "MAIN" if is_main else "OFF"
        title = "LEFT CONTROLLER" if left else "RIGHT CONTROLLER"
        tw = SMALL.width(title) * 1.1
        P.txt(SMALL, "RSScore_Efficiency", LR - tw if left else RL, TOP - 14, title, 1.1)
        items = []
        for c in calls:
            f = c.split("|")
            if f[0] != hand or int(f[1]) != view:
                continue
            ln = f[4].split("~")
            p = int(f[2])
            ax, ay = part(left, p)
            items.append([ay - NH / 2, NH + len(ln) * LH, phys(f[3], handed), ln, p])
        prev = TOP - GAP
        for it in items:
            it[0] = max(it[0], prev + GAP); prev = it[0] + it[1]
        limit = BOT
        for it in reversed(items):
            it[0] = min(it[0], limit - it[1]); limit = it[0] - GAP
        for y, hh, nm, ln, p in items:
            ax, ay = part(left, p)
            lx = LR + 4 if left else RL - 4
            P.dr.line([(lx * S, (y + SMALL.h / 2) * S), (ax * S, ay * S)], fill=(214, 162, 48), width=2)
            P.box(0xD6A230, 1.0, ax - 2, ay - 2, 4, 4)
            text("RSScore_Style", left, y, nm, 1.0)
            for k, l in enumerate(ln):
                text("RSScore_White", left, y + NH + k * LH, l, 1.1)
    nk, w = 0.85, VW - 2 * LISTX
    ny = BOT + 4
    P.fit(SMALL, "RSScore_Gold", LISTX + max(0, (w - SMALL.width(notes[0]) * nk) / 2), ny, w, notes[0], nk, 0.6)
    P.fit(SMALL, "RSScore_White", LISTX + max(0, (w - SMALL.width(notes[1]) * nk) / 2), ny + SMALL.h * nk + 3, w, notes[1], nk, 0.6, 0.8)


def main():
    global IWAD
    if "--iwad" in sys.argv:
        IWAD = sys.argv[sys.argv.index("--iwad") + 1]
    if not os.path.exists(IWAD):
        print("NOTE: no IWAD at %s (--iwad PATH): no sprites in the pictures" % IWAD)
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    T, R, stops = build()
    def stop_of(tabname, sec=""):
        ti = [i for i, t in enumerate(T) if t["name"] == tabname][0]
        return [i for i, s in enumerate(stops) if s[0] == ti and (sec == "" or s[1] == sec)][0]
    def sel_of(st, label_start, kind=0):
        ct, sec = stops[st]
        shown = [i for i, r in enumerate(R) if r["tab"] == ct and r["sec"] == sec]
        return [n for n, i in enumerate(shown) if R[i]["kind"] == kind and R[i]["label"].startswith(label_start)][0]
    shots = [
        ("f1_controls_press.png", stop_of("CONTROLS"), None, 0, False),
        ("f1_controls_grip.png", stop_of("CONTROLS"), None, 1, False),
        ("f1_controls_double.png", stop_of("CONTROLS"), None, 2, False),
        ("f1_controls_press_lefthanded.png", stop_of("CONTROLS"), None, 0, True),
        ("f1_body_moves_jump.png", stop_of("BODY", "MOVES"), "JUMP", 0, False),
        ("f1_body_right_shoulder.png", stop_of("BODY", "RSH"), "GUN INTO A HOLSTER", 0, False),
        ("f1_hands_holsters.png", stop_of("HANDS", "HOLSTERS"), "GUN INTO A HOLSTER", 0, False),
        ("f1_hands_grab.png", stop_of("HANDS", "GRAB"), "PALM OUT", 0, False),
        ("f1_hands_wheel.png", stop_of("HANDS", "THE WHEEL"), "FOREARM", 0, False),
        ("f1_hands_saber.png", stop_of("HANDS", "SABER"), "SWING THE BLADE", 0, False),
        ("f1_hands_whip.png", stop_of("HANDS", "WHIP"), "SWING WIDE", 0, False),
        ("f1_hands_grapple.png", stop_of("HANDS", "GRAPPLE"), "FIRE THE HOOK", 0, False),
        ("f1_hands_slowmo.png", stop_of("HANDS", "SLOW MOTION"), "CROSS YOUR", 0, False),
        ("f1_hands_watch.png", stop_of("HANDS", "YOUR WATCH"), "LOOK AT YOUR", 0, False),
        ("f1_arcade_score.png", stop_of("ARCADE", "SCORE"), "EVERY KILL", 0, False),
        ("f1_arcade_monsters.png", stop_of("ARCADE", "MONSTERS"), "COLOR SAYS", 0, False),
        ("f1_arcade_boss.png", stop_of("ARCADE", "BOSS"), "KILLS FILL", 0, False),
        ("f1_training.png", stop_of("TUTORIAL"), "PLAY THE TUTORIAL", 3, False),
    ]
    for name, st, lab, kind, handed in shots:
        if lab is None:
            TT, RR, SS = build(handed) if handed else (T, R, stops)
            im = draw(TT, RR, SS, st, 0, handed=handed, view=kind)
        else:
            im = draw(T, R, stops, st, sel_of(st, lab, kind))
        im.save(os.path.join(OUT, name))
        print("wrote design/howtoplay_preview/%s" % name)
    print("tabs:", " | ".join(t["name"] for t in T))


if __name__ == "__main__":
    main()
