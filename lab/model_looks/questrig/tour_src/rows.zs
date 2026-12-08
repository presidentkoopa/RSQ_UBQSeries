
class RSQT_Row1 : Actor
{
	Default { +NOINTERACTION }
	void RSL_Put(class<Actor> cls, double col, double fwd)
	{
		double side = (col - 1.5) * 40.0;
		vector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);
		Actor a = Spawn(cls, p, ALLOW_REPLACE);
		if (a) a.angle = angle + 180.0;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSL_Put("RSLookGun_Rim", 0, 84.0);
		RSL_Put("RSLook_Rim", 0, 150.0);
		RSL_Put("RSLookGun_Scroll", 1, 84.0);
		RSL_Put("RSLook_Scroll", 1, 150.0);
		RSL_Put("RSLookGun_Dissolve", 2, 84.0);
		RSL_Put("RSLook_Dissolve", 2, 150.0);
		RSL_Put("RSLookGun_Holo", 3, 84.0);
		RSL_Put("RSLook_Holo", 3, 150.0);
		Destroy();
	}
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQT_Row2 : Actor
{
	Default { +NOINTERACTION }
	void RSL_Put(class<Actor> cls, double col, double fwd)
	{
		double side = (col - 1.5) * 40.0;
		vector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);
		Actor a = Spawn(cls, p, ALLOW_REPLACE);
		if (a) a.angle = angle + 180.0;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSL_Put("RSLookGun_Flash", 0, 84.0);
		RSL_Put("RSLook_Flash", 0, 150.0);
		RSL_Put("RSLookGun_Tier", 1, 84.0);
		RSL_Put("RSLook_Tier", 1, 150.0);
		RSL_Put("RSLookGun_Chrome", 2, 84.0);
		RSL_Put("RSLook_Chrome", 2, 150.0);
		RSL_Put("RSLookGun_Overheat", 3, 84.0);
		RSL_Put("RSLook_Overheat", 3, 150.0);
		Destroy();
	}
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQT_Row3 : Actor
{
	Default { +NOINTERACTION }
	void RSL_Put(class<Actor> cls, double col, double fwd)
	{
		double side = (col - 1.5) * 40.0;
		vector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);
		Actor a = Spawn(cls, p, ALLOW_REPLACE);
		if (a) a.angle = angle + 180.0;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSL_Put("RSLookGun_Gold", 0, 84.0);
		RSL_Put("RSLook_Gold", 0, 150.0);
		RSL_Put("RSLookGun_Toon", 1, 84.0);
		RSL_Put("RSLook_Toon", 1, 150.0);
		RSL_Put("RSLookGun_Glitch", 2, 84.0);
		RSL_Put("RSLook_Glitch", 2, 150.0);
		RSL_Put("RSLookGun_Veins", 3, 84.0);
		RSL_Put("RSLook_Veins", 3, 150.0);
		Destroy();
	}
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQT_Row4 : Actor
{
	Default { +NOINTERACTION }
	void RSL_Put(class<Actor> cls, double col, double fwd)
	{
		double side = (col - 1.5) * 40.0;
		vector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);
		Actor a = Spawn(cls, p, ALLOW_REPLACE);
		if (a) a.angle = angle + 180.0;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSL_Put("RSLookGun_Frost", 0, 84.0);
		RSL_Put("RSLook_Frost", 0, 150.0);
		RSL_Put("RSLookGun_Shield", 1, 84.0);
		RSL_Put("RSLook_Shield", 1, 150.0);
		RSL_Put("RSLookGun_Iri", 2, 84.0);
		RSL_Put("RSLook_Iri", 2, 150.0);
		RSL_Put("RSLookGun_Plain", 3, 84.0);
		RSL_Put("RSLook_Plain", 3, 150.0);
		Destroy();
	}
	States { Spawn: TNT1 A -1; Stop; }
}
