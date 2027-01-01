#!/usr/bin/env python3
"""build_all.py -- build_all.sh for any machine with Python 3 (Windows included; no zip tool needed).

    python tools/build_all.py              every mod
    python tools/build_all.py Whip Wheel   just those folders

Packs each mod folder into pk3/ with EXACTLY the include lists build_all.sh uses (keep the two in step).
Paths inside the pk3 always use forward slashes (PowerShell's Compress-Archive writes backslashes on older
versions, which the engine does not read)."""
import os, sys, zipfile, fnmatch

HUB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get('RSQ_OUT') or os.path.join(HUB, 'pk3')   # RSQ_OUT: build somewhere else (a test), leaving pk3/ alone

# packs no longer in use: they build into OLD/, so pk3/ holds only what is current (owner 2026-12-25)
OLD_PACKS = {'RSQ_%s.pk3' % n for n in ('GlowInTheDark', 'TextureLights', 'Melee', 'ShieldSaw', 'TacticalRig', 'GunCards')}
OLD = os.environ.get('RSQ_OUT') or os.path.join(HUB, 'OLD')

PACK_LIST_FILES = ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'TRNSLATE.txt', 'KEYCONF.txt', 'MENUDEF.txt',
                   'MODELDEF.txt', 'SNDINFO.txt', 'MASSDEF.txt', 'ANIMDEFS.txt', 'TEXTURES.txt', 'GLDEFS.txt',
                   'RSQTRFIT.txt', 'RSQTRLAY.txt', 'RSQMLBTN.txt', 'CREDITS.txt']

# folder -> (pk3 name, mode, spec)
#   'list': the named files and folders (missing ones skipped)
#   'all' : everything in the folder except the exclude patterns
#   'sub' : everything inside a subfolder; spec (subfolder, [files from the mod folder's root, e.g. README.md])
#   'over': this folder's list laid OVER another mod exactly as that mod ships; spec (the other folder, [this folder's list]).
#           Lumps both have are merged (merge(), below), so neither folder holds a copy of the other's text.
MODS = {
    'DistanceGrab': ('RSQ_DistanceGrab.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'sprites', 'sounds', 'models/rsqdg']),
    'TacticalRig':  ('RSQ_TacticalRig.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'sprites', 'sounds', 'models/rsqtr']),
    'SlowMo':       ('RSQ_SlowMo.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'textures', 'sprites', 'sounds', 'models/rsqsm']),
    'Avatar':       ('RSQ_Avatar.pk3', 'all', ['tools/*', 'docs/*', 'poses/*', 'bd22/*', '*.sh', '.gitignore', 'HANDOFF.md', 'NEXT_LANE_PROMPT.md', 'SKINS_FROM_ANOTHER_MOD.md', 'models/rsqav/fit/*', '*.rsqavfit']),   # (the outfits' pictures are RSQ_Avatar_Skins.pk3: Avatar/tools/fits_pack.py) RSQ Avatar: ITS OWN MOD since 2026-12-21 20:17 (owner: "avatar is a separate mod", holsters on the body).
                     # It was an 'over' pack laid on TacticalRig; the folder now holds everything it ships, its own copy of the Rig's holster code under the Rig's names included (zscript/rsqtr, models/rsqtr ...),
                     # so every rule, the rsqtr_ settings and what other mods ask by name carry over. TacticalRig/ is untouched and no longer built into it. Never load the two packs together.
    'ShieldSaw':    ('RSQ_ShieldSaw.pk3', 'all', ['docs/*', 'tools/*', '*.sh', '.gitignore', 'HANDOFF.md', 'README_draft.md']),
    'QuestSaber':   ('RSQ_Saber.pk3', 'all', ['docs/*', '.gitignore', 'README_draft.md']),
    'LaserSight':   ('RSQ_LaserSight.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt',
                     'MODELDEF.txt', 'CREDITS.txt', 'README.md', 'VOXELDEF.txt', 'VOXELDEF.sets', 'zscript', 'sprites', 'graphics', 'models/rsqls',
                     'MODELDEF.rods', 'TEXTURES.rsqls', 'GLDEFS.rsqls', 'shaders']),   # MODELDEF.rods .. shaders: the main hand's md3 beam and its looks (LaserSight/tools/gen_beams.py --rods, 2026-12-15)
    'Controls':     ('RSQ_Controls.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'README.md', 'CREDITS.txt', 'TEXTURES.txt', 'ANIMDEFS.txt', 'MODELDEF.txt', 'SNDINFO.txt', 'GLDEFS.txt', 'GLDEFS.letters', 'MODELDEF.letters', 'shaders', 'glstuff', 'graphics', 'models', 'sounds', 'zscript', 'maps', 'textures', 'flats', 'music']),   # music: the Tutorial's song (2026-12-16); 2026-11-27: How To Play and RSQoopaControls (its .cfg goes beside the pk3, CFG_BESIDE); maps: the Tutorial, maps/RSQCLASS.wad (tools/classroom)
    'PlayLog':      ('RSQ_PlayLog.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'README.md', 'zscript']),   # step 4 (2026-11-24): real play to a file, for tuning
    'Grapple':      ('RSQ_Grapple.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'KEYCONF.txt',
                     'SNDINFO.txt', 'TRNSLATE.txt', 'CREDITS.txt', 'README.md', 'zscript', 'sprites', 'sounds']),   # Grapple 2.0 (2026-11-13): no models
    'VisualRewards': ('RSQ_VisualRewards.pk3', 'sub', ('pk3', ['README.md'])),   # HP bars + damage numbers + Kill Rewards (was TopHPBars / RSQ_HPBars.pk3)
    'Score':        ('RSQ_Score.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'SNDINFO.txt', 'TEXTCOLO.txt', 'TRNSLATE.txt',
                     'MENUDEF.txt', 'RSSCFON.fon2', 'RSSCFN2.fon2', 'CREDITS.md', 'README.md', 'zscript', 'sounds', 'graphics', 'fonts',
                     'sprites', 'MODELDEF.txt', 'models']),   # sprites/rscrit: Critical Hits' FX, from Mikk-'s Critical Shots (11-17); MODELDEF + models/rsqsc: the life crate's loot beam (tools/lifebeam, 12-14)
    'Miniboss':     ('RSQ_Miniboss.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'CREDITS.txt', 'README.md', 'MODELDEF.txt', 'VOXELDEF.txt',
                     'TRNSLATE.txt', 'SNDINFO.txt', 'KEYCONF.txt', 'DECORATE.txt', 'CVARINFO.ldlite', 'MENUDEF.ldlite', 'SNDINFO.ldlite',
                     'LANGUAGE.ldlite', 'GLDEFS.ldlite', 'CREDITS.ldlite', 'zscript', 'graphics', 'models', 'sprites', 'voxels', 'decorate', 'filter', 'sounds']),   # TRNSLATE / SNDINFO / KEYCONF: mk_champions; DECORATE, *.ldlite, decorate, filter, sounds: LegenDoom Lite (2026-11-23)
    'Whip':         ('RSQ_Whip.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'KEYCONF.txt',
                     'SNDINFO.txt', 'MODELDEF.txt', 'GLDEFS.txt', 'RSQAVHND.txt', 'CREDITS.txt', 'README.md', 'zscript', 'sounds', 'models', 'sprites']),   # GLDEFS: the chain whip's handle glow map (2026-12-23)
    'Wheel':        ('RS_Wheel.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'KEYCONF', 'MENUDEF.txt',
                     'SNDINFO.txt', 'MODELDEF.txt', 'TEXTURES.txt', 'WRPALS.txt', 'WRFONTS.txt', 'WRSETS.txt', 'CREDITS.txt', 'README.md',
                     'zscript', 'sounds', 'models', 'sprites', 'graphics']),
    'Gadgets':      ('RSQ_Gadgets.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'KEYCONF.txt', 'SNDINFO.txt', 'MODELDEF.txt', 'MODELDEF.forged', 'GLDEFS.txt', 'GLDEFS.forged', 'GLDEFS.looks', 'GLDEFS.holo', 'MODELDEF.holo', 'RSQAVHND.txt', 'TEXTURES.txt', 'TEXTURES.looks', 'CREDITS.txt', 'README.md', 'language.rstips', 'zscript', 'shaders', 'models', 'sprites', 'sounds', 'graphics']),   # the tools you hold, throw and put down
    'GunCards':     ('RSQ_GunCards.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt',
                     'MODELDEF.txt', 'TEXTURES.txt', 'GLDEFS.txt', 'VOXELDEF.txt', 'CREDITS.txt', 'README.md', 'zscript', 'models',
                     'sprites', 'graphics', 'voxels', 'shaders']),   # GLDEFS + shaders: Card Effects (2026-12-15, cardfx.zs)
    'Grenade':      ('RSQ_Grenade.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'KEYCONF.txt', 'MODELDEF.txt', 'MODELDEF.kinds.txt',
                     'MODELDEF.guncards.txt', 'RSQGCOFF.txt',
                     'SNDINFO.txt', 'TRNSLATE.txt', 'DECALDEF.txt', 'CREDITS.txt', 'README.md', 'zscript', 'models', 'sounds',
                     'sprites', 'graphics', 'TEXTURES.txt', 'GLDEFS.txt', 'shaders']),   # TEXTURES/GLDEFS/shaders: the extra blast looks (vx.zs, tools/gen_vx.py)   # DECALDEF + graphics/: the explosions' wall scorch (11-09); MODELDEF.guncards.txt,
                                                # RSQGCOFF.txt, models/rsqgn/gcmc: Gun Cards' small card in the off hand (11-16,
                                                # GunCards/tools/gen_modelcard.py; was the RSQ_GunCards_Grenade.pk3 bridge)
    'Melee':        ('RSQ_Melee.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'MODELDEF.txt', 'KEYCONF.txt', 'RSQMLBTN.txt',
                     'SNDINFO.txt', 'LANGUAGE.txt', 'CREDITS.txt', 'README.md', 'zscript', 'models', 'sounds', 'sprites', 'credits']),
    'GlowInTheDark': ('RSQ_GlowInTheDark.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'KEYCONF.txt', 'GLDEFS.txt',
                     'CREDITS.txt', 'README.md', 'zscript', 'sprites', 'graphics', 'rsqne', 'shaders', 'filter', 'TEXTURES.rsqne_packs',
                     'CVARINFO.ddz', 'MENUDEF.ddz', 'DarkDoomZ']),   # from SOURCE (gitd_experimental); DarkDoomZ (Caligari87, zlib) built in
    'FlashFlare':   ('RSQ_FnF.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'MODELDEF.txt',
                     'SNDINFO.txt', 'CREDITS.txt', 'README.md', 'zscript', 'models', 'sprites', 'graphics',
                     'VOXELDEF.txt', 'voxels', 'sounds', 'MODELDEF.torch', 'RSQAVHND.txt']),
    'PortalGun':    ('RSQ_PortalGun.pk3', 'all', ['tools/*', 'renders/*', '*.sh', '*.pk3']),   # RSQ Portal Gun (2026-12-24)
    'Environment':  ('RSQ_Environment.pk3', 'all', ['tools/*', 'docs/*']),   # World, Ambience and Weather: FancyWorld, Universal Ambience, Ambient Decorations and Universal Rain and Snow, rebuilt and merged (2026-12-16)
    'ArcadeSystems': ('RSQ_ArcadeSystems.pk3', 'all', ['renders/*', '*.sh', '*.pk3']),   # RSQ Arcade Systems (2026-12-22): ArcadeSystems/build.sh checks its words first (tools/arcade/words.py)
    'Companion':    ('RSQ_Companion.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'MODELDEF.txt', 'MODELDEF.gun', 'MODELDEF.lamp', 'MODELDEF.wrist', 'MODELDEF.std', 'RSQCOSTD.txt', 'MODELDEF.sets', 'RSQCOSET.txt', 'ANIMDEFS.txt', 'TEXTURES.txt', 'RQCMOVES.txt', 'SNDINFO.txt', 'CREDITS.txt', 'README.md',
                     'zscript', 'models', 'sprites', 'graphics', 'sounds']),   # RSQ Companion (2026-12-23): a second marine in RSQ Avatar's body; models/, MODELDEF.txt and gen_avatar.zs are made by Companion/tools/wear_avatar.py
    'Droplets':     ('RSQ_Droplets.pk3', 'all', ['tools/*', '*.sh', '*.pk3']),   # Droplets 1.3.1 (Josh771) rebuilt: drops are particles, marks are painted into canvas tiles (2026-12-16)
    'TextureLights': ('RSQ_TextureLights.pk3', 'all', ['tools/*', '*.sh', '*.pk3']),   # Texture Lights (Marisa Kirisame) rebuilt: lamps by arithmetic, lamps that glow in the dark and light painted onto the room, with dynamic lights off (2026-12-16)
    'Graveyard':    ('RSQ_Graveyard.pk3', 'all', ['.gitignore', 'tools/*', 'add-ons/*', 'docs/*']),   # m8f's Graveyard (GPLv3), RSQ Edition: the whole folder ships (copying.txt, credits.txt, README.md included)
    'Gore':         ('RSQ_Optimization.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'README.md', 'MODELDEF.residue', 'MODELDEF.residuebw', 'MODELDEF.chunks', 'MODELDEF.chunksbw', 'MODELDEF.fx', 'MODELDEF.rounds', 'TEXTURES.residue', 'ANIMDEFS.residue', 'GLDEFS.residue', 'TEXTURES.residuebw', 'ANIMDEFS.residuebw', 'GLDEFS.residuebw', 'ANIMDEFS.paint', 'TEXTURES.paint', 'GLDEFS.paint', 'GLDEFS.skins', 'GLDEFS.firesky', 'TEXTURES.firesky', 'MODELDEF.paint', 'shaders', 'zscript', 'graphics', 'models']),   # RSQ_Optimization (formerly RSQ_Gore; renamed 2026-12-03): same list as Gore/build.sh; tools/ and generated/ never ship. NOT installed until the owner signs off the look
    'Monsters':     ('RSQ_Monsters.pk3', 'all', ['*.md', '.gitignore', 'EXCLUDED.txt', 'ELITE_SYSTEMS.txt', 'docs/*', 'tools/*']),   # RS Monsters (owner's), Quest edition; tools/: the recolour bake and its rig probes (2026-11-13), never shipped
    'GunBonsaiOffhandVR': ('RSQ_GunBonsaiVR.pk3', 'all', ['.git*', 'build.ps1', 'NOTES.md', 'readme.txt', 'README_draft.md', 'tools/*', 'docs/*', '*.pk3']),  # ONE MOD (owner 2026-12-23: "we merged GB into GBOVR"): Gun Bonsai's own files stand in the folder; zscript.txt is Gun Bonsai's, zscript.zz-rsq ours, compiled after it. readme.txt: the old pre-README notes (0.99a item 30), not shipped; README_draft.md: not yet approved
}


# a pack built from somewhere other than its own folder. RSQ_GlowInTheDark.pk3 ships from the lab's gitd_experimental
# (neon lines, room glow, liquids; gen_rsmenu.sh stamps it there); the GlowInTheDark folder is the older build and once
# overwrote the shipped pack (2026-12-16).
SOURCE = {'GlowInTheDark': 'lab/fx_lab/experimental/gitd_experimental'}


def walk(root):
    for d, _, files in os.walk(root):
        for f in files:
            full = os.path.join(d, f)
            yield full, os.path.relpath(full, root).replace(os.sep, '/')


def excluded(rel, pats):
    return any(fnmatch.fnmatch(rel, p) or fnmatch.fnmatch(rel.split('/')[0], p) for p in pats)


def listed(src, spec):
    """a 'list' pack's entries: [(file on disk, path in the pk3)]"""
    entries = []
    # the tooltip panel's text and icon (tools/rsmenu/menutool.py tips) ship with every listed pack that has them
    for item in spec + [x for x in ('language.rstips', 'graphics/rstip') if x not in spec and not ('graphics' in spec and x.startswith('graphics/'))]:
        p = os.path.join(src, item)
        if os.path.isfile(p):
            entries.append((p, item))
        elif os.path.isdir(p):
            entries += [(f, item + '/' + r) for f, r in walk(p)]
    return entries


# 'over': the lumps two mods both ship, made one. Everything else must not collide (a file of one silently
# replacing the other's would be a bug nobody sees).
OVER_JOIN = ('CVARINFO.txt', 'MENUDEF.txt', 'MODELDEF.txt', 'CREDITS.txt', 'language.rstips')   # the base's text, then this mod's
OVER_OWN = ('README.md',)                                                                        # this mod's replaces the base's


def handlers(text, where):
    import re
    m = re.findall(r'^[ \t]*AddEventHandlers[ \t]*=[ \t]*(.*)$', text, re.M)
    if len(m) != 1:
        sys.exit('%s: expected exactly one AddEventHandlers line, found %d' % (where, len(m)))
    return m[0], [x.strip().strip('"') for x in m[0].split(',') if x.strip()]


def merge(rel, base, own, where):
    """the one lump two mods both ship -> its merged text"""
    import re
    if rel in OVER_OWN:
        return own
    if rel in OVER_JOIN:
        return base.rstrip('\n') + '\n\n' + own
    if rel == 'zscript.txt':
        # one compile, one version line: the base's includes, then this mod's
        ver = lambda t: re.search(r'^\s*version\s+"([^"]+)"', t, re.M)
        vb, vo = ver(base), ver(own)
        if not vb or not vo or vb.group(1) != vo.group(1):
            sys.exit('%s: zscript.txt versions differ (%s / %s)' % (where, vb and vb.group(1), vo and vo.group(1)))
        return base.rstrip('\n') + '\n\n' + own.replace(vo.group(0), '', 1).lstrip('\n')
    if rel == 'MAPINFO.txt':
        # one handler list. Hand syncs first (tools/handsync: before anything moves the pawn), the base's handlers,
        # then this mod's: it runs after the base each tic and may overrule what the base just showed.
        line, hb = handlers(base, where + ' (base)')
        _, ho = handlers(own, where)
        rest = re.sub(r'//[^\n]*', '', own)
        rest = re.sub(r'AddEventHandlers[^\n]*', '', rest)
        if re.sub(r'\s', '', rest).lower() != 'gameinfo{}':
            sys.exit('%s: MAPINFO.txt holds more than its event handlers; merge() does not carry that over yet' % where)
        sync = lambda h: h.endswith('_HandSync')
        both = [h for h in hb if sync(h)] + [h for h in ho if sync(h)] + [h for h in hb if not sync(h)] + [h for h in ho if not sync(h)]
        return base.replace(line, ', '.join('"%s"' % h for h in both), 1)
    sys.exit('%s: both mods ship %s and merge() has no rule for it' % (where, rel))


def build(folder):
    name, mode, spec = MODS[folder]
    src = os.path.join(HUB, SOURCE.get(folder, folder))
    out = os.path.join(OLD if name in OLD_PACKS else OUT, name)
    entries = []
    made = {}     # path in the pk3 -> text made here (an 'over' pack's merged lumps)
    if folder in ('Gore', 'Droplets'):
        # one blood shader: RSQ Optimization's painted blood is drawn by RSQ Droplets' tile shader (owner 2026-12-17 00:55)
        import subprocess
        subprocess.run([sys.executable, os.path.join(HUB, 'Gore', 'tools', 'paint_shader.py')], check=True)
    if mode == 'list':
        entries = listed(src, spec)
    elif mode == 'over':
        under, own = spec
        bname, bmode, bspec = MODS[under]
        if bmode != 'list':
            sys.exit('%s: an over pack needs a list pack under it (%s is %s)' % (folder, under, bmode))
        base = dict((r, f) for f, r in listed(os.path.join(HUB, SOURCE.get(under, under)), bspec))
        mine = dict((r, f) for f, r in listed(src, own))
        read = lambda f: open(f, encoding='utf-8').read()
        for r in sorted(set(base) & set(mine)):
            made[r] = merge(r, read(base[r]), read(mine[r]), folder)
        entries = [(f, r) for r, f in list(base.items()) + list(mine.items()) if r not in made]
    elif mode == 'all':
        entries = [(f, r) for f, r in walk(src) if not excluded(r, spec)]
    else:
        sub, extra = spec if isinstance(spec, tuple) else (spec, [])
        entries = list(walk(os.path.join(src, sub)))
        entries += [(os.path.join(src, f), f) for f in extra if os.path.isfile(os.path.join(src, f))]
    entries.sort(key=lambda e: e[1])
    if os.path.exists(out):
        os.remove(out)
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for f, r in entries:
            z.write(f, r)
        for r in sorted(made):
            z.writestr(r, made[r])
    print('built %s/%s (%d files)' % ('OLD' if name in OLD_PACKS else 'pk3', name, len(entries) + len(made)))
    for rel in CFG_BESIDE.get(folder, []):
        import shutil
        shutil.copyfile(os.path.join(src, rel), os.path.join(OUT, os.path.basename(rel)))
        print('copied pk3/%s' % os.path.basename(rel))


# files that ship BESIDE a mod's pk3, not in it: RSQ Controls' console script (the console's exec reads a file on disk,
# never a pk3 lump: gzdoom qzd17.3 src/common/console/c_dispatch.cpp:1019-1029)
CFG_BESIDE = {}   # owner 2026-11-27 15:50: no console script ships ("i don do shit in console in vr")


# MonsterRecolour: the painted colour art for RSQ Monsters, one pk3 per colour (pk3/RSQ_BDXMTiers_<Colour>.pk3), built
# by tools/build_monster_art.py from whatever is painted in MonsterRecolour/rsrecolour/ (2026-11-13).
EXTRA = ['MonsterRecolour']


def build_art():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build_monster_art as bma
    bm = bma.read_brightmaps()
    fx = bma.fxlab()
    for c in bma.COLOURS:
        bma.build(c, bm, fx)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(OLD, exist_ok=True)
    # THE SHARED CORE (tools/core/stamp.py, 2026-11-24): no pk3 is built while a stamped copy differs from its master --
    # the hand sync, ONE STANDARD THROW (tools/core/throw_template.zs, 2026-12-07: every throwing mod's copy and BD22 VR's
    # when its repo is beside this one) and the gesture readers
    import subprocess
    if subprocess.run([sys.executable, os.path.join(HUB, 'tools', 'core', 'stamp.py'), '--check']).returncode != 0:
        sys.exit('not built: the shared core has drifted (see above)')
    if subprocess.run([sys.executable, os.path.join(HUB, 'Avatar', 'tools', 'no_small_glove.py'), 'check']).returncode != 0:      # (2027-01-01, the owner: the small glove "should not be there at all")
        sys.exit('not built: the small glove is back (see above)')
    want = sys.argv[1:] or list(MODS) + EXTRA
    for m in want:
        if m in EXTRA:
            build_art()
            continue
        if m not in MODS:
            sys.exit('unknown mod folder: %s (one of: %s)' % (m, ', '.join(list(MODS) + EXTRA)))
        build(m)
    # RSQ_Avatar.pk3 is the body WITH Melee and ShieldSaw in it (the owner, 2026-12-24 15:05: "RSQ avatar has mele and shields"): Avatar/tools/for_sets.py writes it over the body alone
    if {'Avatar', 'Melee', 'ShieldSaw', 'DistanceGrab'} & set(want):
        subprocess.run([sys.executable, os.path.join(HUB, 'Avatar', 'tools', 'for_sets.py')], check=True)
