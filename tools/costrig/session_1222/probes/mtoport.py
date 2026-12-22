import re
t=open('/tmp/mto/TERRAIN').read().replace('\r','')
t=re.sub(r'(?m)^floor (?!optional)',r'floor optional ',t)
open('TERRAIN.mto','w').write('// MTO LIQUIDS by MObreck, whole (owner 2026-12-22: "do not fuck with those"): its splashes, its floors, its names. The one change:\n// every floor is "optional", so a game without a flat (Doom 1 has no RROCK) says nothing about it. The actors: zscript/rsenv/mto.zs.\n\n'+t)
T={'Green':'"192:207=112:127"','Gunk':'"192:207=152:159"','Red':'"192:207=176:191"','Brown':'"192:207=136:151"','Milk':'"192:207=192:199"','Purple':'"192:207=250:254"','Black':'"192:199=236:239", "200:207=5:8"','Yellow':'"192:199=224:231", "200:207=160:167"'}
d=open('/tmp/mto/DECORATE').read()
for k,v in T.items():
    for b in ('Splash','SplashBase'): assert re.search(r'ACTOR MO%s%s : MOBlue%s\s*\{\s*Translation %s\s*\}'%(k,b,b,re.escape(v)),d),(k,b)
o='''// RSQ Environment: MTO LIQUIDS by MObreck, whole (owner 2026-12-22). What falls into a liquid throws up Heretic's splash, in the
// liquid's color. These are its own actors: its names, its sprites (sprites/mto, byte for byte), its colors, its times, its
// motion, out of its DECORATE; TERRAIN.mto says which floor makes which. Nothing of its look is ours to change.
// The names stay for a second reason: saves made with MTO Liquids loaded hold them.
// Added: the World page's "Liquid Splashes" switch (RSEnv_MtoSwitch).
mixin class RSEnv_MtoSwitch
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		if (!rsenv_splash) { A_StopSounds(0, 0); Destroy(); }
	}
}

class MOBlueSplash : Actor
{
	mixin RSEnv_MtoSwitch;
	Default
	{
		Radius 2;
		Height 4;
		+NOBLOCKMAP
		+MISSILE
		+DROPOFF
		+NOTELEPORT
		Gravity 0.125;          // (+LOWGRAVITY)
		+CANNOTPUSH
		+DONTSPLASH
		+DONTBLAST
	}
	States
	{
	Spawn:
		SPSH ABC 8;
		SPSH D 16;
		Stop;
	Death:
		SPSH D 10;
		Stop;
	}
}
'''
for k,v in T.items(): o+='class MO%sSplash : MOBlueSplash { Default { Translation %s; } }\n'%(k,v)
o+='''
class MOBlueSplashBase : Actor
{
	mixin RSEnv_MtoSwitch;
	Default
	{
		+NOBLOCKMAP
		+NOCLIP
		+NOGRAVITY
		+DONTSPLASH
		+DONTBLAST
	}
	States
	{
	Spawn:
		SPSH EFGHIJK 5;
		Stop;
	}
}
'''
for k,v in T.items(): o+='class MO%sSplashBase : MOBlueSplashBase { Default { Translation %s; } }\n'%(k,v)
o+='''
class MOLavaSplash : Actor
{
	mixin RSEnv_MtoSwitch;
	Default
	{
		+NOBLOCKMAP
		+NOCLIP
		+NOGRAVITY
		+DONTSPLASH
		+DONTBLAST
	}
	States
	{
	Spawn:
		LVAS ABCDEF 5 Bright;
		Stop;
	}
}
class MOLavaYellow : MOLavaSplash { Default { Translation "208:223=224:231"; } }

class MOLavaSmoke : Actor
{
	mixin RSEnv_MtoSwitch;
	Default
	{
		+NOBLOCKMAP
		+NOCLIP
		+NOGRAVITY
		+DONTSPLASH
		RenderStyle "Translucent";
		DefaultAlpha;
	}
	States
	{
	Spawn:
		LVAS GHIJK 5 Bright;
		Stop;
	}
}

// Empty, for saves made with OpenWindows and LiveReverb loaded (a save names its classes, and does not load without them).
class windows_EventHandler : EventHandler {}
class DistanceCheckerCeiling : Actor
{
	States
	{
	Spawn:
	Death:
		TNT1 A 1;
		TNT1 A 3;
		Stop;
	}
}
'''
open('zscript/rsenv/mto.zs','w').write(o)
def sub(f,a,b):
    s=open(f).read(); assert s.count(a)==1,(f,a,s.count(a)); open(f,'w').write(s.replace(a,b))
sub('zscript/rsenv/reverb.zs','		String cn = "DistanceCheckerCeiling"; class<Actor> old = cn;\n		aside = old != null;\n','		aside = Wads.CheckNumForFullName("acs/lr_script.o") >= 0;\n')
s=open('zscript.txt').read(); s=re.sub(r'(?m)^#include "zscript/rsenv/splash.zs".*$','#include "zscript/rsenv/mto.zs"        // World: MTO Liquids by MObreck, whole (TERRAIN.mto, sprites/mto, sounds/mto)',s); open('zscript.txt','w').write(s)
s=open('SNDINFO.world').read(); i=s.index('// a thing falling into a liquid (splash.zs)'); s=s[:i]+'''// MTO Liquids by MObreck: its three sounds (Heretic's and Hexen's), its names
mto/water  "sounds/mto/DSWATER.lmp"
mto/lava   "sounds/mto/DSLAVA.lmp"
mto/muck   "sounds/mto/DSMUCK.lmp"
'''; open('SNDINFO.world','w').write(s)
sub('MAPINFO.txt','"rsenv/splash/water", "rsenv/splash/lava", "rsenv/splash/muck", ','"mto/water", "mto/lava", "mto/muck", ')
sub('MENUDEF.txt',"Whatever falls into water, nukage, blood, slime or lava splashes: bigger the heavier it is, in the liquid's own color.","Whatever falls into water, nukage, blood, slime or lava splashes. MObreck's MTO Liquids, with Heretic's splash.")
sub('CVARINFO.txt',"what falls into a liquid splashes, by its weight, in the liquid's color (splash.zs, TERRAIN.rsenv)","MTO Liquids by MObreck, whole (mto.zs, TERRAIN.mto)")
