version "4.10"

// RS Model Looks test actors (QZD 17.3). In a map:  summon RSLookGallery
// Each look is a sphere (RSLook_<Look>) and a gun (RSLookGun_<Look>) that turn slowly.
// RSLookFlashDummy flashes white for 2 tics when shot; RSLookDissolveDemo and RSLookHeatDemo
// step through fixed-progress skins with A_ChangeModel, the per-actor way to drive a shader.

class RSLookBase : Actor
{
	Default
	{
		Radius 16;
		Height 48;
		+NOGRAVITY
		+NOBLOCKMAP
	}
	States
	{
	Spawn:
		RSLK A 1 { angle += 2.0; }
		Loop;
	}
}

class RSLook_Plain : RSLookBase {}    // Plain (engine default shader)
class RSLookGun_Plain : RSLookBase {}
class RSLook_Rim : RSLookBase {}    // Rim Glow
class RSLookGun_Rim : RSLookBase {}
class RSLook_Scroll : RSLookBase {}    // Energy Scroll
class RSLookGun_Scroll : RSLookBase {}
class RSLook_Dissolve : RSLookBase {}    // Dissolve
class RSLookGun_Dissolve : RSLookBase {}
class RSLook_Holo : RSLookBase {}    // Hologram
class RSLookGun_Holo : RSLookBase {}
class RSLook_Flash : RSLookBase {}    // Hit Flash
class RSLookGun_Flash : RSLookBase {}
class RSLook_Tier : RSLookBase {}    // Tier Pulse
class RSLookGun_Tier : RSLookBase {}
class RSLook_Chrome : RSLookBase {}    // Chrome (matcap)
class RSLookGun_Chrome : RSLookBase {}
class RSLook_Overheat : RSLookBase {}    // Overheat
class RSLookGun_Overheat : RSLookBase {}
class RSLook_Gold : RSLookBase {}    // Gold Shimmer
class RSLookGun_Gold : RSLookBase {}
class RSLook_Toon : RSLookBase {}    // Cel / Toon
class RSLookGun_Toon : RSLookBase {}
class RSLook_Glitch : RSLookBase {}    // Glitch
class RSLookGun_Glitch : RSLookBase {}
class RSLook_Veins : RSLookBase {}    // Plasma Veins
class RSLookGun_Veins : RSLookBase {}
class RSLook_Frost : RSLookBase {}    // Frost
class RSLookGun_Frost : RSLookBase {}
class RSLook_Shield : RSLookBase {}    // Hex Shield
class RSLookGun_Shield : RSLookBase {}
class RSLook_Iri : RSLookBase {}    // Iridescent
class RSLookGun_Iri : RSLookBase {}
class RSLook_Tier1 : RSLookBase {}    // Tier Pulse (common)
class RSLookGun_Tier1 : RSLookBase {}
class RSLook_Tier2 : RSLookBase {}    // Tier Pulse (uncommon)
class RSLookGun_Tier2 : RSLookBase {}
class RSLook_Tier4 : RSLookBase {}    // Tier Pulse (epic)
class RSLookGun_Tier4 : RSLookBase {}
class RSLook_Tier5 : RSLookBase {}    // Tier Pulse (legendary)
class RSLookGun_Tier5 : RSLookBase {}
class RSLook_Holod : RSLookBase {}    // Hologram (dither, opaque actors)
class RSLookGun_Holod : RSLookBase {}
class RSLook_Brass : RSLookBase {}    // Chrome (brass tint, whole model)
class RSLookGun_Brass : RSLookBase {}
class RSLook_Dis1 : RSLookBase {}    // Dissolve step 1 (0.15)
class RSLookGun_Dis1 : RSLookBase {}
class RSLook_Dis2 : RSLookBase {}    // Dissolve step 2 (0.30)
class RSLookGun_Dis2 : RSLookBase {}
class RSLook_Dis3 : RSLookBase {}    // Dissolve step 3 (0.45)
class RSLookGun_Dis3 : RSLookBase {}
class RSLook_Dis4 : RSLookBase {}    // Dissolve step 4 (0.60)
class RSLookGun_Dis4 : RSLookBase {}
class RSLook_Dis5 : RSLookBase {}    // Dissolve step 5 (0.75)
class RSLookGun_Dis5 : RSLookBase {}
class RSLook_Dis6 : RSLookBase {}    // Dissolve step 6 (0.90)
class RSLookGun_Dis6 : RSLookBase {}
class RSLook_Ovh1 : RSLookBase {}    // Overheat level 1 (0.25)
class RSLookGun_Ovh1 : RSLookBase {}
class RSLook_Ovh2 : RSLookBase {}    // Overheat level 2 (0.50)
class RSLookGun_Ovh2 : RSLookBase {}
class RSLook_Ovh3 : RSLookBase {}    // Overheat level 3 (0.75)
class RSLookGun_Ovh3 : RSLookBase {}
class RSLook_Ovh4 : RSLookBase {}    // Overheat level 4 (1.00)
class RSLookGun_Ovh4 : RSLookBase {}

// Shoot it: the skin swaps to the RS_HitFlash variant for 2 tics, then back to the MODELDEF skin.
class RSLookFlashDummy : RSLookBase
{
	Default
	{
		-NOBLOCKMAP
		+SHOOTABLE
		+NOBLOOD
		Health 1000000;
		PainChance 256;
	}
	States
	{
	Pain:
		RSLK A 0 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_FLASH.png");
		RSLK A 2;
		RSLK A 0 A_ChangeModel("", 0, "", "", 0, "", "");
		Goto Spawn;
	}
}

// Per-actor dissolve: one fixed-progress skin per step (shaders get no per-actor data).
class RSLookDissolveDemo : RSLookBase
{
	States
	{
	Spawn:
		RSLK A 35;
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS1.png");
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS2.png");
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS3.png");
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS4.png");
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS5.png");
		RSLK A 4 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_DIS6.png");
		RSLK A 20 A_ChangeModel("", 0, "", "", 0, "", "");
		Loop;
	}
}

// Per-actor overheat: heat level steps up while 'firing', then cools.
class RSLookHeatDemo : RSLookBase
{
	States
	{
	Spawn:
		RSLK A 35;
		RSLK A 10 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH1.png");
		RSLK A 10 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH2.png");
		RSLK A 10 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH3.png");
		RSLK A 10 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH4.png");
		RSLK A 12 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH3.png");
		RSLK A 12 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH2.png");
		RSLK A 12 A_ChangeModel("", 0, "", "", 0, "models/rslooks/skins", "RSL_OVH1.png");
		RSLK A 1 A_ChangeModel("", 0, "", "", 0, "", "");
		Loop;
	}
}

// Lines every look up in front of whoever summons it: guns in the near row, spheres behind.
class RSLookGallery : Actor
{
	Default
	{
		+NOINTERACTION
	}
	void RSL_Place(class<Actor> cls, double col, double row, double cols)
	{
		double fwd = 112.0 + row * 72.0;
		double side = (col - (cols - 1.0) * 0.5) * 52.0;
		vector3 p = Vec3Offset(cos(angle) * fwd + sin(angle) * side, sin(angle) * fwd - cos(angle) * side, 0.0);
		Actor a = Spawn(cls, p, ALLOW_REPLACE);
		if (a) a.angle = angle + 180.0;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSL_Place("RSLookGun_Plain", 0, 0, 16);
		RSL_Place("RSLook_Plain", 0, 1, 16);
		RSL_Place("RSLookGun_Rim", 1, 0, 16);
		RSL_Place("RSLook_Rim", 1, 1, 16);
		RSL_Place("RSLookGun_Scroll", 2, 0, 16);
		RSL_Place("RSLook_Scroll", 2, 1, 16);
		RSL_Place("RSLookGun_Dissolve", 3, 0, 16);
		RSL_Place("RSLook_Dissolve", 3, 1, 16);
		RSL_Place("RSLookGun_Holo", 4, 0, 16);
		RSL_Place("RSLook_Holo", 4, 1, 16);
		RSL_Place("RSLookGun_Flash", 5, 0, 16);
		RSL_Place("RSLook_Flash", 5, 1, 16);
		RSL_Place("RSLookGun_Tier", 6, 0, 16);
		RSL_Place("RSLook_Tier", 6, 1, 16);
		RSL_Place("RSLookGun_Chrome", 7, 0, 16);
		RSL_Place("RSLook_Chrome", 7, 1, 16);
		RSL_Place("RSLookGun_Overheat", 8, 0, 16);
		RSL_Place("RSLook_Overheat", 8, 1, 16);
		RSL_Place("RSLookGun_Gold", 9, 0, 16);
		RSL_Place("RSLook_Gold", 9, 1, 16);
		RSL_Place("RSLookGun_Toon", 10, 0, 16);
		RSL_Place("RSLook_Toon", 10, 1, 16);
		RSL_Place("RSLookGun_Glitch", 11, 0, 16);
		RSL_Place("RSLook_Glitch", 11, 1, 16);
		RSL_Place("RSLookGun_Veins", 12, 0, 16);
		RSL_Place("RSLook_Veins", 12, 1, 16);
		RSL_Place("RSLookGun_Frost", 13, 0, 16);
		RSL_Place("RSLook_Frost", 13, 1, 16);
		RSL_Place("RSLookGun_Shield", 14, 0, 16);
		RSL_Place("RSLook_Shield", 14, 1, 16);
		RSL_Place("RSLookGun_Iri", 15, 0, 16);
		RSL_Place("RSLook_Iri", 15, 1, 16);
		RSL_Place("RSLookFlashDummy", 0, 2, 3);
		RSL_Place("RSLookDissolveDemo", 1, 2, 3);
		RSL_Place("RSLookHeatDemo", 2, 2, 3);
		Destroy();
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}
