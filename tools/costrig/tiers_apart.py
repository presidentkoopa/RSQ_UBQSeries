# tiers_apart.py <tier pack> <out> <field_thing.fp>: the twelve tier programs, still apart, with the new field in them: the other side of run2.py's test of merge_tiers.py
#!/usr/bin/env python3
"""merge_tiers.py <RSQ_TierLights_FIELD pack> <out pack> [field_thing.fp]      twelve tier programs -> one   (structure lane, 2026-12-21)

WHY: as merge_programs.py. Every tier's shader (shaders/rstl/lt_<tier>.fp) is the whole field plus the tiers' shared part, about
70 KB, and only the tier's own look and five numbers are its own. Twelve programs, compiled for two passes at every startup.
HOW: one shaders/rstl/lt_tiers.fp with the twelve looks in it; the material line's "glossiness N" (uSpecularMaterial.x, a plain number the
engine hands to the shader; merge_programs.py says where) names the tier. Same code per tier, under a switch on that number.
Works on the pack build_tiers.py wrote; run it after that. Given a field_thing.fp (what build_field.py writes), the field's part of
every tier is taken from it first, exactly as build_tiers.py puts it in: a new field without the 684 MB of tier packs at hand."""
import sys, re, zipfile
zi = zipfile.ZipFile(sys.argv[1]); names = sorted(re.fullmatch(r'shaders/rstl/lt_(\w+)\.fp', n).group(1) for n in zi.namelist() if re.fullmatch(r'shaders/rstl/lt_\w+\.fp', n))
src = {t: zi.read('shaders/rstl/lt_%s.fp' % t).decode('latin-1').replace('\r\n', '\n') for t in names}
def die(s): raise SystemExit('merge_tiers: ' + s)
if len(sys.argv) > 3:
    th = open(sys.argv[3], encoding='latin-1', newline='').read().replace('\r\n', '\n'); cut = th.index('void SetupMaterial(inout Material material)'); a = '\tSetMaterialProps(material, vTexCoord.st);\n'
    if th[cut:].count(a) != 1: die('the thing shader has another form')
    body = th[cut:].replace(a, '\tLT_Setup(material);      // the tier\'s own look first\n'); top = '// ---- RSQ Texture Lights FIELD, merged in (TextureLights/tools/field/build_tiers.py) ----\n'; mk = '// ---- the tier\'s look, then the map\'s light where a brightmap goes ----\n'
    for t in names:
        s = src[t]
        if s.count(top) != 1 or s.count(mk) != 1: die(t + ' was not written by build_tiers.py')
        src[t] = s[:s.index(top)] + top + th[:cut] + s[s.index('void LT_Setup(inout Material material)'):s.index(mk)] + mk + body
zo=zipfile.ZipFile(sys.argv[2],'w',zipfile.ZIP_DEFLATED)
for n in zi.namelist():
    m=re.fullmatch(r'shaders/rstl/lt_(\w+)\.fp',n)
    zo.writestr(n, src[m.group(1)].encode('latin-1') if m else zi.read(n))
zo.close(); print('written, unmerged')
