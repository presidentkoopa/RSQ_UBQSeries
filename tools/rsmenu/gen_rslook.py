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
            'rsqgd_daylight', 'rsqgd_nightin', 'rsqgd_tl_mode', 'rsqne_neon', 'rsqgd_darkboost',
            'rsenv_weather', 'rsenv_weather_time', 'rsenv_weather_kind', 'rsenv_weather_daylen',
            'rsenv_weather_light', 'rsenv_weather_skies',
            'rstl_on', 'rstl_windows', 'rstl_bright', 'rstl_winbright']

# the Looks (owner 2026-12-17 02:16-02:19). A value left out is the setting's Standard.
LOOKS = [
 ('Arcade', {   # the day decides: weather and windows by day, neon at dusk, black rooms and lamps at night, new colors each dawn
    'rsqgd_reroll': 5, 'ddz_mode': 10, 'rsqgd_nightin': 1.0,
    'rsenv_weather': 1, 'rsenv_weather_time': 2, 'rsenv_weather_kind': 0, 'rsenv_weather_daylen': 16}),
 ('Neon', {     # Glow In The Dark's show: colors change by themselves, darkness up for the wireframe, dusk and night skies
    'rsqgd_strength': 1.3, 'rsqgd_reroll': 4, 'rsqgd_reroll_min': 3, 'ddz_mode': 11,
    'rsenv_weather_time': 3, 'rstl_bright': 0.6, 'rstl_winbright': 0.6}),
 ('Blackout', { # Texture Lights' show: DarkDoom Black, lamps and windows are the light, the neon edges stay
    'rsqgd_strength': 0.7, 'ddz_mode': 12, 'rstl_bright': 1.3, 'rstl_winbright': 1.3}),
 ('Daylight', { # the weather's show: long days passing, light darkness, bright windows, the glow kept soft
    'rsqgd_strength': 0.6, 'ddz_mode': 2, 'ddz_preset': 1,
    'rsenv_weather_time': 2, 'rsenv_weather_daylen': 30, 'rstl_winbright': 1.3}),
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
    std = standard()
    rows = [('Standard', std)]
    for name, ch in LOOKS:
        for k in ch:
            if k not in SETTINGS: sys.exit(f'gen_rslook: {name} sets {k}, not in SETTINGS')
        v = dict(std); v.update({k: fmt(x) for k, x in ch.items()}); rows.append((name, v))
    if '--print' in sys.argv:
        for n, v in rows: print(f'{n}: {pairs(v)}')
        return
    # the comma goes before each name's comment: after it, two strings in a row would join into one
    body = '\n'.join(f'\t\t\t"{pairs(v)}"{"," if i < len(rows) - 1 else ""}   // {n}' for i, (n, v) in enumerate(rows))
    t = open(os.path.join(H, 'tools/rsmenu/rslook_template.zs')).read().replace('@LOOKS@', body)
    for p, path in COPIES:
        open(os.path.join(H, path), 'w').write(t.replace('@P@', p))
        print(f'wrote {path} ({p})')

if __name__ == '__main__': main()
