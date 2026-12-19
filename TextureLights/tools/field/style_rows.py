#!/usr/bin/env python3
"""style_rows.py -- THE GLOBAL STYLE ROWS, one block for every mod's page (2026-12-19, the leftovers of
design/LOOKS_PROFILES_AND_MERGE_CONCEPT.md): Global Style, the three part rows, Random Style, three saved slots and
Print This Style. The code behind them is tools/rsmenu/rslook_template.zs (gen_rslook.py stamps it).

    python3 style_rows.py <RSQGD|RSENV|RSTL> <mod folder>     patch MENUDEF.txt, language.rstips and CVARINFO.txt there
merge_packs.py uses the same three functions on the owner's Glow In The Dark pack. Running it twice changes nothing.
"""
import re, sys, os

NAMES = ['Doom Arcade', 'Wireframe', 'Lines Only', 'Lamps Only', 'Liquid And Wire', 'Echo', 'Noir', 'Classic Glow', 'Storm Night', 'Hell Ember']
MINE = ['My Style 1', 'My Style 2', 'My Style 3']
CV = {'RSQGD': 'rsqgd_mylook', 'RSENV': 'rsenv_mylook', 'RSTL': 'rstl_mylook'}
ROWS = [   # (row, tip key, tip)
 ('{P}Look "Global Style", "{P}_Looks"', 'GlobalStyle',
  'One choice sets the whole look at once: color, darkness, neon, Wireframe World, shadows, smoke, sky and weather. Doom Arcade is the default. Change any setting afterwards and this row reads Custom; nothing is lost. All of the color profiles are still there: pick any of them under any style.'),
 ('{P}LookPart "Light From", "{P}_Looks", 1', 'LightFrom',
  'Takes only the light of a style: darkness, shadows, smoke and glow. Everything else stays as it is, so the light of one style can go with the lines of another. Mixed: the light matches no style.'),
 ('{P}LookPart "Neon Lines From", "{P}_Looks", 2', 'NeonLinesFrom',
  'Takes only the lines of a style: neon, Wireframe World, grid and Music Pulse. Mixed: the lines match no style.'),
 ('{P}LookPart "Sky And Weather From", "{P}_Looks", 3', 'SkyAndWeatherFrom',
  'Takes only the sky and weather of a style: time of day, weather, sky color, stars, haze and wet ground. Mixed: they match no style.'),
 ('{P}LookDo "Random Style", 0', 'RandomStyle', 'Switches to another style, picked at random.'),
 ('{P}LookSave "Save My Style 1", 0', 'SaveMyStyle1', 'Saves your current settings as My Style 1. Pick My Style 1 in Global Style to get them back.'),
 ('{P}LookSave "Save My Style 2", 1', 'SaveMyStyle2', 'Saves your current settings as My Style 2.'),
 ('{P}LookSave "Save My Style 3", 2', 'SaveMyStyle3', 'Saves your current settings as My Style 3.'),
 ('{P}LookDo "Print This Style", 1', 'PrintThisStyle',
  'Writes your current settings as one line to the console and the log file. Send that line and a name, and it can be built in as a style for everyone.'),
]

def one(s, pat, rep, what):
    s2, n = re.subn(pat, lambda m: rep, s, count=1, flags=re.S)
    if n != 1: raise SystemExit('style_rows: could not patch ' + what)
    return s2

def menudef(P, s):
    nl = '\r\n' if '\r\n' in s else '\n'
    vals = 'OptionValue "%s_Looks"\n{\n' % P + ''.join('\t%d, "%s"\n' % (i, n) for i, n in enumerate(NAMES + MINE)) + '}\n'
    s = one(s, r'OptionValue "%s_Looks"\r?\n\{.*?\n\}\r?\n' % P, vals.replace('\n', nl), 'the Global Style choices')
    blk = ''.join('\t// tip: %s\n\t%s\n' % (tip, row.replace('{P}', P)) for row, key, tip in ROWS)
    # from the tip above the Global Style row to the last style row (whatever was there before)
    return one(s, r'[ \t]*// tip:[^\n]*\n[ \t]*%sLook "Global Style".*?\n(?=[ \t]*StaticText)' % P, blk.replace('\n', nl), 'the Global Style rows')

def rstips(P, s):
    m = re.search(r'RSTIP_(%s_\w+?)_GlobalStyle = ' % P, s)
    if not m: raise SystemExit('style_rows: no Global Style tip in language.rstips')
    page = m.group(1)
    keys = '|'.join(k for _, k, _ in ROWS) + '|SaveMyStyle'
    s = re.sub(r'RSTIP_%s_(?:%s) = "[^"]*";\r?\n' % (page, keys), '\x00', s)
    new = ''.join('RSTIP_%s_%s = "%s";\n' % (page, k, t) for _, k, t in ROWS)
    if '\r\n' in s: new = new.replace('\n', '\r\n')
    return s.replace('\x00', new, 1).replace('\x00', '')

def cvarinfo(P, s):
    c = CV[P]
    for k in (3, 2):
        if re.search(r'\b%s%d\b' % (c, k), s): continue
        s = one(s, r'(nosave string %s\s*=\s*"";[^\n]*\n)' % c, None, c) if False else re.sub(
            r'(nosave string %s\s*=\s*"";[^\n]*\n)' % c,
            lambda m: m.group(1) + 'nosave string %s%d = "";   // My Style %d (rslook.zs)%s' % (c, k, k, '\r\n' if m.group(1).endswith('\r\n') else '\n'), s, count=1)
        if not re.search(r'\b%s%d\b' % (c, k), s): raise SystemExit('style_rows: no %s in CVARINFO' % c)
    return s

if __name__ == '__main__':
    P, d = sys.argv[1], sys.argv[2]
    for f, fn in (('MENUDEF.txt', menudef), ('language.rstips', rstips), ('CVARINFO.txt', cvarinfo)):
        p = os.path.join(d, f); s = open(p, newline='').read(); t = fn(P, s)
        if t != s: open(p, 'w', newline='').write(t); print('patched', p)
