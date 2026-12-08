"""Build Vanilla+ for QuestZDoom 17.3: RS_VR_Weapons' Vanilla and Vanilla+ sets, rebuilt for stock QZD.

    python3 tools/build.py          -> out/tree/ (the pack, unzipped)
    python3 tools/build.py --pk3    -> also out/VanillaPlus_<VERSION>.pk3

Inputs (env vars, defaults are this machine's checkouts):
    RSVP_RSW   RS_VR_Weapons checkout (models/vanilla/: the guns' meshes and skins)
    RSVP_BD    RSQ_BD_VR_Reloaded checkout (src/models/rsq/fbx: the FBX hand for the fists)

WHERE A GUN SITS IN YOUR HAND. RS_VR_Weapons' blocks are RS_ModelSwapper's QZD HUD blocks with every Scale times 0.34
(REMA's follow-hand frame: model units per map unit) and the mesh re-centred, its Offset putting it back. On QZD that
Offset does not scale with vr_weaponScale (1.02 by default) and the mesh does, so a re-centred gun drifts a few cm
from where it was drawn. So the build puts the offset INTO the mesh (md3shift: every vertex moved back by
Offset / Scale, in md3 units) and writes the block with Scale / 0.34 and no Offset. Checked on the rig 2026-12-07:
RS_VR_Weapons' Doom shotgun re-origined this way is vertex for vertex the base set's shotgun.md3 (max error 0.0),
and renders pixel for pixel like it.

DUMMY SPRITES. QZD's Weapon.TryPickup refuses a gun whose Ready frame has no sprite lump (weapons.zs:
ReadyState.ValidateSpriteFrame), so `give`, a pickup, anything: no gun. Every frame a gun's states use gets a 1x1
clear sprite (sprites/rsvp/), which the model is drawn over."""
import os, re, shutil, struct, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, 'lib'))
import md3shift, md3info, plus, systems, rsrrows
RSR_ROWS, RSR_MD, RSP_ROWS, RSB_ROWS = [], [], [], []	# the VR hand reload's rows and model blocks (tools/lib/rsrrows.py)
RSW = os.environ.get('RSVP_RSW', '/home/claude/rs_vr_weapons')
BD = os.environ.get('RSVP_BD', '/home/claude/repos/RSQ_BD_VR_Reloaded')
OUT = os.path.join(ROOT, 'out'); TREE = os.path.join(OUT, 'tree')
NAME, VERSION = 'VanillaPlus', '0.1'
REMA_UNITS = 0.34            # RS_VR_Weapons' follow-hand frame: its Scale = QZD's Scale x 0.34

# ------------------------------------------------------------------------------------------------ the guns' meshes
# class: (sprite, mesh folder under models/vanilla, mesh, skin, RS_VR_Weapons Scale, RS_VR_Weapons Offset, frames)
# Scale / Offset are RS_VR_Weapons' MODELDEF.txt blocks verbatim (the WM_Prop<gun> each Vanilla gun is drawn as).
# frames: (sprite frame letter, md3 frame) pairs; '*' = every letter the class's states use, on md3 frame 0.
GUNS = {
    'RSVP_Pistol':          ('RVPS', 'pistols', 'm4a3.md3', 'm4a3.png', (-0.2788, 0.2788, 0.2788), (0.0044, -9.555, -2.8679), 'AFIRE'),
    'RSVP_Shotgun':         ('RVSG', 'shotguns/Shotgun', 'shotgun.md3', 'WPN-GUNS-k1.png', (0.459, 0.459, 0.459), (0.0143, -14.1933, -1.3695), 'SGFIRE'),
    'RSVP_SuperShotgun':    ('RVSS', 'shotguns/SuperShotgun', 'ssg.md3', 'WPN-GUNS-k1.png', (0.459, 0.459, 0.459), (0.0, -12.357, -1.0183), 'SSGFIRE'),
    'RSVP_Chaingun':        ('RVCG', 'chainguns/ChaingunGH', 'chaingungh_wm.md3', 'Minigun.png', (-0.34, 0.34, 0.34), (0.0, -22.5148, -5.9364), '*'),
    'RSVP_RocketLauncher':  ('RVRL', 'launchers/RPG', 'rpg_wm.md3', 'rpg.png', (-0.34, 0.34, 0.34), (1.105, -4.8185, 3.0015), '*'),
    'RSVP_PlasmaRifle':     ('RVPL', 'plasma/PlasmaRifle', 'plasmarifle_wm.md3', 'PlasmaRifle.png', (-0.34, 0.34, 0.34), (0.1595, -20.6339, -0.4304), '*'),
    'RSVP_BFG9000':         ('RVBF', 'bfg/BFGHeavy', 'bfgheavy_wm.md3', 'bfg.png', (-0.34, 0.34, 0.34), (0.0265, -18.53, 0.3454), '*'),
    'RSVP_Chainsaw':        ('RVCS', 'chainsaws/Chainsaw', 'chainsaw_wm.md3', 'chainsaw.png', (0.459, 0.459, 0.459), (-0.8391, -15.3408, -5.2285), '*'),
}
# THE MESHES' OWN ANIMATIONS, in Doom's timing. Each list is the md3 frame per sprite frame letter A, B, C ... the
# states in zscript/rsvp/vanilla.zs walk them; measured with md3info (each part's centroid per frame), 2026-12-07:
#   m4a3.md3     0 rest; 1-5 the shot (slide back at 3, home at 5); 6-19 a magazine change (not in Vanilla)
#   shotgun.md3  0 rest; 1-11 the kick and back; 12-13 pump back, 14-25 forward with the shell thrown 12-22
#   ssg.md3      0 rest; 1-8 the kick; 9-12 open; 13-21 the spent shells out, new ones in; 22-25 shut
ANIM = {'AFIRE': [0, 1, 2, 3, 4, 5],
        'SGFIRE': [0, 1, 2, 4, 6, 8, 10, 11] + list(range(12, 26)),
        'SSGFIRE': list(range(0, 26))}
LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
# the fist: BD22 VR's FBX hand (Ermac's poses, MIT), frame 1 = closed
FIST = ('RSVP_Fist', 'RVFS', 'fbx_oh_free_R.md3', 'fbx_hand.png', 1)

REPORT = []
def note(*a): REPORT.append(' '.join(str(x) for x in a))
def wr(rel, txt):
    p = os.path.join(TREE, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w', encoding='latin-1').write(txt)
def cp(src, rel):
    p = os.path.join(TREE, rel); os.makedirs(os.path.dirname(p), exist_ok=True); shutil.copyfile(src, p)

CLEAR_PNG = None
def clear_png():
    """a 1x1 fully clear 8-bit RGBA PNG, written by hand (no PIL needed)"""
    import zlib
    def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 6, 0, 0, 0)) + \
        chunk(b'IDAT', zlib.compress(b'\x00\x00\x00\x00\x00')) + chunk(b'IEND', b'')

def state_frames(sprite):
    """every frame letter the pack's scripts show for this sprite"""
    fr = set()
    for dp, dn, fn in os.walk(os.path.join(ROOT, 'src/zscript')):
        for f in fn:
            t = re.sub(r'//[^\n]*', '', open(os.path.join(dp, f), encoding='latin-1').read())
            for m in re.finditer(r'^\s*"?%s"?\s+"?([A-Z\[\]\\]+)"?\s+-?\d' % sprite, t, re.M):
                fr |= set(m.group(1))
    return sorted(fr)

def main(want_pk3):
    if os.path.isdir(TREE): shutil.rmtree(TREE)
    os.makedirs(TREE)
    # 1. the hand-written scripts and lumps
    for dp, dn, fn in os.walk(os.path.join(ROOT, 'src')):
        for f in fn:
            p = os.path.join(dp, f); cp(p, os.path.relpath(p, os.path.join(ROOT, 'src')))
    # 2. the guns: meshes re-origined, model blocks, dummy sprites
    md, png = ['// GENERATED by tools/build.py: each gun\'s RS_VR_Weapons mesh, re-origined for QZD (see the build\'s header).', ''], clear_png()
    for cls, (spr, folder, mesh, skin, sc, off, frames) in GUNS.items():
        src = os.path.join(RSW, 'models/vanilla', folder)
        dst = 'models/rsvp/%s' % cls[5:].lower()
        q = (sc[0] / REMA_UNITS, sc[1] / REMA_UNITS, sc[2] / REMA_UNITS)
        # Offset (x across, y along the barrel, z up) in map units -> md3 (x along the barrel, y across, z up): the md3
        # moves back by Offset / that axis's Scale (signed: a mirrored gun's x Scale is negative, and acts across)
        shift = (-off[1] / sc[1], off[0] / sc[0], off[2] / sc[2])
        os.makedirs(os.path.join(TREE, dst), exist_ok=True)
        got = md3shift.shift(os.path.join(src, mesh), os.path.join(TREE, dst, mesh), *shift)
        cp(os.path.join(src, skin), os.path.join(dst, skin))
        used = state_frames(spr)
        if not used: raise SystemExit('%s: no states show sprite %s' % (cls, spr))
        if frames == '*': fi = [(f, 0) for f in used]
        else:
            seq = ANIM[frames]
            bad = [f for f in used if LETTERS.index(f) >= len(seq)]
            if bad: raise SystemExit('%s: frames %s past its animation (%d frames)' % (cls, ''.join(bad), len(seq)))
            fi = [(f, seq[LETTERS.index(f)]) for f in used]
        md += ['Model %s' % cls, '{', '\tPath "%s"' % dst, '\tModel 0 "%s"' % mesh, '\tSkin 0 "%s"' % skin,
               '\tScale %.4f %.4f %.4f' % q, '\tNoInterpolation' if frames == '*' else '']
        md += ['\tFrameIndex %s %s 0 %d' % (spr, f, n) for f, n in fi] + ['}', '']
        os.makedirs(os.path.join(TREE, 'sprites/rsvp'), exist_ok=True)
        for f in used: open(os.path.join(TREE, 'sprites/rsvp/%s%s0.png' % (spr, f)), 'wb').write(png)
        note('%-20s %s  scale %s  mesh moved %s md3 units  frames %s' % (cls, mesh, '%.3f %.3f %.3f' % q, '%.3f %.3f %.3f' % tuple(got), ''.join(used)))
    # the fist
    cls, spr, mesh, skin, frame = FIST
    used = state_frames(spr)
    for f in (mesh, skin): cp(os.path.join(BD, 'src/models/rsq/fbx', f), 'models/rsvp/fist/' + f)
    cp(os.path.join(BD, 'src/models/rsq/LICENSE_RustedLegacy_MIT.txt'), 'models/rsvp/fist/LICENSE_RustedLegacy_MIT.txt')
    md += ['Model %s' % cls, '{', '\tPath "models/rsvp/fist"', '\tModel 0 "%s"' % mesh, '\tSkin 0 "%s"' % skin,
           '\tScale 1.0 1.0 1.0', '\tOffset 0.0 -24.0 -10.0', '\tNoInterpolation'] + ['\tFrameIndex %s %s 0 %d' % (spr, f, frame) for f in used] + ['}', '']
    for f in used: open(os.path.join(TREE, 'sprites/rsvp/%s%s0.png' % (spr, f)), 'wb').write(png)
    note('%-20s FBX hand, closed (frame %d), frames %s' % (cls, frame, ''.join(used)))
    wr('MODELDEF.rsvp', '\n'.join(l for l in md if l != '') + '\n')
    plus_guns(png)
    sounds()
    wire(png)
    shutil.copyfile(os.path.join(ROOT, 'README.md'), os.path.join(TREE, 'README.md'))
    # 3. report and pk3
    open(os.path.join(OUT, 'BUILD_REPORT.txt'), 'w').write('\n'.join(REPORT) + '\n')
    print('\n'.join(REPORT))
    if want_pk3:
        pk = os.path.join(OUT, '%s_%s.pk3' % (NAME, VERSION))
        if os.path.exists(pk): os.remove(pk)
        with zipfile.ZipFile(pk, 'w', zipfile.ZIP_DEFLATED) as z:
            for dp, dn, fn in os.walk(TREE):
                for f in sorted(fn):
                    p = os.path.join(dp, f); z.write(p, os.path.relpath(p, TREE), compress_type=zipfile.ZIP_LZMA if f.lower().endswith('.md3') else zipfile.ZIP_DEFLATED)
        print('pk3:', pk, os.path.getsize(pk), 'bytes')

# ------------------------------------------------------------------------------------------------ Vanilla+
def rs_props():
    """RS_VR_Weapons' WM_Prop<name> blocks: mesh, skin, Scale, Offset (+ ZOffset), frame"""
    out = {}
    for f in ('MODELDEF.txt', 'plus/MODELDEF.txt'):
        t = re.sub(r'//[^\n]*', '', open(os.path.join(RSW, f), encoding='utf-8').read())
        for m in re.finditer(r'Model\s+WM_Prop(\w+)\s*\{(.*?)\}', t, re.S):
            b = m.group(2)
            d = dict(path=re.search(r'Path\s+"([^"]+)"', b).group(1), model=re.search(r'Model\s+0\s+"([^"]+)"', b).group(1),
                     skin=re.search(r'\bSkin\s+0\s+"([^"]+)"', b).group(1),
                     scale=[float(x) for x in re.search(r'Scale\s+(\S+)\s+(\S+)\s+(\S+)', b).groups()],
                     frame=int(re.search(r'FrameIndex\s+\S+\s+\S+\s+\d+\s+(\d+)', b).group(1)))
            o = re.search(r'\bOffset\s+(\S+)\s+(\S+)\s+(\S+)', b); d['offset'] = [float(x) for x in o.groups()] if o else [0.0, 0.0, 0.0]
            z = re.search(r'\bZOffset\s+(\S+)', b)
            if z: d['offset'][2] += float(z.group(1))
            out[m.group(1)] = d
    return out

MAGPART = ('magazine', 'mag', 'cell', 'lipas', 'canister', 'drum', 'm4a3_magazine', 'mag.001', 'magazine.wheel', 'bullet_set')
def plus_guns(png):
    P = rs_props()
    md = ['// GENERATED by tools/build.py: Vanilla+\'s guns, each RS_VR_Weapons mesh re-origined for QZD (the header).',
          '// RVGN A ready, B firing, C reloading (its magazine / cell / canister hidden); RVGP A the gun on the floor (Rotating).', '']
    zs = ['// GENERATED by tools/build.py from tools/lib/plus.py: Vanilla+\'s guns, each only its numbers (zscript/rsvp/gun.zs).', '']
    done_mesh = {}
    for cls, g in plus.G.items():
        d = P[g['prop']]
        src = os.path.join(RSW, d['path'], d['model'])
        sc, off = d['scale'], d['offset']
        q = tuple(x / REMA_UNITS for x in sc)
        shift = (-off[1] / sc[1], off[0] / sc[0], off[2] / sc[2])
        key = (src, tuple(round(x, 4) for x in shift))
        if key not in done_mesh:
            dst = 'models/rsvp/plus/%s' % g['prop'].lower()
            os.makedirs(os.path.join(TREE, dst), exist_ok=True)
            md3shift.shift(src, os.path.join(TREE, dst, d['model']), *shift)
            open(os.path.join(TREE, dst, 'rsvp_clear.png'), 'wb').write(png)
            done_mesh[key] = dst
        dst = done_mesh[key]
        cp(os.path.join(RSW, d['path'], d['skin']), os.path.join(dst, d['skin']))
        names = [n.lower() for n, fr in md3info.surfaces(src)]
        mag = [k for k, n in enumerate(names) if n in MAGPART]
        R = None
        if g['prop'] in rsrrows.SPEC and g['kind'] in ('mag', 'cell') and g['cap'] > 0:	# the VR hand reload (tools/lib/rsrrows.py)
            R = rsrrows.make(RSW, FBXFIT, cls, g, d, TREE, dst, q, shift, rsrrows.LETTERS[len(RSR_ROWS)])
            RSR_ROWS.append((cls, 20 + len(RSR_ROWS), R['row'])); RSR_MD.append(R['md']); note('hand reload ' + R['note'])
            mag = R['hide_mag']
        head = ['Model %s' % cls, '{', '\tPath "%s"' % dst, '\tModel 0 "%s"' % d['model']]
        ext = ['\tModel 1 "%s"' % R['extra'][0], '\tSkin 1 "%s"' % R['extra'][1]] if R and R['extra'] else []
        exf = lambda f: ['\tFrameIndex RVGN %s 1 0' % f] if ext else []
        md += head + ['\tSkin 0 "%s"' % d['skin']] + ext + ['\tScale %.4f %.4f %.4f' % q, '\tNoInterpolation',
                      '\tFrameIndex RVGN A 0 %d' % d['frame'], '\tFrameIndex RVGN B 0 %d' % d['frame']] + exf('A') + exf('B') + \
              ([] if mag else ['\tFrameIndex RVGN C 0 %d' % d['frame']]) + ['}', '']
        def without(hide, frames):	# every surface skinned: QZD reads SurfaceSkin only with no Skin
            return head + ['\tSurfaceSkin 0 %d "%s"' % (k, 'rsvp_clear.png' if k in hide else d['skin']) for k in range(len(names))] + \
                   ['\tScale %.4f %.4f %.4f' % q, '\tNoInterpolation'] + ['\tFrameIndex %s 0 %d' % (f, d['frame']) for f in frames] + ['}', '']
        if mag:	# reloading: the magazine out of the gun
            md += without(mag, ['RVGN C'] + (['RVNM A'] if R else []))
        elif R:	# its magazine is its own mesh (Model 1 above): the gun alone
            md += head + ['\tSkin 0 "%s"' % d['skin'], '\tScale %.4f %.4f %.4f' % q, '\tNoInterpolation', '\tFrameIndex RVNM A 0 %d' % d['frame'], '}', '']
        if g['prop'] in rsrrows.PUMP and g['kind'] == 'shell':	# shells and the pump by hand (rsr_pump.zs)
            P2 = rsrrows.make_pump(RSW, FBXFIT, cls, g, d, TREE, dst, q, shift, rsrrows.LETTERS[len(RSP_ROWS)])
            RSP_ROWS.append((cls, 3 + len(RSP_ROWS), P2['row'])); RSR_MD.append(P2['md']); note('hand reload ' + P2['note'])
            md += without(P2['hide'], ['RVNP A'])
        if g['prop'] in rsrrows.BREAK and g['kind'] in ('break', 'cylinder'):	# open, load, shut by hand (rsr_break.zs)
            B2 = rsrrows.make_break(RSW, FBXFIT, cls, g, d, TREE, dst, q, shift, rsrrows.LETTERS[len(RSB_ROWS)])
            RSB_ROWS.append((cls, 12 + len(RSB_ROWS), B2['row'])); RSR_MD.append(B2['md']); note('hand reload ' + B2['note'])
            md += without(B2['hide'], ['RVNB A'])
        if R and R['hide_handle']:	# the handle / slide / bolt on its own layer (B), and with the magazine out too (C)
            md += without(R['hide_handle'], ['RVNM B']) + without(R['hide_handle'] + mag, ['RVNM C'])
        w = 0.347 * abs(q[1])	# on the floor at its in-hand size (RS: a HUD Scale x 0.347 is the same size in the world)
        md += head + ['\tSkin 0 "%s"' % d['skin'], '\tScale %.4f %.4f %.4f' % (w * (1 if q[0] > 0 else -1), w, w), '\tZOffset 6',
                      '\tRotating', '\tRotation-Speed 0.6', '\tFrameIndex RVGP A 0 %d' % d['frame'], '}', '']
        # the class
        mg = '%sMag' % cls
        if g['cap'] > 0:
            zs += ['class %s : Ammo' % mg, '{', '\tDefault', '\t{', '\t\tInventory.Amount 0;', '\t\tInventory.MaxAmount %d;' % g['cap'],
                   '\t\tAmmo.BackpackAmount 0;', '\t\tAmmo.BackpackMaxAmount %d;' % g['cap'], '\t\t+INVENTORY.IGNORESKILL', '\t\tInventory.Icon "TNT1A0";', '\t}', '}', '']
        L = ['\t\tTag "%s";' % g['tag'], '\t\tInventory.PickupMessage "You got the %s!";' % g['tag'], '\t\tWeapon.SlotNumber %d;' % g['slot'],
             '\t\tWeapon.SelectionOrder %d;' % g['sel']]
        if g['ammo']: L.append('\t\tWeapon.AmmoType1 "%s";' % g['ammo'])
        if g['cap'] > 0: L.append('\t\tWeapon.AmmoType2 "%s";' % mg)
        if g['ammo'] == 'Clip' and g['slot'] == 2: L.append('\t\t+WEAPON.WIMPY_WEAPON')
        if g['saw']: L += ['\t\tWeapon.ReadySound "weapons/sawidle";', '\t\tWeapon.UpSound "weapons/sawup";', '\t\t+WEAPON.MELEEWEAPON']
        def prop(n, v): L.append('\t\tRSVP_Gun.%s %s;' % (n, v))
        if g['pellets'] > 1: prop('Pellets', g['pellets'])
        if g['spread'] != (0, 0): prop('Spread', '%s, %s' % g['spread'])
        if g['dmg'] != (0, 0): prop('Damage', '%d, %d' % g['dmg'])
        if g['tics']: prop('FireTics', g['tics'])
        if g['auto']: prop('FullAuto', 'true')
        if g['acc']: prop('FirstAccurate', g['acc'])
        if g['rps']: prop('RoundsPerShot', g['rps'])
        if g['cpp']: prop('ChambersPerPull', g['cpp'])
        if g['shot']: prop('ShotClass', '"%s"' % g['shot'])
        if g['rail']: prop('ShotRail', 'true'); prop('RailColor', '"%s"' % g['rail_color'])
        if g['charge']: prop('ChargeTics', g['charge']); prop('ChargeSound', '"%s"' % g['charge_snd'])
        if g['release']: prop('ReleaseTics', g['release'])
        if g['spin']: prop('SpinUpTics', g['spin'])
        if g['saw']: prop('ShotSaw', 'true'); prop('SawSounds', '"%s", "%s"' % g['saw_snd'])
        if g['fire']: prop('FireSound', '"%s"' % g['fire'])
        if g['alt']: prop('AltMode', '"%s"' % g['alt'])
        prop('AltCount', g['alt_n']); prop('AltTics', g['alt_t'])
        if g['alt_class']: prop('AltClass', '"%s"' % g['alt_class'])
        prop('ReloadKind', '"%s"' % g['kind']); prop('ReloadTics', g['rt'])
        prop('ReloadSounds', '"%s", "%s", "%s"' % g['snd'])
        prop('Chambered', 'true' if g['chambered'] else 'false'); prop('Racks', 'true' if g['racks'] else 'false')
        zs += ['class %s : RSVP_Gun' % cls, '{', '\tDefault', '\t{'] + L + ['\t}', '}', '']
        note('%-22s %-18s slot %d  %s  mag %s  alt %s' % (cls, g['tag'], g['slot'], d['model'], g['cap'] or '-', g['alt'] or '-'))
    # the Vanilla+ player: Doom's start, the set's slots (RS loadout_plus.zs order)
    slots = {}
    for cls, g in plus.G.items(): slots.setdefault(g['slot'], []).append(cls)
    slots.setdefault(1, []).insert(0, 'RSVP_Fist')
    zs += ['class RSVP_PlayerPlus : RSVP_PlayerVanilla', '{', '\tDefault', '\t{', '\t\tPlayer.DisplayName "Vanilla+";', '\t\tRSVP_PlayerVanilla.WeaponSet 1;'] + \
          ['\t\tPlayer.StartItem "%s";' % c for c in plus.START] + ['\t\tPlayer.StartItem "Clip", 50;'] + \
          ['\t\tPlayer.WeaponSlot %d, %s;' % (k, ', '.join('"%s"' % c for c in v)) for k, v in sorted(slots.items())] + ['\t}', '}', '']
    zs += ['// each Vanilla+ gun\'s look on the floor (RS TEXTURES.vp_pickups, or Doom\'s nearest pickup sprite)', 'class RSVP_PlusLook abstract', '{',
           '\tstatic String Sprite(Name n)', '\t{'] + ["\t\tif (n == '%s') return \"%s\";" % (c, s_) for c, s_ in plus.LOOK.items()] + ['\t\treturn "";', '\t}', '}', '']
    wr('zscript/rsvp/plusguns.gen.zs', '\n'.join(zs))
    wr('MODELDEF.rsvpplus', '\n'.join(md))
    os.makedirs(os.path.join(TREE, 'sprites/rsvp'), exist_ok=True)
    for f in ('RVGNA0', 'RVGNB0', 'RVGNC0', 'RVGPA0', 'RVGLA0'):
        open(os.path.join(TREE, 'sprites/rsvp/%s.png' % f), 'wb').write(png)
    # the underbarrel's grenade: RS_VR_Weapons' own (WM_LauncherGrenade's nade.md3)
    for f in ('nade.md3', 'nade.png'): cp(os.path.join(RSW, 'models/vanilla/grenades', f), 'models/rsvp/grenade/' + f)
    wr('MODELDEF.rsvpplus', open(os.path.join(TREE, 'MODELDEF.rsvpplus')).read() +
       'Model RSVP_LauncherGrenade\n{\n\tPath "models/rsvp/grenade"\n\tModel 0 "nade.md3"\n\tSkin 0 "nade.png"\n\tScale 0.3 0.3 0.3\n\tOffset -2.6 0 0.5\n\tUSEACTORPITCH\n\tFrameIndex RVGL A 0 0\n}\n')
    # Doom's pickups name their Vanilla+ guns (pickups.zs)
    pk = open(os.path.join(TREE, 'zscript/rsvp/pickups.zs'), encoding='latin-1').read()
    for pcls, guns in plus.PLUS_PICKUPS.items():
        pk, n = re.subn(r'(class %s : RSVP_PairPickup\n\{\n\tDefault\n\t\{\n)' % pcls, r'\1\t\tRSVP_PairPickup.PlusGuns "%s";\n' % ', '.join(guns), pk)
        if n != 1: raise SystemExit('pickup %s: %d' % (pcls, n))
    wr('zscript/rsvp/pickups.zs', pk)
    # RS_VR_Weapons' Vanilla+ floor sprites (TEXTURES.vp_pickups, graphics/vp_pickups)
    cp(os.path.join(RSW, 'TEXTURES.vp_pickups'), 'TEXTURES.vp_pickups')
    for f in os.listdir(os.path.join(RSW, 'graphics/vp_pickups')): cp(os.path.join(RSW, 'graphics/vp_pickups', f), 'graphics/vp_pickups/' + f)

def sounds():
    """RS_VR_Weapons' SNDINFO and sounds, its wm/ names as rsvp/ (the RS prefix)"""
    t = open(os.path.join(RSW, 'SNDINFO.txt'), encoding='utf-8').read()
    t = re.sub(r'\bwm/', 'rsvp/', t)
    shutil.copytree(os.path.join(RSW, 'sounds'), os.path.join(TREE, 'sounds'), dirs_exist_ok=True)	# its paths and its bare lump names alike
    t += ('\n// tools/build.py: this pack\'s own names on Doom 2\'s lumps\nrsvp/dry\tdsswtchn\nrsvp/flame/fire\tdsflamst\n'
          'rsvp/machinegun/fire\tdspistol\n')
    if 'rsvp/machinegun/fire' in t.split('// tools/build.py')[0]: t = t.replace('rsvp/machinegun/fire\tdspistol\n', '')
    wr('SNDINFO.rsvp', t)

# ------------------------------------------------------------------------------------------------ BD22 VR's systems (tools/lib/systems.py)
FBXFIT = os.environ.get('RSVP_FBXFIT', os.path.join(BD, 'tools/handfit/fbx_fitter'))
def muzzles():
    """each gun's drawn muzzle, (F, L, U) cm in its controller's frame, through QZD's own HUD chain (BD22 VR's gunplace):
    RS_VR_Weapons' Model Card muzzle where it has one, else the centre of the mesh's front-most face"""
    import numpy as np
    sys.path.insert(0, FBXFIT)
    import gunplace, gunview
    cards = {}
    for f in sorted(os.listdir(RSW)):
        if not f.startswith('WMCARD.'): continue
        cur = None
        for line in open(os.path.join(RSW, f), encoding='utf-8', errors='replace'):
            l = line.split('#')[0]
            m = re.match(r'^weapon "WM_(\w+)"', l)
            if m: cur = m.group(1)
            m = re.match(r'^\s+muzzle\s*=\s*([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)', l)
            if m and cur: cards[cur] = tuple(float(x) for x in m.groups())
    P = rs_props(); out = {}
    def one(prop, src_path, frame, sc, off):
        q = [x / REMA_UNITS for x in sc]
        shift = np.array((-off[1] / sc[1], off[0] / sc[0], off[2] / sc[2]))
        key = {'PumpDoom': 'PumpDoom', 'PumpM37': 'PumpM37'}.get(prop, prop)
        if key in cards: v = np.array(cards[key])
        else:
            V = np.array(md3info.verts(src_path, frame)); xm = V[:, 0].max()
            v = V[V[:, 0] > xm - 1.0].mean(0)
        return gunview.to_fl(gunplace.to_local_ao((v + shift)[None, :], dict(scale=q, off=[0, 0, 0], ao=(0, 0, 0))))[0]
    for cls, g in plus.G.items():
        d = P[g['prop']]
        out[cls] = one(g['prop'], os.path.join(RSW, d['path'], d['model']), d['frame'], d['scale'], d['offset'])
    for cls, (spr, folder, mesh, skin, sc, off, frames) in GUNS.items():
        prop = {'RSVP_Pistol': 'M4A3', 'RSVP_Shotgun': 'PumpDoom', 'RSVP_SuperShotgun': 'SSG', 'RSVP_Chaingun': 'Chaingun', 'RSVP_RocketLauncher': 'RocketLauncher',
                'RSVP_PlasmaRifle': 'PlasmaRifle', 'RSVP_BFG9000': 'BFG', 'RSVP_Chainsaw': 'Chainsaw'}[cls]
        out[cls] = one(prop, os.path.join(RSW, 'models/vanilla', folder, mesh), 0, list(sc), list(off))
    return out

def wire(png):
    inc, handlers = systems.take(TREE, note)
    # the VR hand reload: Vanilla+'s rows after BD22 VR's in its table, and its parts' model blocks (tools/lib/rsrrows.py)
    gp = os.path.join(TREE, 'zscript/rsr/rsr_guns.bd.zs')
    gt = rsrrows.inject(open(gp, encoding='latin-1').read(), RSR_ROWS)
    open(gp, 'w', encoding='latin-1').write(gt)
    # the RPG's drum goes in across the gun, as BD22 VR's rocket launcher (row 9): its wider capture and wrist (rsr_assist.zs)
    ap = os.path.join(TREE, 'zscript/rsr/rsr_assist.zs'); at = open(ap, encoding='latin-1').read()
    rpg = [k for c, k, r in RSR_ROWS if c == 'RSVP_RPG']
    for a, b in (('\t\tcase 9:\tb = 12.0; break;', '\t\tcase 9:\n\t\tcase %d:\tb = 12.0; break;\t// Vanilla+ RPG' % rpg[0]),
                 ('\t\tcase 9:\tb = 70.0; break;', '\t\tcase 9:\n\t\tcase %d:\tb = 70.0; break;\t// Vanilla+ RPG' % rpg[0])):
        if at.count(a) != 1: raise SystemExit('rsr_assist: %r' % a)
        at = at.replace(a, b)
    open(ap, 'w', encoding='latin-1').write(at)
    for rel, rows, kinds, pc, sc, fr in (('zscript/rsr/rsr_pump_guns.zs', RSP_ROWS, rsrrows.RSP_KIND, (), 'RSP_Sprites', 'ABC'),
                                         ('zscript/rsr/rsb_guns.zs', RSB_ROWS, rsrrows.RSB_KIND, rsrrows.RSB_PER_CH, 'RSB_Sprites', 'ABCDEFGHIJ')):
        gp = os.path.join(TREE, rel)
        gt = rsrrows.inject_table(open(gp, encoding='latin-1').read(), rel, kinds, rows, pc, sc, fr)
        open(gp, 'w', encoding='latin-1').write(gt)
    wr('MODELDEF.rsvprsr', '// GENERATED by tools/build.py (tools/lib/rsrrows.py): the VR hand reload\'s parts of each Vanilla+ gun\n\n' + '\n'.join(RSR_MD))
    note('hand reload: %d guns, rows %d-%d' % (len(RSR_ROWS), RSR_ROWS[0][1], RSR_ROWS[-1][1]))
    guns = list(plus.G) + list(GUNS) + ['RSVP_Fist']
    wr('zscript/rsq/alias.zs', systems.alias_zs(guns))
    # dual wield: an off-hand version of every Vanilla+ gun (BD22 VR's rule: owning the gun is owning both), its own magazine
    D = [(c, ('%sMag' % c) if g['cap'] > 0 else None, g['cap'], g['tag'], g['slot'] in (2, 4, 6) or c in ('RSVP_M16', 'RSVP_Rifle')) for c, g in plus.G.items() if not g['saw']]
    # Vanilla's guns too (Doom's, sharing Doom's ammo: no magazine of their own); the pistol on by default, as BD22 VR's
    D += [('RSVP_Pistol', None, 0, 'Pistol (Vanilla)', True), ('RSVP_Shotgun', None, 0, 'Shotgun (Vanilla)', False),
          ('RSVP_SuperShotgun', None, 0, 'Super Shotgun (Vanilla)', False), ('RSVP_Chaingun', None, 0, 'Chaingun (Vanilla)', False),
          ('RSVP_RocketLauncher', None, 0, 'Rocket Launcher (Vanilla)', False), ('RSVP_PlasmaRifle', None, 0, 'Plasma Rifle (Vanilla)', False),
          ('RSVP_BFG9000', None, 0, 'BFG 9000 (Vanilla)', False)]
    L = ['// GENERATED by tools/build.py: the off-hand version of each Vanilla+ gun (zscript/rsq/dual.zs): its own magazine, the off trigger.', '']
    for c, mag, cap, nice, on in D:
        if mag:
            L += ['class %sOff : Ammo' % mag, '{', '\tDefault', '\t{', '\t\tInventory.Amount 0;', '\t\tInventory.MaxAmount %d;' % cap,
                  '\t\tAmmo.BackpackAmount 0;', '\t\tAmmo.BackpackMaxAmount %d;' % cap, '\t\t+INVENTORY.IGNORESKILL', '\t\tInventory.Icon "TNT1A0";', '\t}', '}', '']
        L += ['class RSQ_Off_%s : %s' % (c, c), '{', '\tDefault', '\t{', '\t\tTag "Off-hand %s";' % nice, '\t\tWeapon.SelectionOrder 99999;'] + \
             (['\t\tWeapon.AmmoType2 "%sOff";' % mag] if mag else []) + ['\t\t+WEAPON.OFFHANDWEAPON', '\t\t-WEAPON.NOHANDSWITCH', '\t\t+WEAPON.CHEATNOTWEAPON', '\t}', '}', '']
    wr('zscript/rsvp/dual.gen.zs', '\n'.join(L))
    arr = lambda vals: '{ ' + ', '.join(vals) + ' }'
    T = ['// GENERATED by tools/build.py: Vanilla+\'s dual wield table (BD22 VR\'s RSQ_DualTable)', 'class RSQ_DualTable play', '{',
         '\tconst COUNT = %d;' % len(D), '\tconst AXE = 99;',
         '\tclearscope static Name Gun(int i)\n\t{\n\t\tstatic const Name v[] = %s;\n\t\treturn v[i];\n\t}' % arr("'%s'" % d[0] for d in D),
         '\tclearscope static Name Copy(int i)\n\t{\n\t\tstatic const Name v[] = %s;\n\t\treturn v[i];\n\t}' % arr("'RSQ_Off_%s'" % d[0] for d in D),
         '\tstatic Name Mag(int i)\n\t{\n\t\tstatic const Name v[] = %s;\n\t\treturn v[i];\n\t}' % arr(("'%sOff'" % d[1]) if d[1] else "'None'" for d in D),
         '\tstatic int MagMax(int i)\n\t{\n\t\tstatic const int v[] = %s;\n\t\treturn v[i];\n\t}' % arr(str(d[2]) for d in D),
         '\tstatic Name CVarName(int i)\n\t{\n\t\tstatic const Name v[] = %s;\n\t\treturn v[i];\n\t}' % arr("'rsq_dual_%d'" % k for k in range(len(D))),
         '\tstatic String Nice(int i)\n\t{\n\t\tstatic const String v[] = %s;\n\t\treturn v[i];\n\t}' % arr('"%s"' % d[3] for d in D),
         '\tstatic int PickupGun(Name n)\n\t{\n' + ''.join("\t\tif (n == '%s') return %d;\n" % (d[0], k) for k, d in enumerate(D)) + '\t\treturn -1;\n\t}', '}', '',
         'class RSQ_DualKey : EventHandler', '{', '\toverride void NetworkProcess(ConsoleEvent e)', '\t{',
         '\t\tif (!(e.Name ~== "rsq_dual") || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player] || !players[e.Player].mo)', '\t\t\treturn;',
         '\t\tRSQ_Dual.Toggle(players[e.Player].mo);', '\t}', '}', '']
    wr('zscript/rsq/dualtable.zs', '\n'.join(T))
    # the off-hand versions are drawn as the gun is (QZD draws an off-hand weapon on the off controller)
    md = open(os.path.join(TREE, 'MODELDEF.rsvpplus'), encoding='latin-1').read() + open(os.path.join(TREE, 'MODELDEF.rsvp'), encoding='latin-1').read()
    off = []
    for m in re.finditer(r'Model (RSVP_\w+)\n\{(.*?)\n\}\n', md, re.S):
        if m.group(1) in [d[0] for d in D] and 'RVGP' not in m.group(2):
            off.append('Model RSQ_Off_%s\n{%s\n}\n' % (m.group(1), m.group(2)))
    wr('MODELDEF.rsvpoff', '// GENERATED by tools/build.py: the off-hand versions, drawn as their guns\n\n' + '\n'.join(off))
    # muzzles (True Bullets start there; the muzzle flash)
    M = muzzles()
    mz = ['// GENERATED by tools/build.py: each gun\'s drawn muzzle, (F, L, U) cm in its controller\'s frame (rsq/muzzle.zs Muzzle)', 'class RSVP_Muzzle abstract', '{',
          '\tstatic Vector3 Of(Weapon w)', '\t{', '\t\tName n = w.GetClassName();', "\t\tString s = n;", "\t\tif (s.Left(8) == \"RSQ_Off_\") n = s.Mid(8);"]
    mz += ["\t\tif (n == '%s')\treturn (%.2f, %.2f, %.2f);" % ((c,) + tuple(v)) for c, v in sorted(M.items())]
    mz += ['\t\treturn (0, 0, 0);', '\t}', '}', '']
    note('muzzles: %d guns (Model Card muzzles through QZD\'s HUD chain)' % len(M))
    wr('zscript/rsvp/compat.gen.zs', '\n'.join(mz) + COMPAT)
    # every sprite a model definition keys is named once (else MODELDEF says Unknown sprite), and has an image
    need = set()
    for f in os.listdir(TREE):
        if f.upper().startswith('MODELDEF'):
            for m in re.finditer(r'(?im)^\s*FrameIndex\s+"?(\S{4})"?\s+"?(\S)"?\s', open(os.path.join(TREE, f), encoding='latin-1').read()):
                need.add((m.group(1).upper(), m.group(2).upper()))
    have = set()
    for r, d, fs in os.walk(os.path.join(TREE, 'sprites')):
        for f in fs:
            b0 = os.path.splitext(f)[0].upper()
            if len(b0) >= 6: have.add((b0[:4], b0[4]))
            if len(b0) >= 8: have.add((b0[:4], b0[6]))
    made = 0
    for sp, fr in sorted(need):
        if (sp, fr) in have or not re.match(r'^[A-Z0-9_]{4}$', sp) or not fr.isalpha(): continue
        p = os.path.join(TREE, 'sprites/rsvpblank', '%s%s0.png' % (sp, fr)); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(png); made += 1
    wr('zscript/rsvp/sprites.gen.zs', '// GENERATED by tools/build.py: every sprite the model definitions key, named once\nclass RSVP_ModelSprites : Actor\n{\n\tStates\n\t{\n\tSpawn:\n\t\tTNT1 A 0;\n'
       + ''.join('\t\t"%s" A 0;\n' % s_ for s_ in sorted({x[0] for x in need})) + '\t\tStop;\n\t}\n}\n')
    note('model-only frames given a transparent image: %d' % made)
    # lumps
    D_on = ['user bool rsq_dual_%d = %s;\t// dual %s' % (k, 'true' if d[4] else 'false', d[3]) for k, d in enumerate(D)]
    wr('CVARINFO.rsq', open(os.path.join(TREE, 'CVARINFO.rsq'), encoding='latin-1').read() + '\n// Vanilla+ dual wield, per gun (RSQ_DualOptions)\n' + '\n'.join(D_on) + '\n')
    wr('KEYCONF.rsvp', 'addkeysection "Vanilla+" rsvpkeys\naddmenukey "Dual Wield" rsq_dualkey\nalias rsq_dualkey "netevent rsq_dual"\n'
       'alias rsvpb_gn_quickthrow "netevent rsvpb_gn_quick"\naddmenukey "Quick Grenade" rsvpb_gn_quickthrow\n')
    wr('MENUDEF.rsvp', MENU.replace('%DUAL%', '\n'.join('\tOption "%s", "rsq_dual_%d", "OnOff"' % (d[3], k) for k, d in enumerate(D))).replace('%VERSION%', VERSION))
    # MAPINFO: the classes, and every handler (WoS's order, RSQ_Switch last; ours ahead of it)
    hs = [h for h in handlers if h != 'RSQ_Switch'] + ['RSVP_Handler', 'RSQ_Switch']
    wr('MAPINFO.rsvp', 'gameinfo\n{\n\tPlayerClasses = "RSVP_PlayerVanilla", "RSVP_PlayerPlus"\n\tAddEventHandlers = %s\n}\n' % ', '.join('"%s"' % h for h in hs))
    own = sorted(os.path.relpath(os.path.join(r, f), TREE) for r, d, fs in os.walk(os.path.join(TREE, 'zscript/rsvp')) for f in fs)
    first = ['zscript/rsvp/vanilla.zs', 'zscript/rsvp/gun.zs', 'zscript/rsvp/projectiles.zs', 'zscript/rsvp/plusguns.gen.zs', 'zscript/rsvp/dual.gen.zs',
             'zscript/rsvp/compat.gen.zs', 'zscript/rsvp/pickups.zs', 'zscript/rsvp/players.zs', 'zscript/rsvp/handler.zs', 'zscript/rsvp/sprites.gen.zs']
    rest = [f for f in own if f not in first]
    wr('ZSCRIPT.zs', 'version "4.14"\n// %s %s: RS_VR_Weapons\' Vanilla and Vanilla+ for QuestZDoom 17.3, on BD22 VR\'s systems\n' % (NAME, VERSION)
       + ''.join('#include "%s"\n' % i for i in first + rest + ['zscript/rsq/alias.zs', 'zscript/rsq/dualtable.zs'] + inc))

COMPAT = r"""
// what BD22 VR's melee and reload tables name from a weapon set (WoS's, under this pack's names)
class RSVP_OGSnd abstract
{
	clearscope static String Get(int i, int k) { return "-"; }	// no set-specific reload sounds: each row's own
}

// the butt strike (rsvr/melee.zs: both hands on a long gun, the stock driven forward; WoS's kick numbers)
class RSVP_ButtStrike : Actor
{
	const COOL = 18;
	Default
	{
		Projectile;
		Radius 8;
		Height 8;
		Speed 16;
		DamageFunction (2 * random(5, 15));
		DamageType "Melee";
		+NOGRAVITY
		+BLOODSPLATTER
		+NOEXTREMEDEATH
		RenderStyle "None";
		Obituary "%o was clubbed by %k's gun stock.";
	}
	States
	{
	Spawn:
		TNT1 A 2;
		Stop;
	XDeath:
		TNT1 A 0 A_StartSound("*fist", CHAN_AUTO);
		Stop;
	Death:
		TNT1 A 0;
		Stop;
	}
}
class RSVP_ButtStrikeBerserk : RSVP_ButtStrike { Default { DamageFunction (20 * random(5, 15)); } }

// one contact cut of a running saw's bar (rsvr/melee.zs SAW): Doom's saw damage where the bar meets the body
class RSVP_SawCut : Actor
{
	Default
	{
		Projectile;
		Radius 2;
		Height 2;
		Speed 4;
		DamageFunction (2 * random(1, 10));
		+BLOODSPLATTER
		RenderStyle "None";
		Obituary "%o was cut down by %k's chainsaw.";
	}
	States
	{
	Spawn:
		TNT1 A 2;
		Stop;
	XDeath:
		TNT1 A 0 A_StartSound("weapons/sawhit", CHAN_AUTO);
		Stop;
	Death:
		TNT1 A 0 A_SpawnItemEx("BulletPuff");
		Stop;
	}
}
class RSVP_SawCutRev : RSVP_SawCut { Default { DamageFunction (4 * random(1, 10)); } }
"""

CVARS = """// Vanilla+ (tools/build.py)
user int rsvp_butt = 1;			// Butt Strike: both hands on a long gun, drive the stock forward (rsvr/melee.zs)
"""

MENU = """// Vanilla+ options: BD22 VR Reloaded's layout (VR_WEAPONSET_LESSONS.md: copy BD22, don't invent)
AddOptionMenu "OptionsMenu"
{
	Submenu "Vanilla+", "RSQ_Options"
}
OptionValue "RSQ_ReloadGesture"
{
	0, "Point Down, Shoot"
	1, "Flick Down"
}
OptionValue "RSR_GrabWith"
{
	0, "Trigger"
	1, "Grip"
	2, "Use Key"
}
OptionValue "RSR_Pouch"
{
	0, "Anywhere"
	1, "Low"
	2, "Rig Pouch"
}
OptionValue "RSR_ShellCredit"
{
	1, "1"
	2, "2"
	3, "3"
	4, "4"
}
OptionValue "RSQ_Ballistics"
{
	0, "Stock"
	1, "Low"
	2, "Max"
}
OptionValue "RSQ_HudAmmo"
{
	0, "Both"
	1, "Reserve"
}
OptionValue "RSQ_HandTone"
{
	0, "As Drawn"
	1, "Porcelain"
	2, "Fair"
	3, "Light"
	4, "Olive"
	5, "Tan"
	6, "Medium Brown"
	7, "Brown"
	8, "Dark Brown"
	9, "Deep Brown"
	10, "Ebony"
	11, "Undead Grey"
	12, "Green"
	13, "Blue"
	14, "Purple"
	15, "Demon Red"
	16, "Gold"
	17, "Black Glove"
}
OptionMenu "RSQ_Options"
{
	Class "RSVPB_SeriesMenu"
	Title "VANILLA+ %VERSION%"
	StaticText "New Game: Vanilla is Doom's guns, exactly. Vanilla+ is RS VR Weapons' set.", 1
	StaticText " "
	Option "VR Hands", "rsq_hands", "OnOff"
	Option "Hand Skin Tone", "rsq_hand_tone", "RSQ_HandTone"
	Option "HUD Ammo", "rsq_hud_ammo", "RSQ_HudAmmo"
	Option "Remove HUD Ammo", "rsq_hud_noammo", "OnOff"
	Option "Remove HUD Health", "rsq_hud_nohp", "OnOff"
	StaticText " "
	StaticText "Reloading", 1
	Option "VR Reloading", "rsr_reload", "OnOff"
	Option "Reload Gesture", "rsq_reload_gesture", "RSQ_ReloadGesture"
	Option "Grab Ammo With", "rsr_grab_with", "RSR_GrabWith"
	Option "Magazine From", "rsr_pouch", "RSR_Pouch"
	Option "Shells Per Insert", "rsr_shell_credit", "RSR_ShellCredit"
	Option "SSG Two Shells", "rsr_ssg_pair", "OnOff"
	Option "Dual Reload Gesture", "rsq_flick", "OnOff"
	StaticText " "
	StaticText "Combat", 1
	Option "True Bullets", "sv_rsq_true_bullets", "OnOff"
	Option "Ballistics", "rsq_ballistics", "RSQ_Ballistics"
	Option "VR Punching", "rsvpb_punch", "OnOff"
	Option "Butt Strike", "rsvp_butt", "OnOff"
	Option "Instant Switch", "rsq_instant_switch", "OnOff"
	Option "Rocket Lock-On", "rsa_rl_lock", "OnOff"
	StaticText " "
	StaticText "Bullets", 1
	Option "Two-Hand Shotguns", "sv_rsq_twohand_shotguns", "OnOff"
	Option "Two-Hand Grip", "vr_two_handed_weapons", "OnOff"
	StaticText " "
	StaticText "Grenades", 1
	Option "VR Throwing", "rsvpb_gn_on", "OnOff"
	Option "Quick Grenade", "rsvpb_gn_quick", "OnOff"
	Option "Pin With Teeth", "rsvpb_gn_face", "OnOff"
	Option "Shoot Grenades", "rsvpb_gn_shoot", "OnOff"
	Option "Slow Motion Only", "rsvpb_gn_shoot_slowmo", "OnOff"
	Option "Slow Motion Boost", "rsvpb_gn_slowmo_fast", "OnOff"
	StaticText " "
	StaticText "Casings", 1
	Option "Casing Models", "rsq_casing_models", "OnOff"
	StaticText " "
	Submenu "Dual Wield", "RSQ_DualOptions"
	StaticText " "
	Submenu "Test and Debug", "RSR_Debug"
}
OptionMenu "RSQ_DualOptions"
{
	Title "DUAL WIELD"
%DUAL%
}
OptionMenu "RSR_Debug"
{
	Class "RSVPB_SeriesMenu"
	Title "TEST AND DEBUG"
	StaticText "Reloading", 1
	Slider "Reload Assist", "rsr_assist", 0.5, 3.0, 0.1
	Slider "Point Down Angle", "rsq_offscreen_deg", 40, 85, 1, 0
	StaticText " "
	StaticText "Bullets", 1
	Slider "True Bullet Speed", "sv_rsq_round_speed", 20, 900, 10, 0
	Slider "Two-Hand Spread", "sv_rsq_twohand_spread", 0.0, 1.0, 0.05, 2
	StaticText " "
	StaticText "Grenades", 1
	Slider "Mouth Reach (m)", "rsvpb_gn_mouth_r", 0.05, 0.30, 0.01, 2
	Slider "Teeth Rearm (m)", "rsvpb_gn_face_far", 0.30, 1.50, 0.01, 2
	Slider "Teeth Hold (tics)", "rsvpb_gn_face_hold", 2, 40, 1, 0
	Slider "Shot Reach (m)", "rsvpb_gn_shot_r", 0.10, 0.35, 0.01, 2
	Slider "Slow Motion Speed", "rsvpb_gn_slowmo_speed", 0.0, 1.0, 0.05, 2
	StaticText " "
	StaticText "Casings", 1
	Slider "Casing Size", "rsq_casing_size", 0.5, 2.5, 0.1, 1
	StaticText " "
	StaticText "Debug", 1
	Option "Show Capture Zones", "rsr_assist_debug", "OnOff"
	Option "Print Reload Steps", "rsr_debug", "OnOff"
}
"""

if __name__ == '__main__':
    main('--pk3' in sys.argv)
