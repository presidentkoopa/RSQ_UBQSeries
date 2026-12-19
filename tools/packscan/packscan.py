#!/usr/bin/env python3
"""packscan.py: open map packs (wad / pk3 / zip) and read every map's things directly.

For each pack: its maps, each map's format (Doom / Hexen / UDMF), the monsters placed for Ultra-Violence single
player, which of them are stock Doom monsters and which are the pack's own (DECORATE / ZScript / DEHACKED with their
own editor numbers), the chains of maps (MAPINFO next links), and what RSQ Miniboss's rule gives:
one miniboss every N monsters, N = the chain's monsters / 30 kept 60..250, a map holds 1..5.

Usage: packscan.py [--json out.json] file...
"""
import sys, os, io, re, struct, zipfile, json, statistics

STOCK = {3004: ("ZombieMan", 20), 9: ("ShotgunGuy", 30), 65: ("ChaingunGuy", 70), 3001: ("DoomImp", 60),
         3002: ("Demon", 150), 58: ("Spectre", 150), 3006: ("LostSoul", 100), 3005: ("Cacodemon", 400),
         71: ("PainElemental", 400), 69: ("HellKnight", 500), 3003: ("BaronOfHell", 1000), 66: ("Revenant", 300),
         67: ("Fatso", 600), 68: ("Arachnotron", 500), 64: ("Archvile", 700), 16: ("Cyberdemon", 4000),
         7: ("SpiderMastermind", 3000), 84: ("WolfensteinSS", 50)}
STOCK_CLASS = {v[0].lower(): v[1] for v in STOCK.values()}
MAPLUMPS = {"THINGS", "LINEDEFS", "SIDEDEFS", "VERTEXES", "SEGS", "SSECTORS", "NODES", "SECTORS", "REJECT",
            "BLOCKMAP", "BEHAVIOR", "SCRIPTS", "TEXTMAP", "ZNODES", "DIALOGUE", "ENDMAP", "GL_VERT", "LEAFS"}
TEXT_EXT = (".txt", ".dec", ".decorate", ".zs", ".zsc", ".zc", ".acs", ".lmp", ".mapinfo", ".deh", ".bex", "")


class Wad:
    def __init__(self, data):
        self.data = data
        self.lumps = []
        if len(data) < 12 or data[:4] not in (b"IWAD", b"PWAD"):
            return
        n, d = struct.unpack_from("<ii", data, 4)
        for i in range(n):
            o = d + 16 * i
            if o + 16 > len(data):
                break
            pos, size = struct.unpack_from("<ii", data, o)
            name = data[o + 8:o + 16].split(b"\0")[0].decode("latin-1").upper()
            self.lumps.append((name, pos, size))

    def get(self, i):
        n, p, s = self.lumps[i]
        return self.data[p:p + s]


def things_binary(buf, hexen):
    rec = 20 if hexen else 10
    out = []
    for p in range(0, len(buf) - rec + 1, rec):
        if hexen:
            x, y = struct.unpack_from("<hh", buf, p + 2)
            typ, fl = struct.unpack_from("<HH", buf, p + 10)
            if not (fl & 4) or not (fl & 256):
                continue
        else:
            x, y = struct.unpack_from("<hh", buf, p)
            typ, fl = struct.unpack_from("<HH", buf, p + 6)
            if not (fl & 4) or (fl & 16):
                continue
        out.append(typ)
    return out


RE_THING = re.compile(r"\bthing\b[^{]*\{([^}]*)\}", re.I)
RE_FIELD = re.compile(r"(\w+)\s*=\s*([^;]+);")


def things_udmf(text):
    out = []
    for m in RE_THING.finditer(text):
        f = {k.lower(): v.strip().lower() for k, v in RE_FIELD.findall(m.group(1))}
        if f.get("skill4") != "true" or f.get("single") != "true":
            continue
        try:
            out.append(int(f.get("type", "0")))
        except ValueError:
            pass
    return out


def maps_in_wad(w):
    """[(name, format, [ednum...])] for every map in a WAD's directory"""
    res = []
    L = w.lumps
    i = 0
    while i < len(L):
        name = L[i][0]
        nxt = L[i + 1][0] if i + 1 < len(L) else ""
        if nxt == "TEXTMAP":
            txt = w.get(i + 1).decode("latin-1", "replace")
            res.append((name, "udmf", things_udmf(txt)))
            j = i + 1
            while j < len(L) and L[j][0] != "ENDMAP":
                j += 1
            i = j + 1
            continue
        if nxt == "THINGS":
            hexen = any(L[k][0] == "BEHAVIOR" for k in range(i + 2, min(i + 13, len(L)))
                        if L[k][0] in MAPLUMPS) and \
                    all(L[k][0] in MAPLUMPS for k in range(i + 2, min(i + 12, len(L))) if L[k][0] == "BEHAVIOR")
            # BEHAVIOR must come before the next map's marker
            hexen = False
            for k in range(i + 2, min(i + 13, len(L))):
                if L[k][0] not in MAPLUMPS:
                    break
                if L[k][0] == "BEHAVIOR":
                    hexen = True
                    break
            res.append((name, "hexen" if hexen else "doom", things_binary(w.get(i + 1), hexen)))
            i += 2
            continue
        i += 1
    return res


# ---- definitions: which editor numbers are the pack's own monsters --------------------------------------------------
RE_DEC = re.compile(r"^\s*actor\s+([\w\-\.]+)\s*(?::\s*([\w\-\.]+))?\s*(?:replaces\s+([\w\-\.]+))?\s*(\d+)?[^\n{]*\{",
                    re.I | re.M)
RE_ZS = re.compile(r"^\s*class\s+(\w+)\s*(?::\s*(\w+))?\s*(?:replaces\s+(\w+))?[^\n{]*\{", re.I | re.M)
RE_HEALTH = re.compile(r"^\s*health\s+(\d+)", re.I | re.M)
RE_MON = re.compile(r"^\s*(monster\b|\+\s*ismonster|\+\s*countkill)", re.I | re.M)
RE_EDNUMS = re.compile(r"doomednums\s*\{([^}]*)\}", re.I | re.S)


def strip_comments(t):
    t = re.sub(r"/\*.*?\*/", " ", t, flags=re.S)
    return re.sub(r"//[^\n]*", "", t)


class Defs:
    def __init__(self):
        self.cls = {}      # lower name -> dict(parent, mon, health, ednum, replaces)
        self.ednum = {}    # ednum -> lower class name (DECORATE number or MAPINFO DoomEdNums)
        self.deh = {}      # ednum -> (name, health) from DEHACKED things with COUNTKILL and an ID #
        self.nexts = {}    # MAP -> next map (MAPINFO)
        self.secrets = {}  # MAP -> secret next map (MAPINFO)
        self.mapnames = []
        self.hub = False

    def add_actor_text(self, t):
        t = strip_comments(t)
        for rx, isdec in ((RE_DEC, True), (RE_ZS, False)):
            ms = list(rx.finditer(t))
            for k, m in enumerate(ms):
                body = t[m.end():ms[k + 1].start() if k + 1 < len(ms) else len(t)]
                name = m.group(1).lower()
                d = self.cls.setdefault(name, {})
                d["parent"] = (m.group(2) or "").lower()
                d["replaces"] = (m.group(3) or "").lower()
                d["mon"] = bool(RE_MON.search(body))
                h = RE_HEALTH.search(body)
                d["health"] = int(h.group(1)) if h else None
                if isdec and m.group(4):
                    self.ednum[int(m.group(4))] = name

    def add_mapinfo(self, t):
        t = strip_comments(t)
        for blk in RE_EDNUMS.findall(t):
            for num, cn in re.findall(r"(\d+)\s*=\s*\"?([\w\-\.]+)\"?", blk):
                self.ednum[int(num)] = cn.lower()
        if re.search(r"^\s*hub\b", t, re.I | re.M):
            self.hub = True
        # new and old syntax: "map NAME ..." then a "next" before the following "map"
        ms = list(re.finditer(r"^\s*map\s+(\w+)", t, re.I | re.M))
        for k, m in enumerate(ms):
            body = t[m.end():ms[k + 1].start() if k + 1 < len(ms) else len(t)]
            nm = m.group(1).upper()
            if nm not in self.mapnames:
                self.mapnames.append(nm)
            n = re.search(r"^\s*next\s*=?\s*\"?(\w+)\"?", body, re.I | re.M)
            if n:
                self.nexts[nm] = n.group(1).upper()
            sn = re.search(r"^\s*secretnext\s*=?\s*\"?(\w+)\"?", body, re.I | re.M)
            if sn:
                self.secrets[nm] = sn.group(1).upper()

    def add_dehacked(self, t):
        for m in re.finditer(r"^Thing\s+(\d+)\s*(?:\(([^)]*)\))?\s*$(.*?)(?=^\S+\s+\d+|\Z)", t, re.M | re.S):
            body = m.group(3)
            idn = re.search(r"^ID #\s*=\s*(-?\d+)", body, re.M)
            bits = re.search(r"^Bits\s*=\s*(.+)$", body, re.M)
            hp = re.search(r"^Hit points\s*=\s*(\d+)", body, re.M)
            if not idn or int(idn.group(1)) <= 0:
                continue
            kill = False
            if bits:
                b = bits.group(1).strip()
                if re.fullmatch(r"-?\d+", b):
                    kill = bool(int(b) & 0x400000)
                else:
                    kill = "COUNTKILL" in b.upper()
            if kill:
                self.deh[int(idn.group(1))] = ((m.group(2) or "thing %s" % m.group(1)).strip(), int(hp.group(1)) if hp else None)

    def is_mon(self, name, depth=0):
        name = name.lower()
        if name in STOCK_CLASS:
            return True
        d = self.cls.get(name)
        if not d or depth > 12:
            return False
        return d.get("mon") or self.is_mon(d.get("parent", ""), depth + 1)

    def health(self, name, depth=0):
        name = name.lower()
        d = self.cls.get(name)
        if d and d.get("health"):
            return d["health"]
        if d and depth < 12 and d.get("parent"):
            return self.health(d["parent"], depth + 1)
        return STOCK_CLASS.get(name)

    def monster_of(self, ed):
        """(name, health) when this editor number is one of the pack's own monsters"""
        if ed in self.ednum and self.is_mon(self.ednum[ed]):
            return self.ednum[ed], self.health(self.ednum[ed])
        if ed in self.deh:
            return self.deh[ed]
        return None


def scan_wad_bytes(data, defs, maps, origin):
    w = Wad(data)
    for name, fmt, th in maps_in_wad(w):
        maps.append({"name": name, "fmt": fmt, "things": th, "origin": origin})
    for i, (n, p, s) in enumerate(w.lumps):
        if n in ("DECORATE", "ZSCRIPT") or n.startswith("DECORAT"):
            defs.add_actor_text(w.get(i).decode("latin-1", "replace"))
        elif n in ("MAPINFO", "ZMAPINFO", "UMAPINFO", "EMAPINFO"):
            defs.add_mapinfo(w.get(i).decode("latin-1", "replace"))
        elif n == "DEHACKED":
            defs.add_dehacked(w.get(i).decode("latin-1", "replace"))


def scan_zip(zf, defs, maps, origin, depth=0):
    for zi in zf.infolist():
        if zi.is_dir():
            continue
        nm = zi.filename
        low = nm.lower()
        base = os.path.basename(low)
        ext = os.path.splitext(base)[1]
        if ext == ".wad":
            data = zf.read(zi)
            if low.startswith("maps/"):
                w = Wad(data)
                got = maps_in_wad(w)
                mname = os.path.splitext(os.path.basename(nm))[0].upper()
                for name, fmt, th in got[:1]:
                    maps.append({"name": mname, "fmt": fmt, "things": th, "origin": origin + ":maps/"})
            else:
                scan_wad_bytes(data, defs, maps, origin + ":" + base)
        elif ext in (".pk3", ".zip", ".pk7", ".ipk3") and depth < 2:
            try:
                scan_zip(zipfile.ZipFile(io.BytesIO(zf.read(zi))), defs, maps, origin + ":" + base, depth + 1)
            except Exception:
                pass
        elif ext in (".deh", ".bex") or base.startswith("dehacked"):
            defs.add_dehacked(zf.read(zi).decode("latin-1", "replace"))
        elif base.startswith(("mapinfo", "zmapinfo", "umapinfo")) or "mapinfo" in low:
            if zi.file_size < 4_000_000:
                defs.add_mapinfo(zf.read(zi).decode("latin-1", "replace"))
        elif ext in TEXT_EXT and zi.file_size < 6_000_000 and (
                base.startswith(("decorate", "zscript")) or low.startswith(("actors/", "decorate/", "zscript/", "zs/", "scripts/", "classes/", "actor/", "monsters/"))
                or ext in (".dec", ".zs", ".zsc", ".zc")):
            defs.add_actor_text(zf.read(zi).decode("latin-1", "replace"))


def default_next(name):
    m = re.fullmatch(r"MAP(\d\d)", name)
    if m:
        return "MAP%02d" % (int(m.group(1)) + 1)
    m = re.fullmatch(r"E(\d)M(\d)", name)
    if m:
        return "E%dM%d" % (int(m.group(1)), int(m.group(2)) + 1)
    return None


def chains(maps, defs):
    """split the pack's maps into SETS as RSQ Miniboss does (mapchain.zs): chains by next links (MAPINFO, else the
    MAPxx / ExMy order); a game's episodes (chains from ExM1) are one set; a map reached only as some map's secret
    exit joins that map's set"""
    names = [m["name"] for m in maps]
    have = set(names)
    nxt, sec = {}, {}
    for n in names:
        t = defs.nexts.get(n) or (None if n in defs.nexts else default_next(n))
        if t in have and t != n:
            nxt[n] = t
        t2 = defs.secrets.get(n) or {"MAP15": "MAP31", "MAP31": "MAP32"}.get(n)
        if t2 in have and t2 != n:
            sec[n] = t2
    targets = set(nxt.values())
    secret_only = {t for t in sec.values() if t not in targets}
    for n in list(nxt):
        if n in secret_only or nxt[n] in secret_only:
            del nxt[n]
    targets = set(nxt.values())
    out, seen = [], set()
    for s0 in [n for n in names if n not in targets and n not in secret_only]:
        ch, cur = [], s0
        while cur and cur not in seen:
            seen.add(cur)
            ch.append(cur)
            cur = nxt.get(cur)
        out.append(ch)
    # a set that loops (its last map leads back to its first): begin where the pack lists it first
    for s0 in names:
        if s0 in seen or s0 in secret_only or s0 not in nxt:
            continue
        ch, cur = [], s0
        while cur and cur not in seen:
            seen.add(cur)
            ch.append(cur)
            cur = nxt.get(cur)
        out.append(ch)
    # episodes together
    eps = [c for c in out if re.fullmatch(r"E\dM1", c[0])]
    if len(eps) > 1:
        merged = [n for c in sorted(eps, key=lambda c: c[0]) for n in c]
        out = [c for c in out if c not in eps] + [merged]
    # secret maps to their way in
    where = {n: c for c in out for n in c}
    for _ in range(4):
        for src, t in sec.items():
            if t in secret_only and t not in where and src in where:
                where[src].append(t)
                where[t] = where[src]
    for n in names:
        if n not in where:
            out.append([n])
            where[n] = out[-1]
    return out


BASE_MON = 3733


def rule(counts, target=30, lo=60, hi=250, cap=5):
    tot = sum(counts) if len(counts) >= 3 else BASE_MON   # a set of one or two maps: Doom II's own pace
    n = min(max(tot / target, lo), hi)
    return n, [min(max(int(c / n + 0.5), 1), cap) for c in counts]


def analyse(path):
    defs, maps = Defs(), []
    name = os.path.basename(path)
    with open(path, "rb") as f:
        head = f.read(4)
    if head in (b"IWAD", b"PWAD"):
        scan_wad_bytes(open(path, "rb").read(), defs, maps, name)
    else:
        scan_zip(zipfile.ZipFile(path), defs, maps, name)
    # one entry a map name (a later file overrides an earlier one)
    byname = {}
    for m in maps:
        byname[m["name"]] = m
    maps = list(byname.values())
    rows = []
    custom_names = {}
    for m in maps:
        stock = own = 0
        shp = ohp = 0.0
        for ed in m["things"]:
            mo = defs.monster_of(ed)
            if mo and ed not in STOCK:
                own += 1
                ohp += mo[1] or 0
                custom_names[mo[0]] = custom_names.get(mo[0], 0) + 1
            elif ed in STOCK:
                stock += 1
                shp += STOCK[ed][1]
        rows.append({"name": m["name"], "fmt": m["fmt"], "stock": stock, "own": own, "stock_hp": shp, "own_hp": ohp})
    rowby = {r["name"]: r for r in rows}
    chs = [c for c in chains(maps, defs)]
    res = {"file": name, "maps": len(rows), "fmt": {}, "rows": rows, "chains": [], "hub": defs.hub,
           "own_kinds": sorted(custom_names.items(), key=lambda kv: -kv[1])[:6], "own_kinds_n": len(custom_names)}
    for r in rows:
        res["fmt"][r["fmt"]] = res["fmt"].get(r["fmt"], 0) + 1
    for ch in chs:
        cnt = [rowby[n]["stock"] + rowby[n]["own"] for n in ch]
        n, fights = rule(cnt)
        res["chains"].append({"maps": ch, "monsters": cnt, "every": n, "fights": fights})
    res["stock"] = sum(r["stock"] for r in rows)
    res["own"] = sum(r["own"] for r in rows)
    return res


def line(res):
    tot = res["stock"] + res["own"]
    cnts = [r["stock"] + r["own"] for r in res["rows"]] or [0]
    fm = ", ".join("%d %s" % (v, {"doom": "Doom", "hexen": "Hexen", "udmf": "UDMF"}[k]) for k, v in sorted(res["fmt"].items(), key=lambda kv: -kv[1]))
    sets = sorted(res["chains"], key=lambda c: -len(c["maps"]))
    real = [c for c in sets if len(c["maps"]) >= 3]
    lone = [c for c in sets if len(c["maps"]) < 3 and sum(c["monsters"]) > 0]
    if real:
        c = real[0]
        setcol = "%d of %d maps" % (len(real), len(c["maps"])) if len(real) > 1 else "%d maps" % len(c["maps"])
        rulecol = "every %.0f; %d in the set; %d maps at the cap" % (c["every"], sum(c["fights"]), sum(1 for f in c["fights"] if f >= 5))
    elif lone:
        c = max(lone, key=lambda c: sum(c["monsters"]))
        setcol = "single maps"
        rulecol = "every %.0f; %d on the biggest" % (c["every"], max(c["fights"]))
    else:
        setcol, rulecol = "-", "-"
    if lone and real:
        setcol += " + %d single" % len(lone)
    return "| %s | %d | %s | %d | %d | %d%% | %s | %s |" % (res["file"], res["maps"], fm or "-", statistics.median(cnts), max(cnts),
        round(100 * res["own"] / tot) if tot else 0, setcol, rulecol)


HEAD = "| Pack | Maps | Format | Monsters a map (median) | Most on one map | Own monsters | Sets (biggest) | Minibosses, biggest set |\n|---|---|---|---|---|---|---|---|"


if __name__ == "__main__":
    args = sys.argv[1:]
    out = None
    if args and args[0] == "--json":
        out = args[1]
        args = args[2:]
    allres = []
    print(HEAD)
    for p in args:
        try:
            r = analyse(p)
            allres.append(r)
            print(line(r))
        except Exception as e:
            print("%-46s FAILED: %s" % (os.path.basename(p)[:46], e))
    if out:
        json.dump(allres, open(out, "w"))
