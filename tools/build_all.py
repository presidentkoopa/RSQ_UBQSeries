#!/usr/bin/env python3
"""build_all.py -- build_all.sh for any machine with Python 3 (Windows included; no zip tool needed).

    python tools/build_all.py              every mod
    python tools/build_all.py Whip Wheel   just those folders

Packs each mod folder into pk3/ with EXACTLY the include lists build_all.sh uses (keep the two in step).
Paths inside the pk3 always use forward slashes (PowerShell's Compress-Archive writes backslashes on older
versions, which the engine does not read)."""
import os, sys, zipfile, fnmatch

HUB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HUB, 'pk3')

PACK_LIST_FILES = ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'TRNSLATE.txt', 'KEYCONF.txt', 'MENUDEF.txt',
                   'MODELDEF.txt', 'SNDINFO.txt', 'MASSDEF.txt', 'ANIMDEFS.txt', 'TEXTURES.txt', 'GLDEFS.txt',
                   'RSQTRFIT.txt', 'RSQTRLAY.txt', 'RSQMLBTN.txt', 'CREDITS.txt']

# folder -> (pk3 name, mode, spec)
#   'list': the named files and folders (missing ones skipped)
#   'all' : everything in the folder except the exclude patterns
#   'sub' : everything inside a subfolder; spec (subfolder, [files from the mod folder's root, e.g. README.md])
MODS = {
    'DistanceGrab': ('RSQ_DistanceGrab.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'sprites', 'sounds', 'models/rsqdg']),
    'TacticalRig':  ('RSQ_TacticalRig.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'sprites', 'sounds', 'models/rsqtr']),
    'SlowMo':       ('RSQ_SlowMo.pk3', 'list', PACK_LIST_FILES + ['README.md', 'zscript', 'graphics', 'textures', 'sprites', 'sounds', 'models/rsqsm']),
    'ShieldSaw':    ('RSQ_ShieldSaw.pk3', 'all', ['docs/*', 'tools/*', '*.sh', '.gitignore', 'HANDOFF.md', 'README_draft.md']),
    'QuestSaber':   ('RSQ_Saber.pk3', 'all', ['docs/*', '.gitignore', 'README_draft.md']),
    'LaserSight':   ('RSQ_LaserSight.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt',
                     'MODELDEF.txt', 'CREDITS.txt', 'README.md', 'VOXELDEF.txt', 'VOXELDEF.sets', 'zscript', 'sprites', 'graphics', 'models/rsqls',
                     'MODELDEF.rods', 'TEXTURES.rsqls', 'GLDEFS.rsqls', 'shaders']),   # MODELDEF.rods .. shaders: the main hand's md3 beam and its looks (LaserSight/tools/gen_beams.py --rods, 2026-12-15)
    'Controls':     ('RSQ_Controls.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'README.md', 'CREDITS.txt', 'zscript', 'maps', 'textures', 'flats', 'music']),   # music: the Tutorial's song (2026-12-16); 2026-11-27: How To Play and RSQoopaControls (its .cfg goes beside the pk3, CFG_BESIDE); maps: the Tutorial, maps/RSQCLASS.wad (tools/classroom)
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
                     'SNDINFO.txt', 'MODELDEF.txt', 'CREDITS.txt', 'README.md', 'zscript', 'sounds', 'models', 'sprites']),
    'Wheel':        ('RSQ_Wheel.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'KEYCONF', 'MENUDEF.txt',
                     'SNDINFO.txt', 'MODELDEF.txt', 'TEXTURES.txt', 'WRPALS.txt', 'WRFONTS.txt', 'CREDITS.txt', 'README.md',
                     'zscript', 'sounds', 'models', 'sprites', 'graphics']),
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
                     'VOXELDEF.txt', 'voxels', 'sounds', 'MODELDEF.torch']),
    'Environment':  ('RSQ_Environment.pk3', 'all', ['tools/*', 'docs/*']),   # World, Ambience and Weather: FancyWorld, Universal Ambience, Ambient Decorations and Universal Rain and Snow, rebuilt and merged (2026-12-16)
    'Droplets':     ('RSQ_Droplets.pk3', 'all', ['tools/*', '*.sh', '*.pk3']),   # Droplets 1.3.1 (Josh771) rebuilt: drops are particles, marks are painted into canvas tiles (2026-12-16)
    'TextureLights': ('RSQ_TextureLights.pk3', 'all', ['tools/*', '*.sh', '*.pk3']),   # Texture Lights (Marisa Kirisame) rebuilt: lamps by arithmetic, lamps that glow in the dark and light painted onto the room, with dynamic lights off (2026-12-16)
    'Graveyard':    ('RSQ_Graveyard.pk3', 'all', ['.gitignore', 'tools/*', 'add-ons/*', 'docs/*']),   # m8f's Graveyard (GPLv3), RSQ Edition: the whole folder ships (copying.txt, credits.txt, README.md included)
    'Gore':         ('RSQ_Optimization.pk3', 'list', ['zscript.txt', 'MAPINFO.txt', 'CVARINFO.txt', 'MENUDEF.txt', 'README.md', 'MODELDEF.residue', 'MODELDEF.residuebw', 'MODELDEF.chunks', 'MODELDEF.chunksbw', 'MODELDEF.fx', 'MODELDEF.rounds', 'TEXTURES.residue', 'ANIMDEFS.residue', 'GLDEFS.residue', 'TEXTURES.residuebw', 'ANIMDEFS.residuebw', 'GLDEFS.residuebw', 'ANIMDEFS.paint', 'TEXTURES.paint', 'GLDEFS.paint', 'GLDEFS.skins', 'MODELDEF.paint', 'shaders', 'zscript', 'graphics', 'models']),   # RSQ_Optimization (formerly RSQ_Gore; renamed 2026-12-03): same list as Gore/build.sh; tools/ and generated/ never ship. NOT installed until the owner signs off the look
    'Monsters':     ('RSQ_Monsters.pk3', 'all', ['*.md', '.gitignore', 'EXCLUDED.txt', 'ELITE_SYSTEMS.txt', 'docs/*', 'tools/*']),   # RS Monsters (owner's), Quest edition; tools/: the recolour bake and its rig probes (2026-11-13), never shipped
    'GunBonsaiOffhandVR': ('RSQ_GunBonsaiVR.pk3', 'all', ['.git*', 'build.ps1', 'NOTES.md', 'readme.txt', 'README_draft.md', 'tools/*', 'docs/*', '*.pk3']),  # readme.txt: the old pre-README notes (0.99a item 30), not shipped; README_draft.md: not yet approved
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


def build(folder):
    name, mode, spec = MODS[folder]
    src = os.path.join(HUB, SOURCE.get(folder, folder))
    out = os.path.join(OUT, name)
    entries = []
    if folder in ('Gore', 'Droplets'):
        # one blood shader: RSQ Optimization's painted blood is drawn by RSQ Droplets' tile shader (owner 2026-12-17 00:55)
        import subprocess
        subprocess.run([sys.executable, os.path.join(HUB, 'Gore', 'tools', 'paint_shader.py')], check=True)
    if mode == 'list':
        # the tooltip panel's text and icon (tools/rsmenu/menutool.py tips) ship with every listed pack that has them
        for item in spec + [x for x in ('language.rstips', 'graphics/rstip') if x not in spec and not ('graphics' in spec and x.startswith('graphics/'))]:
            p = os.path.join(src, item)
            if os.path.isfile(p):
                entries.append((p, item))
            elif os.path.isdir(p):
                entries += [(f, item + '/' + r) for f, r in walk(p)]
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
    print('built pk3/%s (%d files)' % (name, len(entries)))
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
    # THE SHARED CORE (tools/core/stamp.py, 2026-11-24): no pk3 is built while a stamped copy differs from its master --
    # the hand sync, ONE STANDARD THROW (tools/core/throw_template.zs, 2026-12-07: every throwing mod's copy and BD22 VR's
    # when its repo is beside this one) and the gesture readers
    import subprocess
    if subprocess.run([sys.executable, os.path.join(HUB, 'tools', 'core', 'stamp.py'), '--check']).returncode != 0:
        sys.exit('not built: the shared core has drifted (see above)')
    want = sys.argv[1:] or list(MODS) + EXTRA
    for m in want:
        if m in EXTRA:
            build_art()
            continue
        if m not in MODS:
            sys.exit('unknown mod folder: %s (one of: %s)' % (m, ', '.join(list(MODS) + EXTRA)))
        build(m)
