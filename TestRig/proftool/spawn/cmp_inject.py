#!/usr/bin/env python3
"""TEST ONLY. Puts the OLD decision beside the NEW code in built pk3s (perf/spawn-router, 2026-12-03): every call of
a changed spawn hook works out what the old code would have done (its own text, side-effect free) and compares it with
what the new code did (RSQCmp.Check). Usage: cmp_inject.py <dir with the new pk3s> (rewrites them in place)."""
import sys, zipfile, os, re

def wrap(text, cls_marker, sig, newname, pre, post):
    """Rename the hook `sig` that follows cls_marker to newname and put a wrapper override in its place."""
    i = text.index(cls_marker)
    j = text.index(sig, i)
    params = sig[sig.index('(') + 1:sig.rindex(')')]
    arg = params.split()[-1]
    wrapper = '%s { %s %s(%s); %s }\n\t' % (sig, pre, newname, arg, post)
    return text[:j] + wrapper + sig.replace('override void ' + sig.split('void ')[1].split('(')[0], 'void ' + newname) + text[j + len(sig):]

def sub1(text, old, new):
    assert text.count(old) == 1, ('anchor', old[:80], text.count(old))
    return text.replace(old, new)

EDITS = {
 'RSQ_Optimization.pk3': {'zscript/rsqgo/manager.zs': [
   ('wrap', 'class RSQGO_Manager', 'override void CheckReplacement(ReplaceEvent e)', 'RSQCMP_CR',
    'bool cmpOn = e.Replacee && IsOn() && Ready(); Class<Actor> cmpWant = cmpOn ? CmpOld(e.Replacee) : null; Class<Actor> cmpR0 = e.Replacement;',
    'RSQCmp.Check("Gore.CR", e.Replacement == (cmpWant ? cmpWant : cmpR0), e.Replacee ? e.Replacee.GetClassName() : \'None\', cmpWant != null);'),
   ('sub', '	transient Map<Name, int> notOurs;\n',
    '	transient Map<Name, int> notOurs;\n'
    '	Class<Actor> CmpOld(Class<Actor> r)   // the OLD takeover (before 2026-12-03), as it was\n'
    '	{\n'
    '		int c; bool has;\n'
    '		[c, has] = data.byName.CheckValue(r.GetClassName());\n'
    '		if (has) return data.cCls[c];\n'
    '		Class<Actor> dc = RSQGO_Deaths.Lookup(self, r.GetClassName()); if (dc) return dc;\n'
    '		Class<Actor> gc = RSQGO_Gibs.Lookup(self, r.GetClassName()); if (gc) return gc;\n'
    '		if (!res) res = RSQGO_ResidueRings.Get(true);\n'
    '		return res ? res.TakeOver(r) : null;\n'
    '	}\n'),
 ]},
 'RSQ_Saber.pk3': {'zscript.txt': [
   ('wrap', 'class UBQS_Bridge', 'override void CheckReplacement(ReplaceEvent e)', 'RSQCMP_CR',
    'bool cmpAct = On() && !e.IsFinal && e.Replacee && IsTheirs(e.Replacee); bool cmpF0 = e.IsFinal;',
    'RSQCmp.Check("Saber.Bridge.CR", cmpAct == (!cmpF0 && e.IsFinal), e.Replacee ? e.Replacee.GetClassName() : \'None\', cmpAct);'),
   ('wrap', 'class UBQS_Memory', 'override void WorldThingSpawned(WorldEvent e)', 'RSQCMP_WTS',
    'bool cmpPush = e.Thing && e.Thing.bMissile && !(e.Thing is "UBQS_Thrown") && !IsClaw(e.Thing); int cmpN0 = missiles.Size();'
    ' if (e.Thing && e.Thing.bMissile) RSQCmp.Check("Saber.Memory.ClawKnown", ClawKnown(e.Thing) == IsClaw(e.Thing), e.Thing.GetClassName(), IsClaw(e.Thing));',
    'RSQCmp.Check("Saber.Memory.WTS", cmpPush == (missiles.Size() == cmpN0 + 1), e.Thing ? e.Thing.GetClassName() : \'None\', cmpPush);'),
 ]},
 'RSQ_Melee.pk3': {'zscript/rsqml/slappers.zs': [
   ('wrap', 'class RSQML_Slappers', 'override void CheckReplacement(ReplaceEvent e)', 'RSQCMP_CR',
    'bool cmpAct = false; if (On() && !e.IsFinal) { Class<Actor> cmpC = e.Replacement ? e.Replacement : e.Replacee; cmpAct = IsGun(cmpC); } bool cmpF0 = e.IsFinal;',
    'RSQCmp.Check("Melee.Slappers.CR", cmpAct == (!cmpF0 && e.IsFinal), e.Replacee ? e.Replacee.GetClassName() : \'None\', cmpAct);'),
 ]},
 'RSQ_Grenade.pk3': {
  'zscript/rsqgn/barrel.zs': [
   ('wrap', 'class RSQGN_BarrelSwap', 'override void CheckReplacement(ReplaceEvent e)', 'RSQCMP_CR',
    'bool cmpAct = false; if (e.Replacee && !e.IsFinal && On()) { Name cmpN = e.Replacee.GetClassName(); cmpAct = (cmpN == \'ExplosiveBarrel\' || cmpN == \'ExplosiveBarrel1\') && !(BDBarrel() && !ReplacesBD()); } Class<Actor> cmpR0 = e.Replacement;',
    'class<Actor> cmpB = "RSQGN_Barrel"; RSQCmp.Check("Grenade.BarrelSwap.CR", cmpAct ? e.Replacement == cmpB : e.Replacement == cmpR0, e.Replacee ? e.Replacee.GetClassName() : \'None\', cmpAct);'),
  ],
  'zscript/rsqgn/bdlaunch.zs': [
   ('wrap', 'class RSQGN_BDLaunchers', 'override void WorldThingSpawned(WorldEvent e)', 'RSQCMP_WTS',
    'int cmpOld = 0; if (e.thing && On()) { if (IsShot(e.thing.GetClassName())) cmpOld = 1; else if (IsLook(e.thing)) cmpOld = 2; } cmpPath = 0; Name cmpName = e.thing ? e.thing.GetClassName() : \'None\';',
    'RSQCmp.Check("Grenade.BDLaunchers.WTS", cmpOld == cmpPath, cmpName, cmpOld != 0);'),
   ('sub', '		if (!On()) return;\n		if (shot) { shots.Push(a); return; }\n',
    '		if (!On()) return;\n		cmpPath = shot ? 1 : 2;\n		if (shot) { shots.Push(a); return; }\n'),
   ('sub', '	int removed;', '	int removed;\n	int cmpPath;'),
  ]},
 'RSQ_SlowMo.pk3': {'zscript/rsqsm/clock.zs': [
   ('sub', '		if (spBlast && BlastKind(e.Thing) != 0) WatchBlast(e.Thing);\n',
    '		bool cmpOld = spBlast && !(Cv("rsqsm_trig_grenade", 0) == 0 && Cv("rsqsm_trig_ou", 0) == 0) && BlastKind(e.Thing) != 0;   // the OLD line: WatchBlast(e.Thing) when spBlast, and its two gates\n'
    '		cmpWatched = false;\n'
    '		if (spBlast && BlastKind(e.Thing) != 0) WatchBlast(e.Thing);\n'
    '		RSQCmp.Check("SlowMo.Clock.WTS", cmpOld == cmpWatched, e.Thing.GetClassName(), cmpOld);\n'),
   ('sub', '		int k = BlastKind(a);\n		if (k == 0) return;\n		if (a.GetClassName() == \'RSQGN_HandBlast\')',
    '		int k = BlastKind(a);\n		if (k == 0) return;\n		cmpWatched = true;\n		if (a.GetClassName() == \'RSQGN_HandBlast\')'),
   ('sub', '	private transient Map<Name, int> byClass;', '	private transient Map<Name, int> byClass;\n	transient bool cmpWatched;'),
 ]},
 'RSQ_GunCards.pk3': {'zscript/rsqgc/cnd.zs': [
   ('wrap', 'class RSQGC_CndHandler', 'override void WorldThingSpawned(WorldEvent e)', 'RSQCMP_WTS',
    'bool cmpOld = false; { let c = e.Thing; if (c && c.bMissile && RSQGC_Cnd.On()) { let mo = PlayerPawn(c.target); cmpOld = mo && mo.player; } } cmpPassed = false;',
    'RSQCmp.Check("GunCards.Cnd.WTS", cmpOld == cmpPassed, e.Thing ? e.Thing.GetClassName() : \'None\', cmpOld);'),
   ('sub', '		if (!mo || !mo.player || !RSQGC_Cnd.On()) return;\n',
    '		if (!mo || !mo.player || !RSQGC_Cnd.On()) return;\n		cmpPassed = true;\n'),
   ('sub', '	double rateAcc[MAXPLAYERS * 2];', '	double rateAcc[MAXPLAYERS * 2];\n	transient bool cmpPassed;'),
 ]},
 'RSQ_Score.pk3': {'zscript/rsscore/head.zs': [
   ('wrap', 'class RS_ScoreHead', 'override void CheckReplacement(ReplaceEvent e)', 'RSQCMP_CR',
    'Class<Actor> cmpWant = null; if (e.Replacee && On()) { Classes(); for (int i = 0; i < repFromC.Size(); i++) { if (e.Replacee != repFromC[i]) continue; cmpWant = repTo[i]; break; } } Class<Actor> cmpR0 = e.Replacement;',
    'RSQCmp.Check("Score.Head.CR", e.Replacement == (cmpWant ? cmpWant : cmpR0), e.Replacee ? e.Replacee.GetClassName() : \'None\', cmpWant != null);'),
 ]},
}

def main():
    d = sys.argv[1]
    for pk3, files in EDITS.items():
        p = os.path.join(d, pk3)
        with zipfile.ZipFile(p) as zi:
            items = [(info, zi.read(info.filename)) for info in zi.infolist()]
        out = p + '.tmp'
        with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zo:
            for info, data in items:
                if info.filename in files:
                    t = data.decode('latin-1')
                    for ed in files[info.filename]:
                        if ed[0] == 'sub': t = sub1(t, ed[1], ed[2])
                        else: t = wrap(t, *ed[1:])
                    data = t.encode('latin-1')
                    print('injected', pk3, info.filename, len(files[info.filename]))
                zo.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
        os.replace(out, p)

if __name__ == '__main__':
    main()
