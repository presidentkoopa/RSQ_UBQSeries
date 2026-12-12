"""Owner 2026-12-05 06:52: "make it its own fucking grenade ... don't call it rsq ... bd22 has its own grenade, you better have
made wos and gnrc have its fucking own as well". The basics (tools/lib/basics.py: the grenade, the punches'
switch; the door lift went to RSQ Melee 2026-12-12, its old names kept as save shells) are built from RSQ Grenade's and RSQ Distance Grab's code under RSQB_ / rsqb_ names. This last pass over the built
tree gives them the set's own: classes RSQB_ -> <P>_ (WOSB_, GNRCB_), cvars and events rsqb_ -> <p>_, the key section, the
zscript folder and the lump names. Names that point at the real series mods (RSQGN_Handler: the stand-down
when RSQ Grenade is loaded) are not RSQB_ and stay. Each set carries its own copy of this file."""
import os

def run(tree, P, note=print):
    p = P.lower()
    pairs = [('RSQBGrenade', P + 'Grenade'), ('RSQB_', P + '_'), ('rsqb_', p + '_'), ('RSQB ', P + ' '),
             ('zscript/rsqb/', 'zscript/%s/' % p), ('.rsqbgn', '.%sgn' % p), ('rsqbgn', '%sgn' % p)]
    changed = 0
    for r, ds, fs in os.walk(tree):
        for f in fs:
            fp = os.path.join(r, f)
            if os.path.getsize(fp) > 4 << 20:
                continue
            b = open(fp, 'rb').read()
            if b'\0' in b[:4096] or (b'RSQB' not in b and b'rsqb' not in b):
                continue
            t = b.decode('latin-1')
            for a, c in pairs:
                t = t.replace(a, c)
            open(fp, 'wb').write(t.encode('latin-1'))
            changed += 1
    moved = 0
    for r, ds, fs in os.walk(tree, topdown=False):
        for f in fs + ds:
            if 'rsqb' in f:
                n = f.replace('rsqbgn', p + 'gn').replace('rsqb', p)
                os.rename(os.path.join(r, f), os.path.join(r, n))
                moved += 1
    note('own names: the basics (grenade, punch switch) as %s_ / %s_: %d files rewritten, %d renamed' % (P, p, changed, moved))
