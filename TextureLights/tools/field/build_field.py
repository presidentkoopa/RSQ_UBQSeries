#!/usr/bin/env python3
# build_field.py <RSQ_GlowInTheDark_EXPERIMENTAL.pk3> <out GITD pk3> <doom.wad> <doom2.wad>     TEST BUILD, 2026-12-18
#
# THE FIELD's build. A texture can have only ONE material shader, and GITD Neon already has one on every wall and flat.
# So the field's lookup is put INSIDE every one of Neon's shaders (wall, floor, screen and the five liquids: the first
# builds did only wall and floor, and E1M1's computer walls, which are screens, stayed out of the light), and their
# materials are given the field's canvases.
# LIQUIDS AND SCREENS ARE MERGED IN GLOW IN THE DARK ONLY. Texture Lights carries copies of the wall and the floor so it
# works alone; a liquid's or a screen's shader with no Glow In The Dark behind it would show Living Liquids and the
# screens' scan lines switched ON (Neon's switches are a code its handler writes; no handler, code 0, everything on),
# and the owner has Living Liquids off by default. Without the merged Glow In The Dark those textures take no field
# light.
# The first test build left a plain field shader in Texture Lights as well; whichever pack loaded last won, and the
# owner's folder loads Glow In The Dark first: Neon's lines and liquids vanished. So now BOTH packs carry the SAME
# merged shader files and the SAME material lines, byte for byte: the load order cannot matter, and each pack works
# alone (Neon's shader with no Glow In The Dark behind it is a plain wall with the field on it).
# Writes, from tools/field/field.glsl:
#   in Texture Lights: shaders/rsqne/wall.fp, floor.fp (copies), filter/<game>/GLDEFS.rstlworld (Neon's own wall and
#     floor lines), shaders/rstl/field_thing.fp and filter/<game>/GLDEFS.rstlthing (the IWADs' sprites)
#   the merged Glow In The Dark pk3: all eight shaders, its material lines, and the canvases (ANIMDEFS.rstlfield)
# The proper home for all this is Neon's own generator, whose sources are not in the repo (FIELD_HANDOFF.md).
import re, sys, os, struct, zipfile, shutil
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.join(here, '..', '..')
gitd_in, gitd_out, wad1, wad2 = sys.argv[1:5]
src = open(os.path.join(here, 'field.glsl')).read()
src = src.replace('// @TORCH@', open(os.path.join(here, 'torch.glsl')).read()).replace('// @DARK@', open(os.path.join(here, 'dark.glsl')).read())

def make(kind, push, normal, lambert, guard='', tint='', world=False, fullskip='', gore='', roomneg='d = max(d, vec3(0.0));      // a thing drawn at full brightness (a plasma ball, the VR gun) reads as a room at full light: nothing is ever taken from a thing'):
    # the things' shaders have no height pictures: no shadow test there (a thing takes all of a light)
    t = src if world else src[:src.index('// @WORLD@')] + 'float RF_Shadow(vec3 n, vec3 lp) { return 1.0; }\n' + src[src.index('// @ENDWORLD@') + len('// @ENDWORLD@'):]
    return t.replace('@ROOMNEG@', roomneg).replace('@GUARD@', guard).replace('@TINT@', tint).replace('@KIND@', kind).replace('@PUSH@', push).replace('@NORMAL@', normal).replace('@LAMBERT@', lambert).replace('@FULLSKIP@', fullskip).replace('@GORE@', gore)

# ---- sprites: their own small program ----
thing_n = ('vec3 n = vec3(uCameraPos.x - pixelpos.x, 0.0, uCameraPos.z - pixelpos.z);\n'
           '\tn = n / max(length(n), 0.001);\n'
           '\tbool onFloor = false;')
os.makedirs(os.path.join(root, 'shaders', 'rstl'), exist_ok=True)
# a sprite drawn on the HUD (a weapon's 2D picture on a flat screen) has no place in the map: its "place" is far from
# what its depth says. No light for those.
guard = 'if (distance(pixelpos.xyz, uCameraPos.xyz) > pixelpos.w * 4.0 + 96.0) return;'
# A SPRITE DRAWN AT FULL LIGHT (fire, blasts, flares, plasma, lamps) skips the field's light (optimization lane 2026-12-19,
# plan A2): main.fp's getLightColor gives such a pixel color = vColor (no light level, no fog diminishing), clamps it
# to 1, mixes in a glow map only if there is one, then adds Bright and clamps to 1 again: with vColor at 1 in every
# channel nothing added can show. RF_All is never below 0 on a thing (@ROOMNEG@ above), and Darkness, which could take
# light away, is checked off first (the same texel and power test RF_Dark itself opens with). Dust and smoke change the
# sprite's own color, so they still run. Not in the skins' program: there the light also tints Base (@TINT@).
fullskip = ('if (uLightLevel < 0.0 && uFogEnabled <= 0 && (uTextureMode & TEXF_Glowmap) == 0 && all(greaterThanEqual(vColor.rgb, vec3(1.0))))\n'
            '\t{\n\t\tvec3 rfk0 = texelFetch(hdrtex, RF_H(0, 255), 0).rgb;      // Darkness\'s sliders (dark.glsl RF_Dark)\n'
            '\t\tif (rfk0.r + rfk0.g + rfk0.b <= 0.0 && RF_Out() <= 0.0) { RF_Dust(material); RF_Smoke(material); return; }\n\t}')
open(os.path.join(root, 'shaders/rstl/field_thing.fp'), 'w').write(make('sprites (monsters, items, decorations, gore, projectiles)', '0.0', thing_n, '', guard, fullskip=fullskip))
# GORE LIGHT (owner 2026-12-22 23:27: "build it and show me ... there's got to be a trick around this ... some of our blood
# like RSQ droplets glows in the dark"; 2026-12-23 07:28: get it written). A fight stacks blood and gore sprites in layers,
# and each pixel of each layer paid for the whole light: about 16 to 24 of its reads are the map-wide pictures of the
# lamps' light with its heights (8), the soft room light and pools (4 to 7) and the sky's (4 to 9).
# field_gore.fp is the thing program with ONE more step, used for the sprites in the mods' gore folders (build_things.py,
# gore_rule.py). While Gore Light is Simple (rstl_gore_simple; the numbers' x19 green, field.zs HeaderPaint) a gore pixel
# takes: the room's own light (the engine's), the lamps' light AS THE FLOOR UNDER IT HAS IT (4 reads, no heights; times
# 1.25, a thing's own gain, so a piece lying on the floor is lit as before), every light that moves (flashlight, flares,
# shots, blasts, rings), and Darkness, dust and smoke in full. THE TRICK HE ASKED FOR is that last part: plain unlit gore
# would keep its brightness when Darkness takes the room down, and glow in the dark; this does not.
# What Simple leaves out: the lamps' fall-off with height (a piece in the air is lit as the floor below it), the soft room
# light and a pool's glow on the piece, the sky's light through a door or window. Full (the switch off): field_thing.fp's
# own lines, to the letter. NOT TIMED, NOT SEEN (written 2026-12-23 under "no test until i say").
goreway = ('\n\tvec3 rfg = texelFetch(hdrtex, RF_H(19, 0), 0).rgb;      // green: Gore Light is Simple (field.zs HeaderPaint)\n'
           '\tif (rfg.g > 0.5)\n\t{\n'
           '\t\tif (!RF_dynOk) RF_Dyn(n);\n'
           '\t\tvec3 rfs = RF_Power(RF_Field(n, true) * 1.25) + RF_dyn;\n'
           '\t\tmaterial.Bright.rgb += rfs + RF_Dark(n, rfs);\n'
           '\t\tRF_Dust(material);\n\t\tRF_Smoke(material);\n\t\treturn;\n\t}')
open(os.path.join(root, 'shaders/rstl/field_gore.fp'), 'w').write(make('gore sprites (blood, gibs, bodies in pieces: the sprites of the mods\' gore folders)', '0.0', thing_n, '', guard, fullskip=fullskip, gore=goreway))
# A model's skin (the VR hands and guns). BD22 VR Reloaded's are drawn at full brightness whatever the room is (seen on
# the rig: a bright gun in a black room), and light added to full brightness shows nothing. So a skin is also TINTED:
# a little darker with no light on it, brighter and coloured in light.
tint = 'material.Base.rgb *= 0.86 + clamp(rfl, vec3(0.0), vec3(1.3)) * 0.9;'
open(os.path.join(root, 'shaders/rstl/field_skin.fp'), 'w').write(make('the skins of models (your hands and gun, model monsters)', '0.0', thing_n, '', '', tint))

# ---- the world: the same functions, inside Neon's wall and floor programs ----
world = make('walls, floors and ceilings', '10.0', '', 'att *= clamp(dot(n, d * inversesqrt(d2 + 1.0)) * 0.8 + 0.2, 0.0, 1.0);', world=True, roomneg='')
funcs = world[world.index('// THE MARKER'):world.index('void SetupMaterial')]
# Neon's own material function is renamed and called FIRST. Its emissive write keeps Bright at or above nothing
# (NE_Emit: max(Bright, amount)), and the field may take light AWAY (the wall band cut, a bright room's edge): written
# before it, as the first builds did, anything taken was put straight back wherever a wall has a glow band.
call = ('\n// ---- RSQ Texture Lights FIELD (experimental): Neon first, then the map\'s light goes where a brightmap goes ----\n'
        'void SetupMaterial(inout Material material)\n{\n'
        '\tNE_Setup(material);\n'
        # (no second RF_Begin here: NE_Setup already called it at its top, below; a second call wiped RF_dynOk / RF_fldOk /
        # RF_outOk, so in the Wireframe World looks every moving light, shadow walk and lamp field was worked out twice a
        # pixel; optimization lane 2026-12-19, plan A3. Same inputs, same pixel: the picture is identical)
        '\tif (RF_on)\n\t{\n'
        '\t\tvec3 rfn = normalize(vWorldNormal.xyz);\n'
        '\t\tif (dot(rfn, uCameraPos.xyz - pixelpos.xyz) < 0.0) rfn = -rfn;      // the side we are looking at\n'
        '#if RF_LIQ == 0\n\t\tmaterial.Base.rgb = RF_Marks(material.Base.rgb);      // RSQ Ballistics\' bullet marks\n#endif\n'
        '\t\tmaterial.Bright.rgb = RF_Power(material.Bright.rgb);      // the director: lamps\' lit pixels and the neon go with the power\n'
        '\t\tvec3 rfs = RF_N3;      // this machine\'s switches\n'
        '\t\tvec3 rfh = RF_Halo(vTexCoord.st, rfs.g * 2.0);\n'
        '\t\tmaterial.Base.rgb += rfh * (0.4 * (1.0 - RF_Out()));\n'
        '\t\tfloat rfo = RF_Out();      // the director: how far the power is out here\n'
        '\t\trfh *= 1.0 - rfo;\n'
        '\t\tvec3 rfg = RF_Glow(rfn, RF_N4.r * 2.0) * (1.0 - 0.85 * rfo);      // the room\'s color band on its floor and ceiling\n'
        '\t\tvec3 rft = rfh + RF_Band(RF_Cut()) + RF_BlendBand() + RF_All(rfn, rfn.y > 0.7) + rfg;\n'
        '\t\trft += RF_Wet(material, rfn);      // rain on the open ground\n'
        '\t\tmaterial.Bright.rgb += rft + RF_Dark(rfn, rft);\n'
        '\t\tmaterial.Base.rgb *= 1.0 + RF_pool * 0.3;      // a pool\'s own face swims with its light\n'
        '@LINE@'
        '\t\tvec3 rfu;\n\t\tfloat rfv = abs(rfn.y) < 0.7 ? RF_Upright(rfn, rfu, RF_N4.g) : 0.0;      // vertical neon\n'
        '\t\trfv = RF_Neon(rfv, rfu);\n\t\tif (rfv > 0.0) NE_Emit(material, rfu, rfv);\n'
        '\t\trfv = abs(rfn.y) < 0.7 ? RF_Ledge(rfn, rfu, RF_N4.b) : 0.0;      // neon on ledges\n'
        '\t\trfv = RF_Neon(rfv, rfu);\n\t\tif (rfv > 0.0) NE_Emit(material, rfu, rfv);\n'
        '\t\trfv = abs(rfn.y) >= 0.7 ? RF_FlatEdge(rfn, rfu, texelFetch(hdrtex, RF_H(8, 0), 0).b) : 0.0;      // neon where a floor or a ceiling ends\n'
        '\t\trfv = RF_Neon(rfv, rfu);\n\t\tif (rfv > 0.0) NE_Emit(material, rfu, rfv);\n'
        '\t\tfloat rfq = RF_N18.r * 2.0 * (1.0 - RF_Cut()) * RF_Music();      // Neon Line Glow: the light the lines give off (it moves with the music as the lines do)\n'
        '\t\tif (rfq > 0.0)\n\t\t{\n\t\t\tRF_gl += RF_PostLight(rfn, RF_N4.g);\n'
        '\t\t\tmaterial.Bright.rgb += RF_gl * rfq + max(RF_glE * rfq - rfg, vec3(0.0));\n\t\t}\n'
        '\t\tRF_Dust(material);      // dust in the sunbeams\n\t\tRF_Smoke(material);     // the smoke a fight left in the air\n\t\tRF_Haze(material);      // the weather\'s haze, last\n\t}\n}\n')
# a wall whose shader has no line of its own (every Neon shader but wall.fp) gets Neon's line here, written last
line = ('\t\tvec3 rfc;\n\t\tfloat rfl = abs(rfn.y) < 0.7 ? RF_Line(rfc) : 0.0;\n'
        '\t\trfl = RF_Neon(rfl, rfc);\n\t\tif (rfl > 0.0) NE_Emit(material, rfc, rfl);\n')
tx = ' texture fldtex "RSTLFLD" texture rstlbatl "RSTLBATL" texture glxtex "RSTLGLX" texture hdrtex "RSTLHDR" texture rmltex "RSTLRML" texture glftex "RSTLGLF" texture glctex "RSTLGLC" texture glstex "RSTLGLS" }'
canv = ('// RSQ Texture Lights FIELD (experimental): the canvases the merged wall and floor shaders read. Texture Lights\n'
        '// declares the same six; with it not loaded nobody paints them, the marker is missing and no light is added.\n'
        'canvastexture RSTLFLD 512 256\ncanvastexture RSTLFLZ 256 256\ncanvastexture RSTLSKY 256 256\ncanvastexture RSTLHDR 256 256\ncanvastexture RSTLRML 512 256\ncanvastexture RSTLGLF 512 256\ncanvastexture RSTLGLC 512 256\ncanvastexture RSTLGLS 512 256\n')
zin = zipfile.ZipFile(gitd_in); zout = zipfile.ZipFile(gitd_out, 'w', zipfile.ZIP_DEFLATED)
# the textures Glow In The Dark's own Glow list names (GLDEFS.txt: More Lights' lamps and light strips, the liquids)
gl = zin.read('GLDEFS.txt').decode(errors='replace')
gl = gl[gl.index('Glow'):]
gl = gl[:gl.index('\n// RSQ GITD Neon')] if '\n// RSQ GITD Neon' in gl else gl
glowing = set(w.upper() for w in re.findall(r'\b[A-Za-z0-9_\-]{3,8}\b', re.sub(r'//[^\n]*', '', gl))) - set(['GLOW', 'FLATS', 'WALLS', 'TEXTURE'])
# ... and Texture Lights' own lamp table (RSTLDEFS.txt: every texture and flat that carries a lamp), which is the list
# that knows the lights (Glow In The Dark's list turned out to hold the liquids only)
for ln in open(os.path.join(root, 'RSTLDEFS.txt')):
    f = ln.split()
    if len(f) >= 2 and not ln.startswith('#') and f[1] in ('W', 'F'): glowing.add(f[0].upper())
print('glowing textures (Wireframe World keeps them):', len(glowing))
lines = {}          # game filter -> the wall and floor material lines
shared = []
n = 0
for it in zin.infolist():
    data = zin.read(it.filename)
    if it.filename == 'zscript/rsqgd/handler.zs':
        # THE LEVEL-UP WAVE AS A RING OF LIGHT: Glow In The Dark's StartWave tells Texture Lights where and in what color
        # (TextureLights zscript/rstl/service.zs "wave", events.zs Wave). One line; no Texture Lights loaded, nothing happens.
        t = data.decode()
        w = '\t\twaveR = 0; waveRPrev = 0;\n\t}\n'
        assert t.count(w) == 1
        data = t.replace(w, '\t\twaveR = 0; waveRPrev = 0;\n'
            '\t\tlet rfIt = ServiceIterator.Find("RSTL_Service");      // RSQ Texture Lights FIELD (build_field.py)\n'
            '\t\tService rfS = rfIt ? rfIt.Next() : null;\n'
            '\t\tif (rfS) rfS.GetInt("wave", String.Format("%.1f %.1f", at.x, at.y), col);\n\t}\n').encode()
    if it.filename == 'MENUDEF.txt':
        # GLOW HEIGHT UP TO 512 (owner 2026-12-18 18:39: "can we make the wall glow higher"): the slider stopped at 256
        t = data.decode()
        w = 'Slider "Glow Height", "rsqgd_height", 8, 256, 8, 0'
        assert t.count(w) == 1
        t = t.replace(w, 'Slider "Glow Height", "rsqgd_height", 8, 512, 8, 0')
        # NEON HAS ONE HOME (owner 2026-12-18 19:02: "so wait i have neon options in gitd and in texture lights? just pick
        # a home for neon ok?"): Glow In The Dark's Neon page. The field's neon rows (tools/field/neon_menu.txt) go in
        # under Neon Walls; Texture Lights' own page no longer has them. Their settings are still Texture Lights'.
        w = '\tOption "Neon Walls", "rsqne_neon", "OnOff"\n'
        assert t.count(w) == 1
        rows = open(os.path.join(here, 'neon_menu.txt')).read()
        data = (t.replace(w, w + rows) + '\nOptionValue "RSTL_WfShows"\n{\n\t0, "Lamps And Light"\n\t1, "Lines Only"\n\t2, "Lamps Only"\n}\n').encode()
    if it.filename == 'language.rstips':
        # the moved rows' tooltips, in the tooltip panel's own form (tools/rsmenu/menutool.py tips)
        t = data.decode().rstrip('\n') + '\n'
        rows = open(os.path.join(here, 'neon_menu.txt')).read()
        for tip, label in re.findall(r'// tip: (.*)\n\t(?:Slider|Option) "([^"]+)"', rows):
            t += 'RSTIP_RSQNE_Options_%s = "%s";\n' % (label.replace(' ', ''), tip.replace('"', "'"))
        data = t.encode()
    if re.fullmatch(r'shaders/rsqne/[a-z]+\.fp', it.filename):        # walls, floors, screens and the five liquids
        s = data.decode()
        assert s.count('void SetupMaterial(inout Material material)') == 1
        # each liquid's shader is told which liquid it is (field.glsl RF_Wet: what the weather does to it)
        liq = {'water': 1, 'toxic': 2, 'blood': 3, 'lava': 4, 'bluefire': 5}.get(it.filename.split('/')[-1][:-3], 0)
        liqdef = ('#define RF_LIQ %d\n' % liq) if liq else ''
        s = s.replace('void SetupMaterial(inout Material material)', '// ---- RSQ Texture Lights FIELD, merged in (TextureLights/tools/field/build_field.py) ----\n#define RF_WORLD 1\n' + liqdef + funcs + 'void NE_Setup(inout Material material)')
        # NEON'S OWN LINE through the neon sliders (RF_Neon), and the field's marker read before Neon runs (RF_Begin), so
        # that the blackout (the wall and the floor only) and the sliders can read the numbers from inside Neon's code
        had_band = 'void NE_Band(' in s
        if had_band:
            e0 = '\tNE_Emit(m, mix(c, vec3(1.0), 0.25), clamp((line * (0.85 + 0.15 * k) + (plain + hot) * inside * 0.35) * lvl, 0.0, 1.0));'
            assert s.count(e0) == 1
            s = s.replace(e0, '\tvec3 rfnc = mix(c, vec3(1.0), 0.25);\n\tfloat rfnl = RF_Neon(clamp(line * (0.85 + 0.15 * k) * lvl, 0.0, 1.0), rfnc);\n'
                '\tNE_Emit(m, rfnc, clamp(rfnl + (plain + hot) * inside * 0.35 * lvl, 0.0, 1.0));')
            s = s.replace('void NE_Band(', 'float RF_Neon(float v, inout vec3 c);      // (the field\'s: below)\nvoid NE_Band(', 1)
        i0 = s.index('void NE_Setup(inout Material material)'); p0 = '\tSetMaterialProps(material, vTexCoord.st);\n'; i1 = s.index(p0, i0)
        black = '\tRF_Blackout(material, RF_nrm);\n' if it.filename in ('shaders/rsqne/wall.fp', 'shaders/rsqne/floor.fp') else ''
        s = s[:i1 + len(p0)] + '\tRF_aa = clamp(sqrt(length(dFdx(pixelpos.xyz)) * length(dFdy(pixelpos.xyz))) * 1.1 - 0.35, 0.0, 4.0);      // one pixel of the screen, in map units\n\tRF_Begin();\n\tRF_nrm = normalize(vWorldNormal.xyz);\n\tif (dot(RF_nrm, uCameraPos.xyz - pixelpos.xyz) < 0.0) RF_nrm = -RF_nrm;\n\tRF_BlendGlow(RF_nrm);      // Blend Room Colors: the glow color of this wall, before Neon and the field take it\n' + black + s[i1 + len(p0):]
        if had_band:
            for old, new in (('NE_Band(material, uGlowBottomColor, glowdist.y,', 'NE_Band(material, vec4(RF_gB.rgb, uGlowBottomColor.a), glowdist.y,'), ('NE_Band(material, uGlowTopColor, glowdist.x,', 'NE_Band(material, vec4(RF_gT.rgb, uGlowTopColor.a), glowdist.x,')):
                assert s.count(old) == 1, old
                s = s.replace(old, new)
        data = (s.rstrip('\n') + '\n' + call.replace('@LINE@', '' if had_band else line)).encode()
        # Texture Lights carries only the wall and the floor (see the note on liquids and screens at the top)
        if it.filename in ('shaders/rsqne/wall.fp', 'shaders/rsqne/floor.fp'):
            os.makedirs(os.path.join(root, 'shaders', 'rsqne'), exist_ok=True)
            open(os.path.join(root, it.filename), 'wb').write(data)
            # THE GLOWING TEXTURES' OWN COPY (wallk.fp, floork.fp): the same program with RF_KEEPER set, so Wireframe World
            # leaves them alone (owner 2026-12-18 19:02: "black out a ton of stuff except this")
            kname = it.filename.replace('.fp', 'k.fp')
            kdata = b'#define RF_KEEPER\n' + data
            open(os.path.join(root, kname), 'wb').write(kdata)
            zout.writestr(kname, kdata)
    elif it.filename.startswith('rsqne/gldefs_') or it.filename.endswith('GLDEFS.rsqne'):
        s = re.sub(r'(shader "shaders/rsqne/[a-z]+\.fp") \}', lambda m: m.group(1) + tx, data.decode())
        s = re.sub(r'(material (?:texture|flat) "([^"]+)" \{ shader "shaders/rsqne/(?:wall|floor))(\.fp")', lambda m: m.group(1) + ('k' if m.group(2).upper() in glowing else '') + m.group(3), s)
        got = [l for l in s.split('\n') if 'fldtex' in l]
        n += len(got)
        got = [l for l in got if 'rsqne/wall.fp' in l or 'rsqne/floor.fp' in l or 'rsqne/wallk.fp' in l or 'rsqne/floork.fp' in l]
        if it.filename != 'rsqne/gldefs_packs.txt' and it.filename.startswith('rsqne/gldefs_'): shared += got
        elif it.filename.endswith('GLDEFS.rsqne'): lines[it.filename.split('/')[1]] = got
        data = s.encode()
    zout.writestr(it, data)
zout.writestr('ANIMDEFS.rstlfield', canv)
zout.close()
lines['doom'] = lines.get('doom', []) + shared            # Neon's filter/doom includes the shared lists

# ---- sprites of the IWADs, by game ----
def sprites(wad):
    d = open(wad, 'rb').read()
    cnt, off = struct.unpack_from('<ii', d, 4)
    out = set(); on = False
    for i in range(cnt):
        size = struct.unpack_from('<i', d, off + i * 16 + 4)[0]
        name = d[off + i * 16 + 8: off + i * 16 + 16].rstrip(b'\0').decode('latin1').upper()
        if name in ('S_START', 'SS_START'): on = True; continue
        if name in ('S_END', 'SS_END'): on = False; continue
        if on and size > 0: out.add(name)
    return out
s1, s2 = sprites(wad1), sprites(wad2)
things = {'doom': s1 & s2, 'doom.id.doom1': s1 - s2, 'doom.id.doom2': s2 - s1}
stx = 'Texture "fldtex" "RSTLFLD" Texture "hdrtex" "RSTLHDR" Texture "rmltex" "RSTLRML"'
fdir = os.path.join(root, 'filter')
if os.path.isdir(fdir): shutil.rmtree(fdir)
for game in sorted(set(lines) | set(things)):
    os.makedirs(os.path.join(fdir, game), exist_ok=True)
    if lines.get(game):
        open(os.path.join(fdir, game, 'GLDEFS.rstlworld'), 'w').write('// GENERATED by tools/field/build_field.py: GITD Neon\'s own wall and floor lines for this game, with the field. The same lines are in the merged Glow In The Dark.\n' + '\n'.join(lines[game]) + '\n')
    if things.get(game):
        open(os.path.join(fdir, game, 'GLDEFS.rstlthing'), 'w').write('// GENERATED by tools/field/build_field.py: the field on this game\'s sprites.\n' + '\n'.join('HardwareShader Sprite "%s" { Shader "shaders/rstl/field_thing.fp" %s }' % (x, stx) for x in sorted(things[game])) + '\n')
print(n, 'wall and floor materials;', {g: len(v) for g, v in lines.items()}, 'sprites', {g: len(v) for g, v in things.items()})
