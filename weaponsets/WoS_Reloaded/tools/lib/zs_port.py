"""Copy the BD22 VR scripts a standalone pack needs, with the few edits that free them from Brutal Doom's class names."""
import re, os
BD = os.path.join(os.environ['RSQWS_BD'], 'src') if os.environ.get('RSQWS_BD') else '/home/claude/presidentkoopa/rsq_bd_vr_reloaded/src'	# RSQWS_BD=<a BD22 VR Reloaded checkout>
FILES = ['rsvr/vrhand.zs', 'rsq/handler.zs', 'rsq/handtable.zs', 'rsq/gunmoves.zs', 'rsq/hands.zs', 'rsq/handtone.zs',
         'rsq/muzzle.zs', 'rsq/fistmoves.zs', 'rsq/casemodels.zs', 'rsq/casings.zs', 'rsr/rsr_assist.zs', 'rsr/vreload.zs', 'rsr/rsr_guns.bd.zs', 'rsr/rsb_guns.zs',
         'rsr/rsr_break.zs', 'rsr/rsr_pump.zs', 'rsr/rsr_pump_guns.zs', 'rsr/rsr_m203_geo.zs', 'rsr/rsr_m203.zs', 'rsq/flick.zs',
         'rsq/ballistics.zs', 'rsq/hit.zs', 'rsq/flash.zs', 'rsq/rounds.zs', 'rsq/bullet.zs', 'rsq/playerrounds.zs', 'rsq/shotfx.zs', 'rsq/dual.zs', 'rsq/dualhands.zs', 'rsq/scope.zs', 'rsq/scope_real.zs']
GUNS = ['AssaultShotgun', 'BFG10k', 'BIG_FUCKING_GUN', 'BrutalAxe', 'BrutalPistol', 'BrutalRevolver', 'BrutalSMG', 'Chain_saw',
        'DSweap', 'Devastator', 'FlameCannon', 'Flamethrower2', 'GrenadeLauncher', 'HellishMissileLauncher', 'IncendiaryLauncher',
        'MG42', 'MP40', 'Machinegun', 'Minigun', 'NukeLauncher', 'Plasma_Gun', 'RailGun', 'Revolver', 'Rifle', 'Rocket_Launcher',
        'SSG', 'Shot_Gun', 'Sniper', 'Unmaker', 'Melee_Attacks', 'RSQ_Off_Rifle']
G = '|'.join(GUNS)
def alias(t):
    n0 = t
    t = re.sub(r"\b([A-Za-z_]\w*(?:\.\w+)*) is '(%s)'" % G, r"RSQ_Alias.BD(\1) == '\2'", t)
    t = re.sub(r"\b([A-Za-z_]\w*(?:\.\w+)*)\.GetClassName\(\) == '(%s)'" % G, r"RSQ_Alias.Exact(\1) == '\2'", t)
    t = t.replace('Name n = w.GetClassName();', 'Name n = RSQ_Alias.Exact(w);')
    return t
# FILES TAKEN FROM AN EARLIER BD22 VR REVISION (2026-12-05). shotfx.zs: BD22 VR 2.0.6d (ad70653, Dec 3) made the True
# Bullets dots and the impact puffs VisualThinkers; in the headset they draw wrong (owner: "it looks like I fire two
# projectiles and neither comes from the barrel"; the BD22 VR session's own finding). 2.0.6d changed only this file and
# nothing after it touched it, so the 2.0.6c copy (c80a993: the dots and puffs as actors) is the fixed one.
PIN_REV = {'rsq/shotfx.zs': 'c80a993'}
# PINNED FILES (2026-12-12 code read): BD22 VR moved its VR punch and its gun club to RSQ Melee (its rsq/fists.zs is a stub
# now, its rsvr/yield.zs always stands down and its rsvr/melee.zs strikes with no gun), so this pack keeps the port it was
# last built from: tools/lib/bd22_pinned/<rel> is read instead of BD22 VR's file, BD22 VR's text of that day WITH this
# pack's own patches already in it (build.py then applies only tools/lib/snapfix.py's later fixes to these). Names as
# before ownname.py (RSQB_). Delete a file here to take BD22 VR's again.
PINNED = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bd22_pinned')
def pinned():
    out = []
    for r, ds, fs in os.walk(PINNED):
        for f in fs:
            out.append(os.path.relpath(os.path.join(r, f), PINNED).replace(os.sep, '/'))
    return sorted(out)
def read(rel):
    if os.path.isfile(os.path.join(PINNED, rel)):
        return open(os.path.join(PINNED, rel), encoding='latin-1').read()
    if rel in PIN_REV:
        import subprocess
        root = os.path.dirname(BD)
        return subprocess.check_output(['git', '-C', root, 'show', '%s:src/zscript/%s' % (PIN_REV[rel], rel)]).decode('latin-1')
    return open(os.path.join(BD, 'zscript', rel), encoding='latin-1').read()
def upstream(t, old, new):
    """True when BD22 VR's file already has this patch's change: every code line the patch adds (comments stripped) is there."""
    code = lambda l: l.split('//')[0].split('/*')[0].strip()
    olds = set(code(l) for l in old.splitlines())
    added = [code(l) for l in new.splitlines() if code(l) and code(l) not in olds]
    have = set(code(l) for l in t.splitlines())
    return bool(added) and all(a in have for a in added)
def port(outdir, patches):
    """patches: {rel: [(old, new, count_expected or None)]} applied after the alias pass. Every edit must hit."""
    errs = []
    for rel in FILES:
        t = alias(read(rel))
        for old, new, cnt in patches.get(rel, []):
            if isinstance(old, str):
                n = t.count(old)
                if n == 0 and upstream(t, old, new): continue	# BD22 VR already carries this change (2026-12-05: 3.0.4.2 took two of ours)
                if n == 0 or (cnt and n != cnt): errs.append('zs_port: %s: %r hits %d (want %s)' % (rel, old[:90], n, cnt)); continue
                t = t.replace(old, new)
            else:
                t, n = old.subn(new, t)
                if n == 0 or (cnt and n != cnt): errs.append('zs_port: %s: /%s/ hits %d (want %s)' % (rel, old.pattern[:90], n, cnt))
        p = os.path.join(outdir, 'zscript', rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'w', encoding='latin-1').write(t)
    if errs: raise SystemExit('\n'.join(errs))
if __name__ == '__main__':
    import collections
    left = collections.Counter()
    for rel in FILES:
        t = re.sub(r'//[^\n]*', '', alias(read(rel)))
        for m in re.finditer(r"'(%s)'" % G, t): left[(rel, m.group(1))] += 1
        for m in re.finditer(r"\bis\s+'(\w+)'", t): print('is-left', rel, m.group(1))
    print(sum(left.values()), 'gun name literals after alias')
    for rel in FILES:
        t = alias(read(rel))
        for i, ln in enumerate(t.split('\n')):
            c = ln.split('//')[0]
            if re.search(r"'(%s)'" % G, c) and 'RSQ_Alias' not in c and "n == '" not in c: print(rel, i + 1, c.strip()[:150])
