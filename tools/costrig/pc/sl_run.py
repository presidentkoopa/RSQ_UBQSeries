# Structure lane: python sl_run.py <plan.json> <name=value,name=value> : the optimization lane's run_opt.py, unchanged, but the COPY of
# his ini it makes gets these settings first (some, like gl_pipeline_depth, only count at the start). His own ini is never written.
import sys, re, os, shutil, runpy
sets = dict(x.split('=') for x in sys.argv[2].split(',')); real = shutil.copyfile
def cp(a, b, **k):
    r = real(a, b, **k)
    if b.lower().endswith('.ini'):
        t = open(b, encoding='utf-8', errors='surrogateescape', newline='').read()
        for n, v in sets.items():
            t, c = re.subn(r'(?mi)^%s=[^\r\n]*' % re.escape(n), lambda m: '%s=%s' % (n, v), t)
            if not c: t = re.sub(r'(?m)^\[GlobalSettings\](\r?\n)', lambda m: m[0] + '%s=%s' % (n, v) + m[1], t, count=1)
            print('OPTB SET %s=%s (%s)' % (n, v, 'changed' if c else 'added'))
        open(b, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(t)
    return r
shutil.copyfile = cp; p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'optlane', 'run_opt.py')
sys.argv = [p, sys.argv[1]]; runpy.run_path(p, run_name='__main__')
