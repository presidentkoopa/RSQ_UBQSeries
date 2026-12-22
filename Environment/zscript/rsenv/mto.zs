// RSQ Environment: MTO LIQUIDS by MObreck, whole (owner 2026-12-22). What falls into a liquid throws up Heretic's splash, in the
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
class MOGreenSplash : MOBlueSplash { Default { Translation "192:207=112:127"; } }
class MOGunkSplash : MOBlueSplash { Default { Translation "192:207=152:159"; } }
class MORedSplash : MOBlueSplash { Default { Translation "192:207=176:191"; } }
class MOBrownSplash : MOBlueSplash { Default { Translation "192:207=136:151"; } }
class MOMilkSplash : MOBlueSplash { Default { Translation "192:207=192:199"; } }
class MOPurpleSplash : MOBlueSplash { Default { Translation "192:207=250:254"; } }
class MOBlackSplash : MOBlueSplash { Default { Translation "192:199=236:239", "200:207=5:8"; } }
class MOYellowSplash : MOBlueSplash { Default { Translation "192:199=224:231", "200:207=160:167"; } }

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
class MOGreenSplashBase : MOBlueSplashBase { Default { Translation "192:207=112:127"; } }
class MOGunkSplashBase : MOBlueSplashBase { Default { Translation "192:207=152:159"; } }
class MORedSplashBase : MOBlueSplashBase { Default { Translation "192:207=176:191"; } }
class MOBrownSplashBase : MOBlueSplashBase { Default { Translation "192:207=136:151"; } }
class MOMilkSplashBase : MOBlueSplashBase { Default { Translation "192:207=192:199"; } }
class MOPurpleSplashBase : MOBlueSplashBase { Default { Translation "192:207=250:254"; } }
class MOBlackSplashBase : MOBlueSplashBase { Default { Translation "192:199=236:239", "200:207=5:8"; } }
class MOYellowSplashBase : MOBlueSplashBase { Default { Translation "192:199=224:231", "200:207=160:167"; } }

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
