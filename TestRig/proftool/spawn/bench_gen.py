import sys,zipfile
# gen.py out.pk3 K kind : a bench pack with K extra spawn handlers of one kind
out,K,kind=sys.argv[1],int(sys.argv[2]),sys.argv[3]
body={
 'trivial':'if (!e.Thing) return; if (e.Thing.bMissile && e.Thing.bIsMonster) cnt++;',
 'map':'if (!e.Thing) return; Name n = e.Thing.GetClassName(); int v = m.GetIfExists(n); if (v == 0) { v = (n == \'Rocket\') ? 1 : 2; m.Insert(n, v); } if (v == 1) cnt++;',
 'arr':'if (!e.Thing) return; int n = int(e.Thing.GetClassName()); int v = n < a.Size() ? a[n] : 0; if (v == 0) { if (n >= a.Size()) { int o = a.Size(); a.Resize(n + 64); for (int i = o; i < a.Size(); i++) a[i] = 0; } v = (e.Thing.GetClassName() == \'Rocket\') ? 1 : 2; a[n] = v; } if (v == 1) cnt++;',
 'cvarpertic':'if (!e.Thing) return; if (t != level.maptime) { t = level.maptime; on = CVar.FindCVar("sv_infiniteammo").GetBool(); } if (!on) return; if (e.Thing.bMissile) cnt++;',
 'cr':'',
 'empty':'',
}[kind]
zs=['version "4.14"',
'class RSQB_Dummy : Actor { int idx; RSQB_Bench bh; Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR } States { Spawn: TNT1 A 2; Stop; } override void PostBeginPlay() { Super.PostBeginPlay(); if (idx == 0) bh.p0 = MSTimeF(); else if (idx == 3999) { bh.Report(MSTimeF() - bh.p0, bh.sp); } } }',
'class RSQB_Bench : EventHandler { double p0, sp;',
' void Report(double pbp, double sp) { Console.Printf("RSQBENCH K=%d kind=%s spawnloop %%.3f us/spawn  postbeginplay+hooks %%.3f us/spawn", sp * 1000.0 / 4000, pbp * 1000.0 / 3999); }' % (K, kind),
' override void WorldTick() {',
'  if (level.maptime < 40 || level.maptime > 60 || level.maptime % 3) return;',
'  let mo = players[consoleplayer].mo; if (!mo) return;',
'  double t0 = MSTimeF();',
'  for (int i = 0; i < 4000; i++) { let a = RSQB_Dummy(Actor.Spawn("RSQB_Dummy", mo.pos, ALLOW_REPLACE)); a.idx = i; a.bh = self; }',
'  sp = MSTimeF() - t0;',
' }','}']
names=['RSQB_Bench']
for k in range(K):
    if kind=='empty':
        zs.append('class RSQB_H%d : EventHandler { override void WorldThingSpawned(WorldEvent e) { } }'%k)
    elif kind=='cr':
        zs.append('class RSQB_H%d : EventHandler { override void CheckReplacement(ReplaceEvent e) { if (e.Replacee == "Rocket") e.Replacement = "Rocket"; } }'%k)
    else:
        zs.append('class RSQB_H%d : EventHandler { int cnt; int t; bool on; Map<Name,int> m; Array<int> a; override void WorldThingSpawned(WorldEvent e) { %s } }'%(k,body))
    names.append('RSQB_H%d'%k)
with zipfile.ZipFile(out,'w') as z:
    z.writestr('zscript.txt','\n'.join(zs)+'\n')
    z.writestr('MAPINFO.txt','GameInfo { AddEventHandlers = %s }\n'%', '.join('"%s"'%n for n in names))
