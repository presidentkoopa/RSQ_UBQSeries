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
    s = os.path.join(SL, swap, b)
    if swap != '-' and os.path.exists(s): f = s; print('swapped in:', b)
    files.append(f)
FIGHT = "summon ZombieMan; wait 10; summon ShotgunGuy; wait 10; summon DoomImp; wait 10; summon DoomImp; wait 10; summon ChaingunGuy; wait 10; summon Demon; wait 10; summon DoomImp; wait 10; summon ZombieMan; "
VR = "vr_mode 3; vid_scalefactor 1.7; "
GROUPS = {
 'fight': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE calm0; wait 350; " + "".join(FIGHT + "wait 70; echo OPTB PHASE fight; wait 420; kill monsters; wait 35; echo OPTB PHASE between; " for _ in range(3)) + "-attack; wait 105; echo OPTB PHASE calm; wait 420; quit",
 'floor': "+wait 140; vr_mode 3; vid_scalefactor 0.5; god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE calm0; wait 350; " + "".join(FIGHT + "wait 70; echo OPTB PHASE fight; wait 420; kill monsters; wait 35; echo OPTB PHASE between; " for _ in range(3)) + "-attack; wait 105; echo OPTB PHASE calm; wait 420; quit",
 'load': "+wait 140; quit",
 # one launch, both questions: the processor alone (small picture), then headset size
 'all': "+wait 140; vr_mode 3; vid_scalefactor 0.5; god; sv_infiniteammo 1; give all; use Rifle; wait 35; +attack; wait 35; echo OPTB PHASE cpu_calm; wait 420; "
   + "".join(FIGHT + "wait 70; echo OPTB PHASE cpu_fight; wait 420; kill monsters; wait 35; echo OPTB PHASE gap; " for _ in range(2)) + "wait 70; vid_scalefactor 1.7; wait 70; echo OPTB PHASE vr_calm; wait 420; "
   + "".join(FIGHT + "wait 70; echo OPTB PHASE vr_fight; wait 420; kill monsters; wait 35; echo OPTB PHASE gap; " for _ in range(2)) + "-attack; quit",
 # the graphics card alone: a frozen fight at headset size, parts of the picture switched off one at a time in ONE launch, the whole picture between them
 'gpu': "+wait 140; " + VR + "god; sv_infiniteammo 1; give all; use Rifle; wait 35; " + FIGHT + "wait 40; freeze; wait 35; echo OPTB PHASE full; wait 175; "
   + "".join("%s; wait 20; echo OPTB PHASE %s; wait 140; %s; wait 20; echo OPTB PHASE full; wait 105; " % x for x in (("gl_render_things 0", "things_off", "gl_render_things 1"), ("gl_render_walls 0", "walls_off", "gl_render_walls 1"), ("gl_render_flats 0", "flats_off", "gl_render_flats 1"),
     ("r_drawplayersprites 0", "weapon_off", "r_drawplayersprites 1"), ("screenblocks 12", "hud_off", "screenblocks 11"), ("rstl_dust 0; rstl_smoke 0", "dust_smoke_off", "rstl_dust 0.35; rstl_smoke 1"), ("vid_scalefactor 0.85", "quarter_the_pixels", "vid_scalefactor 1.7"), ("rstl_field 0", "field_off", "rstl_field 1"))) + "quit",
}
if mode == 'prof':
    out = os.path.join(SL, 'prof_' + tag); rsq = [f for f in files if os.path.basename(f).startswith('RSQ_') and 'BDXMTiers' not in f]
    env = dict(os.environ, COUNT='RS_ScoreHUD.Layout')
    r = subprocess.run([sys.executable, os.path.join(SL, 'prof4.py'), out] + rsq, capture_output=True, text=True, env=env); print(r.stdout[-200:], r.stderr[-800:])
    files = [os.path.join(out, os.path.basename(f)) if f in rsq else f for f in files]; files = [os.path.join(out, 'OPTB_Prof.pk3')] + files
files += [os.path.join(SL, x) for x in extra] + [timer]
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
