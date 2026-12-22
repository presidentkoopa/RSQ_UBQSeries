# Structure lane job: python sl_job.py <tag> <prof|time|load> <swap folder or -> [script name] [extra pk3 names in structlane, comma separated]
# Load order = the optimization lane's plan_ab_opt6.json (his rotation, READ-ONLY), with any pack of the same name in
# work\structlane\<swap folder> used instead. prof: every RSQ pack is copied with clocks into work\structlane\prof_<tag> first.
# The game itself is started by the optimization lane's run_opt.py: hidden desktop, silent, a copy of his ini, one at a time.
import sys, os, json, subprocess, re, glob, time
SL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane"; OL = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\optlane"
tag, mode, swap = sys.argv[1:4]; script = sys.argv[4] if len(sys.argv) > 4 else 'fight'; extra = [x for x in (sys.argv[5].split(',') if len(sys.argv) > 5 else []) if x and x != '-']
base = json.load(open(os.path.join(OL, 'plan_ab_opt6.json')))
files = []
for f in base['files']:
    b = os.path.basename(f)
    if b == 'OPTB_Timer.pk3': timer = f; continue
    if b.startswith('OPT6_'):   # that plan swapped these two for test builds: his own packs here
        b = b[5:]; f = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE" + "\\" + b
    # 2026-12-21: the plan names files as they were on 12-20. A run went without Brutal Doom VR because its name had moved on: the newest of
    # the family is taken now, the FIELD Environment (the one that is delivered), and a file that is missing stops the job.
    R = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"
    if b.startswith('1.2_BD22_VR-Reloaded_'):
        f = max(glob.glob(os.path.join(R, '1.2_BD22_VR-Reloaded_*.pk3')), key=lambda x: [int(n) for n in re.findall(r'\d+', os.path.basename(x))]); b = os.path.basename(f)
    if b == 'RSQ_Environment_EXPERIMENTAL.pk3' and os.path.exists(os.path.join(R, 'RSQ_Environment_FIELD_EXPERIMENTAL.pk3')): b = 'RSQ_Environment_FIELD_EXPERIMENTAL.pk3'; f = os.path.join(R, b)
    s = os.path.join(SL, swap, b)
    if swap != '-' and os.path.exists(s): f = s; print('swapped in:', b)
    files.append(f)
FIGHT = "summon ZombieMan; wait 10; summon ShotgunGuy; wait 10; summon DoomImp; wait 10; summon DoomImp; wait 10; summon ChaingunGuy; wait 10; summon Demon; wait 10; summon DoomImp; wait 10; summon ZombieMan; "
VR = "vr_mode 3; vid_scalefactor 1.7; "
def FEAT():
    ini = open(os.path.expanduser(r'~\Documents\My Games\QZDoom\qzdoom.ini'), encoding='latin-1').read(); out = []
    for names in ('rstl_gdflat', 'rstl_gdledge', 'rstl_lineglow', 'rstl_relief', 'rstl_blend', 'rstl_gdplanes', 'rstl_gdcorner', 'rstl_neon', 'rstl_neonpulse rstl_neonstatic', 'rstl_pixglow', 'rstl_roomlight', 'rstl_marks', 'rstl_haze', 'rstl_wet', 'rstl_dust', 'rstl_smoke', 'rstl_dyn', 'rstl_gdband', 'rsqne_neon'):
        v = {}
        for n in names.split():
            m = re.search(r'(?mi)^%s=([^\r\n]*)' % n, ini); v[n] = m[1] if m else DEF[n]
        isb = lambda x: x in ('true', 'false'); out.append(('; '.join('%s %s' % (n, 'false' if isb(x) else 0) for n, x in v.items()), names.split()[0] + ('_and_static' if ' ' in names else '') + '__is_' + '_'.join(v.values()), '; '.join('%s %s' % x for x in v.items())))
    return out
DEF = dict(rstl_gdflat='1', rstl_gdledge='1', rstl_lineglow='1', rstl_relief='1', rstl_blend='1', rstl_gdplanes='1', rstl_gdcorner='1', rstl_neon='1.3', rstl_neonpulse='0.5', rstl_neonstatic='0.2', rstl_pixglow='1', rstl_roomlight='1', rstl_marks='true', rstl_haze='1', rstl_wet='1', rstl_dust='0.35', rstl_smoke='1', rstl_dyn='4', rstl_gdband='1', rsqne_neon='true')
MAPN = ["NE_Setup", "RF_BlendGlow", "RF_Halo", "RF_Glow", "RF_Room", "RF_Field", "RF_Sky", "RF_Moving", "RF_Rings", "RF_Wet", "RF_Dark", "RF_Upright", "RF_Ledge", "RF_LedgeAt", "RF_FlatEdge", "RF_PostLight", "RF_Post", "RF_Opening", "RF_FlatCol", "RF_Dust", "RF_Smoke", "RF_Haze", "RF_Band", "RF_BlendBand", "RF_Torch", "RF_Power"]
GROUPS = {
 # rebuild lane: the cost map. With the lv_map pack, Pixel Relief = (k + 0.5) / 127.5 switches shader function k off (names: lv_map_names.json); 1 is its own value again.
 'map': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 10; vid_scalefactor 0.85; wait 20; vid_scalefactor 1.7; wait 35; echo OPTB PHASE full; wait 140; "
   + "".join("rstl_relief %.5f; wait 15; echo OPTB PHASE %s; wait 105; rstl_relief 1; wait 15; echo OPTB PHASE full; wait 70; " % ((k + 0.5) / 127.5, n) for k, n in enumerate(MAPN, 1)) + "quit",
 # rebuild lane 2026-12-21: two settings that cost nothing by themselves, toggled inside ONE launch; with the lv_gate pack each switches one shader
 # function off (Pixel Relief: RF_Opening; Lit Pixel Glow: RF_LedgeAt). The fight is frozen and the trigger is let go first.
 'gate': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 10; vid_scalefactor 0.85; wait 20; vid_scalefactor 1.7; wait 35; echo OPTB PHASE full; wait 140; "
   + "".join("rstl_relief 0; wait 15; echo OPTB PHASE relief_0; wait 105; rstl_relief 1; wait 15; echo OPTB PHASE full; wait 105; rstl_pixglow 0; wait 15; echo OPTB PHASE pixglow_0; wait 105; rstl_pixglow 1; wait 15; echo OPTB PHASE full; wait 105; "
             "rstl_relief 0; rstl_pixglow 0; wait 15; echo OPTB PHASE both_0; wait 105; rstl_relief 1; rstl_pixglow 1; wait 15; echo OPTB PHASE full; wait 105; " for _ in range(3)) + "quit",
 'fight': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE calm0; wait 350; " + "".join(FIGHT + "wait 70; echo OPTB PHASE fight; wait 420; kill monsters; wait 35; echo OPTB PHASE between; " for _ in range(3)) + "-attack; wait 105; echo OPTB PHASE calm; wait 420; quit",
 'floor': "+wait 140; vr_mode 3; vid_scalefactor 0.5; god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE calm0; wait 350; " + "".join(FIGHT + "wait 70; echo OPTB PHASE fight; wait 420; kill monsters; wait 35; echo OPTB PHASE between; " for _ in range(3)) + "-attack; wait 105; echo OPTB PHASE calm; wait 420; quit",
 'load': "+wait 140; wait 70; quit",
 # one launch, both questions: the processor alone (small picture), then headset size
 'all': "+wait 140; vr_mode 3; vid_scalefactor 0.5; god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE cpu_calm; wait 420; "
   + "".join(FIGHT + "wait 70; echo OPTB PHASE cpu_fight; wait 420; kill monsters; wait 35; echo OPTB PHASE gap; " for _ in range(2)) + "wait 70; vid_scalefactor 1.7; wait 70; echo OPTB PHASE vr_calm; wait 420; "
   + "".join(FIGHT + "wait 70; echo OPTB PHASE vr_fight; wait 420; kill monsters; wait 35; echo OPTB PHASE gap; " for _ in range(2)) + "-attack; quit",
 # the graphics card alone: a frozen fight at headset size, parts of the picture switched off one at a time in ONE launch, the whole picture between them
 'gpu': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 35; echo OPTB PHASE full; wait 175; "
   + "".join("%s; wait 20; echo OPTB PHASE %s; wait 140; %s; wait 20; echo OPTB PHASE full; wait 105; " % x for x in (("gl_render_things 0", "things_off", "gl_render_things 1"), ("gl_render_walls 0", "walls_off", "gl_render_walls 1"), ("gl_render_flats 0", "flats_off", "gl_render_flats 1"),
     ("r_drawplayersprites 0", "weapon_off", "r_drawplayersprites 1"), ("screenblocks 12", "hud_off", "screenblocks 11"), ("rstl_dust 0; rstl_smoke 0", "dust_smoke_off", "rstl_dust 0.35; rstl_smoke 1"), ("vid_scalefactor 0.85", "quarter_the_pixels", "vid_scalefactor 1.7"), ("rstl_field 0", "field_off", "rstl_field 1"))) + "quit",
 # the same frozen fight, the lighting's features off one at a time (every one goes back to HIS value, read from his ini)
 'feat': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 10; vid_scalefactor 0.85; wait 20; vid_scalefactor 1.7; wait 35; echo OPTB PHASE full; wait 140; "
   + "".join("%s; wait 15; echo OPTB PHASE %s; wait 105; %s; wait 15; %s" % (off, n, on, "echo OPTB PHASE full; wait 105; " if i % 3 == 2 else "") for i, (off, n, on) in enumerate(FEAT())) + "echo OPTB PHASE full; wait 140; quit",
 # the whole picture and nothing else, before and after the picture's size is set anew
 'still': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 35; echo OPTB PHASE full_first; wait 210; vid_scalefactor 0.85; wait 20; vid_scalefactor 1.7; wait 35; echo OPTB PHASE full; wait 280; rstl_dust 0; rstl_smoke 0; wait 15; echo OPTB PHASE full_clear_air; wait 210; quit",
}
if mode == 'prof':
    out = os.path.join(SL, 'prof_' + tag); rsq = [f for f in files if os.path.basename(f).startswith('RSQ_') and 'BDXMTiers' not in f]
    env = dict(os.environ, COUNT='RS_ScoreHUD.Layout')
    r = subprocess.run([sys.executable, os.path.join(SL, 'prof4.py'), out] + rsq, capture_output=True, text=True, env=env); print(r.stdout[-200:], r.stderr[-800:])
    files = [os.path.join(out, os.path.basename(f)) if f in rsq else f for f in files]; files = [os.path.join(out, 'OPTB_Prof.pk3')] + files
files += [os.path.join(SL, x) for x in extra] + [timer]
gone = [f for f in files if not os.path.exists(f)]
if gone: print('MISSING, not run:', gone); sys.exit(3)
print('Brutal Doom VR:', [f for f in files if '1.2_BD22' in f], 'Environment:', [os.path.basename(f) for f in files if 'Environment' in f])
plan = dict(base, files=files, tag='sl_' + tag, group=GROUPS[script], timeout=900)
pf = os.path.join(SL, 'plan_%s.json' % tag); json.dump(plan, open(pf, 'w'), indent=1)
sets = sys.argv[6] if len(sys.argv) > 6 else ''      # settings for this run alone, in the copy of his ini: name=value,name=value
t = time.time(); r = subprocess.run([sys.executable] + ([os.path.join(SL, 'sl_run.py'), pf, sets] if sets else [os.path.join(OL, 'run_opt.py'), pf]), capture_output=True, text=True, errors='replace')
o = r.stdout; print('\n'.join(l[:200] for l in o.splitlines() if re.search(r'^engine|^log |^OPTB (LOAD|SET)|GUARD|FATAL|refus|NO LOG', l))); print(r.stderr[-500:])
log = sorted(glob.glob(os.path.join(OL, 'runs', 'run_sl_%s_*.stdout.txt' % tag)), key=os.path.getmtime)[-1]
txt = open(log, encoding='latin-1').read().splitlines()
bad = [l for l in txt if re.search(r'VM execution aborted|Execution could not|^Script error, "[^"]*(zscript|\.zs)|undefined', l)]
print('stdout:', log, len(txt), 'lines;', len(bad), 'bad'); print('\n'.join(bad[:10]))
keep = [l for l in txt if l.startswith('OPTB') or l.startswith('SL')]
open(os.path.join(SL, 'result_%s.txt' % tag), 'w', encoding='latin-1').write('\n'.join(keep))
# frame time by phase
ph = 'pre'; acc = {}
for l in keep:
    m = re.match(r'OPTB PHASE (\S+)', l)
    if m: ph = m[1]; first = True; continue
    m = re.match(r'OPTB t\d+ fps ([\d.]+) avg ([\d.]+) ms med (\d+) p95 (\d+) worst (\d+)', l)
    if m: acc.setdefault(ph, []).append((float(m[2]), int(m[4]), int(m[5])))
for p, v in acc.items():
    a = sorted(x[0] for x in v); print('%-8s %2d windows  mean %.2f ms  median %.2f  p95 %.1f  worst %d' % (p, len(v), sum(a) / len(a), a[len(a) // 2], sum(x[1] for x in v) / len(v), max(x[2] for x in v)))
if mode == 'prof':
    r = subprocess.run([sys.executable, os.path.join(SL, 'sum4.py'), log, os.path.join(SL, 'prof_' + tag, 'ids.json'), '30'], capture_output=True, text=True); print(r.stdout, r.stderr[-500:])
    import shutil; keepids = open(os.path.join(SL, 'prof_' + tag, 'ids.json')).read(); shutil.rmtree(os.path.join(SL, 'prof_' + tag)); open(os.path.join(SL, 'ids_%s.json' % tag), 'w').write(keepids)   # the timed copies this job made
