#!/usr/bin/env python3
"""TOOL ONLY. Sounds and effect pictures for the gadgets out of the owner's own libraries (his word, 2026-12-24 14:43: "sounds and visuals from RS COMBATFX AND
RS BALLISTICS, or FnF or Lightsaber or whip"). Nothing is made here: a sound is copied, one channel (it must be placeable), a picture as it is.

    wells.py        needs RS_CombatFX and RS_Ballistics beside this repository's clone (WELLS: where they are); writes sounds/rsqga, sprites/rsqga and the block
                    between the two marks in SNDINFO.txt"""
import glob, os, re, shutil, struct, subprocess, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(HERE, '..'); W = os.environ.get('WELLS', '/home/claude')
C, B, S = os.path.join(W, 'rs_combatfx'), os.path.join(W, 'rs_ballistics', 'sounds', 'rsb'), os.path.join(G, '..', 'QuestSaber', 'sounds', 'ubqs')
H = os.path.join(G, '..', 'lab', 'fx_lab', 'hits', 'sprites', 'rsqfxh')
SND = [  # logical name, lump, file, what it is for
    ('cannon', 'QGACANN', C + '/sounds/launcher/fire/RKTFIRE.ogg', 'the cannon'),
    ('fire', 'QGAFIR1', C + '/sounds/smg/fire/SMGFIRE.ogg', 'the light sentry'),
    ('heavy', 'QGAHEAV', C + '/sounds/chaingun/fire/MGFIRE.ogg', 'the heavy sentry'),
    ('spinup', 'QGASPUP', C + '/sounds/chaingun/spinup/MGSPINU.ogg', 'barrels starting'),
    ('spin', 'QGASPIN', C + '/sounds/chaingun/spin/CHGNSPIN.wav', '... turning (looped)'),
    ('spindown', 'QGASPDN', C + '/sounds/chaingun/spindown/MGSPIND.ogg', '... stopping'),
    ('motor', 'QGAMOTR', C + '/sounds/chaingun/idle/CG_MOTOR.ogg', "the car's motor (looped)"),
    ('pin', 'QGAPIN', C + '/sounds/shotgun/unsorted/RIFCL_CLIK.ogg', "the wall charge's ring"),
    ('cage', 'QGACAGE', C + '/sounds/rifle/unsorted/LLIDOP.ogg', "the emergency button's cage"),
    ('click', 'QGACLIK', C + '/sounds/shared/dry/loaclick.ogg', 'the detonator, the remote, the scanner'),
    ('blip', 'QGABLIP', C + '/sounds/bfg/unsorted/bfg_beep.ogg', 'the scanner has something'),
    ('tick', 'QGATICK', C + '/sounds/rifle/unsorted/HDMRSmolScope.ogg', '... and has nothing'),
    ('rocket', 'QGARKT1', C + '/sounds/launcher/unsorted/rlaunch1.wav', 'the missile head'),
    ('light', 'QGALITE', B + '/flame/flamer_start.ogg', 'the burner lights'),
    ('burn', 'QGABURN', B + '/flame/flamer_loop.ogg', '... and burns (looped)'),
    ('flame', 'QGAFLM1', B + '/flame/flamer_blast.ogg', 'the flame head'),
    ('shock', 'QGASHK1', B + '/impact_electric/electro7.ogg', 'the shock head'),
    ('bang', 'QGABNG1', B + '/blast/med1.ogg', "a blast, when RSQ Grenade is not there to make its own"),
    ('beamon', 'QGABMON', S + '/fonts/f02/on1.wav', "the laser mine's beam: the lightsaber's"),
    ('beamhum', 'QGABMHM', S + '/fonts/f02/hum.wav', '... its hum (looped)'),
    ('beamoff', 'QGABMOF', S + '/fonts/f02/off1.wav', '... out'),
]
PIC = [  # sprite, library folder/id, what. H/: RSQ FX Lab Hits' (lab/fx_lab/hits; his word 14:48: "or RSQ LabFX Hits / Guns"), with their own offsets
    ('QGVF', 'H/HXO2', 'what burns'), ('QGVG', 'H/HXG2', "the burner's ring"), ('QGVH', 'H/HXG3', '... its tall ones'), ('QGVE', 'H/HXG4', '... its embers on the floor'), ('QGVL', 'H/HXL1', 'where a shock strikes'),
    ('QGVK', 'H/HXX4', 'sparks off a shell, a car, a ring pulled'), ('QGVP', 'H/HXI1', "the shield's panes"), ('QGVJ', 'fire/RSI5', "the flame head's jet"), ('QGVX', 'explosions/RSE1', 'a blast'), ('QGVS', 'blast/JSMO', 'smoke'),
]


def put(src, dst):
    """a picture as it is, with where it hangs written into it: by its middle"""
    d = open(src, 'rb').read(); w, h = struct.unpack('>II', d[16:24]); q, o = 8, [d[:8]]
    while q < len(d):
        n = struct.unpack('>I', d[q:q + 4])[0]; t = d[q + 4:q + 8]
        if t != b'grAb': o.append(d[q:q + 12 + n])
        if t == b'IHDR': b = b'grAb' + struct.pack('>ii', w // 2, h // 2); o.append(struct.pack('>I', 8) + b + struct.pack('>I', zlib.crc32(b)))
        q += 12 + n
    open(dst, 'wb').write(b''.join(o))


def main():
    L = []
    for name, lump, src, what in SND:
        for old in glob.glob(os.path.join(G, 'sounds', 'rsqga', lump + '.*')): os.remove(old)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-ac', '1', '-ar', '44100', '-c:a', 'libvorbis', '-q:a', '5', os.path.join(G, 'sounds', 'rsqga', lump + '.ogg')], check=True)
        L.append('%-16s %-10s // %s: %s\n' % ('rsqga/' + name, lump, what, os.path.relpath(src, W if not src.startswith(S) else os.path.join(G, '..'))))
    n = 0
    for spr, src, _ in PIC:
        d, i = src.split('/')
        for f in sorted(os.listdir(H if d == 'H' else os.path.join(C, d))):
            if f[:4] != i: continue
            to = os.path.join(G, 'sprites', 'rsqga', spr + f[4].upper() + '0.png'); n += 1
            if d == 'H': shutil.copyfile(os.path.join(H, f), to)
            else: put(os.path.join(C, d, f), to)
    p = os.path.join(G, 'SNDINFO.txt'); s = open(p).read(); a, b = '// ---- tools/wells.py: from here', '// ---- to here\n'
    s = re.sub(re.escape(a) + r'.*?' + re.escape(b), '', s, flags=re.S)
    for name, *_ in SND: s = re.sub(r'(?m)^rsqga/%s\s.*\n' % name, '', s)
    s = s.rstrip('\n') + '\n' + a + " (RS CombatFX, RS Ballistics, RSQ Saber: the owner's own libraries, his word 2026-12-24)\n" + ''.join(L) + '$limit rsqga/heavy 6\n$limit rsqga/cannon 4\n$limit rsqga/spin 3\n$volume rsqga/tick 0.5\n$volume rsqga/beamhum 0.35\n' + b
    open(p, 'w').write(s); print(len(L), 'sounds,', n, 'pictures')


if __name__ == '__main__': main()
