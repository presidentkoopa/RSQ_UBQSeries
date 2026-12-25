"""The tooltip panel's text (owner 2026-12-15): menutool.py tips <Mod> [--check].

Reads the mod's front page (the page its MENUDEF links from Radiant Silvergun Options), takes each row's
"// tip:" comment, and writes  <the front page's folder>/language.rstips  for <P>_TipMenu (rsmenu_template.zs):

    RSTIP_<page>_<label letters and digits> = "<the tip>";
    ..._D = "<the default as the menu shows it>";   ..._V = "<the raw default>";   (rows that set a cvar)
    RSTIP_<page>__ACCENT = "RRGGBB";   RSTIP_<page>__ICON = "graphics/rstip/<page>.png";

The "// tip:" comment stays the one place the text is written: the README's options table comes from it too.
Text for a mod is approved row by row in the owner's tooltip sheet first, then written into its MENUDEF.
"""
import os, re, sys
from PIL import Image

HUB = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))

# Each mod's look: the panel's accent and the README icon it wears (design/readme_art/mods/<slug>_icon.png).
LOOK = {
    'QuestSaber': ('5AC8FF', 'questsaber'),   # blade cyan
    'ShieldSaw':  ('FF8A3D', 'shieldsaw'),    # saw-rim sparks
    'Melee':      ('FF4A4A', 'melee'),        # boxing-glove red
    'Whip':       ('D9A05B', 'whip'),         # leather
    'Grenade':    ('9BD15A', 'grenade'),      # frag olive
    'FlashFlare': ('FF6A2B', 'flashflare'),   # flare red
    'PortalGun':  ('38DCCB', 'portalgun'),    # the lab's teal
    'Grapple':    ('9FB4C8', 'grapple'),      # chain steel
    'DistanceGrab': ('B48CFF', 'distancegrab'),  # the grab beam
    'LaserSight': ('D642A8', 'lasersight'),   # the default laser pink
    'TacticalRig': ('C8A050', 'tacticalrig'), # webbing tan
    'SlowMo':     ('6FE0FF', 'slowmo'),       # bullet-time cyan
    'Score':      ('F0C020', 'score'),        # Arcade Gold
    'Miniboss':   ('E04848', 'miniboss'),     # boss red
    'VisualRewards': ('FF5A8C', 'visualrewards'),  # damage-number pink
    'GunCards':   ('5AE6E6', 'guncards'),     # card cyan
    'Wheel':      ('FF6A3A', 'wheel'),        # Hell palette
    'GunBonsaiOffhandVR': ('D070E0', 'gunbonsaioffhandvr'),  # DESCRIPTION magenta
    'Monsters':   ('8CD448', 'monsters'),     # the Green tier
    'Graveyard':  ('E8B04A', 'graveyard'),    # candle light
    'Gore':       ('C81E1E', 'gore'),         # blood
    # the shipped Glow In The Dark and the FX Lab packs build from lab/fx_lab/experimental/ (2026-12-15)
    'gitd_experimental': ('40E0B0', 'glowinthedark'),   # glow green
    'fxguns':     ('FFB040', 'fxlabguns'),    # legendary orange-gold
    'fxhits':     ('E04040', 'fxlabhits'),    # hit red
    'Environment': ('5AB4E6', 'environment'),  # rain blue
    'Droplets':   ('B01818', 'droplets'),     # blood
    'TextureLights': ('FFC860', 'texturelights'),  # lamp amber
    'PlayLog':    ('9AD0A0', 'playlog'),      # tape green
    'Companion':  ('8C96FF', 'companion'),    # the second player's indigo
    'Controls':   ('E8C040', 'controls'),     # How To Play gold
    # the weapon sets (weaponsets/<Set>; their menus link from Options directly, every page Class <P>_SeriesMenu)
    'WoS_Reloaded':  ('C878E8', 'wos_reloaded'),   # Saturn violet (the icon's trooper)
    'GNRC_Reloaded': ('E89A3A', 'gnrc_reloaded'),  # ammo-belt orange
    'VanillaPlus':   ('7CCB4A', 'vanillaplus'),    # Doom marine green
}
DEFAULT_ACCENT = 'D070E0'                     # Gun Bonsai VR's DESCRIPTION magenta

# RADIANT SILVERGUN OPTIONS (owner 2026-12-16 08:21: tooltips on every RSQ menu but Test and Debug). The page every mod
# adds its row to; its menu class (<P>_RSMenu) is built on <P>_TipMenu. Each mod writes the tip for its own row there,
# in its own colour and icon (the row's _A and _I), so the panel changes look row by row; the page's own accent (the
# title's red) is for the shared rows. A row made by code, not by the MENUDEF (RSQ Controls' Controls row), takes its tip
# from a  // tip-for "<label>": <text>  line in the mod's AddOptionMenu "RSQ_RSOptions" block.
SERIES = 'RSQ_RSOptions'
SERIES_ACCENT = 'E84848'
SERIES_RESET_TIP = 'Puts every RSQ mod back to its default settings. Asks first.'

BUILTIN_VALUES = {
    'onoff': [('0', 'Off'), ('1', 'On')],
    'yesno': [('0', 'No'), ('1', 'Yes')],
    'noyes': [('0', 'Yes'), ('1', 'No')],
    'offon': [('0', 'On'), ('1', 'Off')],
}

def key(page, label):
    return 'RSTIP_%s_%s' % (page, ''.join(c for c in label if c.isascii() and c.isalnum()))

def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"')

def num(v):
    v = str(v).strip().lower()
    if v in ('true', 'false'): return 1.0 if v == 'true' else 0.0
    try: return float(v)
    except ValueError: return None

def raw_rows(paths, page, item_re, args_of):
    """[(kind, args, tip)] of the page's rows, in order, from the raw text (comments kept)."""
    for p in paths:
        t = open(p, encoding='utf-8', errors='replace').read()
        m = re.search(r'OptionMenu\s+"?%s"?\s*(protected)?\s*\{' % re.escape(page), t)
        if not m: continue
        body, depth, i = t[m.end():], 1, 0
        while depth and i < len(body):
            depth += body[i] == '{'; depth -= body[i] == '}'; i += 1
        rows, tip = [], None
        for line in body[:i - 1].split('\n'):
            s = line.strip()
            if s.startswith('//'):
                if s.lower().startswith('// tip:'): tip = s[7:].strip()
                continue
            s = re.sub(r'(^|\s)//.*$', '', s).strip()
            mm = item_re.match(s)
            if not mm: continue
            k = mm.group(1)
            if k.lower() in ('title', 'class', 'position', 'defaultselection', 'scrolltop', 'indent'): continue
            a = [x[0] if x[0] or not x[1] else x[1] for x in args_of(mm.group(2))]
            rows.append((k, a, tip, os.path.dirname(p)))
            tip = None
        return rows
    return []

def default_of(kind, a, defs, ovals):
    """(shown, raw) for a row that sets a cvar, else None."""
    kl = kind.lower()
    if len(a) < 2: return None
    cv = a[1].lower()
    if cv not in defs: return None
    raw = num(defs[cv][1])
    if raw is None: return None
    if kl.endswith('slider') and len(a) >= 5:
        dec = int(num(a[5]) or 0) if len(a) >= 6 else 1
        return ('%.*f' % (dec, raw), '%g' % raw)
    if kl.endswith('option') and len(a) >= 3:
        vals = ovals.get(a[2]) or BUILTIN_VALUES.get(a[2].lower())
        for v, txt in vals or []:
            if num(v) is not None and abs(num(v) - raw) < 1e-6: return (txt, '%g' % raw)
    return None

def build(folder, mt, look=None):
    md, cv = mt.mod_files(folder)
    menus, adds, ovals, order = mt.read_menudefs(md)
    defs = {}
    for p in cv: defs.update(mt.cvar_defaults(p))
    front = mt.front_of(menus, adds)
    if not front:
        # a mod with rows in Radiant Silvergun Options and no page of its own (RSQ Controls: How To Play, Controls,
        # Go to Tutorial): only those rows' tips, its icon named after the folder
        if not series_rows(md, mt.ITEM, mt.args_of): raise SystemExit('%s: no front page' % folder)
        front = os.path.basename(folder.rstrip('/'))
        rows = []
    else:
        rows = raw_rows(md, front, mt.ITEM, mt.args_of)
    accent, slug = LOOK.get(look or os.path.basename(folder.rstrip('/')), (DEFAULT_ACCENT, None))
    out = ['// GENERATED by tools/rsmenu/menutool.py tips from the "// tip:" comments on %s. Do not edit.' % front,
           '// The tooltip panel (<P>_TipMenu, rsmenu_template.zs) reads it.', '[enu default]', '']
    if rows: out.append('RSTIP_%s__ACCENT = "%s";' % (front, accent))
    icon_src = os.path.join(HUB, 'design', 'readme_art', 'mods', '%s_icon.png' % slug) if slug else None
    if rows and icon_src and os.path.exists(icon_src):
        out.append('RSTIP_%s__ICON = "graphics/rstip/%s.png";' % (front, front))
    missing = []
    root = rows[0][3] if rows else os.path.join(HUB, folder) if not os.path.isabs(folder) else folder
    def emit(page, prow):
        for k, a, tip, _ in prow:
            if not mt.is_row(k) or k.lower().endswith('title'): continue   # a heading (<P>BreathTitle) is no setting
            if not tip: missing.append(a[0] if a else k); continue
            kk = key(page, a[0])
            out.append('%s = "%s";' % (kk, esc(tip)))
            d = default_of(k, a, defs, ovals)
            if d:
                out.append('%s_D = "%s";' % (kk, esc(d[0])))
                out.append('%s_V = "%s";' % (kk, d[1]))
    emit(front, rows)
    # (2026-12-15, owner: "GITD Neon submenu might need tooltips") any other page of this mod whose Class is a tooltip
    # panel (<P>_TipMenu, or a class named ..LiveMenu built on one) gets its rows too, in the front page's look
    for page in extra_pages(md, front):
        out.append('')
        out.append('RSTIP_%s__ACCENT = "%s";' % (page, accent))
        if icon_src and os.path.exists(icon_src):
            out.append('RSTIP_%s__ICON = "graphics/rstip/%s.png";' % (page, front))
        emit(page, raw_rows(md, page, mt.ITEM, mt.args_of))
    # this mod's rows in Radiant Silvergun Options, in its own colour and icon
    srows = series_rows(md, mt.ITEM, mt.args_of)
    if srows:
        out.append('')
        out.append('RSTIP_%s__ACCENT = "%s";' % (SERIES, SERIES_ACCENT))
        for k, label, tip in srows:
            if not tip and k.lower().endswith('resetseries'): tip, own = SERIES_RESET_TIP, False
            else: own = True
            if not tip: missing.append(label + ' (Radiant Silvergun Options)'); continue
            kk = key(SERIES, label)
            out.append('%s = "%s";' % (kk, esc(tip)))
            if own:
                out.append('%s_A = "%s";' % (kk, accent))
                if icon_src and os.path.exists(icon_src): out.append('%s_I = "graphics/rstip/%s.png";' % (kk, front))
    return root, front, '\n'.join(out) + '\n', icon_src, missing

def series_rows(paths, item_re, args_of):
    """[(kind, label, tip)] of the rows this mod adds to Radiant Silvergun Options (every AddOptionMenu block for it),
    with the  // tip-for "<label>": <text>  lines for rows its code makes"""
    rows = []
    for p in paths:
        t = open(p, encoding='utf-8', errors='replace').read()
        for m in re.finditer(r'AddOptionMenu\s+"?%s"?\s*\{' % SERIES, t):
            body, depth, i = t[m.end():], 1, 0
            while depth and i < len(body):
                depth += body[i] == '{'; depth -= body[i] == '}'; i += 1
            tip = None
            for line in body[:i - 1].split('\n'):
                s = line.strip()
                mf = re.match(r'//\s*tip-for\s+"([^"]+)"\s*:\s*(.+)$', s, re.I)
                if mf: rows.append(('codemade', mf.group(1), mf.group(2).strip())); continue
                if s.startswith('//'):
                    if s.lower().startswith('// tip:'): tip = s[7:].strip()
                    continue
                s = re.sub(r'(^|\s)//.*$', '', s).strip()
                mm = item_re.match(s)
                if not mm: continue
                k = mm.group(1)
                if k.lower() in ('title', 'class', 'position', 'statictext'): tip = None; continue
                a = [x[0] if x[0] or not x[1] else x[1] for x in args_of(mm.group(2))]
                if a: rows.append((k, a[0], tip))
                tip = None
    return rows

def extra_pages(paths, front):
    """pages other than the front page whose Class is a tooltip panel (..TipMenu or ..LiveMenu, or a weapon set's
    ..SeriesMenu, which is built on its <P>_TipMenu), in file order"""
    found = []
    for p in paths:
        t = open(p, encoding='utf-8', errors='replace').read()
        for m in re.finditer(r'OptionMenu\s+"?(\w+)"?\s*(?:protected)?\s*\{\s*Class\s+"?(\w+)"?', t):
            page, cls = m.group(1), m.group(2)
            if page != front and cls.endswith(('_TipMenu', '_LiveMenu', '_SeriesMenu')) and page not in found:
                found.append(page)
    return found

def icon_image(src):
    im = Image.open(src).convert('RGBA')
    return im.crop(im.getbbox())

def run(folder, mt, check=False, look=None):
    """look: the LOOK key when the folder's own name is not it (a weapon set's build tree: tools/build.py)"""
    root, front, text, icon_src, missing = build(folder, mt, look)
    lang = os.path.join(root, 'language.rstips')
    icon_dst = os.path.join(root, 'graphics', 'rstip', '%s.png' % front)
    bad = 0
    for m in missing: print('  tip: row %r on %s has no "// tip:" comment' % (m, front))
    if check:
        if not os.path.exists(lang) or open(lang, encoding='utf-8').read() != text:
            print('  tips: %s is out of date (run menutool.py tips %s)' % (os.path.relpath(lang, HUB), folder)); bad += 1
        return bad
    open(lang, 'w', encoding='utf-8').write(text)
    if icon_src and os.path.exists(icon_src):
        os.makedirs(os.path.dirname(icon_dst), exist_ok=True)
        icon_image(icon_src).save(icon_dst)
    print('wrote %s (%d rows)%s' % (os.path.relpath(lang, HUB), text.count('\n') - 4,
                                    ', icon ' + os.path.relpath(icon_dst, HUB) if icon_src and os.path.exists(icon_src) else ''))
    return 0
