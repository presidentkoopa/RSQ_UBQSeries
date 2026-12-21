#!/usr/bin/env python3
"""gen_rslook.py -- the RSQ Looks: one table, stamped into each taking-part mod as <P>_Looks (rslook_template.zs).

  gen_rslook.py           write every copy
  gen_rslook.py --print   print each Look's settings instead

Standard is read from the mods' CVARINFO (never typed), so it is always the mods as they ship.
To change a Look, change LOOKS below and run this. To add a setting, add it to SETTINGS and give every Look a value.
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from menutool import cvar_defaults

H = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
GD = 'lab/fx_lab/experimental/gitd_experimental'   # the build that ships as RSQ_GlowInTheDark.pk3
CVARINFOS = [GD + '/CVARINFO.txt', GD + '/CVARINFO.ddz', 'Environment/CVARINFO.txt', 'TextureLights/CVARINFO.txt']
COPIES = [('RSQGD', GD + '/zscript/rsqgd/rslook.zs'),
          ('RSENV', 'Environment/zscript/rsenv/rslook.zs'),
          ('RSTL', 'TextureLights/zscript/rstl/rslook.zs')]

# every setting a Look sets, in order (Glow In The Dark with its DarkDoomZ and Neon, Environment, Texture Lights)
SETTINGS = ['rsqgd_enabled', 'rsqgd_strength', 'rsqgd_reroll', 'rsqgd_reroll_min', 'ddz_mode', 'ddz_preset',
            'rsqgd_daylight', 'rsqgd_nightin', 'rsqgd_tl_mode', 'rsqne_neon', 'rsqgd_darkboost', 'rsqgd_profile',
            'rsenv_weather', 'rsenv_weather_time', 'rsenv_weather_kind',
            'rsenv_weather_light', 'rsenv_weather_skies', 'rsenv_weather_hue',
            'rstl_on', 'rstl_windows', 'rstl_bright', 'rstl_winbright',
            # the field (2026-12-19): Wireframe World, the neon, smoke, the glow, the sky, the weather on surfaces
            'rstl_blackout', 'rstl_wfmode', 'rstl_grid', 'rstl_neon', 'rstl_gdcorner', 'rstl_gdledge', 'rstl_gdflat',
            'rstl_tiercol', 'rstl_smoke', 'rstl_pixglow', 'rstl_gdband',
            'rstl_gdplanes', 'rstl_liqlight', 'rstl_sky', 'rstl_skystars', 'rstl_haze', 'rstl_wet',
            # a style's own sky and weather (02:18): hues round the color wheel, 360 white; rsenv_weather_hue -1 natural
            'rstl_skymode', 'rstl_skyamt', 'rstl_skyhue1', 'rstl_skyhue2',
            'rstl_dark', 'rstl_darkcorner', 'rstl_darksky', 'rstl_echo',
            # owner 2026-12-19 07:33: "styles need to save the two new sliders" (Neon Line Glow, Blend Room Colors)
            'rstl_lineglow', 'rstl_blend',
            # Music Pulse (2026-12-19): how much the neon moves with the music is part of a style (its offset is not: that
            # is the player's own sound delay)
            'rstl_musicamt']

# SHADOWS ARE IN NO STYLE (owner 2026-12-19 13:00: a high-end, experimental, not recommended feature, off by default): no
# style may switch them on or off (rstl_shadow, rstl_thingshadow).

# THE PARTS (2026-12-19, design/LOOKS_PROFILES_AND_MERGE_CONCEPT.md section 2): every setting is in exactly one. The part
# rows (Light From, Neon Lines From, Sky And Weather From) take only their own settings from a style. Color has no row
# of its own: Glow In The Dark's Profile row is it.
PARTS = [
 ('Color', ['rsqgd_enabled', 'rsqgd_strength', 'rsqgd_reroll', 'rsqgd_reroll_min', 'rsqgd_profile', 'rsqgd_tl_mode', 'rstl_blend']),
 ('Light', ['ddz_mode', 'ddz_preset', 'rsqgd_daylight', 'rsqgd_nightin', 'rsqgd_darkboost', 'rstl_on', 'rstl_windows', 'rstl_bright',
            'rstl_winbright', 'rstl_smoke', 'rstl_pixglow', 'rstl_gdband', 'rstl_gdplanes',
            'rstl_liqlight', 'rstl_dark', 'rstl_darkcorner', 'rstl_darksky', 'rstl_echo']),
 ('Lines', ['rsqne_neon', 'rstl_blackout', 'rstl_wfmode', 'rstl_grid', 'rstl_neon', 'rstl_gdcorner', 'rstl_gdledge', 'rstl_gdflat',
            'rstl_tiercol', 'rstl_lineglow', 'rstl_musicamt']),
 ('Sky',   ['rsenv_weather', 'rsenv_weather_time', 'rsenv_weather_kind', 'rsenv_weather_light', 'rsenv_weather_skies',
            'rsenv_weather_hue', 'rstl_sky', 'rstl_skystars', 'rstl_haze', 'rstl_wet', 'rstl_skymode', 'rstl_skyamt',
            'rstl_skyhue1', 'rstl_skyhue2']),
]

# THE LOOKS (owner 2026-12-19 02:13, his checklist "Starter Looks checklist"). The first row is the mods AS THEY SHIP
# and is named Doom Arcade: the default IS that Look, so Reset All lands on it (rsqgd_profile 1 Random Profile,
# ddz_mode 11 DarkDoom Classic: his note on that row, Light "Dark"; rstl_blackout 0: textures on). The four Looks of
# 12-17 (Arcade, Neon, Blackout, Daylight) are gone: "i don't know what this means get rid of it", on each.
# rsqgd_profile is a row of Glow In The Dark's profiles.zs: 2 Classic (1.1), 3 Classic Doom, 5 Toxic Waste, 6 Neon
# Arcade, 10 Deep Ocean, 18 Monochrome, 21 Cyberpunk, 26 Ember. ALL of those profiles stay: a Look only picks one.
# A value left out is the first row's.
FIRST = 'Doom Arcade'
LOOKS = [
 ('Wireframe', {        # black rooms in neon lines; lamps, doors and what you light show the real textures
    'rstl_skymode': 1, 'rstl_skyamt': 0.75, 'rstl_skyhue1': 300, 'rstl_skyhue2': 185, 'rsenv_weather_hue': 185, 'rsqgd_profile': 6, 'rstl_blackout': 1.0, 'rstl_wfmode': 0, 'rsenv_weather_time': 3}),
 ('Lines Only', {       # lines only (it was named Pure Black; owner 02:38: "pureblack still has neon and you call it pureblack? weird")
    'rstl_skymode': 1, 'rstl_skyamt': 0.75, 'rstl_skyhue1': 210, 'rstl_skyhue2': 360, 'rsenv_weather_hue': 360, 'rsqgd_profile': 6, 'rstl_blackout': 1.0, 'rstl_wfmode': 1, 'rstl_grid': 0.0, 'rsenv_weather_time': 3}),
 ('Lamps Only', {       # black, NO neon (owner 02:38: "lamps only has neon everywhere and you call it lamps only? weird"): the lamp textures whole, and what your own light lands on
    'rsqne_neon': 0, 'rstl_neon': 0.0, 'rstl_gdcorner': 0.0, 'rstl_gdledge': 0.0, 'rstl_gdflat': 0.0, 'rstl_skymode': 1, 'rstl_skyamt': 0.8, 'rstl_skyhue1': 30, 'rstl_skyhue2': 45, 'rsqgd_profile': 3, 'rstl_blackout': 1.0, 'rstl_wfmode': 2, 'rstl_grid': 0.0, 'rsenv_weather_time': 3}),
 ('Liquid And Wire', {  # Pure Black, and the liquids are the only color
    'rstl_skymode': 1, 'rstl_skyamt': 0.75, 'rstl_skyhue1': 120, 'rstl_skyhue2': 165, 'rsenv_weather_hue': 120, 'rsqgd_profile': 5, 'rstl_blackout': 1.0, 'rstl_wfmode': 1, 'rstl_grid': 0.0, 'rstl_liqlight': 1.5, 'rsenv_weather_time': 3}),
 ('Echo', {             # SEE BY SOUND (owner 03:51): black, no neon, no grid; every shot rings the room with light
    'rsqgd_profile': 18, 'rstl_blackout': 1.0, 'rstl_wfmode': 0, 'rstl_grid': 0.0, 'rsqne_neon': 0, 'rstl_neon': 0.0, 'rstl_gdcorner': 0.0,
    'rstl_gdledge': 0.0, 'rstl_gdflat': 0.0, 'rstl_echo': 1, 'rstl_skymode': 1, 'rstl_skyamt': 0.9, 'rstl_skyhue1': 360, 'rstl_skyhue2': 360, 'rsenv_weather_time': 3}),
 ('Noir', {             # no neon; low glow, DarkDoom Black, and the field's own Darkness (every spot no light reaches goes black, outdoors too): the flashlight's look
    'rstl_dark': 0.75, 'rstl_darkcorner': 0.5, 'rstl_darksky': 0.6, 'rstl_skymode': 1, 'rstl_skyamt': 0.9, 'rstl_skyhue1': 360, 'rstl_skyhue2': 360, 'rsenv_weather_hue': 360, 'rsqgd_profile': 18, 'rsqgd_strength': 0.6, 'ddz_mode': 12, 'rsqne_neon': 0, 'rstl_neon': 0.0, 'rstl_gdcorner': 0.0,
    'rstl_gdledge': 0.0, 'rstl_gdflat': 0.0, 'rstl_gdband': 0.4, 'rstl_gdplanes': 0.4, 'rsenv_weather_time': 3}),
 ('Classic Glow', {     # Glow In The Dark before the field: glow bands, no lines, no shadows, the map's own sky
    'rsqgd_profile': 2, 'ddz_mode': 10, 'rsqne_neon': 0, 'rstl_neon': 0.0, 'rstl_gdcorner': 0.0, 'rstl_gdledge': 0.0, 'rstl_lineglow': 0.0, 'rstl_blend': 0.0,
    'rstl_gdflat': 0.0, 'rstl_smoke': 0.0, 'rstl_sky': 0.0,
    'rsenv_weather_time': 0, 'rsenv_weather_skies': 0}),
 ('Storm Night', {      # dark and wet: storm, night, haze, lightning as light; the neon low
    'rstl_skymode': 2, 'rstl_skyamt': 0.7, 'rstl_skyhue1': 225, 'rstl_skyhue2': 190, 'rsqgd_profile': 10, 'rstl_neon': 0.6, 'rsenv_weather_time': 3, 'rsenv_weather_kind': 4}),
 ('Hell Ember', {       # low red glow, Hell's ash in the air on every map, the neon low
    'rstl_skymode': 2, 'rstl_skyamt': 0.9, 'rstl_skyhue1': 0, 'rstl_skyhue2': 30, 'rsenv_weather_hue': 15, 'rsqgd_profile': 26, 'rstl_neon': 0.6, 'rsenv_weather': 6, 'rsenv_weather_time': 3}),
]

def fmt(v):
    if isinstance(v, bool): return '1' if v else '0'
    if isinstance(v, float): return ('%.3f' % v).rstrip('0').rstrip('.')
    return str(v)

def standard():
    d = {}
    for c in CVARINFOS:
        for k, (_, v) in cvar_defaults(os.path.join(H, c)).items(): d[k.lower()] = v
    out = {}
    for s in SETTINGS:
        if s not in d: sys.exit(f'gen_rslook: {s} is in no CVARINFO')
        v = d[s].strip().strip('"')
        out[s] = {'true': '1', 'false': '0'}.get(v.lower(), v)
    return out

def pairs(vals): return ' '.join(f'{s} {vals[s]}' for s in SETTINGS)

def main():
    inpart = [c for _, cs in PARTS for c in cs]
    for s in SETTINGS:
        if inpart.count(s) != 1: sys.exit(f'gen_rslook: {s} must be in exactly one of PARTS (it is in {inpart.count(s)})')
    for c in inpart:
        if c not in SETTINGS: sys.exit(f'gen_rslook: PARTS names {c}, not in SETTINGS')
    std = standard()
    rows = [(FIRST, std)]
    for name, ch in LOOKS:
        for k in ch:
            if k not in SETTINGS: sys.exit(f'gen_rslook: {name} sets {k}, not in SETTINGS')
        v = dict(std); v.update({k: fmt(x) for k, x in ch.items()}); rows.append((name, v))
    if '--print' in sys.argv:
        for n, v in rows: print(f'{n}: {pairs(v)}')
        return
    # the comma goes before each name's comment: after it, two strings in a row would join into one
    body = '\n'.join(f'\t\t\t"{pairs(v)}"{"," if i < len(rows) - 1 else ""}   // {n}' for i, (n, v) in enumerate(rows))
    parts = '\n'.join(f'\t\t\t" {" ".join(cs)} "{"," if i < len(PARTS) - 1 else ""}   // {i} {n}' for i, (n, cs) in enumerate(PARTS))
    t = open(os.path.join(H, 'tools/rsmenu/rslook_template.zs')).read().replace('@LOOKS@', body).replace('@PARTS@', parts)
    for p, path in COPIES:
        open(os.path.join(H, path), 'w').write(t.replace('@P@', p))
        print(f'wrote {path} ({p})')

if __name__ == '__main__': main()
