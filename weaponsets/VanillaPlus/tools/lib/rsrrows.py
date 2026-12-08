"""THE VR HAND RELOAD for Vanilla+'s magazine guns: BD22 VR's real reload (zscript/rsr/vreload.zs, its RSR_Guns table)
fed from RS_VR_Weapons' own reload data (its Model Cards, WMCARD.*: each gun's magazine part, its insert axis and travel,
its charging handle / slide / bolt and how far it goes back, its reload sounds; its loose magazine meshes wm_*_mag.md3).

Every number here goes through QZD 17.3's own HUD-model chain (BD22 VR's gunplace.to_local_ao + gunview.to_fl, the same
chain the muzzles use) from the md3 points the cards name, so the rows are where the meshes are drawn:
  Well       the magazine's top, seated (cm, F L U, the weapon controller's frame)
  Axis       the way it goes in (the card's dof axis, reversed: the cards give the way OUT)
  MagLen     its length along that axis; Mouth: how far it travels in (the card's dof distance, 4 cm at least)
  MagCentre  its middle, seated
  TopInHand  its top in the off hand: the hand holds it a little over half way down (PalmGrab, vreload.zs), turned as
             the gun holds it, so it goes in with the off hand held the way the gun hand is
  HandHook   the hand layer's move from the seat to the hand; WellHook: per cm out of the well; HandleHook: per cm back
             (rsq/hands.zs ModifyBobLayer3D: a layer's move is (-L / xscale, U / zscale, -F / yscale) model units)
  Grab, Pull, Travel   the charging handle / slide / bolt (the card's action part: its grab point, axis, distance)
Each gun's parts are drawn by MODELDEF blocks this writes (MODELDEF.rsvprsr): the magazine at the gun (RSR_GunParts),
in the off hand (RSQ_Hands, the same block moved by HandHook), dropped (RSR_DroppedMag, its own mesh about its centre),
the handle on its own layer, and the gun without them (sprite RVNM on the gun's own class)."""
import os, sys, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import md3cut, cards

PALM = np.array([-1.5, 2.0, -4.5])		# RSR.PalmGrab(): the middle of the closed off hand (F L U cm, its frame)
SHOW = np.array([1.0, 1.5, 0.0])		# the part a little ahead of and beside the fist, so it is seen (BD22 row 13's visible.py did +2 +2)
HOLD = 0.55								# of its length down from the top: where the hand has it

# prop -> the magazine. surf: the gun mesh's own magazine surfaces; ext: a separate mesh (path, file, skin) moved into the gun
# by M then + at (md3 units of the gun); card: the Model Card it comes from (the Blue guns are their base guns' meshes);
# axis_in / dist: for a gun whose card has no magazine part (measured here, said why).
SPEC = {
    'Pistolet': dict(card='Pistolet', surf=['mag', 'mag.001'], handle='slide'),	# mag.001: the top round on the follower
    'M16': dict(card='M16', surf=['magazine'], handle='charginghandle'),
    'Tec9': dict(card='Tec9', surf=['magazine'], handle='bolt'),
    # RS's MachineGun feeds from the reserve; its mesh has a magazine under the receiver: up into it, 4 cm of travel
    'MachineGun': dict(card='MachineGun', surf=['magazine'], axis_in=(0, 0, 1), dist=4.0),
    # RS's chaingun has no magazine at all (it fed from the reserve). The owner: every one of them reloads. A box under
    # the receiver, Force Unleashed's ammo box (Ermac's, RS_VR_Weapons AMMO_MODELS.md, cleared by the owner), turned
    # lengthways and sized to the gun (14 x 10 x 10.5 md3 units), its top 1 unit into the receiver's floor at x -28
    'Chaingun': dict(card='Chaingun', ext=('_pending/_unused/ammo_pickups/ammo', 'AmmoBox.md3', 'AmmoBox.png'),
                     M=np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.0]]) @ np.diag([0.4, 0.4, 0.6]), at='box', axis_in=(0, 0, 1), dist=4.0),
    'RPG': dict(card='RPG', surf=['drum', 'rocket1', 'rocket2', 'rocket3', 'rocket4', 'rocket5', 'rocket6']),	# rocket7 = its empty chamber
    'PlasmaRifle': dict(card='PlasmaRifle', surf=['cell']),
    'Railgun': dict(card='Railgun', surf=['magazine']),
    'Bolter': dict(card='Bolter', surf=['mag', 'magbase', 'magtabs']),	# magbase: its floorplate, cut out of the body (SPLIT)
    # the BFGs: no reload (owner 2026-12-08: "disable reloading on bfgs the battery looks bad"), Doom's from the reserve
    'Flamer': dict(card='Flamer', surf=['canister']),
    'Unmaker': dict(card='Unmaker', surf=['flap', 'lever']),	# the skull (wm_unmaker_skull.md3 = these two, 12.2 x 8.05 x 5.9)
}
LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'

# a part that is triangles of another surface: (surface, box (x, y, z ranges, md3 units, the ready frame), its new name).
# The Bolter's magazine floorplate and front lip are in its body (owner 2026-12-08: "bottom of magazine does not drop, just
# hovers below gun"): measured on bolter_wm.md3, every body vertex inside the magazine's footprint and below z -10.8.
SPLIT = {'Bolter': [('body', ((-2.0, 7.5), (-2.1, 2.1), (-16.0, -10.0)), 'magbase'), ('body', ((0.6, 2.2), (-1.9, 1.9), (-5.6, -4.78)), 'magtabs')]}	# magtabs: the two side tabs under the well	# -10.0 takes the latch hinge (z -11.5..-10.5) too
# surfaces never drawn (the cards' role = hidden: spent brass parked in the mesh, the RPG's empty chamber, the flamer's
# pilot flame)
def hidden(RSW, prop, card_name):
    C = cards.load().get(card_name)
    out = [p['surface'].lower() for p in C['parts'].values() if p.get('role') == 'hidden' and 'surface' in p] if C else []
    return out

def gun_surfaces(RSW, prop, d, fl=None):
    """the gun's md3 surfaces (every frame), with SPLIT applied at its ready frame"""
    S = md3cut.read(os.path.join(RSW, d['path'], d['model']))
    fr = d['frame']
    for name, box, new in SPLIT.get(prop, []):
        k = [s['name'].lower() for s in S].index(name)
        s0 = S[k]; V = s0['xyz'][fr]
        inside = np.all([(V[:, a] >= box[a][0]) & (V[:, a] <= box[a][1]) for a in range(3)], axis=0)
        take = inside[s0['tris']].all(axis=1)
        if not take.any(): raise SystemExit('rsrrows: SPLIT %s %s took nothing' % (prop, name))
        used = np.unique(s0['tris'][take])
        remap = -np.ones(len(V), int); remap[used] = np.arange(len(used))
        part = dict(s0, name=new, tris=remap[s0['tris'][take]], xyz=s0['xyz'][:, used], nrm=s0['nrm'][:, used], st=s0['st'][used])
        S[k] = dict(s0, tris=s0['tris'][~take].copy())
        S.append(part)
    if fl is not None and prop == 'Railgun':
        # the scope's glass mapped 0..1 across its disc, as BD22 VR's kit carves its glass (md3_carve_surface.py --project-uv):
        # u along L, v along U (the picture's corner opposite the eye's: rsq/scope_real.zs turns its camera 180 for it)
        gi = [s_['name'].lower() for s_ in S].index('scopeglass')
        F = fl(S[gi]['xyz'][fr])
        uv = np.c_[(F[:, 1] - F[:, 1].min()) / np.ptp(F[:, 1]), (F[:, 2] - F[:, 2].min()) / np.ptp(F[:, 2])]
        S[gi] = dict(S[gi], st=uv.astype(np.float32))
    return S

def mirrored(surfs, yc):
    """surfaces (with 'v', 'n': one frame) mirrored across md3 y = yc (the gun's across axis, L in the hand), winding
    turned so they still face out. The engine draws the off hand's layers in a mirrored frame (rsvr/vrhand.zs OffDir); a
    part drawn there from a pre-mirrored mesh comes out the right way round (the chaingun box's AMMO reads true)."""
    out = []
    for s in surfs:
        v = s['v'].copy(); v[:, 1] = 2 * yc - v[:, 1]
        nn = md3cut.unpack_n(np.asarray(s['n']).astype(int)); nn[:, 1] = -nn[:, 1]
        out.append(dict(s, v=v, n=md3cut.pack_n(nn), tris=s['tris'][:, [0, 2, 1]].copy()))
    return out

def reflectL(p, Lc):
    p = np.array(p, float); p[1] = 2 * Lc - p[1]; return p

def chain_fns(fbxfit):
    sys.path.insert(0, fbxfit)
    import gunplace, gunview
    def FL(p, q, shift):
        p = np.atleast_2d(np.asarray(p, float)) + shift
        return gunview.to_fl(gunplace.to_local_ao(p, dict(scale=list(q), off=[0, 0, 0], ao=(0, 0, 0))))
    return FL

def hook(c, q):
    """a move of c (F L U cm) as a layer translation in model units (rsq/hands.zs ModifyBobLayer3D)"""
    xs, ys, zs = q
    return np.array([-c[1] / xs, c[2] / zs, -c[0] / ys])

def unit(v):
    v = np.asarray(v, float); return v / np.linalg.norm(v)

def snd(s):
    if not s: return ''
    s = s.replace('wm/', 'rsvp/')
    return {'rsvp/magdrop': 'weapons/smallmagdrop', 'rsvp/magdrop/large': 'weapons/largemagdrop'}.get(s, s)

def make(RSW, fbxfit, cls, g, d, tree, dst, q, shift, letter):
    """one gun: writes its part meshes into tree/dst, returns its row, model lines and what its gun blocks hide / add"""
    FL = chain_fns(fbxfit)
    sp = SPEC[g['prop']]
    C = cards.load()[sp['card']]
    feed = next((p for p in C['parts'].values() if p.get('role') == 'feed'), None)
    S = gun_surfaces(RSW, g['prop'], d)
    names = [s['name'].lower() for s in S]
    fr = d['frame']
    shift = np.asarray(shift, float)
    # the magazine's surfaces, in the gun's md3 space (unshifted)
    if 'surf' in sp:
        idx = [names.index(n) for n in sp['surf']]
        mag = [md3cut.transformed(S[k], fr, np.eye(3), 0) for k in idx]
        skin = d['skin']; skin_src = None
    else:
        if sp['ext'] == 'card':
            path, f = C['magmodel']; skin_src = os.path.join(RSW, C['magskin'][0], C['magskin'][1]) if isinstance(C.get('magskin'), list) else None
            r = C['magscale'] / abs(d['scale'][1])
            M, at = np.eye(3) * r, np.array(C['magcenter'])
        else:
            path, f, sk = sp['ext']; skin_src = os.path.join(RSW, path, sk)
            M = sp['M']
            at = None
        E = md3cut.read(os.path.join(RSW, path, f))
        V = np.vstack([s['xyz'][0] for s in E])
        if at is None:	# the chaingun's box: centred under the receiver, its top at z -7.5 (the floor is -8.7 there)
            W = V @ M.T; c = (W.max(0) + W.min(0)) / 2
            at = np.array([-28.0, 0.0, -7.5 - (W.max(0)[2] - c[2])]) - c	# its middle at x -28, y 0
        mag = [md3cut.transformed(s, 0, M, at) for s in E]
        idx = []
        if skin_src is None:
            skin_src = os.path.join(RSW, path, E[0]['shader']) if E[0]['shader'].lower().endswith('.png') else None
        skin = os.path.basename(skin_src) if skin_src else d['skin']
        for s in mag: s['shader'] = skin
    MV = np.vstack([s['v'] for s in mag])	# md3 units, gun space
    # the way in (md3) and the travel
    if 'axis_in' in sp:
        a_in = unit(sp['axis_in']); dist = sp['dist']; grab_md3 = None
    else:
        a_in = -unit(feed['dof']['axis']); dist = float(feed['dof']['distance']); grab_md3 = np.array(feed.get('grab'))
    c_md3 = (MV.max(0) + MV.min(0)) / 2
    Fv = FL(MV, q, shift)
    A = unit(FL(c_md3 + a_in, q, shift)[0] - FL(c_md3, q, shift)[0])
    proj = Fv @ A
    top, bot = proj.max(), proj.min()
    lat = Fv - np.outer(proj, A)
    centre = lat.mean(0) + A * (top + bot) / 2
    maglen = top - bot
    well = centre + A * (top - bot) / 2
    cm_per = np.linalg.norm(FL(c_md3 + a_in * dist, q, shift)[0] - FL(c_md3, q, shift)[0])
    mouth = float(np.clip(cm_per, 4.0, max(4.0, maglen)))
    hold = well - A * HOLD * maglen
    # in the off hand: the mesh mirrored across its own middle (mirrored()), so the hold point stays on the line and the
    # top lands at the reflection of the well; c moves it into the hand. The check's axis is the reflection too
    # (systems.py: RSR.HandAxis for these rows).
    Lc = centre[1]
    c = PALM + SHOW - reflectL(hold, Lc)
    top_in_hand = reflectL(well, Lc) + c
    row = dict(Well=well, Axis=A, Mouth=mouth, MagLen=maglen, MagCentre=centre, TopInHand=top_in_hand,
               HandHook=hook(c, q), WellHook=hook(-A, q))
    # the handle / slide / bolt
    hp = C['parts'].get(sp.get('handle', '')) if sp.get('handle') else None
    hidx = []
    if hp:
        hidx = [names.index(hp['surface'].lower())]
        gr = np.array(hp['grab']); ax = unit(hp['dof']['axis']); dd = float(hp['dof']['distance'])
        G0 = FL(gr, q, shift)[0]
        pull = unit(FL(gr + ax, q, shift)[0] - G0)
        travel = float(np.linalg.norm(FL(gr + ax * dd, q, shift)[0] - G0))
        row.update(HasHandle=True, Grab=G0, Pull=pull, Travel=travel, HandleHook=hook(pull, q), BoltRatio=0.0, HandleLayers=True,
                   ChargeRule=1, BackAt=0.85, ChargeToken='RSR_Charge')
    else:
        row.update(HasHandle=False, Grab=np.zeros(3), Pull=np.array([-1.0, 0, 0]), Travel=0.0, HandleHook=hook(np.array([-1.0, 0, 0]), q),
                   BoltRatio=0.0, HandleLayers=False, ChargeRule=0, BackAt=1.0, ChargeToken='')
    big = maglen > 14 or g['prop'] in ('RPG', 'BFGHeavy', 'BFGRifle', 'Flamer', 'Chaingun', 'Unmaker')
    gs = sp['card']
    sn = lambda k: snd(C.get(k, ''))
    row.update(Channel=5, Scale=np.array(q), Offset=np.zeros(3), SprGun='RVNM', SprPart='RVQ' + letter, SprWorld='RVW' + letter,
               ReadySprites='RVGN A', SndOut=sn('magoutsound') or g['snd'][0], SndIn=sn('maginsound') or g['snd'][1],
               SndBack=sn('rackapexsound') if hp else '', SndFwd=sn('rackresetsound') if hp else '',
               SndLand=sn('magdropsound') or ('weapons/largemagdrop' if big else 'weapons/smallmagdrop'),
               Reserve=g['ammo'], MagAmmo='%sMag' % cls, NoMag='', ReloadToken='')
    if g['prop'] in ('BFGHeavy', 'BFGRifle'): row['SndLand'] = 'rsvp/bfg/magdrop'
    # the meshes: the magazine where it sits (the gun's own shift), the handle the same, the dropped one about its centre
    out = os.path.join(tree, dst)
    os.makedirs(out, exist_ok=True)
    seat = [dict(s, v=s['v'] + shift) for s in mag]
    md3cut.write(os.path.join(out, 'rsr_mag.md3'), seat)
    yc = (np.vstack([x['v'] for x in seat])[:, 1].max() + np.vstack([x['v'] for x in seat])[:, 1].min()) / 2
    md3cut.write(os.path.join(out, 'rsr_hand.md3'), mirrored(seat, yc))
    md3cut.write(os.path.join(out, 'rsr_drop.md3'), [dict(s, v=s['v'] - c_md3) for s in mag])
    if skin_src:
        import shutil; shutil.copyfile(skin_src, os.path.join(out, skin))
    if hp:
        md3cut.write(os.path.join(out, 'rsr_handle.md3'), [dict(md3cut.transformed(S[k], fr, np.eye(3), shift)) for k in hidx])
    Q = '\tScale %.4f %.4f %.4f\n\tNoInterpolation\n' % tuple(q)
    blk = lambda owner, mesh, sk, frame, extra='': 'Model %s\n{\n\tPath "%s"\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s%s\tFrameIndex %s 0 0\n}\n' % (owner, dst, mesh, sk, Q if not extra else extra, '', frame)
    md = ['// %s (%s): RS_VR_Weapons WMCARD %s' % (cls, g['tag'], gs),
          blk('RSR_GunParts', 'rsr_mag.md3', skin, 'RVQ%s A' % letter),
          blk('RSQ_Hands', 'rsr_hand.md3', skin, 'RVQ%s A' % letter)]
    if hp: md.append(blk('RSR_GunParts', 'rsr_handle.md3', d['skin'], 'RVQ%s B' % letter))
    w = 0.347 * abs(q[1])	# world size = its size in the hand (the pickups' rule)
    zl = -(MV.min(0)[2] - c_md3[2]) * w * 0.5
    md.append(blk('RSR_DroppedMag', 'rsr_drop.md3', skin, 'RVW%s A' % letter,
                  '\tScale %.4f %.4f %.4f\n\tZOffset %.3f\n\tUSEACTORPITCH\n\tUSEACTORROLL\n' % (w * (1 if q[0] > 0 else -1), w, w, zl)))
    info = dict(hide_mag=idx, hide_handle=hidx, extra=None if idx else ('rsr_mag.md3', skin), md='\n'.join(md), row=row,
                note='%s: well %s axis %s len %.1f mouth %.1f%s' % (cls, np.round(well, 1), np.round(A, 2), maglen, mouth,
                                                                   ', handle %.1f cm back' % row['Travel'] if hp else ''))
    return info

# -------------------------------------------------------------------------------- the table (rsr_guns.bd.zs, rows after BD22's)
KIND = dict(Well='v', Axis='v', Mouth='f', MagLen='f', MagCentre='v', TopInHand='v', HandHook='v', WellHook='v', HasHandle='b', Grab='v',
            Pull='v', Travel='f', HandleHook='v', BoltRatio='f3', HandleLayers='b', ChargeRule='i', BackAt='f', Channel='i', Scale='v',
            Offset='v', SprGun='n', SprPart='n', SprWorld='n', ReadySprites='s', SndOut='s', SndIn='s', SndBack='s', SndFwd='s',
            SndLand='s', Reserve='s', MagAmmo='s', NoMag='s', ChargeToken='s', ReloadToken='s')

def lit(kind, v):
    if kind == 'v': return '(%.3f, %.3f, %.3f)' % tuple(v)
    if kind == 'f': return '%.2f' % v
    if kind == 'f3': return '%.3f' % v
    if kind == 'b': return 'true' if v else 'false'
    if kind == 'i': return '%d' % v
    if kind == 'n': return "'%s'" % v
    return '"%s"' % v

def inject(text, rows):
    """rows: [(class, index, row)]. Each switch(i) function of RSR_Guns gets the rows' cases; Index names the classes;
    Count covers them; RSR_GunSprites names the sprites."""
    import re
    for fn, kind in KIND.items():
        m = re.search(r'clearscope static \w+ %s\(int i\)\s*\{' % fn, text)
        if not m: raise SystemExit('rsrrows: no %s in the table' % fn)
        sw = text.index('switch (i)', m.end()); end = text.index('\n\t\t}\n', sw)
        add = ''.join('\t\tcase %d:\treturn %s;\t// Vanilla+ %s (tools/lib/rsrrows.py)\n' % (k, lit(kind, r[fn]), c) for c, k, r in rows)
        text = text[:end + 1] + add + text[end + 1:]
    m = re.search(r'clearscope static int Index\(Weapon w\)\s*\{.*?\n(\t\treturn 0;\n\t\})', text, re.S)
    text = text[:m.start(1)] + ''.join("\t\tif (n == '%s')\treturn %d;\t// Vanilla+ (its off-hand copy keeps its own timed reload)\n" % (c, k) for c, k, r in rows) + text[m.start(1):]
    n0 = int(re.search(r'static int Count\(\) \{ return (\d+); \}', text).group(1))
    text = re.sub(r'static int Count\(\) \{ return \d+; \}', 'static int Count() { return %d; }' % max([n0] + [k for c, k, r in rows]), text)
    m = re.search(r'class RSR_GunSprites : Actor\s*\{\s*States\s*\{\s*Spawn:\n', text)
    spr = ''.join('\t\t%s A 0;\t// Vanilla+ %s\n\t\t%s AB 0;\n\t\t%s A 0;\n' % (r['SprWorld'], c, r['SprPart'], r['SprWorld']) for c, k, r in rows)
    spr += '\t\tRVNM ABC 0;\t// Vanilla+: each gun without its magazine / handle (MODELDEF.rsvpplus, per class)\n'
    text = text[:m.end()] + spr + text[m.end():]
    return text

# ================================================================================ the pump shotguns (BD22 VR's rsr_pump.zs, RSP_Guns)
# Shells one at a time by hand into the loading port; the pump worked by hand after each shot (the gun works it itself when
# the hand is not on it). The pump: the card's forend part (its grab point, its travel). The port: the Doom shotgun loads from
# under the receiver just ahead of the trigger guard, nose first along the bore (a real pump gun's tube); the bullpup at its
# card's load gate, behind the grip, pushed up into it (WMCARD.02_pump). The shell: RS_VR_Weapons' shell (models/shared/shell,
# the cards' roundmodel, roundscale 0.228). Its nose is the point that goes to the port.
PUMP = {
    'PumpDoom': dict(card='PumpDoom', gate=True),	# owner 2026-12-08: in and out of the side (ejection) port
    'BullpupPump': dict(card='BullpupPump', gate=True),
}
SHELL = ('models/shared/shell', 'shell.md3', 'shell.png', 0.228)

def _shell_mesh(RSW, gun_rema, push_md3):
    """the shell, in the gun's md3 units, lying along push (its +x turned onto push), centred on 0"""
    E = md3cut.read(os.path.join(RSW, SHELL[0], SHELL[1]))
    r = SHELL[3] / gun_rema
    a = unit(push_md3)
    x = np.array([1.0, 0, 0])
    if abs(a @ x) > 0.999: Rm = np.eye(3) * np.sign(a @ x)
    else:
        v = np.cross(x, a); s = np.linalg.norm(v); c = x @ a; vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
        Rm = np.eye(3) + vx + vx @ vx * ((1 - c) / s ** 2)
    V = np.vstack([s_['xyz'][0] for s_ in E]); c0 = (V.max(0) + V.min(0)) / 2
    return E, Rm * r, -(Rm * r) @ c0, float((V.max(0) - V.min(0))[0] * r)

def make_pump(RSW, fbxfit, cls, g, d, tree, dst, q, shift, letter):
    FL = chain_fns(fbxfit)
    sp = PUMP[g['prop']]
    C = cards.load()[sp['card']]
    S = gun_surfaces(RSW, g['prop'], d)
    names = [s_['name'].lower() for s_ in S]; fr = d['frame']; shift = np.asarray(shift, float)
    fe = C['parts']['forend']
    hidx = [names.index(fe['surface'].lower())]
    gr = np.array(fe['grab']); ax = unit(fe['dof']['axis']); dd = float(fe['dof']['distance'])
    G0 = FL(gr, q, shift)[0]; pull = unit(FL(gr + ax, q, shift)[0] - G0); travel = float(np.linalg.norm(FL(gr + ax * dd, q, shift)[0] - G0))
    # the port (md3): the nose of a shell about to go in
    if sp.get('gate'):
        txt = open(os.path.join(RSW, C['file']), encoding='utf-8', errors='replace').read()
        blk = txt[txt.index('weapon "WM_%s"' % sp['card']):]
        import re
        m = re.search(r'load gate\s*\n\s*at\s*=\s*([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)\s*\n\s*(?:size[^\n]*\n\s*)?dir\s*=\s*([-\d.]+),\s*([-\d.]+),\s*([-\d.]+)', blk)
        port = np.array([float(x) for x in m.group(1, 2, 3)]); push = unit([float(x) for x in m.group(4, 5, 6)])
    else:
        V = S[0]['xyz'][fr]; px = sp['port_x']
        band = V[(V[:, 0] > px - 1.5) & (V[:, 0] < px + 1.5)]
        port = np.array([px, 0.0, band[:, 2].min()]); push = unit(sp['push'])
    E, M, t0, slen = _shell_mesh(RSW, abs(d['scale'][1]), push)
    # seated-at-the-port shell: its nose at the port, the rest of it behind (out of) the port, a little below for a tube
    nose_off = push * slen / 2
    at = port - nose_off
    shell = [md3cut.transformed(s_, 0, M, t0 + at) for s_ in E]
    for s_ in shell: s_['shader'] = SHELL[2]
    SV = np.vstack([s_['v'] for s_ in shell])
    Port = FL(port, q, shift)[0]
    Push = unit(FL(port + push, q, shift)[0] - Port)
    mid = FL(at, q, shift)[0]
    depth = float(np.linalg.norm(FL(port + push * slen, q, shift)[0] - Port))
    # in the off hand: the shell mirrored across its middle (mirrored()); its nose and its way in reflected to match
    c = PALM + SHOW - mid		# the middle is on the mirror line
    sih = reflectL(Port, mid[1]) + c
    row = dict(Grab=G0, Pull=pull, Travel=travel, PumpHook=hook(pull, q), BoltRatio=0.0, SupportHook=hook(pull, (-1, 1, 1)),
               Port=Port, Push=Push, Depth=depth * 0.9, PortHook=np.zeros(3), ShellInHand=sih, AxisInHand=np.array([Push[0], -Push[1], Push[2]]),
               HandHook=hook(c, q), HandRot=np.zeros(3), Scale=np.array(q), Offset=np.zeros(3),
               SprGun='RVNP', SprPart='RVP' + letter, SprWorld='RVX' + letter, ReadySprite='RVGN A', WaitLabels='RSP_LoadWait RSP_P1Wait',
               SndShell=snd(C.get('loadsound', '')) or g['snd'][1], ChanShell=5, SndBack=snd(C.get('cycleoutsound', '')) or g['snd'][2],
               ChanBack=5, SndFwd='', ChanFwd=5, SndLand='weapons/smallmagdrop', Loaded='%sMag' % cls, Cap=g['cap'], Reserve=g['ammo'],
               MagAmmo='%sMag' % cls, EjectFrames=0)
    out = os.path.join(tree, dst); os.makedirs(out, exist_ok=True)
    import shutil
    shutil.copyfile(os.path.join(RSW, SHELL[0], SHELL[2]), os.path.join(out, SHELL[2]))
    seat = [dict(s_, v=s_['v'] + shift) for s_ in shell]
    md3cut.write(os.path.join(out, 'rsp_shell.md3'), seat)
    yc = (np.vstack([x['v'] for x in seat])[:, 1].max() + np.vstack([x['v'] for x in seat])[:, 1].min()) / 2
    md3cut.write(os.path.join(out, 'rsp_hand.md3'), mirrored(seat, yc))
    c_sh = (SV.max(0) + SV.min(0)) / 2
    md3cut.write(os.path.join(out, 'rsp_drop.md3'), [dict(s_, v=s_['v'] - c_sh) for s_ in shell])
    md3cut.write(os.path.join(out, 'rsp_forend.md3'), [md3cut.transformed(S[k], fr, np.eye(3), shift) for k in hidx])
    Q = '\tScale %.4f %.4f %.4f\n\tNoInterpolation\n' % tuple(q)
    blk = lambda owner, mesh, sk, frame, extra=None: 'Model %s\n{\n\tPath "%s"\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s\tFrameIndex %s 0 0\n}\n' % (owner, dst, mesh, sk, extra or Q, frame)
    w = 0.347 * abs(q[1])
    md = ['// %s (%s): the pump and the shells by hand (rsr_pump.zs), RS_VR_Weapons WMCARD %s' % (cls, g['tag'], sp['card']),
          blk('RSR_GunParts', 'rsp_forend.md3', d['skin'], 'RVP%s A' % letter),
          blk('RSR_GunParts', 'rsp_shell.md3', SHELL[2], 'RVP%s C' % letter),
          blk('RSQ_Hands', 'rsp_hand.md3', SHELL[2], 'RVP%s C' % letter),
          blk('RSP_DroppedShell', 'rsp_drop.md3', SHELL[2], 'RVX%s A' % letter,
              '\tScale %.4f %.4f %.4f\n\tUSEACTORPITCH\n\tUSEACTORROLL\n' % (w * (1 if q[0] > 0 else -1), w, w))]
    if letter == 'A':	# the spent shell out of the side port (zscript/rsvp/projectiles.zs RSVP_SpentShell; rsr_pump.zs CaseOut)
        md.append(blk('RSVP_SpentShell', 'rsp_drop.md3', SHELL[2], 'RVSS A',
                      '\tScale %.4f %.4f %.4f\n\tUSEACTORPITCH\n\tUSEACTORROLL\n' % (w * (1 if q[0] > 0 else -1), w, w)))
    return dict(hide=hidx, md='\n'.join(md), row=row,
                note='%s: pump %.1f cm back, port %s push %s, shell %.1f cm' % (cls, travel, np.round(Port, 1), np.round(Push, 2), depth))

RSP_KIND = dict(Grab='v', Pull='v', Travel='f3', PumpHook='v', BoltRatio='f3', SupportHook='v', Port='v', Push='v', Depth='f3',
                PortHook='v', ShellInHand='v', AxisInHand='v', HandHook='v', HandRot='v', Scale='v', Offset='v', SprGun='n', SprPart='n',
                SprWorld='n', ReadySprite='s', WaitLabels='s', SndShell='s', ChanShell='i', SndBack='s', ChanBack='i', SndFwd='s',
                ChanFwd='i', SndLand='s', Loaded='s', Cap='i', Reserve='s', MagAmmo='s', EjectFrames='i')

# ================================================================================ break-open and swing-out (rsr_break.zs, RSB_Guns)
# The SSG: its barrels (the card's barrels part: hinge pivot, axis, 58.55 degrees) fall open; a shell at a time (its own shell
# surfaces) into each chamber from behind, along the bore; flicked shut. The Cola revolver: its crane (the card's crane: the
# cylinder, its rod and its holes) swings out 90 degrees; its twelve rounds (the card's magmodel, the Bullet_set surface) go in
# as one piece, pushed down the cylinder from behind; flicked shut. No world casings (the set has none).
BREAK = {
    'SSG': dict(card='SSG', hinged=['ssgbarrel.006'], part='barrels', rounds=['shotshell1.006', 'shotshell2.007'],
                also_hide=['newshell1.006', 'newshell2.006'], hold='OhHoldS', loader=False),
    'Cola': dict(card='ColaRevolver', hinged=['magazine.wheel', 'magazine_rod', 'bullet_holes'], part='crane', rounds=['bullet_set'],
                 also_hide=[], hold='OhHoldU', loader=True),
}

def make_break(RSW, fbxfit, cls, g, d, tree, dst, q, shift, letter):
    FL = chain_fns(fbxfit)
    sp = BREAK[g['prop']]
    C = cards.load()[sp['card']]
    S = gun_surfaces(RSW, g['prop'], d)
    names = [s_['name'].lower() for s_ in S]; fr = d['frame']; shift = np.asarray(shift, float)
    hp = C['parts'][sp['part']]['dof']
    piv = np.array(hp['pivot']); ax = unit(hp['axis']); deg = float(hp['degrees'])
    H = FL(piv, q, shift)[0]
    A = unit(FL(piv + ax, q, shift)[0] - H)
    # the card turns right-handed about its axis by +degrees to open; the HUD chain may mirror: the sign that reproduces it
    def rot(v, a, t):
        t = np.radians(t); return v * np.cos(t) + np.cross(a, v) * np.sin(t) + a * (a @ v) * (1 - np.cos(t))
    test = np.array(S[names.index(sp['hinged'][0])]['xyz'][fr]).mean(0)
    want = FL(piv + rot(test - piv, ax, deg), q, shift)[0]
    if np.linalg.norm(H + rot(FL(test, q, shift)[0] - H, A, deg) - want) > np.linalg.norm(H + rot(FL(test, q, shift)[0] - H, -A, deg) - want):
        A = -A
    err = np.linalg.norm(H + rot(FL(test, q, shift)[0] - H, A, deg) - want)
    hid = [names.index(n) for n in sp['hinged']]
    rid = [names.index(n) for n in sp['rounds']]
    bore_md3 = np.array([1.0, 0, 0])
    rows_k = []
    for k in rid:
        V = S[k]['xyz'][fr]; Fv = FL(V, q, shift)
        B = unit(FL(V.mean(0) + bore_md3, q, shift)[0] - FL(V.mean(0), q, shift)[0])
        pr = Fv @ B; lat = (Fv - np.outer(pr, B)).mean(0)
        rows_k.append(dict(Base=lat + B * pr.min(), Tip=lat + B * pr.max(), Bore=B, mid=lat + B * (pr.min() + pr.max()) / 2))
    if sp['loader']:
        rows_k = rows_k[:1]
    mid0 = rows_k[0]['mid']
    I3 = np.eye(3)
    HandT = PALM + SHOW - mid0
    row = dict(Hinge=H, Axis=A, OpenDeg=deg, Chambers=len(rows_k), Loader=sp['loader'], HoldState=sp['hold'],
               Hand0=I3[0], Hand1=I3[1], Hand2=I3[2], HandT=HandT, HandBase=rows_k[0]['Base'] + HandT, HandTip=rows_k[0]['Tip'] + HandT,
               Scale=np.array(q), Offset=np.zeros(3), SprGun='RVNB', SprPart='RVB' + letter, SprWorld='RVY' + letter, ReadySprite='RVGN A',
               SndOpen=snd(C.get('opensound', '')) or g['snd'][0], SndOpen2='', SndLoad=snd(C.get('loadsound', '')) or g['snd'][1],
               SndClose=snd(C.get('closesound', '')) or g['snd'][2], SndClose2='', Channel=5, Reserve=g['ammo'], Loaded='%sMag' % cls,
               PerLoad=1, Cap=g['cap'], WorldEject=False, Casing=np.zeros(3), Cls=cls, Unloaded='', ReserveHoldsLoaded=False, ReloadToken='',
               LoaderDepth=float(np.linalg.norm(rows_k[0]['Tip'] - rows_k[0]['Base'])) * 0.7 if sp['loader'] else 0.0,
               PushRef=np.array([1.0, 0, 0]), PushZ0=0.0, PushZ1=0.0, PushR0=999.0, PushR1=0.0,
               chambers=[dict(Base=r['Base'], Tip=r['Tip'], Bore=r['Bore'], Rest0=I3[0], Rest1=I3[1], Rest2=I3[2], RestT=r['mid'] - mid0) for r in rows_k])
    out = os.path.join(tree, dst); os.makedirs(out, exist_ok=True)
    md3cut.write(os.path.join(out, 'rsb_hinged.md3'), [md3cut.transformed(S[k], fr, I3, shift) for k in hid])
    r0 = [md3cut.transformed(S[k], fr, I3, shift) for k in (rid if sp['loader'] else rid[:1])]
    md3cut.write(os.path.join(out, 'rsb_round.md3'), r0)
    RS = np.vstack([x['v'] for x in r0]); md3cut.write(os.path.join(out, 'rsb_hand.md3'), mirrored(r0, (RS[:, 1].max() + RS[:, 1].min()) / 2))
    RV = np.vstack([S[k]['xyz'][fr] for k in (rid if sp['loader'] else rid[:1])]); cR = (RV.max(0) + RV.min(0)) / 2
    md3cut.write(os.path.join(out, 'rsb_drop.md3'), [md3cut.transformed(S[k], fr, I3, -cR) for k in (rid if sp['loader'] else rid[:1])])
    Q = '\tScale %.4f %.4f %.4f\n\tNoInterpolation\n' % tuple(q)
    blk = lambda owner, mesh, frame, extra=None: 'Model %s\n{\n\tPath "%s"\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s\tFrameIndex %s 0 0\n}\n' % (owner, dst, mesh, d['skin'], extra or Q, frame)
    w = 0.347 * abs(q[1]); W = '\tScale %.4f %.4f %.4f\n\tUSEACTORPITCH\n\tUSEACTORROLL\n' % (w * (1 if q[0] > 0 else -1), w, w)
    sp_ = 'RVB' + letter
    md = ['// %s (%s): open, load and shut by hand (rsr_break.zs), RS_VR_Weapons WMCARD %s' % (cls, g['tag'], sp['card']),
          blk('RSB_GunParts', 'rsb_hinged.md3', sp_ + ' A')]
    md += [blk('RSB_GunParts', 'rsb_round.md3', sp_ + ' ' + f) for f in 'BCDEFGI']	# rounds in chambers 0-5 (Rest per chamber), the loader seated
    md += [blk('RSQ_Hands', 'rsb_hand.md3', sp_ + ' ' + f) for f in 'HJ']		# in the off hand (Hand rows; mirrored()), an empty loader
    md += [blk('RSB_Round', 'rsb_drop.md3', 'RVY%s %s' % (letter, f), W) for f in 'AB'] + [blk('RSB_Casing', 'rsb_drop.md3', 'RVY%s C' % letter, W)]
    hide = hid + rid + [names.index(n) for n in sp['also_hide'] if n in names]
    return dict(hide=hide, md='\n'.join(md), row=row,
                note='%s: hinge %s axis %s %.0f deg (fit %.3f cm), %d chamber(s)%s' % (cls, np.round(H, 1), np.round(A, 2), deg, err, len(rows_k), ', speedloader' if sp['loader'] else ''))

RSB_KIND = dict(Hinge='v4', Axis='v4', OpenDeg='f4', Chambers='i', Loader='b', Hand0='v4', Hand1='v4', Hand2='v4', HandT='v4', HandBase='v4',
                HandTip='v4', HoldState='s', Scale='v4', Offset='v4', SprGun='n', SprPart='n', SprWorld='n', ReadySprite='s', SndOpen='s',
                SndOpen2='s', SndLoad='s', SndClose='s', SndClose2='s', Channel='i', Reserve='s', Loaded='s', PerLoad='i', Cap='i',
                WorldEject='b', Casing='v4', Cls='n', Unloaded='s', ReserveHoldsLoaded='b', ReloadToken='s', LoaderDepth='f4',
                PushRef='v4', PushZ0='f4', PushZ1='f4', PushR0='f4', PushR1='f4')
RSB_PER_CH = ('Base', 'Tip', 'Bore', 'Rest0', 'Rest1', 'Rest2', 'RestT')

def lit2(kind, v):
    if kind == 'v4': return '(%.4f, %.4f, %.4f)' % tuple(v)
    if kind == 'f4': return '%.4f' % v
    return lit(kind, v)

def inject_table(text, cls_name, kinds, rows, per_ch=(), sprites_cls=None, spr_frames=''):
    """the pump / break tables: each function's switch gets the rows; Index names the classes FIRST (before any alias)"""
    import re
    for fn, kind in kinds.items():
        m = re.search(r'clearscope static \w+ %s\(int i\)\s*\{' % fn, text)
        if not m: raise SystemExit('rsrrows: no %s in %s' % (fn, cls_name))
        sw = text.find('switch (i)', m.end())
        nxt = text.find('clearscope static', m.end())
        add = ''.join('\t\tcase %d:\treturn %s;\t// Vanilla+ %s (tools/lib/rsrrows.py)\n' % (k, lit2(kind, r[fn]), c) for c, k, r in rows)
        if sw < 0 or (nxt > 0 and sw > nxt):	# no switch: the rows before its body
            body = text.index('{', m.end() - 1) + 1
            add = ''.join('\t\tif (i == %d)\treturn %s;\t// Vanilla+ %s\n' % (k, lit2(kind, r[fn]), c) for c, k, r in rows)
            text = text[:body] + '\n' + add + text[body:]
            continue
        end = text.index('\n\t\t}\n', sw)
        text = text[:end + 1] + add + text[end + 1:]
    for fn in per_ch:
        m = re.search(r'clearscope static Vector3 %s\(int i, int k\)\s*\{' % fn, text)
        sw = text.index('switch (i * 8 + k)', m.end()); end = text.index('\n\t\t}\n', sw)
        add = ''.join('\t\tcase %d:\treturn %s;\t// Vanilla+ %s\n' % (k * 8 + j, lit2('v4', ch[fn]), c) for c, k, r in rows for j, ch in enumerate(r['chambers']))
        text = text[:end + 1] + add + text[end + 1:]
    m = re.search(r'clearscope static int Index\(Weapon w\)\s*\{\s*if \(!w\)\s*return 0;\n', text)
    add = '\t\tName vpn = w.GetClassName();\t// Vanilla+ (tools/lib/rsrrows.py): its own rows, before any alias\n' + \
          ''.join("\t\tif (vpn == '%s')\treturn %d;\n" % (c, k) for c, k, r in rows)
    text = text[:m.end()] + add + text[m.end():]
    m = re.search(r'class %s : Actor\s*\{\s*States\s*\{\s*Spawn:\n' % sprites_cls, text)
    if not m:	# (the sprites are named anyway: tools/build.py RSVP_ModelSprites names every sprite a model definition keys)
        return text
    text = text[:m.end()] + ''.join('\t\t%s %s 0;\t// Vanilla+ %s\n\t\t%s ABC 0;\n' % (r['SprPart'], spr_frames, c, r['SprWorld']) for c, k, r in rows) + \
           '\t\t%s A 0;\n' % rows[0][2]['SprGun'] + text[m.end():]
    return text

# ================================================================================ the Machine Gun's underbarrel (rsr_m203.zs, RSM_Geo gun 3)
# BD22 VR's launcher worked by hand: steadied, the off trigger unlatches the tube, the hand pushes it forward open (the card's
# launchertube: 9.504 along +x), a 40 mm round in at the breech, the hand pulls it shut. The tube is the card's own surface;
# the round is BD22 VR's 40 mm round (models/rsq/m203_round_hand.md3, already in the pack), stood along the bore.
M203_ROUND = ('models/rsq', 'm203_round_hand.md3', 'models/bd/Rifle', 'm203_round.png', 0.9)

def make_m203(RSW, tree, fbxfit, cls, g, d, dst, q, shift, src_root):
    FL = chain_fns(fbxfit)
    C = cards.load()[g['prop']]
    S = gun_surfaces(RSW, g['prop'], d)
    names = [s_['name'].lower() for s_ in S]; fr = d['frame']; shift = np.asarray(shift, float)
    tp = C['parts']['launchertube']
    ti = names.index(tp['surface'].lower())
    TV = S[ti]['xyz'][fr]
    Ft = FL(TV, q, shift)
    lo, hi = TV.min(0), TV.max(0)
    mid_md3 = (lo + hi) / 2
    rear = FL(np.array([lo[0], mid_md3[1], mid_md3[2]]), q, shift)[0]
    front = FL(np.array([hi[0], mid_md3[1], mid_md3[2]]), q, shift)[0]
    ax = unit(tp['dof']['axis']); travel = float(np.linalg.norm(FL(mid_md3 + ax * float(tp['dof']['distance']), q, shift)[0] - FL(mid_md3, q, shift)[0]))
    # the round: its long axis (z) along the bore (+x), its rear at the tube's rear + the seat
    tree_src = src_root
    E = md3cut.read(os.path.join(tree_src, M203_ROUND[0], M203_ROUND[1]))
    V = np.vstack([s_['xyz'][0] for s_ in E]); c0 = (V.max(0) + V.min(0)) / 2
    R = np.array([[0, 0, 1.0], [0, 1.0, 0], [-1.0, 0, 0]]) * M203_ROUND[4]
    W = (V - c0) @ R.T
    seat = 0.4 / max(1e-6, abs(q[1]) * 1.02)		# 0.4 cm, md3 units
    at = np.array([lo[0] - W[:, 0].min() + seat, mid_md3[1], mid_md3[2]])
    rnd = [md3cut.transformed(s_, 0, R, at - R @ c0) for s_ in E]
    for s_ in rnd: s_['shader'] = M203_ROUND[3]
    RV = np.vstack([s_['v'] for s_ in rnd])
    rlen = float(np.linalg.norm(FL(np.array([RV[:, 0].max(), 0, 0]), q, shift)[0] - FL(np.array([RV[:, 0].min(), 0, 0]), q, shift)[0]))
    out = os.path.join(tree, dst)
    md3cut.write(os.path.join(out, 'rsm_tube.md3'), [md3cut.transformed(S[ti], fr, np.eye(3), shift)])
    md3cut.write(os.path.join(out, 'rsm_round.md3'), [dict(s_, v=s_['v'] + shift) for s_ in rnd])
    import shutil; shutil.copyfile(os.path.join(tree_src, M203_ROUND[2], M203_ROUND[3]), os.path.join(out, M203_ROUND[3]))
    geo = dict(AxisL=(rear[1] + front[1]) / 2, AxisU=(rear[2] + front[2]) / 2, FrameFront=rear[0], TubeRear=rear[0], TubeFront=front[0],
               TravelOf=travel, RoundLen=rlen, RoundSeat=0.4, FwdHook=hook(np.array([1.0, 0, 0]), q))
    Q = '\tScale %.4f %.4f %.4f\n\tNoInterpolation\n' % tuple(q)
    blk = lambda mesh, sk, frame: 'Model RSR_GunParts\n{\n\tPath "%s"\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s\tFrameIndex %s 0 0\n}\n' % (dst, mesh, sk, Q, frame)
    md = '// %s: the underbarrel by hand (rsr_m203.zs gun 3), RS_VR_Weapons WMCARD %s launchertube\n' % (cls, g['prop']) + \
         blk('rsm_tube.md3', d['skin'], 'RVUB A') + blk('rsm_round.md3', M203_ROUND[3], 'RVUB B')
    return dict(hide=[ti], geo=geo, md=md, note='%s: underbarrel tube F %.1f..%.1f, opens %.1f cm, round %.1f cm' % (cls, rear[0], front[0], travel, rlen))

def inject_m203(text, geo):
    import re
    for fn in ('AxisL', 'AxisU', 'FrameFront', 'TubeRear', 'TubeFront', 'TravelOf', 'RoundLen', 'RoundSeat'):
        a = 'clearscope static double %s(int gun) { return ' % fn
        if text.count(a) != 1: raise SystemExit('rsm geo: %s' % fn)
        text = text.replace(a, a + 'gun == 3 ? %.3f : ' % geo[fn])
    a = 'clearscope static Vector3 FwdHook(int gun) { return '
    if text.count(a) != 1: raise SystemExit('rsm geo: FwdHook')
    return text.replace(a, a + 'gun == 3 ? (%.4f, %.4f, %.4f) : ' % tuple(geo['FwdHook']))

# ================================================================================ the Railgun's scope (rsq/scope.zs, RSQ_ScopeTable row 3)
# BD22 VR's scope on the railgun's own glass (railgun_wm.md3 'scopeglass'): the view down the bore rendered into the glass,
# 1x with the collimated dot or 3x (the second button picks: RSVP_Gun scope3x). Lens, Up and the glass's half-extent
# measured as BD22 measured its own (rgeo through the chain; Radius = |d xyz / d uv| / 2 by least squares).
def make_scope(RSW, fbxfit, g, d, q, shift):
    FL = chain_fns(fbxfit)
    S = gun_surfaces(RSW, g['prop'], d)
    names = [s_['name'].lower() for s_ in S]; fr = d['frame']; shift = np.asarray(shift, float)
    gi = names.index('scopeglass')
    V = S[gi]['xyz'][fr]; uv = S[gi]['st']
    Fv = FL(V, q, shift)
    c = V.mean(0)
    lens = Fv.mean(0)
    axis = unit(FL(c + np.array([1.0, 0, 0]), q, shift)[0] - FL(c, q, shift)[0])
    up = unit(FL(c + np.array([0, 0, 1.0]), q, shift)[0] - FL(c, q, shift)[0])
    # the glass is mapped 0..1 across its disc (gun_surfaces): the picture spans its whole width
    radius = float((np.ptp(Fv[:, 1]) + np.ptp(Fv[:, 2])) / 4)
    return dict(Lens=lens, Axis=axis, Up=up, Radius=radius, GlassSurface=gi, Mag=3.0, AltToggle=False, ModeCVar='rsq_scope2_railgun')

def inject_scope(text, row, cls):
    import re
    lit_ = dict(Lens='v4', Axis='v4', Up='v4', Radius='f4', GlassSurface='i', Mag='f4', AltToggle='b', ModeCVar='n')
    for fn, kind in lit_.items():
        m = re.search(r'clearscope static \w+ %s\(int i\)\s*\{\n' % fn, text)
        if not m: raise SystemExit('scope: %s' % fn)
        text = text[:m.end()] + '\t\tif (i == 3)\treturn %s;\t// Vanilla+ %s (tools/lib/rsrrows.py)\n' % (lit2(kind, row[fn]), cls) + text[m.end():]
    m = re.search(r'clearscope static int Index\(Weapon w\)\s*\{\s*if \(!w\)\s*return 0;\n', text)
    return text[:m.end()] + "\t\tif (w is '%s')\treturn 3;\t// Vanilla+: its own glass, before any alias\n\t\tif (w is 'RSVP_Gun')\treturn 0;\n" % cls + text[m.end():]
