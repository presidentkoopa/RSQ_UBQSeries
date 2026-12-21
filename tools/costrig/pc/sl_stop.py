# Structure lane: python sl_stop.py <jobs.json> : stops MY OWN queued batch (python sl_batch.py <jobs.json>) and everything it started, nothing else. Says what it stopped and what is left.
import subprocess, sys, json, os
want = sys.argv[1]; NW = dict(capture_output=True, text=True, errors='replace', creationflags=0x08000000)
def ps():
    r = subprocess.run(['powershell', '-NoProfile', '-Command', 'Get-CimInstance Win32_Process | Select-Object ProcessId,ParentProcessId,Name,CommandLine | ConvertTo-Json -Compress'], **NW).stdout
    return json.loads(r)
P = ps(); mine = [p for p in P if 'sl_batch.py' in (p['CommandLine'] or '') and want in (p['CommandLine'] or '') and 'python' in p['Name'].lower()]
if not mine: print('not running:', want)
ids = {p['ProcessId'] for p in mine}; grew = True
while grew:
    more = {p['ProcessId'] for p in P if p['ParentProcessId'] in ids} - ids; grew = bool(more); ids |= more
for p in P:
    if p['ProcessId'] in ids: print('stopping', p['ProcessId'], p['Name'], (p['CommandLine'] or '')[:110])
for p in mine: print(subprocess.run(['taskkill', '/PID', str(p['ProcessId']), '/T', '/F'], **NW).stdout.strip())
import time; time.sleep(3)
print('game copies still open:', [(p['ProcessId'], p['Name'], (p['CommandLine'] or '')[:90]) for p in ps() if 'zdoom' in p['Name'].lower()] or 'none')
