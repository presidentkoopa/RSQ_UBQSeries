// RSQ Optimization -- LOST SOUL TRAILS (rsqgo_fx_souls, 2026-12-12; owner: "Lost Soul trails -- owner accepts a slight
// look change"). Gore/README.md "Lost Soul Trails".
//
// WHAT IT TAKES. Brutal Doom's lost soul (TehLostSoul, actors/Enemies/LostSoul.dec) spawns a flame puff behind itself
// on nearly every tic it flies: SoulTrailsNormal / SoulTrailsNormal2 (A_SpawnItemEx, "SoulTrailsnORMAL" in its charge)
// and SoulTrails / SoulTrails2. Each is a CLIENTSIDEONLY MISSILE that only plays CFC7 frames, one a tic, and goes: 26
// spawns a second of each on MAP15 in the rig study (proof/bdperf/RESULT.md section 4, item 6), every one an actor that
// every handler hears spawn and that runs the missile movement code for 10 to 16 tics.
// The phase 3 generator (gen_fx.py stays_in_place) leaves them to BD because they are spawned with no velocity, inside
// the soul's own sprite, where a VisualThinker can be drawn hidden behind it (the slight look change the owner accepted).
//
// HOW. The same as every card (actors.zs): the spawn becomes RSQGO_SoulCard, which on its first tic (after the spawner
// set its velocity) plays BD's frames as one VisualThinker at the same spot, the same sprite lumps (CFC7A0..P0), scale,
// mirror, alpha, additive style and full bright, on BD's tics, and goes. A trail that was given a velocity (BD's
// LostSoulOnHandFireSpawner fires SoulTrails with A_CustomMissile at speed 2, and a missile that meets a wall ends
// early) is made as BD's own actor instead: only the still ones are taken. While anything is slowed (RSQ SlowMo,
// RdSwitches bit 4) BD's own, as Monster Rounds does, so SlowMo slows them. Off: BD's own actors.
//
// THE TABLE (LostSoul.dec 296-360): frame per tic of life, -1 hidden (TNT1)
//   SoulTrails         TNT1 A 2, CFC7 B D F H J L N P 1   scale 0.6 x 0.4, alpha 0.9
//   SoulTrails2        as SoulTrails                       scale -0.7 x 0.7 (mirrored)
//   SoulTrailsNormal   CFC7 A..P 1                         scale 0.5, alpha 1
//   SoulTrailsNormal2  as SoulTrailsNormal                 scale -0.7 x 0.7 (mirrored)
// An actor spawned in a tic is ticked in that tic too, so the tic it spawns shows its age-1 frame (as RSQGO_VT's tracks
// start at `first`): the VisualThinker is ticked on its spawn tic the same way.

class RSQGO_SoulCard : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOINTERACTION
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOBLOODDECALS
		RenderStyle "None";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
	virtual int Kind() { return 0; }

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		int k = Kind();
		if (vel.x != 0 || vel.y != 0 || vel.z != 0 || !RSQGO_SoulVT.StartAt(pos, k)) RSQGO_SoulVT.BDOwn(self, k);
		Destroy();
	}
}
class RSQGO_SoulCardT  : RSQGO_SoulCard { override int Kind() { return 0; } }   // SoulTrails
class RSQGO_SoulCardT2 : RSQGO_SoulCard { override int Kind() { return 1; } }   // SoulTrails2
class RSQGO_SoulCardN  : RSQGO_SoulCard { override int Kind() { return 2; } }   // SoulTrailsNormal
class RSQGO_SoulCardN2 : RSQGO_SoulCard { override int Kind() { return 3; } }   // SoulTrailsNormal2

class RSQGO_SoulVT : VisualThinker
{
	int kind, age, life;
	double alphaOn;
	Array<TextureID> fr;        // the frames it shows, in order (SoulTrails: B D F H J L N P; SoulTrailsNormal: A..P)

	static String BDName(int k)
	{
		static const String N[] = { "SoulTrails", "SoulTrails2", "SoulTrailsNormal", "SoulTrailsNormal2" };
		return N[clamp(k, 0, 3)];
	}

	// a moving trail: BD's own actor, as the card would have been (pointers, angle, velocity)
	static void BDOwn(Actor a, int k)
	{
		Class<Actor> c = BDName(k);
		if (!c) return;
		let b = Actor.Spawn(c, a.pos, NO_REPLACE);
		if (!b) return;
		b.angle = a.angle;
		b.pitch = a.pitch;
		b.vel = a.vel;
		b.target = a.target;
		b.master = a.master;
		b.tracer = a.tracer;
		if (a.Translation) b.Translation = a.Translation;
	}

	// false: nothing to draw it with (no manager, BD's sprites missing): the card makes BD's own
	static bool StartAt(Vector3 p, int k)
	{
		let m = RSQGO_Manager.Get();
		if (!m) return false;
		m.SoulTex();
		if (m.slTex.Size() < 16 || !m.slTex[0].IsValid()) return false;
		bool plain = k >= 2;
		let v = RSQGO_SoulVT(VisualThinker.Spawn("RSQGO_SoulVT", m.slTex[plain ? 0 : 1], p, (0, 0, 0), 0, SPF_FULLBRIGHT, 0,
			(1, 1), (0, 0), STYLE_Add));
		if (!v) return false;
		v.kind = k;
		v.life = plain ? 16 : 10;
		v.age = 0;
		v.alphaOn = plain ? 1.0 : 0.9;
		for (int i = plain ? 0 : 1; i < 16; i += plain ? 1 : 2) v.fr.Push(m.slTex[i]);
		double sx = k == 0 ? 0.6 : (k == 2 ? 0.5 : 0.7);
		double sy = k == 0 ? 0.4 : (k == 2 ? 0.5 : 0.7);
		v.Scale = RSQGO_Manager.FlGrow(m.slTex[plain ? 0 : 1], (sx, sy));
		v.bXFlip = k == 1 || k == 3;
		v.Show();
		return true;
	}

	// the frame of this age: SoulTrails hides its first 2 tics (TNT1 A 2)
	void Show()
	{
		int f = kind < 2 ? age - 2 : age;
		if (f < 0 || f >= fr.Size() || !fr[f].IsValid())
		{
			Alpha = 0;
			return;
		}
		Texture = fr[f];
		Alpha = alphaOn;
	}

	override void Tick()
	{
		if (IsFrozen()) { Super.Tick(); return; }
		age++;
		if (age >= life) { Destroy(); return; }
		Show();
		Super.Tick();
	}
}

extend class RSQGO_Manager
{
	transient Map<Name, int> slKind;
	transient bool slBuilt;
	transient Array<TextureID> slTex;       // CFC7A0..CFC7P0, BD's own sprite lumps (as fx.zs FxTex finds them)

	void SoulTex()
	{
		if (slTex.Size()) return;
		static const String L[] = { "CFC7A0", "CFC7B0", "CFC7C0", "CFC7D0", "CFC7E0", "CFC7F0", "CFC7G0", "CFC7H0",
			"CFC7I0", "CFC7J0", "CFC7K0", "CFC7L0", "CFC7M0", "CFC7N0", "CFC7O0", "CFC7P0" };
		for (int i = 0; i < 16; i++)
		{
			TextureID t = TexMan.CheckForTexture(L[i], TexMan.Type_Sprite);
			if (!t.IsValid()) t = TexMan.CheckForTexture(L[i], TexMan.Type_Any);
			slTex.Push(t);
		}
	}

	// CheckReplacement's ask, before anything else: a lost soul trail becomes a card while Lost Soul Trails is on and
	// nothing is slowed; one map read a spawn
	private void SoulBuild()
	{
		slBuilt = true;
		slKind.Insert('SoulTrails', 1);
		slKind.Insert('SoulTrails2', 2);
		slKind.Insert('SoulTrailsNormal', 3);
		slKind.Insert('SoulTrailsNormal2', 4);
	}
	// one of Brutal Doom's soul trail classes, whatever the switches say (manager.zs TakeNone)
	bool SoulName(Name rn)
	{
		if (!slBuilt) SoulBuild();
		return slKind.CheckKey(rn);
	}

	Class<Actor> SoulTake(Name rn)
	{
		if (!slBuilt) SoulBuild();
		int k = slKind.GetIfExists(rn);
		if (k == 0) return null;
		if (RdSwitches() & 4) return null;      // slowed: RSQ SlowMo slows BD's own
		switch (k)
		{
			case 1: return 'RSQGO_SoulCardT';
			case 2: return 'RSQGO_SoulCardT2';
			case 3: return 'RSQGO_SoulCardN';
		}
		return 'RSQGO_SoulCardN2';
	}
}
