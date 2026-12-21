# Structure lane: one queued request, several launches. python sl_batch.py <jobs.json>: [[tag, mode, swap, script], ...]
# Before each launch it waits for any other copy of the game to end (up to 10 minutes; still there: skipped), then up to
# 90 s for the graphics card to go under 12%. A card that stays busier does NOT stop the launch: the number and what is
# using it are written beside the result, so a doubtful run can be thrown out by eye.
import sys, json, subprocess, os, time
SL = os.path.dirname(os.path.abspath(__file__))
def util():
    try: return int(subprocess.run(['nvidia-smi', '--query-gpu=utilization.gpu', '--format=csv,noheader,nounits'], capture_output=True, text=True, timeout=20, creationflags=0x08000000).stdout.split()[0])
    except Exception as e: return -1
NW = dict(capture_output=True, text=True, errors='replace', creationflags=0x08000000)
def procs(names): return [l.split(',')[0].strip('"') for l in subprocess.run(['tasklist', '/fo', 'csv', '/nh'], **NW).stdout.splitlines() if any(x in l.lower() for x in names)]
def quiet():
    t0 = time.time()
    while procs(('zdoom', 'uzdoom')):
        if time.time() - t0 > 600: print('another copy of the game is running:', procs(('zdoom', 'uzdoom')), flush=True); return False
        time.sleep(3)
    t1 = time.time(); ok = 0; seen = []
    while time.time() - t1 < 90 and ok < 5:
        u = util(); seen.append(u); ok = ok + 1 if u < 12 else 0; time.sleep(2)
    print('waited %.0f s; graphics card %s%%; VR programs open: %s' % (time.time() - t0, seen[-6:], procs(('vrserver', 'vrcompositor', 'virtualdesktop', 'oculus', 'ovrserver')) or 'none'), flush=True)
    if ok < 5:
        try: print('  in use by:\n' + subprocess.run(['nvidia-smi', 'pmon', '-c', '1'], timeout=20, **NW).stdout[-2500:], flush=True)
        except Exception as e: print('  (cannot tell what is using it: %s)' % e, flush=True)
    return True
for j in json.load(open(os.path.join(SL, sys.argv[1]))):
    print('=====', *j, flush=True); py = j[0].endswith('.py'); mk = j[0] in ('sl_make.py', 'sl_drop.py')
    if not mk and j[0] not in ('sl_desk.py', 'sl_final.py') and not quiet(): print('NOT RUN', flush=True); continue
    r = subprocess.run([sys.executable, os.path.join(SL, j[0] if py else 'sl_job.py')] + (j[1:] if py else j), capture_output=True, text=True, errors='replace'); print(r.stdout[-9000:], r.stderr[-1500:], flush=True)
    if not mk: print('graphics card right after:', [util() for _ in range(3)], flush=True)
