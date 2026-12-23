# WHICH SPRITES ARE GORE (owner 2026-12-22/23, Gore Light). Read by build_things.py: a sprite that lies in a gore folder of
# its mod gets shaders/rstl/field_gore.fp, every other sprite field_thing.fp as before (build_field.py tells the two apart).
# A folder is a gore folder when its own name, or the name of a folder it lies in, says so:
#   Brutal Doom 22: goregeneric (and its blood, carbonized ...), decorations/gore, monsters/<name>/gore, .../gibs,
#                   .../aliengore
#   XMVE:           gore, gore_generic, monsters/gore (carbonized, newdeaths, burningman, flatsprites), nazigibs,
#                   deathguts, bloodloss
# NOT gore: a monster whose name has blood in it (blooddemon), fatalities, and every other folder.
# To see what a mod's folders come to:  python3 gore_rule.py <pk3...>
import re
_PART = re.compile(r'gore|gibs?$|guts$|^blood$|^bloodloss$|^carbonized$')
def is_gore(path):
    """path: a file's name inside the pack. True when it lies under sprites/ in a gore folder."""
    parts = path.lower().split('/')[1:-1]
    return any(_PART.search(p) for p in parts)
if __name__ == '__main__':
    import sys, zipfile, collections
    for p in sys.argv[1:]:
        c = collections.Counter()
        for n in zipfile.ZipFile(p).namelist():
            if n.lower().startswith('sprites/') and not n.endswith('/') and is_gore(n): c[n.lower().rsplit('/', 1)[0]] += 1
        print(p, sum(c.values()))
        for d, k in sorted(c.items()): print('   %5d %s' % (k, d))
