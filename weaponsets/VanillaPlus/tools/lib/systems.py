"""BD22 VR's systems for Vanilla+, taken from WoS Reloaded's suite-passed pack tree (weaponsets/WoS_Reloaded), which is
BD22 VR Reloaded's scripts already freed from Brutal Doom (tools/lib/zs_port.py there) and rig-tested standalone:
the off hand (RSQ_Hands, what every RSQ series mod finds), dual wield (rsq/dual.zs), the Reload Gesture (rsq/flick.zs),
True Bullets and RS Ballistics' QZD port (rsq/rounds, playerrounds, shotfx, bullet, hit, flash, ballistics), the muzzle
(rsq/muzzle.zs), the punches and the contact saw (rsq/fists.zs, rsvr/melee.zs), the instant switch (rsq/switch.zs),
casings, and the weapon sets' basics (wosb/: the frag grenade, the door lift, the punch's parts), renamed RSVPB_.

Hands on the GUNS stay off for Vanilla+'s guns (handtable / dualhands answer none for them): BD22 VR's hand poses are fitted
to BD22's meshes, and RS_VR_Weapons' meshes are not fitted to them yet (the owner's rule: below the BD22 standard is
reported, not worked around). The free off hand is drawn as always. The VR hand reload (rsr) likewise answers no row
for them until each mesh has its own row: Reload, the Reload Gesture and the flick give the gun's own reload."""
import os, re, shutil
WOS = os.environ.get('RSVP_WOS', '/home/claude/repos/RSQ_UBQSeries/weaponsets/WoS_Reloaded')

# which BD22 gun each Vanilla+ / Vanilla gun stands for, in BD22 VR's tables (muzzle flash and sound rows, the flick's
# gun kinds, the rocket lock, the butt strike)
DONOR = {
    'RSVP_Fist': 'Melee_Attacks', 'RSVP_Chainsaw': 'Chain_saw', 'RSVP_Pistol': 'BrutalPistol', 'RSVP_Shotgun': 'Shot_Gun',
    'RSVP_SuperShotgun': 'SSG', 'RSVP_Chaingun': 'Minigun', 'RSVP_RocketLauncher': 'Rocket_Launcher', 'RSVP_PlasmaRifle': 'Plasma_Gun',
    'RSVP_BFG9000': 'BIG_FUCKING_GUN',
    'RSVP_ChainsawPlus': 'Chain_saw', 'RSVP_HeavyChainsaw': 'Chain_saw', 'RSVP_LongbarChainsaw': 'Chain_saw',
    'RSVP_M4A3': 'BrutalPistol', 'RSVP_Pistolet': 'BrutalPistol', 'RSVP_PistoletBlue': 'BrutalPistol',
    'RSVP_Steelgun': 'Shot_Gun', 'RSVP_ShotgunPlus': 'Shot_Gun', 'RSVP_SSGPlus': 'SSG', 'RSVP_QuadSuper': 'Shot_Gun',
    'RSVP_AssaultShotgun': 'AssaultShotgun', 'RSVP_Moonlight': 'Revolver', 'RSVP_Sunset': 'Revolver', 'RSVP_ColaRevolver': 'Revolver',
    'RSVP_Rifle': 'Rifle', 'RSVP_M16': 'Rifle', 'RSVP_SMG': 'BrutalSMG', 'RSVP_Tec9': 'BrutalSMG',
    'RSVP_ChaingunPlus': 'Minigun', 'RSVP_MachineGun': 'Machinegun', 'RSVP_RotaryGun': 'Minigun',
    'RSVP_LauncherPlus': 'Rocket_Launcher', 'RSVP_RPG': 'Rocket_Launcher', 'RSVP_RotaryLauncher': 'Rocket_Launcher',
    'RSVP_PlasmaPlus': 'Plasma_Gun', 'RSVP_PlasmaRifleBlue': 'Plasma_Gun', 'RSVP_PlasmaCarbine': 'Plasma_Gun', 'RSVP_Bolter': 'Plasma_Gun',
    'RSVP_Railgun': 'RailGun', 'RSVP_BFGPlus': 'BIG_FUCKING_GUN', 'RSVP_BFG10K': 'BFG10k', 'RSVP_BFGRifle': 'BIG_FUCKING_GUN',
    'RSVP_Flamer': 'Flamethrower2', 'RSVP_Flamethrower': 'Flamethrower2', 'RSVP_Unmaker': 'Unmaker'}

ZS_DROP = {'rsq/alias.zs', 'rsq/dualtable.zs', 'rsq/gcsprites.zs', 'rsq/voxtwin.gen.zs', 'rsq/voxpick.zs'}
MD_TAKE = ['MODELDEF.rsq', 'MODELDEF.rsr', 'MODELDEF.rsb', 'MODELDEF.rsm', 'MODELDEF.rsrpump', 'MODELDEF.rsqcase', 'MODELDEF.rsqm203', 'MODELDEF.wosbgn']
SND_TAKE = ['SNDINFO.rsr', 'SNDINFO.rsb', 'SNDINFO.rsqfx', 'SNDINFO.wosbgn']
DIRS = ['sounds/rsr', 'sounds/rsb', 'sounds/rsqgn', 'rsfx', 'models/rsq', 'models/rsqgn', 'models/rsqm203', 'sprites/rsqgn']

# every edit asserts it hits (count), as zs_port.py does
PATCH = {
    'rsq/fists.zs': [("Cls('RSQWS_Knuckles')", "Cls('RSVP_Fist')", 1)],
    'rsq/dual.zs': [("'RSQWS_Knuckles'", "'RSVP_Fist'", 1), ('const MAXGUNS = 14;', 'const MAXGUNS = 48;\t// this pack: Vanilla+ has 32 guns with an off-hand version', 1)],
    'rsq/flash.zs': [(re.compile(r'\n\t\tcls\.Push\("RSQWS_1911"\);[^\n]*'), '', 1)],
    'rsq/casings.zs': [(re.compile(r"\n\t\tif \(w is 'RSQWS_1911'\)[^\n]*"), '', 1)],
    'rsq/muzzle.zs': [("\t\tif (w is 'RSQWS_1911')\n\t\t\treturn 'RSQWS_1911';\n", '', 1),
                      (re.compile(r"\t\tif \(w is 'RSQWS_1911'\)\treturn \([^)]*\);[^\n]*\n"), "\t\tif (w is 'RSVP_Gun' || w is 'RSVP_Fist')\treturn RSVP_Muzzle.Of(w);\t// this pack: each RS_VR_Weapons mesh's own muzzle (tools/build.py)\n", 1)],
    'rsq/rlock.zs': [("!(r is 'RSQWS_SaturnRocket')", "!(r is 'Rocket')", 1)],
    'rsq/handtable.zs': [(re.compile(r"(clearscope static int Index\(Weapon w\)\n\t\{\n\t\tif \(!w\)\n\t\t\treturn 0;\n)"),
                          r"\1\t\tif (w is 'RSVP_Gun' || RSVP_Gun.IsVanilla(w))\n\t\t\treturn 0;\t// this pack: no gun hand on RS_VR_Weapons' meshes until each is fitted (systems.py)\n", 1)],
    'rsr/rsr_guns.bd.zs': [(re.compile(r"\t\tif \(n == 'RSQWS_\w+' \|\| n == 'RSQ_Off_RSQWS_\w+'\)\treturn \d+;\n"), '', 8),
                           ('RSQWS_OGSnd', 'RSVP_OGSnd', 5)],
    'rsvr/melee.zs': [("if (p.ReadyWeapon is 'RSQWS_Motorsaw') return SAW;", "if (RSVP_Gun.IsSaw(p.ReadyWeapon)) return SAW;", 1),
                      ('RSQWS_Motorsaw.Revving(mo)', 'RSVP_Gun.Revving(mo)', 2),
                      ("'RSQWS_SawCutRev' : 'RSQWS_SawCut'", "'RSVP_SawCutRev' : 'RSVP_SawCut'", 1),
                      ("'RSQWS_ButtStrikeBerserk' : 'RSQWS_ButtStrike'", "'RSVP_ButtStrikeBerserk' : 'RSVP_ButtStrike'", 1),
                      ('RSQWS_ButtStrike.COOL', 'RSVP_ButtStrike.COOL', 2),
                      ("'rsqws_butt'", "'rsvp_butt'", 1)],
}

def rename(t):
    t = t.replace('WOSB_', 'RSVPB_').replace('wosb_', 'rsvpb_').replace('zscript/wosb/', 'zscript/rsvpb/').replace('WOSBGrenade', 'RSVPBGrenade')
    t = t.replace('wosblank', 'rsvpblank')
    return t

def patch(rel, t):
    for old, new, cnt in PATCH.get(rel, []):
        if isinstance(old, str):
            n = t.count(old)
            if n != cnt: raise SystemExit('systems: %s: %r hits %d (want %d)' % (rel, old[:80], n, cnt))
            t = t.replace(old, new)
        else:
            t, n = old.subn(new, t)
            if n != cnt: raise SystemExit('systems: %s: /%s/ hits %d (want %d)' % (rel, old.pattern[:80], n, cnt))
    return t

BLOCK = re.compile(r'^([ \t]*)Model[ \t]+"?(\w+)"?\s*\{(.*?)^[ \t]*\}[ \t]*\n?', re.S | re.I | re.M)

def take(tree, note):
    """copy and adapt; returns the zscript files to include (in WoS's order) and the event handlers"""
    def cp(src, rel):
        p = os.path.join(tree, rel); os.makedirs(os.path.dirname(p), exist_ok=True); shutil.copyfile(src, p)
    def wr(rel, txt):
        p = os.path.join(tree, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w', encoding='latin-1').write(txt)
    # 1. scripts, in WoS's include order
    inc = []
    for line in open(os.path.join(WOS, 'ZSCRIPT.zs'), encoding='latin-1'):
        m = re.match(r'#include "zscript/(\S+)"', line)
        if not m: continue
        rel = m.group(1)
        if rel.startswith('wos/') or rel in ZS_DROP: continue
        t = rename(patch(rel, open(os.path.join(WOS, 'zscript', rel), encoding='latin-1').read()))
        left = re.findall(r'\bRSQWS_\w+', re.sub(r'//[^\n]*', '', re.sub(r'"[^"\n]*"', '', t)))
        left = [x for x in left if not x.startswith(('RSQWS_9mm', 'RSQWS_45', 'RSQWS_Rifle', 'RSQWS_Chaingun', 'RSQWS_Shotgun'))]
        if left: note('systems: %s still names %s' % (rel, sorted(set(left))))
        out = rename(rel).replace('wosb/', 'rsvpb/')
        wr('zscript/' + out, t); inc.append('zscript/' + out)
    t = open(os.path.join(WOS, 'zscript/wos/seriesmenu.zs'), encoding='latin-1').read()
    wr('zscript/rsvpb/seriesmenu.zs', rename(t)); inc.append('zscript/rsvpb/seriesmenu.zs')
    # 2. model definitions: the helpers' blocks (hands, parts, casings, grenade), never a WoS gun's
    files = set()
    for f in MD_TAKE:
        raw = open(os.path.join(WOS, f), encoding='latin-1').read()
        keep = []
        for m in BLOCK.finditer(raw):
            cls, body = m.group(2), m.group(3)
            if cls.startswith(('RSQWS_', 'RSQ_Off_RSQWS_')) or cls == 'RSQ_Case45': continue
            code = re.sub(r'//[^\n]*', '', body)
            pm = re.search(r'^\s*Path\s+"([^"]*)"', code, re.M | re.I)
            path = pm.group(1).rstrip('/') if pm else ''
            # BD22's own gun parts (the VR hand reload's magazines, shells, the M203) and WoS's: no Vanilla+ gun draws them
            if path.lower().startswith(('models/bd', 'models/rsqws')): continue
            keep.append(rename(m.group(0)))
            for fm in re.finditer(r'^\s*(?:Model\s+\d+|Skin\s+\d+|SurfaceSkin\s+\d+\s+\d+)\s+"([^"]+)"', code, re.M | re.I):
                for cand in (path + '/' + fm.group(1), fm.group(1)):
                    if os.path.isfile(os.path.join(WOS, cand)): files.add(cand); break
                else: note('systems: %s: no file %s' % (f, fm.group(1)))
        wr(rename(f), '// from WoS Reloaded\'s %s (BD22 VR\'s, freed from Brutal Doom): its helper blocks only\n\n' % f + '\n'.join(keep))
    for rel in sorted(files): cp(os.path.join(WOS, rel), rel)
    for d in DIRS:
        if os.path.isdir(os.path.join(WOS, d)): shutil.copytree(os.path.join(WOS, d), os.path.join(tree, d), dirs_exist_ok=True)
    for f in os.listdir(os.path.join(WOS, 'sprites')):
        p = os.path.join(WOS, 'sprites', f)
        if os.path.isfile(p): cp(p, 'sprites/' + f)
    shutil.copytree(os.path.join(WOS, 'sprites/wosblank'), os.path.join(tree, 'sprites/rsvpblank'), dirs_exist_ok=True)
    # 3. sounds and the other lumps
    for f in SND_TAKE: wr(rename(f), rename(open(os.path.join(WOS, f), encoding='latin-1').read()))
    for f in ('SURFACES.rsq', 'ANIMDEFS.rsq'): cp(os.path.join(WOS, f), f)
    cv = open(os.path.join(WOS, 'CVARINFO.rsq'), encoding='latin-1').read()
    cv = re.sub(r'(?m)^user bool rsq_dual_\d+[^\n]*\n', '', cv)
    cv = re.sub(r'(?m)^user bool rsq_vox_\w+[^\n]*\n', '', cv)
    cv = cv.replace('rsqws_butt', 'rsvp_butt').replace('wosb_', 'rsvpb_')
    wr('CVARINFO.rsq', cv)
    wr('CVARINFO.rsvpbgn', rename(open(os.path.join(WOS, 'CVARINFO.wosbgn'), encoding='latin-1').read()))
    note('systems: %d scripts, %d model files from WoS Reloaded\'s tree' % (len(inc), len(files)))
    mi = open(os.path.join(WOS, 'MAPINFO.rsq'), encoding='latin-1').read()
    hs = re.findall(r'"(\w+)"', mi.split('AddEventHandlers', 1)[1])
    hs = [rename(h) for h in hs if not h.startswith('RSQWS_') and h not in ('RSQ_VoxPickups',)]
    return inc, hs

def alias_zs(guns):
    L = ['// GENERATED by tools/build.py: which BD22 gun each Vanilla+ gun stands for in BD22 VR\'s tables (tools/lib/systems.py).',
         'class RSQ_Alias abstract', '{', '\tclearscope static Name BD(Weapon w)', '\t{', '\t\tif (!w)', "\t\t\treturn 'None';", '\t\tName n = w.GetClassName();']
    for k in guns:
        if k in DONOR: L.append("\t\tif (n == '%s' || n == 'RSQ_Off_%s')\treturn '%s';" % (k, k, DONOR[k]))
    L += ["\t\treturn 'None';", '\t}', '', '\tclearscope static Name Exact(Weapon w)', '\t{', '\t\treturn BD(w);', '\t}', '}', '',
          '// the underbarrel\'s ammo at the start: rockets when the grenade is not there (WoS)',
          'class RSQ_Started : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE } }',
          'class RSQ_Start : EventHandler', '{', '\toverride void PlayerEntered(PlayerEvent e)', '\t{',
          '\t\tlet mo = players[e.PlayerNumber].mo;', "\t\tif (!mo || mo.CountInv('RSQ_Started') > 0)", '\t\t\treturn;',
          "\t\tmo.GiveInventory('RSQ_Started', 1);", '\t}', '}', '']
    return '\n'.join(L)
