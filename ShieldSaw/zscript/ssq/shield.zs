// RS_ShieldSawQ -- the shield in the hand: an off-hand Weapon.
//
// It is a Weapon only so the engine draws its model at the off controller every frame (a
// layer goes to the off controller only when its caller is the player's off-hand weapon,
// models.cpp). It never fires; the off trigger revs the saw, and its press clears the rings
// (SSQ_Handler, 2026-11-27). Nothing but SSQ_Handler.Draw() selects it.
//
// The rev: BT_OFFHANDATTACK (the off trigger) is a synced usercmd bit, so the rev level is
// the same on every machine with no traffic. It drives the blade frames, the loop's pitch
// and the grind. (2026-11-27: not the throw's damage any more; that is the arm's swing, disc.zs Launch.)
//
// Placement: ModifyBobLayer3D, called by the renderer per frame, adds the ssq_held_* cvars
// (cm, degrees) to the layer, so the shield can be dialled in with the headset on.

class SSQ_ShieldSaw : Weapon
{
	int rev;			// 0 .. ssq_rev_tics
	bool loopOn;

	Default
	{
		+WEAPON.OFFHANDWEAPON
		+WEAPON.NOHANDSWITCH
		+WEAPON.NO_AUTO_SWITCH
		+WEAPON.NOAUTOSWITCHTO
		+WEAPON.NOALERT
		+WEAPON.CHEATNOTWEAPON
		+WEAPON.NODEATHINPUT
		+WEAPON.NOAUTOFIRE
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.QUIET
		Weapon.SelectionOrder 31000;
		Weapon.SlotNumber 1;
		Weapon.Kickback 0;
		Weapon.UpSound "";
		Weapon.ReadySound "";
		Inventory.PickupMessage "$SSQ_PICKUP";
		Tag "$SSQ_TAG";
	}

	// the held frame for the rev: A closed, B-D opening, E-H blades deploying then spinning
	clearscope int Frame()
	{
		int n = ssq_rev_tics;
		if (n <= 0) n = 1;
		int f = int(floor(rev * 7.0 / n + 0.5));
		if (rev >= n) f = 5 + (Level.maptime / 2) % 3;	// spinning: F G H cycle the blade frames 5-7
		return clamp(f, 0, 7);
	}

	clearscope bool Revved() { return rev >= ssq_rev_tics; }
	clearscope double RevFrac() { int n = ssq_rev_tics; return n > 0 ? clamp(rev / double(n), 0, 1) : 1; }

	void StopRev()
	{
		rev = 0;
		if (loopOn && Owner) { Owner.A_StopSound(CHAN_7); loopOn = false; }
	}

	// ON RS ENGINE, ITS OWN BODY WORN (2026-12-29): the engine draws that body's hand and closes its fingers round what is held, so no hand is drawn here at all. The one that
	// answers "worn" then is the engine's own service, and it is known by its name; QuestZDoom 17.3 has nothing of that name, so there the answer is always no.
	static bool EngineBody(PlayerInfo p)
	{
		if (!p || !p.mo) return false;
		let it = ServiceIterator.Find("RSQ_BodyWorn");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSA_RSQ_BodyWorn') return s.GetInt("worn", "", 0, 0, p.mo) == 1;
		return false;
	}
	// which sprite the held layer wants: hand or not, mirrored or not
	// WHICH BAKED SIZE IS IN YOUR HAND. MODELDEF fixes a model's size at load; the only thing
	// a mod can change per frame is the SPRITE on the layer. So the five sizes are five baked
	// blocks and this picks between them -- SSH1..SSH5 right-handed, SSJ1..SSJ5 left. Same
	// number the guard plate scales by, so the shield you see and the shield that blocks are
	// one object at every setting.
	int HeldSprite()
	{
		let p = Owner ? Owner.player : null;
		bool left = p ? SSQ_Handler.LeftHanded(p) : false;
		double k = SSQ_Guard.Scale(Owner ? Owner.PlayerNumber() : -1);	// SHIELD SIZE (Gun Bonsai VR patch) raises it
		int step = clamp(int(floor((k - 1.0) / 0.125 + 0.5)), 0, 4);	// 1.0 1.125 1.25 1.375 1.5
		static const Name rh[] = { 'SSH1', 'SSH2', 'SSH3', 'SSH4', 'SSH5' };
		static const Name lh[] = { 'SSJ1', 'SSJ2', 'SSJ3', 'SSJ4', 'SSJ5' };
		static const Name rn[] = { 'SSN1', 'SSN2', 'SSN3', 'SSN4', 'SSN5' };		// the same with no hand in the picture
		static const Name ln[] = { 'SSM1', 'SSM2', 'SSM3', 'SSM4', 'SSM5' };
		if (EngineBody(p)) return GetSpriteIndex(left ? ln[step] : rn[step]);
		return GetSpriteIndex(left ? lh[step] : rh[step]);
	}

	States
	{
	Spawn:
		SSQH A -1;
		Stop;
	// MODELDEF only knows a sprite that some state names, and these eleven are set at run time
	// by writing the layer's sprite (A_SSQ_Held), so they are named here once
	SpriteNames:
		SSQJ A 0;
		SSH1 A 0; SSH2 A 0; SSH3 A 0; SSH4 A 0; SSH5 A 0;
		SSJ1 A 0; SSJ2 A 0; SSJ3 A 0; SSJ4 A 0; SSJ5 A 0;
		SSN1 A 0; SSN2 A 0; SSN3 A 0; SSN4 A 0; SSN5 A 0;
		SSM1 A 0; SSM2 A 0; SSM3 A 0; SSM4 A 0; SSM5 A 0;
		Stop;
	Ready:
		SSQH A 1 A_SSQ_Held;
		Loop;
	Select:
		SSQH A 0 A_SSQ_Select;
		SSQH A 1 A_Raise(100);
		Loop;
	Deselect:
		SSQH A 0 A_SSQ_Deselect;
		SSQH A 1 A_Lower(100);
		Loop;
	Fire:
		SSQH A 1 A_SSQ_Held;
		Goto Ready;
	AltFire:
		SSQH A 1 A_SSQ_Held;
		Goto Ready;
	}

	action void A_SSQ_Select()
	{
		invoker.rev = 0;
	}

	action void A_SSQ_Deselect()
	{
		invoker.StopRev();
	}

	// once a tic while held: the rev, the frame, the grind, the bash
	action void A_SSQ_Held()
	{
		let p = player;
		if (!p) return;
		// no WRF flags that fire: the off trigger is ours
		A_WeaponReady(WRF_NOFIRE | WRF_NOBOB | WRF_NOSWITCH);
		int n = ssq_rev_tics;
		bool trig = (p.cmd.buttons & (BT_OFFHANDATTACK | BT_ALTATTACK)) != 0;	// the off trigger arrives as alt fire too (state.zs)	// off primary held revs (main primary stays the gun's)
		if (trig) { if (invoker.rev < n) invoker.rev++; }
		else if (invoker.rev > 0) invoker.rev = max(0, invoker.rev - 2);

		// the loop: pitch climbs with the rev
		if (invoker.rev > 0)
		{
			if (!invoker.loopOn) { A_StartSound("ssq/revstart", CHAN_6); A_StartSound("ssq/loop", CHAN_7, CHANF_LOOPING, 0.7); invoker.loopOn = true; }
			A_SoundPitch(CHAN_7, 0.7 + 0.8 * invoker.RevFrac());
		}
		else if (invoker.loopOn) { A_StopSound(CHAN_7); A_StartSound("ssq/revstop", CHAN_6); invoker.loopOn = false; }

		// the frame: both hand variants share one state table, the sprite is written here
		let psp = p.FindPSprite(PSP_OFFHANDWEAPON);
		if (psp)
		{
			psp.sprite = invoker.HeldSprite();
			psp.frame = invoker.Frame();
		}

		let h = SSQ_Handler.Get();
		if (h) SSQ_Guard.HeldTick(PlayerPawn(self), invoker, h.PoseOf(p.mo.PlayerNumber()));
	}

	// THE HANDS THIS SHIELD PUSHED OUT OF THE OFF HAND, still carried: BD22 VR Reloaded's RSQ_Hands, or the free hand of a set RS Forge made (<set>_FreeHand: Vanilla Doom
	// VR's VDVR_FreeHand). The engine asks the off hand's weapon where the gun's moving parts and RSQ Avatar's arms go, and only they know (2026-12-24)
	private ui transient Weapon theirs; private ui int theirsAt; private ui int askedFor;
	private ui Weapon SetHands()
	{
		if (!Owner) return null;
		if (theirs && theirs.Owner == Owner) return theirs;
		if (level.time == theirsAt) return null;               // looked for once a tic while there is none
		theirsAt = level.time; theirs = null;
		for (let i = Owner.Inv; i; i = i.Inv)
		{
			let w = Weapon(i);
			if (!w || w == self) continue;
			String n = w.GetClassName();
			if (n == "RSQ_Hands" || (n.Length() > 9 && n.Mid(n.Length() - 9) == "_FreeHand")) { theirs = w; break; }
		}
		return theirs;
	}
	// (17.3 asks for the pivot right after the place, and always as layer 0: askedFor is the layer it means)
	override Vector3 ModifyBobPivotLayer3D(int layer, double ticfrac)
	{
		if (askedFor != 0 && theirs && theirs.Owner == Owner) return theirs.ModifyBobPivotLayer3D(askedFor, ticfrac);
		return Super.ModifyBobPivotLayer3D(layer, ticfrac);
	}

	// the renderer asks where the layer goes, every frame: add the live sliders. Translation
	// is in model units (cm) in the controller frame X right, Y up, Z back; rotation X yaw,
	// Y pitch, Z roll.
	override Vector3, Vector3 ModifyBobLayer3D(Vector3 translation, Vector3 rotation, int layer, double ticfrac)
	{
		if (layer != PSP_OFFHANDWEAPON)
		{
			// NOT OURS: the pack's gun-side hand layers are placed by the hook of ITS hands weapon,
			// which the shield displaces from the off hand. Forward to it (found by name: no link).
			let w = SetHands();
			askedFor = w ? layer : 0;
			if (w)
			{
				Vector3 t, r;
				[t, r] = w.ModifyBobLayer3D(translation, rotation, layer, ticfrac);
				return t, r;
			}
			return translation, rotation;
		}
		askedFor = 0;
		if (consoleplayer < 0) return translation, rotation;
		let p = players[consoleplayer];
		translation += (SSQ_Handler.UV(p, 'ssq_held_x', 0), SSQ_Handler.UV(p, 'ssq_held_z', 0), -SSQ_Handler.UV(p, 'ssq_held_y', 0));
		rotation += (SSQ_Handler.UV(p, 'ssq_held_yaw', 0), SSQ_Handler.UV(p, 'ssq_held_pitch', 0), SSQ_Handler.UV(p, 'ssq_held_roll', 0));
		return translation, rotation;
	}
}

// sounds and haptics that are "for you": the haptic is a tiny quake at the player's own
// feet with no tremor radius to speak of, so only the player it belongs to feels it, on
// every machine alike (deterministic), and the view does not shake. X buzzes the left
// controller, Y the right (r_utility.cpp), so the off hand is picked by handedness.
// Needs vr_quake_haptic_level > 0 on the headset.
//
// THE RUMBLE IS A WAVE NOW, AND IT FOLLOWS YOU (series polish, 2026-10-26). A plain quake's
// jigger is a fresh random value in +/-intensity each frame (QuakePower): half the frames
// negative -- nothing -- and the rest clipped. And the spot stayed where it spawned with a
// 4-unit radius, so a block taken while running buzzed for a tic and left you behind. SSQ_Buzzer
// now follows the player and re-issues a 2-tic QF_WAVE quake each tic (the method
// RSQ_DistanceGrab measured: never negative, the amplitude asked for, decaying like the old
// QF_SCALEDOWN).
class SSQ_FX abstract play
{
	// NO STEALTH KILL FROM THE SHIELD (owner 2026-10-31). Brutal Doom marks a monster that has not seen you with an
	// "SK<monster>" item (SKImp, SKChaingunGuy, SKLabguy ...); its Pain.Melee and Death.Melee jump to its stealth kill
	// while it holds one, and that cutscene takes the camera away from the player -- a shield bash on an idle imp did
	// exactly that. The marks are lifted for the one hit and handed back if the monster lives, so BD's own kicks and
	// punches still stealth-kill as they always did. The damage type stays 'Melee' (RS_Score reads it as the bash).
	static int Hit(Actor t, Actor inflictor, Actor source, int dmg, Name type)
	{
		if (!t) return 0;
		Array<Class<Inventory> > kinds; Array<int> amounts;
		Lift(t, kinds, amounts);
		int r = t.DamageMobj(inflictor, source, dmg, type);
		Restore(t, kinds, amounts);
		return r;
	}
	static void Pain(Actor t, Name type)
	{
		if (!t) return;
		Array<Class<Inventory> > kinds; Array<int> amounts;
		Lift(t, kinds, amounts);
		t.TriggerPainChance(type, true);
		Restore(t, kinds, amounts);
	}
	private static void Lift(Actor t, out Array<Class<Inventory> > kinds, out Array<int> amounts)
	{
		for (let it = t.Inv; it; it = it.Inv)
		{
			String n = it.GetClassName();
			if (n.Length() > 2 && n.Left(2) ~== "SK" && !(it is "Weapon") && it.Amount > 0)
			{
				kinds.Push(it.GetClass()); amounts.Push(it.Amount);
			}
		}
		for (int i = 0; i < kinds.Size(); i++) t.TakeInventory(kinds[i], amounts[i]);
	}
	private static void Restore(Actor t, Array<Class<Inventory> > kinds, Array<int> amounts)
	{
		if (!t || t.health <= 0) return;
		for (int i = 0; i < kinds.Size(); i++) t.GiveInventory(kinds[i], amounts[i]);
	}

	static void Buzz(PlayerPawn mo, double strength, int tics, bool twice = false)
	{
		if (!mo || !mo.player) return;
		if (SSQ_Handler.UVI(mo.player, 'ssq_feedback', 1) == 0) return;
		if (strength <= 0) return;
		bool left = !SSQ_Handler.LeftHanded(mo.player);
		let q = SSQ_Buzzer(Actor.Spawn('SSQ_Buzzer', mo.pos));
		if (!q) return;
		q.feels = mo;
		q.left = left;
		q.amp = clamp(strength, 0.1, 1.0);
		q.total = clamp(tics, 1, 16);
		q.tleft = q.total;
		q.twice = twice;
	}

	// a shield sound played AT the contact instead of at the player's feet. ssq_spatial 0 puts
	// every one of them back on the pawn, exactly as they were.
	static void At(PlayerPawn mo, Vector3 p, Sound s, int chan, double vol = 1.0, double pitch = 1.0)
	{
		if (!mo) return;
		if (!mo.player || SSQ_Handler.UVI(mo.player, 'ssq_spatial', 1) == 0)
		{
			mo.A_StartSound(s, chan, 0, vol, ATTN_NORM, pitch);
			return;
		}
		let e = SSQ_Ping(Actor.Spawn('SSQ_Ping', p));
		if (!e) { mo.A_StartSound(s, chan, 0, vol, ATTN_NORM, pitch); return; }
		e.life = 70;	// two seconds: longer than any of these samples, and the tic loop ends it
		e.A_StartSound(s, CHAN_BODY, 0, vol, ATTN_NORM, pitch);
	}

	static void Particle(Actor at, Vector3 p, Vector3 v, Color c, int life, double size)
	{
		FSpawnParticleParams pp;
		pp.color1 = c; pp.style = STYLE_None; pp.flags = SPF_FULLBRIGHT; pp.lifetime = life;
		pp.size = size; pp.sizestep = 0; pp.pos = p; pp.vel = v; pp.accel = (0, 0, -0.3);
		pp.startalpha = 1.0; pp.fadestep = -1; pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		at.Level.SpawnParticle(pp);
	}

	// A LANDED BASH: "a little more" (owner, 10-31), so modest. The block's own flash and spark puff, the flash a
	// touch smaller than a block's (the body is usually half a metre from your eyes when you bash it), no bloom;
	// sparks a little more the harder the shove (8 at the bash threshold, 16 at most); and a short streak of
	// brighter sparks thrown along the bash itself. No new actor, no new sound.
	static void BashBurst(Actor at, Vector3 p, Vector3 n, double eff)
	{
		if (!at) return;
		// the owner's burst, a hair toward you so the body never hides it, a little bigger the harder the hit
		let f = Actor.Spawn('SSQ_BashHit', p - (n.x, n.y, 0) * 2);
		if (f) { double k = clamp(0.45 + eff / 4000.0, 0.45, 0.6); f.A_SetScale(k); f.alpha = 1.0; }
		int count = clamp(int(6 + eff / 20.0), 8, 16);
		for (int k = 0; k < count; k++)
		{
			Vector3 v = n * frandom(2, 6) + (frandom(-2, 2), frandom(-2, 2), frandom(0, 3));
			Particle(at, p, v, "ffd27a", 10 + random(0, 8), 2.5);
		}
		int streak = clamp(int(eff / 20.0), 3, 8);
		for (int k = 0; k < streak; k++)
		{
			Vector3 v = n * frandom(7, 12) + (frandom(-1.5, 1.5), frandom(-1.5, 1.5), frandom(0, 2));
			Particle(at, p, v, "fff2c8", 8 + random(0, 4), 3.5);
		}
	}

	static void Sparks(Actor at, Vector3 p, Vector3 n, int count)
	{
		if (!at) return;
		let f = Actor.Spawn('SSQ_BlockFlash', p);
		if (f) f.A_SetScale(0.25 + count * 0.015);
		Actor.Spawn('SSQ_SparkPuff', p + n * 2);
		if (count >= 12) Actor.Spawn('SSQ_BlastBloom', p + n * 4);
		for (int k = 0; k < count; k++)
		{
			Vector3 v = n * frandom(2, 6) + (frandom(-2, 2), frandom(-2, 2), frandom(0, 3));
			Particle(at, p, v, "ffd27a", 10 + random(0, 8), 2.5);
		}
	}
}

// A CONTACT, HEARD WHERE IT HAPPENED. Every held-shield sound played on the pawn, which the
// engine places at the player's feet: in a headset a block arrived from the middle of your chest
// while the spark you were watching was half a metre out on the plate, and it sounded identical
// whatever you did with your arm. Every one of these points is already computed, for the sparks,
// and then thrown away for the audio. Sound only, from a decision every machine already makes.
// (Lifted from the lightsaber's UBQS_Ping. Copied, never linked.)
class SSQ_Ping : Actor
{
	int life;
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOSECTOR +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTIMEFREEZE
		RenderStyle "None";
	}
	override void Tick()
	{
		Super.Tick();
		if (--life <= 0) Destroy();
	}
	States { Spawn: TNT1 A 1; Wait; }
}

class SSQ_Buzzer : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, tleft;
	bool twice;		// knock-knock: on, a gap, on again
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOSECTOR
		+DONTSPLASH
	}
	// Spawned this tic, ticked later this same tic (the fresh-thinker pass), so the first pulse
	// happens here and is never doubled.
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) return;
		// amplitude / 3.2: the jigger peak is 4x the intensity, the haptic 0.8x that by default
		double a = amp * tleft / double(total) / 3.2;
		if (twice)
		{
			int k = total - tleft;			// 0.. : 4 on, 3 off, the rest on, both knocks full
			a = (k >= 4 && k < 7) ? 0.0 : amp / 3.2;
		}
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States
	{
	Spawn:
		TNT1 A 20;
		Stop;
	}
}
