version "4.14"

// RS_ModelLooksDemo: arcade model looks for QZD 17.3 / GZDoom 4.14, no engine changes.
// rs_demo picks the scene: 1 outline, 2 hit flash, 3 tier aura, 4 dissolve/shatter,
// 5 recolour, 6 power-up guns (4 levels side by side), 7 one gun levelling up.

// ============================================================ shared base: the capsule monster
class RSLooks_Blob : Actor
{
	Default
	{
		Radius 16; Height 56; Health 1000000; Mass 1000;
		+SHOOTABLE; +SOLID; +NOBLOOD; +DONTTHRUST; +NOTARGET; +FRIENDLY;
		PainChance 0;
	}
	States
	{
	Spawn:
		RSBL A -1;
		Stop;
	}
}

// ============================================================ a) OUTLINE SHELL
// Same actor, two model indices: 0 = the monster, 1 = an inverted hull (pushed out 1.4 units
// along its normals, winding reversed). MODELDEF ForceCullBackFaces culls back faces for
// both: the body shows its outside, the hull only its far inside = a toon outline.
class RSLooks_BlobToon : RSLooks_Blob {}

// Additive variant: the hull is its own actor (render style is per actor), riding on its owner.
// Translucent styles already cull back faces in hw_models.cpp, so Add + reversed winding = glow rim.
class RSLooks_GlowHull : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTONAUTOMAP;
		RenderStyle "Add"; Alpha 0.9;
	}
	States
	{
	Spawn:
		RSHL A -1 Bright;
		Stop;
	}
	override void Tick()
	{
		if (!master) { Destroy(); return; }
		// Follow every tic: no interpolation lag between shell and owner.
		SetOrigin(master.Pos, true);
		Angle = master.Angle; Pitch = master.Pitch; Roll = master.Roll;
		Scale = master.Scale;
		bInvisible = master.bInvisible;
		Super.Tick();
	}
}

// One class per hull mesh. (One MODELDEF block with Model 0/1/2 and FrameIndex A 0 / B 1 / C 2 does NOT
// work: FrameIndex keeps earlier indices' frames, so frame C would draw all three hulls.)
class RSLooks_GlowHullCrystal : RSLooks_GlowHull {}
class RSLooks_GlowHullGun : RSLooks_GlowHull {}

class RSLooks_Crystal : Actor
{
	Default { +NOGRAVITY; +NOINTERACTION; Radius 10; Height 38; }
	States
	{
	Spawn:
		RSCR A -1 Bright;
		Stop;
	}
	override void Tick()
	{
		Super.Tick();
		SetZ(floorz + 12 + 4 * sin(level.maptime * 6.0));
		Angle += 3;   // GlowHull copies Angle, so both spin together
	}
}

// ============================================================ b) HIT FLASH
// Three ways to flash a model white for 2 tics on damage. PainChance 256 = every hit.
class RSLooks_FlashSkin : RSLooks_Blob   // 1) A_ChangeModel to a whitened copy of the skin (detail survives)
{
	Default { PainChance 256; }
	States
	{
	Pain:
		RSBL A 2 Bright A_ChangeModel("", 0, "", "", 0, "models", "blob_flash.png");
		RSBL A 0 A_ChangeModel("", 0, "", "", 0, "models", "blob_pal.png");
		Goto Spawn;
	}
}
class RSLooks_FlashStencil : RSLooks_Blob   // 2) Stencil render style, shade white
{
	Default { PainChance 256; StencilColor "FFFFFF"; }
	States
	{
	Pain:
		RSBL A 2 Bright A_SetRenderStyle(1.0, STYLE_Stencil);
		RSBL A 0 A_SetRenderStyle(1.0, STYLE_Normal);
		Goto Spawn;
	}
}
class RSLooks_FlashTrans : RSLooks_Blob   // 3) a TRNSLATE colourise table that lifts every index toward white (paletted skins only)
{
	Default { PainChance 256; }
	States
	{
	Pain:
		RSBL A 2 Bright A_SetTranslation("RSFlashHot");
		RSBL A 0 A_SetTranslation("");   // empty name = back to the default
		Goto Spawn;
	}
}

// ============================================================ c) TIER AURA
class RSLooks_TierBlob : RSLooks_Blob
{
	int tier;
	void SetTier(int t)
	{
		tier = t;
		static const Name trans[] = { 'None', 'RSBlue', 'RSRed', 'RSGold' };
		static const int lc[] = { 0x000000, 0x3060FF, 0xFF3018, 0xFFD040 };
		static const Name aura[] = { 'None', 'RSAuraBlue', 'RSAuraRed', 'RSAuraGold' };
		if (t <= 0) return;
		A_SetTranslation(trans[t]);
		// Pulse light: the engine runs the pulse; no per-tic script cost. Param = period in seconds.
		A_AttachLight('RSTier', DynamicLight.PulseLight, lc[t], 32 + 8 * t, 56 + 12 * t,
			DynamicLight.LF_ATTENUATE, (0, 0, 30), 1.2 - 0.25 * t);
		let a = RSLooks_AuraShell(Spawn("RSLooks_AuraShell", Pos));
		if (a)
		{
			a.master = self;
			a.A_SetTranslation(aura[t]);
			a.speed2 = 4.0 + 3.0 * t;
			a.baseAlpha = 0.3 + 0.05 * t;
		}
	}
}

class RSLooks_AuraShell : Actor
{
	double speed2, baseAlpha;
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTONAUTOMAP;
		RenderStyle "Add"; Alpha 0.5;
	}
	States
	{
	Spawn:   // 6 MD3 frames of a wobbling shell, interpolated: a flowing surface for free
		RSAU ABCDEF 3 Bright;
		Loop;
	}
	override void Tick()
	{
		if (!master) { Destroy(); return; }
		SetOrigin(master.Pos, true);
		Angle = master.Angle;
		double s = sin(level.maptime * speed2);
		Alpha = baseAlpha + 0.2 * s;
		double k = 1.0 + 0.04 * s;
		Scale = (k, k);
		Super.Tick();
	}
}

// ============================================================ d) DISSOLVE / SHATTER DEATH
class RSLooks_DissolveBlob : RSLooks_Blob
{
	Default { Health 20; }
	States
	{
	Death:
		RSBL A 0
		{
			A_AttachLight('RSDie', DynamicLight.PointLight, "FF7020", 72, 0, DynamicLight.LF_ATTENUATE, (0, 0, 28));
			A_NoBlocking();
		}
		RSBL A 4 Bright A_ChangeModel("", 0, "", "", 0, "models", "blob_dis0.png");
		RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis1.png"); RSLooks_FX.Embers(self, 6); }
		RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis2.png"); RSLooks_FX.Embers(self, 8); }
		RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis3.png"); RSLooks_FX.Embers(self, 8);
			A_AttachLight('RSDie', DynamicLight.PointLight, "FF5010", 56, 0, DynamicLight.LF_ATTENUATE, (0, 0, 24)); }
		RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis4.png"); RSLooks_FX.Embers(self, 6); }
		RSBL A 4 Bright { A_ChangeModel("", 0, "", "", 0, "models", "blob_dis5.png"); RSLooks_FX.Embers(self, 4);
			A_AttachLight('RSDie', DynamicLight.PointLight, "C03008", 32, 0, DynamicLight.LF_ATTENUATE, (0, 0, 16)); }
		TNT1 A 10 A_RemoveLight('RSDie');
		Stop;
	}
}

class RSLooks_ShatterBlob : RSLooks_Blob
{
	Default { Health 20; }
	States
	{
	Death:
		TNT1 A 0
		{
			A_NoBlocking();
			RSLooks_FX.Shatter(self, 14);
			A_AttachLight('RSDie', DynamicLight.PointLight, "80FF90", 96, 0, DynamicLight.LF_ATTENUATE, (0, 0, 28));
		}
		TNT1 A 3 A_AttachLight('RSDie', DynamicLight.PointLight, "60D070", 72, 0, DynamicLight.LF_ATTENUATE, (0, 0, 28));
		TNT1 A 3 A_AttachLight('RSDie', DynamicLight.PointLight, "40A050", 48, 0, DynamicLight.LF_ATTENUATE, (0, 0, 28));
		TNT1 A 3 A_AttachLight('RSDie', DynamicLight.PointLight, "207030", 24, 0, DynamicLight.LF_ATTENUATE, (0, 0, 28));
		TNT1 A 1 A_RemoveLight('RSDie');
		Stop;
	}
}

class RSLooks_Shard : Actor
{
	double spinA, spinP, spinR;
	Default
	{
		Radius 3; Height 4; Gravity 0.7; BounceFactor 0.4; BounceCount 3;
		+MISSILE; +DROPOFF; +NOBLOCKMAP; +DONTSPLASH; +NOTELEPORT; +THRUACTORS; +BOUNCEONFLOORS; +BOUNCEONWALLS; +CANBOUNCEWATER;
		-NOGRAVITY;
		RenderStyle "Normal";
	}
	States
	{
	Spawn:
		RSSH A 1 Bright;
		Loop;
	Death:
		RSSH A 1 Bright;
		Loop;
	}
	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		Angle += spinA; Pitch += spinP; Roll += spinR;
		// Glow, then fade out additively: Normal for 12 tics, then Add + falling alpha.
		if (GetAge() == 12) A_SetRenderStyle(1.0, STYLE_Add);
		if (GetAge() > 12)
		{
			Alpha -= 0.04;
			if (Alpha <= 0) Destroy();
		}
	}
}

class RSLooks_FX play
{
	static void Embers(Actor a, int n)
	{
		for (int i = 0; i < n; i++)
		{
			double ang = frandom(0, 360);
			a.A_SpawnParticle(i & 1 ? "FFB040" : "FF6010", SPF_FULLBRIGHT, 30, frandom(2, 4), 0,
				12 * cos(ang), 12 * sin(ang), frandom(4, 48),
				0, 0, frandom(0.6, 1.6), 0, 0, -0.02, 1.0, -1, -0.05);
		}
	}
	static void Shatter(Actor a, int n)
	{
		static const String kinds[] = { "RSLooks_Shard0", "RSLooks_Shard1", "RSLooks_Shard2" };
		for (int i = 0; i < n; i++)
		{
			double z = frandom(4, 50);
			double ang = frandom(0, 360);
			let s = RSLooks_Shard(Actor.Spawn(kinds[i % 3], a.Pos + (8 * cos(ang), 8 * sin(ang), z)));
			if (!s) continue;
			s.Translation = a.Translation;    // pieces keep the owner's tier colour
			s.Vel = (frandom(2, 6) * cos(ang), frandom(2, 6) * sin(ang), frandom(2, 7));
			s.spinA = frandom(-20, 20); s.spinP = frandom(-25, 25); s.spinR = frandom(-25, 25);
			s.Angle = frandom(0, 360);
		}
		Embers(a, 16);
	}
}
class RSLooks_Shard0 : RSLooks_Shard {}
class RSLooks_Shard1 : RSLooks_Shard {}
class RSLooks_Shard2 : RSLooks_Shard {}

// Scene 9: every dissolve step held still, side by side (the death plays them 4 tics each).
class RSLooks_DissolveStep : RSLooks_Blob
{
	States
	{
	Spawn:
		RSBL A -1 Bright;
		Stop;
	}
	void SetStep(int i)
	{
		A_ChangeModel("", 0, "", "", 0, "models", String.Format("blob_dis%d.png", i));
	}
}

// ============================================================ e) RECOLOUR
class RSLooks_BlobRGB : RSLooks_Blob {}   // same model, truecolor (off-palette) skin

// ============================================================ f) POWER-UP GUN
class RSLooks_Gun : Actor
{
	int lvl;
	bool cycle;
	bool still;   // scene 6: fixed angle for a side-by-side still
	RSLooks_GlowHull glow;
	Default { +NOGRAVITY; +NOINTERACTION; Radius 12; Height 16; }
	States
	{
	Spawn:
		RSGN A -1;
		Stop;
	}
	static int GlowCol(int l)
	{
		static const int c[] = { 0x3050C0, 0x30F060, 0xFF8010, 0xFFF4D0 };
		return c[clamp(l, 1, 4) - 1];
	}

	void SetLevel(int l)
	{
		lvl = clamp(l, 1, 4);
		// Surface 0 = body plating, surface 1 = energy cell (MD3 surface order).
		A_ChangeModel("", 0, "", "", 0, "models", String.Format("gun_body%d.png", lvl), CMDL_USESURFACESKIN);
		A_ChangeModel("", 0, "", "", 1, "models", String.Format("gun_core%d.png", lvl), CMDL_USESURFACESKIN);
		A_AttachLight('RSGunGlow', lvl >= 3 ? DynamicLight.PulseLight : DynamicLight.PointLight,
			GlowCol(lvl), 24 + 10 * lvl, 40 + 14 * lvl, DynamicLight.LF_ATTENUATE, (0, 0, 10), 0.6);
		if (lvl >= 4 && !glow)
		{
			glow = RSLooks_GlowHull(Spawn("RSLooks_GlowHullGun", Pos));
			glow.master = self;
		}
		else if (lvl < 4 && glow) { glow.Destroy(); glow = null; }
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		if (!still) Angle += 2.5;
		SetZ(floorz + 22 + 2 * sin(level.maptime * 5.0));
		if (cycle && level.maptime > 0 && level.maptime % 52 == 0)
		{
			SetLevel(lvl % 4 + 1);
			Scale = (2.3, 2.3);   // level-up pop, eased back below
			for (int i = 0; i < 24; i++)
			{
				double ang = i * 15;
				A_SpawnParticle(GlowCol(lvl), SPF_FULLBRIGHT, 24, 4, 0, 0, 0, 10,
					3 * cos(ang), 3 * sin(ang), frandom(-0.5, 1.5), 0, 0, 0, 1.0, -1, -0.1);
			}
		}
		if (Scale.X > 1.8) Scale = (Scale.X - 0.04, Scale.Y - 0.04);
	}
}

// ============================================================ scene builder and captions
class RSLooks_Handler : EventHandler
{
	Array<Actor> flashers;
	Array<Actor> dyers;
	Array<Actor> spinners;
	int scene;

	Actor Put(class<Actor> cls, double x, double y, double ang = 180)
	{
		let a = Actor.Spawn(cls, (x, y, 0));
		if (a) { a.Angle = ang; a.SetZ(a.floorz); }
		return a;
	}
	void Hull(Actor owner, int kind = 0)   // 0 monster hull, 1 crystal hull
	{
		let h = Actor.Spawn(kind == 1 ? "RSLooks_GlowHullCrystal" : "RSLooks_GlowHull", owner.Pos);
		h.master = owner;
	}

	void Build()
	{
		scene = CVar.FindCVar('rs_demo').GetInt();
		double X = -95, A = 200;   // 105 units in front of the player start, three-quarter view
		static const double Y[] = { 78, 26, -26, -78 };
		switch (scene)
		{
		case 1:
			spinners.Push(Put("RSLooks_Blob", X, Y[0], A));
			spinners.Push(Put("RSLooks_BlobToon", X, Y[1], A));
			{ let h = Put("RSLooks_Blob", X, Y[2], A); Hull(h); spinners.Push(h); }
			{ let c = Put("RSLooks_Crystal", X, Y[3], A); Hull(c, 1); }
			break;
		case 2:
			Put("RSLooks_Blob", X, Y[0], A);
			flashers.Push(Put("RSLooks_FlashSkin", X, Y[1], A));
			flashers.Push(Put("RSLooks_FlashStencil", X, Y[2], A));
			flashers.Push(Put("RSLooks_FlashTrans", X, Y[3], A));
			break;
		case 3:
			for (int t = 0; t < 4; t++)
			{
				let b = RSLooks_TierBlob(Put("RSLooks_TierBlob", X, Y[t], A));
				b.SetTier(t);
			}
			break;
		case 4:
			SpawnDyers();
			break;
		case 5:
		{
			static const Name tr[] = { 'None', 'RSRed', 'RSBlue', 'RSPurpleAll' };
			for (int i = 0; i < 8; i++)
			{
				let b = Put(i < 4 ? "RSLooks_Blob" : "RSLooks_BlobRGB", -60, 126 - 36 * i, 180);
				if (tr[i % 4] != 'None') b.A_SetTranslation(tr[i % 4]);
			}
			break;
		}
		case 6:
			for (int l = 1; l <= 4; l++)
			{
				let g = RSLooks_Gun(Put("RSLooks_Gun", X + 10, Y[l - 1] * 1.1, 0));
				g.Scale = (1.6, 1.6);
				g.Angle = 125;
				g.still = true;
				g.SetLevel(l);
			}
			break;
		case 9:
			for (int i = 0; i < 6; i++)
			{
				let d = RSLooks_DissolveStep(Put("RSLooks_DissolveStep", -50, 100 - 40 * i, 180));
				d.SetStep(i);
			}
			break;
		case 8:
			Put("RSLooks_DiagHull", -60, 90, 205);
			Put("RSLooks_DiagHullCull", -60, 30, 205);
			Put("RSLooks_DiagHullAdd", -60, -30, 205);
			Put("RSLooks_DiagBodyCull", -60, -90, 205);
			break;
		case 7:
		{
			let g = RSLooks_Gun(Put("RSLooks_Gun", -125, 0, 0));
			g.Scale = (1.8, 1.8);
			g.SetLevel(1);
			g.cycle = true;
			break;
		}
		}
	}

	void SpawnDyers()
	{
		dyers.Clear();
		dyers.Push(Put("RSLooks_DissolveBlob", -95, 40, 200));
		let s = Put("RSLooks_ShatterBlob", -95, -40, 200);
		s.A_SetTranslation('RSRed');
		dyers.Push(s);
	}

	override void WorldTick()
	{
		int t = level.maptime;
		// Fixed camera for the captures: every player looks down +x (loop over all players).
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			players[i].mo.Angle = 0;
			players[i].mo.Pitch = 8;
		}
		if (t == 3) Build();
		if (scene == 1) for (int i = 0; i < spinners.Size(); i++) if (spinners[i]) spinners[i].Angle += 2;
		if (scene == 2 && t > 10 && t % 35 == 0)
		{
			for (int i = 0; i < flashers.Size(); i++) if (flashers[i]) flashers[i].DamageMobj(null, null, 1, 'None');
		}
		if (scene == 4)
		{
			int c = (t - 3) % 140;
			if (c == 50) for (int i = 0; i < dyers.Size(); i++) if (dyers[i]) dyers[i].DamageMobj(null, null, 100, 'None');
			if (c == 139) SpawnDyers();
		}
	}

	override void RenderOverlay(RenderEvent e)
	{
		static const String cap[] = {
			"",
			"a) OUTLINE SHELL   plain | inverted hull, black (same actor) | inverted hull, additive | crystal + additive hull",
			"b) HIT FLASH (2 tics)   none | A_ChangeModel whitened skin | Stencil + StencilColor white | A_SetTranslation hot colourise",
			"c) TIER AURA   tier 0 | 1 blue | 2 red | 3 gold   (translation + pulse light + additive wobble shell)",
			"d) DEATH   left: dissolve skins + embers + light   right: shatter into shard models",
			"e) RECOLOUR   paletted skin x4 | truecolor skin x4   (none, RSRed, RSBlue, RSPurpleAll)",
			"f) POWER-UP GUN   level 1 | 2 | 3 | 4   (surface skins + light; level 4 adds additive hull)",
			"f) POWER-UP GUN   levels up every 1.5 s",
			"",
			"d) DISSOLVE   the six blob_dis skins held still: alpha-tested holes + hot rim, Bright"
		};
		int s = CVar.FindCVar('rs_demo').GetInt();
		if (s < 1 || s > 9 || s == 8) return;  // scene 8 is a diagnostic, no caption
		Screen.DrawText(smallfont, Font.CR_WHITE, 8, 6, cap[s], DTA_VirtualWidth, 960, DTA_VirtualHeight, 540, DTA_KeepRatio, true);
		if (CVar.FindCVar('rs_debug').GetInt()) Screen.DrawText(smallfont, Font.CR_YELLOW, 880, 526, String.Format("tic %d", level.maptime), DTA_VirtualWidth, 960, DTA_VirtualHeight, 540, DTA_KeepRatio, true);
		Screen.DrawText(smallfont, Font.CR_GRAY, 8, 526, "REMA rig, flat mirror capture - not QZD, not a headset", DTA_VirtualWidth, 960, DTA_VirtualHeight, 540, DTA_KeepRatio, true);
	}
}

// ============================================================ diagnostics (scene 8): what does culling keep?
class RSLooks_DiagHull : Actor { Default { +NOGRAVITY; +NOINTERACTION; } States { Spawn: RSBL A -1; Stop; } }
class RSLooks_DiagHullCull : RSLooks_DiagHull {}
class RSLooks_DiagHullAdd : RSLooks_DiagHull { Default { RenderStyle "Add"; } }
class RSLooks_DiagBodyCull : RSLooks_DiagHull {}
