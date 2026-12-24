// RSQ_ArcadeSystems -- THE ANIMALS OF THE HOUSE (owner 2026-12-23 13:52: "more detail, more cute, more life"; 14:27, of these four: "i love all your ideas").
//
//   THE LOST SOUL   is the house cat. It naps on the light over the pool table. Now and then it wakes and floats about: the bar's end, a couch's back, the pool table's rail
//                   (it watches the balls), the window sill, somebody's shoulder; and home again. A hand that moves gently over it: it leans into it, its fire goes low, it
//                   purrs, and it may come along with him for a while. Hold a hand up to it on its light and it comes down. Shot, or grabbed hard: off to its light, its back to him.
//   THE PINKY       sleeps at the foot of the bar room's couch, snores, and runs in its dreams. A peanut on the floor near it, or a drink spilled there: it smells it, gets up,
//                   snuffles over, eats, licks, goes back, turns round once and lies down. It takes a peanut out of his hand too. Stroke it: it sighs and kicks.
//   THE CACODEMON   floats inside the lounge's window and watches the cars; the trucks longest. He comes close: a glance, and back to the cars.
//   THE SPIDER      four and a half units of Arachnotron. Out from behind the register or the taps, along the counter's edge to THE PEANUTS on its round end, and home with one.
//                   It stands still when he looks close or a hand comes near, and runs from a hand that comes nearer. A peanut held out to it, or left on the bar, it takes.
//
// None of them is one of the evening's guests (cast.zs): they have no drink, no bet and no opinion. All are the loaded game's own monsters' pictures (toys.zs RSQAS_Puppet), each
// made as tall as it is here whatever pack they are from; what moves besides the frames is this file's: breath, lean, lie, dim. Sounds: SNDINFO.pets, and each kind's own.
// Nothing here can be hurt or can hurt. Each stands still, drawn as it was, while he is too far off to see it. No words. Without a headset: USE strokes, USE takes a peanut and
// holds it while it is down.
class RSQAS_PetGlow : PointLight { Default { +DYNAMICLIGHT.ATTENUATE +DYNAMICLIGHT.NOSHADOWMAP +NOSAVEGAME } }
class RSQAS_PropNutBowl : RSQAS_Prop {}                                 // frame A full, B, C, D empty
class RSQAS_PropNut : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PetBody : Actor                                             // what a shot finds. It is in nobody's way, and takes no harm
{
	bool struck;
	Default { Health 100000; Radius 8; Height 18; Mass 100000; +SHOOTABLE +NOGRAVITY +NOBLOOD +DONTTHRUST +NEVERTARGET +NOTAUTOAIMED +NOTELEPORT +DONTSPLASH +NOSAVEGAME }
	States { Spawn: TNT1 A -1; Stop; }
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle) { if (damage > 0) struck = true; return 0; }
}

// ---- ONE OF THEM: a picture that breathes, leans and is stroked
class RSQAS_Pet play
{
	const ROUGH = 3.0;                          // a hand going this far in a tic is a blow
	const PULL = 1.2;                           // and this far with the fist shut is a tug
	RSQAS_Puppet pup;
	Vector3 at;                                 // its foot
	double tall, sx, sy;                        // how high it is, and the scale that makes it so
	double look, want, turn;
	double wide, high, wideTo, highTo, sink, sinkTo;         // squeezed, and let into the floor
	double tilt, tiltTo, lit, litTo;            // tilt: over to the left as he sees it. lit: 0 to 255
	int age, stroked, sum; double soft;         // since a hand last went over it; how long this time; how much it likes it, 0 to 1
	int clutch[2]; int byHand; bool humming;

	static RSQAS_Pet Make(String kind, Vector3 where, double high1, double a, bool about1)
	{
		TextureID have = RSQAS_Toy.ItemPic(kind);
		if (!have.IsValid() || !level.IsPointInLevel(where + (0, 0, 2))) return null;
		let q = RSQAS_Puppet.Make(kind, where, 1.0);
		if (!q) return null;
		if (!q.mo) return null;
		q.Go(q.Of("Spawn"));
		let p = new("RSQAS_Pet");
		p.pup = q; p.at = where; p.tall = high1; p.look = p.want = a; p.turn = 6;
		Vector2 sz = TexMan.GetScaledSize(q.mo.picnum);
		double now1 = sz.y * q.mo.scale.y, f = now1 > 1 ? high1 / now1 : 1.0;
		p.sx = q.mo.scale.x * f; p.sy = q.mo.scale.y * f;
		p.wide = p.high = p.wideTo = p.highTo = 1; p.lit = p.litTo = 230; p.stroked = 9999; p.byHand = -1;
		q.mo.bRollSprite = true; q.mo.bRollCenter = about1; q.mo.bInterpolateAngles = true; q.mo.bBright = false;
		return p;
	}
	bool Here() { return pup && pup.mo; }
	Vector3 Middle() { return at + (0, 0, tall * high * 0.5 - sink); }
	void Face(Vector2 p) { want = atan2(p.y - at.y, p.x - at.x); }
	void Play1(StateLabel l) { State s = pup.Of(l); if (s) pup.Go(s); }
	void Frames(StateLabel again) { pup.Step(); if (pup.ended) { State s = pup.Of(again); if (!s || !pup.Go(s)) pup.ended = false; } }
	// its own voice: 0 about, 1 sees somebody, 2 hurt, 3 bites
	void Voice(int what, double vol, double pitch1)
	{
		if (!Here()) return;
		let d = GetDefaultByType(pup.kind);
		Sound s = d.ActiveSound;
		if (what == 1) s = d.SeeSound; else if (what == 2) s = d.PainSound; else if (what == 3) s = d.AttackSound;
		if (s == "") s = d.ActiveSound;
		pup.mo.A_StartSound(s, CHAN_VOICE, 0, vol, ATTN_NORM, pitch1);
	}
	void Hum(String what, double vol, double pitch1)          // a low one that goes on. 0: it stops
	{
		if (!Here()) return;
		if (vol <= 0.01) { if (humming) pup.mo.A_StopSound(CHAN_BODY); humming = false; return; }
		if (!humming) { pup.mo.A_StartSound(what, CHAN_BODY, CHANF_LOOPING, vol, ATTN_NORM, pitch1); humming = true; }
		else { pup.mo.A_SoundVolume(CHAN_BODY, vol); pup.mo.A_SoundPitch(CHAN_BODY, pitch1); }
	}
	// that hand has something in it already
	static bool Busy(RSQAS_Toys room, int i)
	{
		for (int k = 0; k < room.toys.Size(); k++)
		{
			let b = RSQAS_BarToy(room.toys[k]); let p = RSQAS_PoolToy(room.toys[k]); let s = RSQAS_SmokeToy(room.toys[k]); let n = RSQAS_NutToy(room.toys[k]);
			if (b && b.grab[i] >= 0) return true;
			if (p && (p.hand == i || p.ballHand == i)) return true;
			if (n && n.inHand[i] >= 0) return true;
			if (s) for (int c = 0; c < RSQAS_SmokeToy.TRAYS; c++) if (s.how[c] == RSQAS_SmokeToy.C_HELD && s.hand[c] == i) return true;
		}
		return false;
	}
	// A HAND ON IT, within r of its middle: 0 none, 1 it is stroked, 2 it was grabbed or struck
	int Felt(RSQAS_ToyHands h, RSQAS_Toys room, double r)
	{
		Vector3 c = Middle();
		int got = 0;
		stroked++;
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i] || (h.vr ? (h.palm[i] - c).Length() > r : h.Off(i, c) > r * 0.8) || Busy(room, i)) { clutch[i] = 0; continue; }
			if (!h.vr) { if (h.grip[i]) { got = 1; byHand = i; } continue; }
			h.Want(i);
			double v = h.going[i].Length();
			if (h.press[i]) clutch[i] = 1; else if (!h.grip[i]) clutch[i] = 0; else if (clutch[i] > 0) clutch[i]++;
			if (v > ROUGH || (clutch[i] > 0 && v > PULL) || clutch[i] > 35) { clutch[i] = 0; return 2; }
			h.Hold(i, "open"); h.Hold(i, "palm");
			if (v > 0.05 || (stroked < 30 && byHand == i)) { got = 1; byHand = i; }                    // (a hand that rests on it a moment is still a hand)
		}
		if (got) { if (stroked > 60) sum = 0; if (Moves(h)) stroked = 0; sum++; }
		soft += ((stroked < 14 ? 1.0 : 0.0) - soft) * (stroked < 14 ? 0.03 : 0.018);
		return got;
	}
	bool Moves(RSQAS_ToyHands h) { return !h.vr || (byHand >= 0 && h.going[byHand].Length() > 0.05); }     // only a hand that moves starts it afresh
	// which way over is toward that point, as he sees it: 1 left, -1 right
	double Toward(PlayerPawn who, Vector3 p)
	{
		Vector2 v = at.xy - who.pos.xy, d = p.xy - at.xy;
		double l = v.Length(), m = d.Length();
		if (l < 1 || m < 1) return 0;
		return (v.x * d.y - v.y * d.x) / (l * m);
	}
	// drawn: `off` is how far from its place it is just now
	void Show(PlayerPawn who, Vector3 off)
	{
		if (!Here()) return;
		let g = pup.mo;
		age++;
		look += clamp(Actor.DeltaAngle(look, want), -turn, turn);
		wide += (wideTo - wide) * 0.12; high += (highTo - high) * 0.12; sink += (sinkTo - sink) * 0.09;
		tilt += (tiltTo - tilt) * 0.10; lit += (litTo - lit) * 0.14;
		g.SetOrigin(at + off - (0, 0, sink), true);
		g.scale = (sx * wide, sy * high); g.roll = tilt; g.LightLevel = clamp(int(lit), 24, 255);
		// the picture from where it is seen: sixteen of them, the front one 0 (bar.zs RSQAS_BarFolk)
		if (!pup.cur) return;
		double to = atan2(g.pos.y - who.pos.y, g.pos.x - who.pos.x);
		int r = int(floor((to - look + 180 + 11.25) / 22.5)) & 15;
		TextureID x; bool fl; Vector2 sc;
		[x, fl, sc] = pup.cur.GetSpriteTexture(r);
		if (x.IsValid()) { g.picnum = x; g.bXFlip = fl; }
	}
	void Puff(double ahead, double up)          // a breath that is seen
	{
		if (Here()) pup.mo.A_SpawnParticle(0xDCE6F5, SPF_FULLBRIGHT, 45, 2.2, 0, cos(look) * ahead, sin(look) * ahead, up, cos(look) * 0.08, sin(look) * 0.08, 0.26, 0, 0, 0, 0.55, -1, 0.05);
	}
	void Wipe() { if (pup) { if (pup.mo) pup.mo.A_StopSound(CHAN_BODY); pup.Wipe(); } }
}

// ---- THE LOST SOUL
class RSQAS_SoulToy : RSQAS_Toy
{
	const TALL = 18.0; const CRUISE = 86.0;     // over everybody's head
	const DOORX = 1136.0; const DOORY = 150.0;  // where the bar room opens into the lounge
	const PERCHES = 8; const P_LIGHT = 0; const P_RAIL = 5;
	// the light over the pool table (its model's own ridge); the bar's round end; the bar room's couch; the lounge's north and east ones; two places on the pool table's rail; the sill
	static const double SX[] = { 880.0, 718.0, 1091.0, 1439.0, 1523.0, 916.3, 899.0, 1555.0 };
	static const double SY[] = { 152.0, 172.0,  241.0,  325.0,  261.0, 152.0, 171.7,  154.0 };
	static const double SZ[] = {  75.8,  31.0,   33.0,   33.0,   33.0,  23.4,  23.4,   22.0 };
	static const double SA[] = { 235.0, 270.0,  270.0,  250.0,  180.0, 180.0, 270.0,   15.0 };          // where it looks from there
	enum ESoul { Z_NAP, Z_WAKE, Z_FLY, Z_SIT, Z_ALONG, Z_ZIP, Z_SULK }
	RSQAS_Pet cat;
	RSQAS_PetBody body;
	Actor glow;
	RSQAS_BarFolk pal1;                         // whom it has gone to see
	int st, left, perch, stops, called, blink, idleAt;
	Vector3 vel, goal, nudge; double fire, bob;

	override void Lay()
	{
		cat = RSQAS_Pet.Make("LostSoul", (SX[0], SY[0], SZ[0]), TALL, SA[0], true);
		body = null; glow = null; pal1 = null;
		if (!cat) return;
		body = RSQAS_PetBody(Put("RSQAS_PetBody", cat.at));
		glow = Put("RSQAS_PetGlow", cat.at + (0, 0, 10));
		vel = nudge = (0, 0, 0); fire = 0.2; perch = P_LIGHT; called = 0;
		Nap();
		left = 35 * Random[rsqastoy](12, 40);
		cat.tilt = cat.tiltTo; cat.sink = cat.sinkTo;
	}
	override void Wipe() { if (cat) cat.Wipe(); cat = null; Super.Wipe(); }
	void Nap() { st = Z_NAP; left = 35 * Random[rsqastoy](35, 90); cat.want = SA[0]; cat.tiltTo = 56; cat.wideTo = 1.04; cat.highTo = 0.94; cat.sinkTo = 4; }
	RSQAS_PoolToy Pool() { for (int i = 0; i < room.toys.Size(); i++) { let p = RSQAS_PoolToy(room.toys[i]); if (p) return p; } return null; }
	// somebody to go and see: in the bar room or the lounge, and he has a shoulder
	RSQAS_BarFolk Somebody()
	{
		Array<RSQAS_BarFolk> may;
		for (int i = 0; i < room.toys.Size(); i++)
		{
			let b = RSQAS_BarToy(room.toys[i]); let l = RSQAS_LoungeToy(room.toys[i]);
			if (b) { for (int r = 0; r < RSQAS_BarToy.NPAL; r++) if (Fit1(b.pal[r])) may.Push(b.pal[r]); }
			else if (l) for (int r = 0; r < RSQAS_LoungeToy.FOLK; r++) if (Fit1(l.pal[r])) may.Push(l.pal[r]);
		}
		return may.Size() ? may[Random[rsqastoy](0, may.Size() - 1)] : null;
	}
	bool Fit1(RSQAS_BarFolk f) { return f && f.pup && f.pup.mo && !f.floats && Inside(f.at.xy, 0); }
	Vector3 Shoulder(RSQAS_BarFolk f) { double a = f.look + 48; return Clamped((f.at.x + cos(a) * 17, f.at.y + sin(a) * 17, max(f.at.z, 0.0) + f.tall * 0.62)); }
	static bool Inside(Vector2 p, double more) { return p.x > 452 - more && p.x < 1560 + more && p.y > 36 - more && p.y < (p.x < DOORX ? 248 : 430) + more; }
	static Vector3 Clamped(Vector3 p) { return (clamp(p.x, 474.0, 1544.0), clamp(p.y, 50.0, p.x < DOORX ? 234.0 : 408.0), p.z); }
	void Next1()                                // where to now
	{
		pal1 = null;
		st = Z_FLY;
		if (--stops <= 0) { perch = P_LIGHT; goal = (SX[0], SY[0], SZ[0]); return; }
		if (Random[rsqastoy](0, 2) == 0) { pal1 = Somebody(); if (pal1) { goal = Shoulder(pal1); perch = -1; return; } }
		let p = Pool();
		int n = perch;
		for (int k = 0; k < 6 && (n == perch || n == P_LIGHT); k++) n = Random[rsqastoy](0, 3) ? Random[rsqastoy](1, PERCHES - 1) : Random[rsqastoy](P_RAIL, P_RAIL + 1);
		if ((n == P_RAIL || n == P_RAIL + 1) && p && p.side >= 0) n = 1;                              // (he is at the table himself: it does not sit in his shot)
		if (n <= P_LIGHT) n = 2;
		perch = n; goal = (SX[n], SY[n], SZ[n]);
	}
	// up, over, and down; never through the light, or the wall between the rooms. True: it is there
	bool Fly(Vector3 to, double most, double quick, bool low)
	{
		Vector3 p = cat.at, leg = to;
		bool last = true;
		if ((p.x < DOORX) != (to.x < DOORX)) { leg = (DOORX + (to.x < DOORX ? -22 : 22), DOORY, CRUISE); last = false; }
		else if (!low)
		{
			Vector2 flat = to.xy - p.xy;
			double off1 = flat.Length();
			if (off1 > 8)
			{
				double z = off1 > 46 ? max(CRUISE, to.z) : max(p.z, to.z);
				leg = (to.xy, z); last = false;
				if (z - p.z > 12) leg = (p.xy, z);
			}
		}
		Vector3 d = leg - p;
		double far1 = d.Length();
		if (last && far1 < 1.0) { cat.at = to; vel = (0, 0, 0); return true; }
		if (far1 > 0.01) vel += (d / far1 * min(most, 0.22 + far1 * 0.07) - vel) * quick;
		cat.at += vel;
		// the light is in nobody's way but its own: over its shade it stays on top of it until it is past the edge, and under the edge it goes round
		double lx = cat.at.x - SX[0], ly = cat.at.y - SY[0];
		if (abs(lx) < 35 && abs(ly) < 18 && cat.at.z > 49 && cat.at.z < SZ[0])
		{
			if (cat.at.z > 64) { cat.at.z = min(SZ[0], cat.at.z + 2.5); vel.z = max(vel.z, 0.0); }
			else cat.at.y += ly < 0 ? -1.5 : 1.5;
		}
		return false;
	}
	void Off1(PlayerPawn mo)                    // hurt in its feelings
	{
		cat.Voice(2, 0.55, 1.45);
		cat.soft = 0; cat.sum = 0; cat.stroked = 9999; called = 0; pal1 = null;
		perch = P_LIGHT; goal = (SX[0], SY[0], SZ[0]);
		Vector3 d = cat.at - goal;
		if (st == Z_NAP || st == Z_SULK || d.Length() < 4) { Sulk(); nudge = (0, 0, 7); return; }
		st = Z_ZIP; vel = (0, 0, 2);
	}
	void Sulk() { st = Z_SULK; left = 35 * Random[rsqastoy](22, 45); cat.tiltTo = 0; cat.wideTo = 1.05; cat.highTo = 0.88; cat.sinkTo = 1; idleAt = 0; }
	void Wake() { st = Z_WAKE; left = 60; cat.tiltTo = 0; cat.sinkTo = 0; }
	override void Step(RSQAS_ToyHands h)
	{
		if (!cat || !h.mo) return;
		if (!cat.Here()) return;
		let mo = h.mo;
		Vector2 apart = mo.pos.xy - cat.at.xy;
		double away = apart.Length();
		if (away > 640 && !Inside(mo.pos.xy, 30)) { cat.Hum("rsqas/pet_purr", 0, 1); if (st == Z_ALONG) { stops = 0; Next1(); } return; }        // (it goes on where it was)
		if (left > 0) left--;
		if (body && body.struck) { body.struck = false; if (st != Z_ZIP) Off1(mo); }

		// HIS HAND
		int touch1 = st == Z_ZIP || st == Z_SULK ? 0 : cat.Felt(h, room, 13);
		if (touch1 == 2) Off1(mo);
		bool liked = cat.stroked < 14 && st != Z_ZIP && st != Z_SULK;
		if (liked)
		{
			if (st == Z_FLY || st == Z_WAKE) { st = Z_SIT; pal1 = null; perch = -1; vel = (0, 0, 0); }                  // it stops where it is
			if (st == Z_SIT || st == Z_ALONG) left = max(left, 90);
			if (cat.sum == 1 && st != Z_NAP) cat.Voice(0, 0.22, 1.9);
		}
		else if (cat.stroked == 30 && cat.sum > 110 && st == Z_SIT && Random[rsqastoy](0, 2)) { st = Z_ALONG; left = 35 * Random[rsqastoy](20, 45); cat.Voice(0, 0.25, 1.8); }       // it comes along
		// a hand held up to it on its light, and it comes down to him
		if (st == Z_NAP && h.vr)
		{
			bool up1 = false;
			for (int i = 0; i < 2; i++)
			{
				Vector2 d = h.palm[i].xy - cat.at.xy;
				if (h.good[i] && d.Length() < 52 && h.palm[i].z > 50 && h.palm[i].z > mo.player.viewz - 2 && h.going[i].Length() < 1.0) up1 = true;
			}
			called = up1 ? called + 1 : max(0, called - 2);
			if (called > 24) { called = 0; Wake(); stops = -1; }
		}

		double calm = 0.86; int slow = 1;
		switch (st)
		{
		case Z_NAP:
			calm = 0.16; slow = 3; bob = 0;
			cat.highTo = 0.94 + 0.035 * sin(cat.age * 3.6);                                            // in and out, 100 tics of it
			cat.tiltTo = 56;
			if (cat.age % 100 == 25 && !liked) cat.Puff(6, TALL * 0.5);
			if (cat.age % 100 == 70 && Random[rsqasfx](0, 5) == 0) cat.tilt += 5;                       // (it dreams)
			if (left <= 0 && !liked) { Wake(); stops = Random[rsqastoy](3, 6); }
			break;
		case Z_WAKE:                            // it stretches: long, then wide, then itself
			calm = 0.6; cat.tiltTo = 0;
			cat.highTo = left > 40 ? 1.20 : left > 20 ? 0.86 : 1.0; cat.wideTo = left > 40 ? 0.88 : left > 20 ? 1.16 : 1.0;
			if (left == 38) cat.Voice(0, 0.2, 1.7);
			if (left <= 0) { if (stops < 0) { st = Z_ALONG; left = 35 * 14; } else Next1(); }
			break;
		case Z_FLY:
			if (pal1) goal = Shoulder(pal1);
			bob = 1.5; cat.wideTo = cat.highTo = 1;
			if (abs(vel.x) + abs(vel.y) > 0.1) cat.Face(cat.at.xy + vel.xy * 40); else cat.Face(goal.xy);
			cat.tiltTo = clamp(cat.Toward(mo, cat.at + vel * 20) * -9 * vel.Length(), -14.0, 14.0);         // it hangs back from the way it goes
			if (Fly(goal, 1.7, 0.10, false))
			{
				if (perch == P_LIGHT) { Nap(); break; }
				st = Z_SIT; left = 35 * Random[rsqastoy](7, 16); idleAt = 0; if (perch > 0) cat.want = SA[perch];
			}
			break;
		case Z_SIT: Sits(mo, away, liked); calm = 0.7; break;
		case Z_ALONG: Along(mo, liked); break;
		case Z_ZIP:
			calm = 1.0; bob = 0; cat.turn = 20; cat.tiltTo = 0; cat.sinkTo = 0; cat.wideTo = 0.88; cat.highTo = 1.08;
			cat.Face(goal.xy);
			if (cat.age % 2 == 0) cat.pup.mo.A_SpawnParticle(0xFF7A20, SPF_FULLBRIGHT, 16, 2.4, 0, 0, 0, TALL * 0.5, 0, 0, 0.2, 0, 0, 0, 0.8, -1, -0.1);
			if (Fly(goal, 13, 0.30, false)) { cat.turn = 6; Sulk(); }
			break;
		case Z_SULK:                            // its back to him, wherever he goes
			calm = 0.34; slow = 2; bob = 0;
			cat.Face(mo.pos.xy); cat.want += 180;
			if (cat.age > idleAt) { if (idleAt) { cat.Voice(0, 0.12, 1.35); nudge.z = 1.6; } idleAt = cat.age + Random[rsqastoy](160, 380); }
			if (left <= 0) Nap();
			break;
		}
		if (st != Z_ZIP) cat.turn = liked ? 3 : 6;

		// it leans into his hand
		Vector3 to = (0, 0, 0);
		if (liked)
		{
			Vector3 p = cat.Middle();
			if (h.vr && cat.byHand >= 0) p = h.palm[cat.byHand]; else p += (-apart.y, apart.x, 0) / max(1.0, away) * 6 * sin(cat.age * 5.0);
			Vector3 d = p - cat.Middle();
			double l = d.Length();
			if (l > 0.5) to = d / l * min(4.0, l * 0.5);
			cat.tiltTo = (st == Z_NAP ? 56 : 0) + 17 * cat.Toward(mo, p) * clamp(l / 5, 0.0, 1.0);
			cat.wideTo = 1.05; cat.highTo = 0.94;                                                     // and settles
			if (st == Z_SIT || st == Z_ALONG) cat.Face(mo.pos.xy);
		}
		else if (st == Z_SIT || st == Z_ALONG) { cat.wideTo = cat.highTo = 1; cat.tiltTo = 5 * sin(cat.age * 1.3); }
		nudge += (to - nudge) * 0.12;
		calm *= 1 - 0.78 * cat.soft;
		fire += (calm - fire) * 0.06;
		cat.Hum("rsqas/pet_purr", cat.soft > 0.12 ? (0.08 + 0.24 * cat.soft) * (0.72 + 0.28 * sin(cat.age * 6.0)) : 0.0, 0.40 + 0.03 * sin(cat.age * 6.0));

		// its eyes: open, shut a moment, slowly when it is content
		double bright1 = 120 + 125 * fire;
		if (st != Z_NAP)
		{
			if (blink <= 0) blink = Random[rsqasfx](90, 220);
			blink--;
			if (blink < (cat.soft > 0.4 ? 34 : 9)) bright1 *= 0.55;
		}
		cat.litTo = bright1;
		if (cat.age % slow == 0) cat.Frames("Spawn");
		double up2 = bob * sin(cat.age * 4.2);
		cat.Show(mo, nudge + (0, 0, up2));
		if (body) body.SetOrigin(cat.at + nudge, false);
		// and its fire
		if (glow)
		{
			double f = fire * (0.92 + 0.08 * sin(cat.age * 23.0));
			glow.SetOrigin(cat.at + nudge + (0, 0, up2 + TALL * 0.5), true);
			glow.args[0] = int(230 * f); glow.args[1] = int(104 * f); glow.args[2] = int(26 * f); glow.args[3] = int(22 + 34 * fire);
		}
		int each1 = fire > 0.6 ? 3 : fire > 0.3 ? 7 : 16;
		if (away < 400 && cat.age % each1 == 0) cat.pup.mo.A_SpawnParticle(Random[rsqasfx](0, 2) ? 0xFF8A28 : 0xFFD060, SPF_FULLBRIGHT, 20, 1.1 + fire, 0, frandom[rsqasfx](-3.5, 3.5) - 3 * cos(cat.look), frandom[rsqasfx](-3.5, 3.5) - 3 * sin(cat.look), TALL * 0.72, 0, 0, 0.14 + 0.34 * fire, 0, 0, 0, 0.8, -1, -0.05);
	}
	void Sits(PlayerPawn mo, double away, bool liked)
	{
		bob = perch > 0 ? 0.5 : 1.4;
		if (liked) return;
		if (pal1)                               // by somebody: at his shoulder, and it looks where he looks
		{
			if (!pal1.pup || !pal1.pup.mo) { Next1(); return; }
			cat.at += (Shoulder(pal1) - cat.at) * 0.04;
			if ((cat.age / 70) % 3 == 0) cat.Face(pal1.at.xy); else cat.want = pal1.look;
		}
		else if ((perch == P_RAIL || perch == P_RAIL + 1) && Watch()) {}
		else if (cat.age > idleAt)              // about: him, the room, him again
		{
			idleAt = cat.age + Random[rsqastoy](45, 130);
			if (away < 130 && Random[rsqastoy](0, 2)) cat.Face(mo.pos.xy); else cat.want = (perch > 0 ? SA[perch] : cat.look) + Random[rsqastoy](-65, 65);
		}
		if (left <= 0) Next1();
	}
	bool Watch()                                // the ball that goes fastest
	{
		let p = Pool();
		if (!p) return false;
		if (p.side >= 0) { left = 0; return false; }                                                 // (he has taken a cue: it makes room)
		int best = -1; double v = 0.02;
		for (int i = 0; i < 16; i++)
		{
			if (p.bst[i] != RSQAS_PoolToy.B_ON) continue;
			double s = abs(p.vx[i]) + abs(p.vy[i]);
			if (s > v) { v = s; best = i; }
		}
		if (best < 0) return false;
		cat.turn = 12;
		cat.Face((RSQAS_PoolToy.PLX + p.bx[best], RSQAS_PoolToy.PLY + p.by[best]));
		if (v > 3 && nudge.z < 0.5) nudge.z = 2.2;                                                    // (that was a good one)
		idleAt = cat.age + 30; left = max(left, 40);
		return true;
	}
	// with him: where it is, as far off as it likes, a little round him all the time, and never in his face
	void Along(PlayerPawn mo, bool liked)
	{
		bob = 1.6;
		if (liked) { vel *= 0.8; return; }
		if (left <= 0 || !Inside(mo.pos.xy, 26)) { stops = 1; Next1(); return; }
		Vector2 d = cat.at.xy - mo.pos.xy;
		double l = d.Length(), a = l > 1 ? atan2(d.y, d.x) + 5 : mo.angle + 40;
		double keep1 = clamp(l, 36.0, 50.0);
		Vector3 to = Clamped((mo.pos.x + cos(a) * keep1, mo.pos.y + sin(a) * keep1, mo.player.viewz - TALL * 0.8));
		Fly(to, l > 120 ? 5.0 : 2.6, 0.10, true);
		if ((cat.age / 90) % 4 == 3) cat.want = a + 180 + 70 * sin(cat.age * 2.0); else cat.Face(mo.pos.xy);
	}
}

// ---- THE PEANUTS, and THE SPIDER that lives off them. Places on the counter are in the bar's own frame (bar.zs: x across it, y along it)
class RSQAS_NutToy : RSQAS_Toy
{
	const NUTS = 10; const HEAP = 12;
	const BOWLX = -3.0; const BOWLY = -113.0;
	enum ENut { N_NONE, N_HELD, N_FALLS, N_LIES }
	Actor bowl, nut[NUTS];
	int nst[NUTS], nt[NUTS], inHand[2], heap1, heapT;
	Vector3 np[NUTS], nv[NUTS];
	// the spider: how far along its way it is (Way), and how far off it
	const TALL = 4.6; const WAYLONG = 232.0;
	const HOLE0 = 3.0; const HOLE1 = 109.0;     // behind the register, behind the taps
	enum ESpider { X_HID, X_OUT, X_TAKE, X_HOME, X_ASKED }
	RSQAS_Pet spider;
	Actor pack;
	int sst, sleft, run1, still, dash, stare; double u, hole; Vector2 off; bool carries;

	static Vector2 Way(double s)                // from behind the register along the bartender's edge, round the end, to the bowl
	{
		if (s < 218) return (11.2, 112 - max(s, 0.0));
		double k = (s - 218) / 7;
		if (k < 1) return (11.2 - 2.6 * k, -106 - 6.5 * k);
		k = min(k - 1, 1.0);
		return (8.6 - 7.2 * k, -112.5 - 2.7 * k);
	}
	static bool OnBar(Vector3 b, double z) { return b.x > RSQAS_BarToy.FRONT && b.x < RSQAS_BarToy.BACK && b.y > RSQAS_BarToy.END0 + 2 && b.y < RSQAS_BarToy.END1 && z >= RSQAS_BarToy.TOP - 0.5; }
	override void Lay()
	{
		inHand[0] = inHand[1] = -1; bowl = null; pack = null; spider = null;
		for (int i = 0; i < NUTS; i++) { nut[i] = null; nst[i] = N_NONE; nt[i] = 0; }
		Vector3 b = RSQAS_BarToy.ToRoom((BOWLX, BOWLY, RSQAS_BarToy.TOP));
		if (!level.IsPointInLevel(b)) return;
		if (level.PointInSector(b.xy).floorplane.ZatPoint(b.xy) > 8) return;                         // (no bar here)
		heap1 = HEAP; heapT = 0;
		bowl = Put("RSQAS_PropNutBowl", b, 20);
		for (int i = 0; i < NUTS; i++) { nut[i] = Put("RSQAS_PropNut", b); if (nut[i]) nut[i].bInvisible = true; }
		pack = Put("RSQAS_PropNut", b); if (pack) pack.bInvisible = true;
		Vector3 s = RSQAS_BarToy.ToRoom((11.2, 109, RSQAS_BarToy.TOP));
		spider = RSQAS_Pet.Make("Arachnotron", s, TALL, 0, false);
		if (!spider) spider = RSQAS_Pet.Make("SpiderMastermind", s, TALL, 0, false);                  // (Doom 1 has only the big one)
		if (spider) { spider.turn = 24; spider.pup.mo.bInvisible = true; spider.lit = spider.litTo = 215; }
		sst = X_HID; sleft = 35 * Random[rsqastoy](5, 14); hole = u = HOLE0; off = (0, 0); carries = false; dash = still = stare = run1 = 0;
	}
	override void Wipe() { if (spider) spider.Wipe(); spider = null; Super.Wipe(); }
	static RSQAS_NutToy Find(RSQAS_Toys r) { for (int i = 0; i < r.toys.Size(); i++) { let n = RSQAS_NutToy(r.toys[i]); if (n) return n; } return null; }
	void Gone(int n)                            // eaten, or carried off
	{
		if (n < 0 || n >= NUTS) return;
		nst[n] = N_NONE;
		for (int i = 0; i < 2; i++) if (inHand[i] == n) inHand[i] = -1;
		if (nut[n]) nut[n].bInvisible = true;
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (!bowl || !h.mo) return;
		let mo = h.mo;
		Vector2 d = mo.pos.xy - bowl.pos.xy;
		double away = d.Length();
		for (int i = 0; i < 2; i++) if (inHand[i] >= 0) Held(h, i);
		for (int n = 0; n < NUTS; n++)
		{
			if (nst[n] == N_FALLS) Falls(n);
			else if (nst[n] == N_LIES && ++nt[n] > 35 * 150) Gone(n);
		}
		if (heap1 < HEAP) { heapT++; if (heapT > 35 * 90 || (away > 200 && heapT > 35 * 10)) { heap1 = HEAP; heapT = 0; } }
		bowl.frame = heap1 > 8 ? 0 : heap1 > 4 ? 1 : heap1 > 0 ? 2 : 3;
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i] || inHand[i] >= 0) continue;
			int which = -2; double close = h.vr ? 4.8 : 3.2;
			double q = h.Off(i, bowl.pos + (0, 0, 2.2));
			if (heap1 > 0 && q < close) { close = q; which = -1; }
			for (int n = 0; n < NUTS; n++)
			{
				if (nst[n] != N_LIES) continue;
				q = h.Off(i, np[n]);
				if (q < close) { close = q; which = n; }
			}
			if (which == -2 || RSQAS_Pet.Busy(room, i)) continue;
			h.Want(i);
			if (!h.press[i]) continue;
			if (which == -1)
			{
				int k = 0;
				while (k < NUTS && nst[k] != N_NONE) k++;
				if (k == NUTS)                  // all of them are about: the one that has lain longest
				{
					int old1 = -1;
					for (int n = 0; n < NUTS; n++) if (nst[n] == N_LIES && nt[n] > old1) { old1 = nt[n]; k = n; }
					if (k == NUTS) continue;
				}
				which = k; heap1--; heapT = 0;
				bowl.A_StartSound("rsqas/pet_nut", CHAN_AUTO, 0, 0.35, ATTN_NORM, frandom[rsqasfx](1.5, 1.8));
			}
			nst[which] = N_HELD; nt[which] = 0; inHand[i] = which;
			Held(h, i);
		}
		if (spider && spider.Here() && away < 520) Spider1(h, away);
	}
	void Held(RSQAS_ToyHands h, int i)
	{
		int n = inHand[i];
		let g = nut[n];
		if (!g || !h.good[i]) { Gone(n); return; }
		nt[n]++;
		g.bInvisible = false;
		Vector3 p = h.palm[i];
		if (!h.vr) p = (h.mo.pos.xy, h.mo.player.viewz) + h.way[i] * 20 - (0, 0, 6);
		np[n] = p;
		g.SetOrigin(p, nt[n] > 1); g.angle = h.ang[i] + 70; g.pitch = h.pit[i]; g.roll = 0;
		if (h.grip[i]) { h.Want(i); h.Hold(i, "grip", p, true); return; }
		inHand[i] = -1; nst[n] = N_FALLS; nt[n] = 0;
		if (h.vr) nv[n] = h.going[i] + h.mo.vel; else nv[n] = h.way[i] * 2.6 + (0, 0, 0.8) + h.mo.vel;
	}
	void Falls(int n)
	{
		Vector3 v = nv[n], p = np[n];
		v.z -= 0.62;
		Vector3 q = p + v;
		double low = 0;
		bool wall = !level.IsPointInLevel((q.xy, max(p.z, 0.5)));
		if (!wall) { low = level.PointInSector(q.xy).floorplane.ZatPoint(q.xy); wall = low > p.z + 1; }
		if (wall) { v.x *= -0.3; v.y *= -0.3; q = (p.xy, p.z + v.z); low = level.PointInSector(p.xy).floorplane.ZatPoint(p.xy); }
		if (OnBar(RSQAS_BarToy.ToBar(q), p.z)) low = RSQAS_BarToy.TOP;
		if (q.z <= low + 0.35)
		{
			q.z = low + 0.35;
			bool rest1 = abs(v.z) < 1.3;
			if (nut[n]) nut[n].A_StartSound("rsqas/pet_nut", CHAN_AUTO, 0, clamp(abs(v.z) * 0.07, 0.05, 0.3), ATTN_NORM, frandom[rsqasfx](1.7, 2.1));
			v = (v.x * 0.55, v.y * 0.55, rest1 ? 0.0 : -v.z * 0.34);
			if (rest1) { nst[n] = N_LIES; nt[n] = 0; v = (0, 0, 0); }
		}
		np[n] = q; nv[n] = v;
		let g = nut[n];
		if (!g) return;
		g.SetOrigin(q, true);
		if (nst[n] == N_LIES) { g.pitch = 0; g.roll = 0; } else { g.pitch += 21; g.angle += 9; }
	}
	// ---- THE SPIDER
	Vector3 SpotOf() { Vector2 w = Way(u) + off; return RSQAS_BarToy.ToRoom((w.x, w.y, RSQAS_BarToy.TOP)); }
	int, double Left1()                         // a peanut left on the bar, and the nearest place to it on its way
	{
		for (int n = 0; n < NUTS; n++)
		{
			if (nst[n] != N_LIES) continue;
			Vector3 b = RSQAS_BarToy.ToBar(np[n]);
			if (!OnBar(b, np[n].z)) continue;
			double best = 9999, where1 = WAYLONG;
			for (int k = 0; k <= 58; k++) { Vector2 e = Way(k * 4.0) - b.xy; if (e.Length() < best) { best = e.Length(); where1 = k * 4.0; } }
			return n, where1;
		}
		return -1, WAYLONG;
	}
	int Given(RSQAS_ToyHands h, Vector3 me)     // a peanut in a quiet hand, held out to it
	{
		for (int i = 0; i < 2; i++)
		{
			if (inHand[i] < 0 || !h.good[i]) continue;
			Vector3 p = np[inHand[i]];
			Vector2 e = p.xy - me.xy;
			if (e.Length() < 30 && p.z > me.z - 4 && p.z < me.z + 16 && h.going[i].Length() < 0.7) return i;
		}
		return -1;
	}
	void Flee() { hole = u > (HOLE0 + HOLE1) * 0.5 ? HOLE1 : HOLE0; sst = X_HOME; dash = 1; still = 0; }
	bool Go1(double to, double speed)           // along its way, in little runs. True: it is there
	{
		if (!dash)
		{
			if (run1 == 0) run1 = Random[rsqasfx](10, 30);
			if (run1 > 0) { if (--run1 == 0) run1 = -Random[rsqasfx](5, 18); }
			else { if (++run1 == 0) run1 = Random[rsqasfx](10, 30); return false; }
		}
		double d = to - u;
		if (abs(d) <= speed) { u = to; return true; }
		u += d < 0 ? -speed : speed;
		return false;
	}
	bool Side1(Vector2 to, double speed)        // and off it
	{
		Vector2 d = to - off;
		double l = d.Length();
		if (l <= speed) { off = to; return true; }
		off += d / l * speed;
		return false;
	}
	void Spider1(RSQAS_ToyHands h, double away)
	{
		let mo = h.mo; let g = spider.pup.mo;
		int n; double at1;
		if (sst == X_HID)
		{
			g.bInvisible = true; if (pack) pack.bInvisible = true;
			if (sleft > 0) { sleft--; return; }
			[n, at1] = Left1();
			if (away > 330 || (heap1 < 1 && n < 0)) { sleft = 70; return; }
			hole = Random[rsqastoy](0, 1) ? HOLE0 : HOLE1;
			u = hole; off = (0, 0); carries = false; dash = 0; stare = 0; sst = X_OUT; still = 40; run1 = 0;        // it has a look first
			g.bInvisible = false;
			spider.at = SpotOf(); g.SetOrigin(spider.at, false);
			return;
		}
		Vector3 was = SpotOf(), me = was + (0, 0, TALL * 0.5);
		// is he looking, is a hand near
		Vector3 e = me - (mo.pos.xy, mo.player.viewz), gaze = (cos(mo.angle) * cos(mo.pitch), sin(mo.angle) * cos(mo.pitch), -sin(mo.pitch));
		double far1 = max(1.0, e.Length());
		bool looks = far1 < 58 && (e dot gaze) > 0.965 * far1;
		double hand1 = 999;
		if (h.vr) for (int i = 0; i < 2; i++) if (h.good[i]) { Vector3 q = h.palm[i] - me; hand1 = min(hand1, q.Length()); }
		int give = carries || dash ? -1 : Given(h, me);
		if (give >= 0 && sst != X_ASKED && sst != X_TAKE) { sst = X_ASKED; sleft = 26; }
		if (give < 0 && !dash && hand1 < 7.5) Flee();
		else if (give < 0 && !dash && (looks || hand1 < 17))
		{
			stare = min(stare + 1, 180);
			if (stare < 110 || hand1 < 17) still = max(still, 14);                                     // not a leg. After a while it tries it on tiptoe
		}
		else if (stare > 0) stare--;
		double speed = dash ? 3.0 : stare >= 110 ? 0.16 : carries ? 0.85 : 1.15;

		if (still > 0 && !dash && sst != X_ASKED) { still--; spider.Face(mo.pos.xy); }
		else switch (sst)
		{
		case X_OUT:
			[n, at1] = Left1();
			if (n < 0 && heap1 < 1) { sst = X_HOME; break; }
			if (abs(u - at1) > 0.01)            // along the edge first
			{
				if (off.Length() > 0.01) Side1((0, 0), speed); else Go1(at1, speed);
				break;
			}
			if (n >= 0)
			{
				Vector3 b = RSQAS_BarToy.ToBar(np[n]);
				if (!Side1(b.xy - Way(u), speed * 0.6)) break;
				Gone(n);
			}
			else { if (!Side1((0, 0), speed)) break; heap1--; heapT = 0; }
			sst = X_TAKE; sleft = 30; carries = true;
			break;
		case X_TAKE:                            // up on its back with it
			if (--sleft <= 0) { sst = X_HOME; run1 = 0; }
			break;
		case X_ASKED:                           // for me?
		{
			if (give < 0) { sst = X_OUT; still = 12; break; }
			int m = inHand[give];
			spider.Face(np[m].xy);
			if (sleft > 0) { sleft--; break; }
			Vector3 b = RSQAS_BarToy.ToBar(np[m]);
			Vector2 to = (clamp(b.x, -10.0, 11.2), clamp(b.y, -116.0, 112.0)), over1 = to - b.xy;
			if (!Side1(to - Way(u), 0.42)) break;
			if (over1.Length() > 5) break;                                                            // (it cannot reach: it waits below)
			Gone(m);
			g.A_StartSound("rsqas/pet_nut", CHAN_AUTO, 0, 0.25, ATTN_NORM, 2.0);
			carries = true; sst = X_TAKE; sleft = 12;
			break;
		}
		case X_HOME:
			if (off.Length() > 0.01) { Side1((0, 0), speed); break; }
			if (Go1(hole, speed)) { sst = X_HID; sleft = 35 * (dash ? Random[rsqastoy](6, 12) : Random[rsqastoy](10, 28)); dash = 0; carries = false; return; }
			break;
		}
		Vector3 is1 = SpotOf(), go = is1 - was;
		bool moves = go.Length() > 0.02;
		if (moves)
		{
			spider.Face(is1.xy + go.xy * 50);
			if (stare < 110 || spider.age % 4 == 0) spider.Frames("See");
			if (away < 110 && spider.age % 9 == 0) g.A_StartSound("baby/walk", CHAN_BODY, 0, 0.05, ATTN_NORM, 2.4);
		}
		double up = sst == X_TAKE ? 0.5 * abs(sin(sleft * 24.0)) : sst == X_ASKED ? 0.35 * abs(sin(spider.age * 9.0)) : 0.0;
		spider.at = is1;
		spider.Show(mo, (0, 0, up));
		if (pack)
		{
			pack.bInvisible = !carries;
			if (carries) { pack.SetOrigin(is1 + (0, 0, up + TALL * 0.78), true); pack.angle = spider.look + 90; pack.roll = moves ? 7 * sin(spider.age * 40.0) : 0.0; }
		}
	}
}

// ---- THE PINKY
class RSQAS_PinkyToy : RSQAS_Toy
{
	const TALL = 45.0;
	const BEDX = 1104.0; const BEDY = 174.0; const BEDA = 205.0;          // at the foot of the couch, its nose to the bar
	const RX0 = 992.0; const RX1 = 1326.0; const RY0 = 130.0; const RY1 = 206.0;         // the carpet it walks on: nothing stands there
	const SMELLS = 170.0;
	enum EPinky { D_SLEEP, D_SNIFF, D_UP, D_GO, D_EAT, D_LAP, D_LICK, D_BACK, D_ROUND, D_DOWN }
	enum EFood { F_NONE, F_NUT, F_HAND, F_WET }
	RSQAS_Pet dog;
	RSQAS_ToyBlock bulk;                        // while it lies there nobody walks through it
	int st, left, dream, dreamAt, food, foodN; Actor foodWet; Vector2 foodAt; double spun; bool barred;
	RSQAS_NutToy nuts; RSQAS_BarToy bar;

	override void Lay()
	{
		bulk = null; nuts = null; bar = null; foodWet = null;
		dog = RSQAS_Pet.Make("Demon", (BEDX, BEDY, 0), TALL, BEDA, false);
		if (!dog) return;
		if (level.PointInSector((BEDX, BEDY)).floorplane.ZatPoint((BEDX, BEDY)) > 8) { dog.Wipe(); dog = null; return; }
		dog.turn = 5;
		bulk = RSQAS_ToyBlock(Put("RSQAS_ToyBlock", (BEDX, BEDY, 0)));
		if (bulk) { bulk.A_SetSize(14, 28); bulk.bSolid = false; }
		for (int i = 0; i < room.toys.Size(); i++) { let b = RSQAS_BarToy(room.toys[i]); if (b) bar = b; }
		nuts = RSQAS_NutToy.Find(room);
		Sleep(); dog.sink = dog.sinkTo; dog.high = dog.highTo; dog.wide = dog.wideTo; dog.lit = dog.litTo;
	}
	override void Wipe() { if (dog) dog.Wipe(); dog = null; Super.Wipe(); }
	void Sleep()
	{
		st = D_SLEEP; food = F_NONE; dream = 0; dreamAt = dog.age + Random[rsqastoy](120, 420);
		dog.at = (BEDX, BEDY, 0); dog.want = BEDA; dog.Play1("Spawn");
		Lies();
	}
	void Lies() { dog.sinkTo = 10; dog.highTo = 0.80; dog.wideTo = 1.07; dog.litTo = 150; dog.tiltTo = 0; }
	void Stands() { dog.sinkTo = 0; dog.highTo = 1; dog.wideTo = 1; dog.litTo = 200; }
	bool Reach(Vector2 p) { return p.x > RX0 - 16 && p.x < RX1 + 16 && p.y > RY0 - 16 && p.y < RY1 + 16; }
	// what there is to eat: a peanut on the floor, one held out to it, a drink on the carpet. The nearest
	bool Smell(RSQAS_ToyHands h)
	{
		food = F_NONE;
		double close = SMELLS;
		if (nuts)
		{
			for (int n = 0; n < RSQAS_NutToy.NUTS; n++)
			{
				if (nuts.nst[n] != RSQAS_NutToy.N_LIES || nuts.np[n].z > 6 || !Reach(nuts.np[n].xy)) continue;
				Vector2 d = nuts.np[n].xy - dog.at.xy;
				if (d.Length() < close) { close = d.Length(); food = F_NUT; foodN = n; foodAt = nuts.np[n].xy; }
			}
			for (int i = 0; i < 2; i++)
			{
				int n = nuts.inHand[i];
				if (n < 0) continue;
				if (nuts.np[n].z > 62 || !Reach(nuts.np[n].xy)) continue;
				Vector2 d = nuts.np[n].xy - dog.at.xy;
				if (d.Length() < min(close, 64.0)) { close = d.Length(); food = F_HAND; foodN = n; foodAt = nuts.np[n].xy; }
			}
		}
		if (bar) for (int i = 0; i < bar.wet.Size(); i++)
		{
			let w = bar.wet[i];
			if (!w) continue;
			if (w.alpha < 0.25 || w.pos.z > 6 || !Reach(w.pos.xy)) continue;
			Vector2 d = w.pos.xy - dog.at.xy;
			if (d.Length() < close) { close = d.Length(); food = F_WET; foodWet = w; foodAt = w.pos.xy; }
		}
		return food != F_NONE;
	}
	bool Still1()                               // is it there yet
	{
		if (food == F_WET) return foodWet && foodWet.alpha > 0.05;
		if (!nuts || food == F_NONE) return false;
		if (nuts.nst[foodN] == RSQAS_NutToy.N_NONE || nuts.nst[foodN] == RSQAS_NutToy.N_FALLS) return false;
		foodAt = nuts.np[foodN].xy;
		food = nuts.nst[foodN] == RSQAS_NutToy.N_HELD ? F_HAND : F_NUT;
		return Reach(foodAt) && (food == F_NUT || nuts.np[foodN].z < 62);
	}
	bool Walk(PlayerPawn mo, Vector2 to, double speed)         // true: it is there
	{
		Vector2 d = to - dog.at.xy;
		double l = d.Length();
		barred = false;
		if (l < 2) return true;
		dog.want = atan2(d.y, d.x);
		if (abs(Actor.DeltaAngle(dog.look, dog.want)) > 50) { dog.Frames("See"); return false; }
		Vector2 q = dog.at.xy + d / l * min(speed, l), m = mo.pos.xy - q;
		if (m.Length() < 26 && (m dot d) > 0) { barred = true; return false; }                         // he stands in its way: it waits
		dog.at = (q, 0);
		dog.Frames("See");
		return false;
	}
	void Snuffle(double vol) { dog.Voice(0, vol, frandom[rsqasfx](1.45, 1.75)); }
	override void Step(RSQAS_ToyHands h)
	{
		if (!dog || !h.mo) return;
		if (!dog.Here()) return;
		let mo = h.mo;
		Vector2 apart = mo.pos.xy - dog.at.xy;
		double away = apart.Length();
		if (away > 640) return;
		if (left > 0) left--;
		if (bulk)
		{
			if (st != D_SLEEP && st != D_SNIFF) bulk.bSolid = false;
			else if (!bulk.bSolid && (abs(apart.x) > 34 || abs(apart.y) > 34)) bulk.bSolid = true;
		}
		int touch1 = dog.Felt(h, room, 21);
		bool liked = dog.stroked < 14, lying = st == D_SLEEP || st == D_SNIFF;
		Vector3 off = (0, 0, 0);
		if (touch1 == 2 && (lying || st == D_DOWN)) { dog.Voice(2, 0.4, 1.15); dog.sum = 0; dog.soft = 0; st = D_UP; left = 26; food = F_NONE; Stands(); dog.Play1("Spawn"); dog.Face(mo.pos.xy); }          // what was that? Up, round, and down again
		dog.tiltTo = 0;

		switch (st)
		{
		case D_SLEEP:
		{
			int beat = dog.age % 110;           // in, 45 tics; out, 65
			double breath = beat < 45 ? 0.5 - 0.5 * cos(beat * 4.0) : 0.5 + 0.5 * cos((beat - 45) * 2.77);
			dog.highTo = 0.78 + 0.075 * breath; dog.wideTo = 1.08 - 0.02 * breath;
			if (dream <= 0 && !liked)
			{
				if (beat == 4) dog.pup.mo.A_StartSound("rsqas/pet_snore", CHAN_BODY, 0, 0.20, ATTN_NORM, 0.52);
				if (beat == 50) { dog.pup.mo.A_StartSound("rsqas/pet_snore", CHAN_BODY, 0, 0.08, ATTN_NORM, 0.86); dog.Puff(20, 24); }
			}
			if (dream > 0)                      // it is after something
			{
				if (dog.age % 2 == 0) dog.Frames("See");
				off = (0.7 * sin(dog.age * 71.0), 0, 0.35 * abs(sin(dog.age * 47.0))); dog.tiltTo = 2.6 * sin(dog.age * 53.0);
				if (--dream == 0) { dog.Play1("Spawn"); dreamAt = dog.age + Random[rsqastoy](200, 700); }
			}
			else if (dog.age > dreamAt) { dream = Random[rsqastoy](16, 46); dog.Play1("See"); if (Random[rsqasfx](0, 1)) dog.Voice(2, 0.09, 1.75); }
			dog.litTo = 150;
			if (liked)                          // half awake, a leg goes, and it rolls to the hand
			{
				dog.litTo = 190;
				Vector3 p = mo.pos;
				if (h.vr && dog.byHand >= 0) p = h.palm[dog.byHand];
				dog.tiltTo += 9 * dog.Toward(mo, p);
				if (dog.sum == 40) dog.Voice(0, 0.22, 0.75);
				if (dog.sum % 60 == 30 && dream <= 0) { dream = 22; dog.Play1("See"); }
			}
			if (dog.age % 8 == 0 && Smell(h)) { st = D_SNIFF; left = 34; dream = 0; dog.Play1("Spawn"); }
			break;
		}
		case D_SNIFF:                           // the nose is awake before the rest
			dog.highTo = 0.84 + 0.05 * sin(dog.age * 36.0); dog.litTo = 180;
			if (Still1()) dog.Face(foodAt);
			if (left % 13 == 5) Snuffle(0.16);
			if (left <= 0) { if (Still1()) { st = D_UP; left = 26; Stands(); } else Sleep(); }
			break;
		case D_UP:
			if (food != F_NONE && Still1()) dog.Face(foodAt);
			dog.tiltTo = left < 14 ? 5 * sin(dog.age * 80.0) : 0.0;                                    // it shakes itself
			if (left <= 0) st = food == F_NONE ? D_BACK : D_GO;
			break;
		case D_GO:
		{
			if (!Still1()) { if (!Smell(h)) st = D_BACK; break; }
			Vector2 d = foodAt - dog.at.xy;
			double l = max(1.0, d.Length());
			Vector2 to = foodAt - d / l * min(l, 17.0);
			to = (clamp(to.x, RX0, RX1), clamp(to.y, RY0, RY1));
			dog.tiltTo = 3 * sin(dog.age * 14.0); dog.highTo = 0.95 + 0.03 * sin(dog.age * 28.0);          // nose down, all the way
			if (dog.age % 21 == 0) Snuffle(0.14);
			if (l > 21 && !Walk(mo, to, food == F_HAND ? 0.8 : 1.15) && !(barred && l < 38)) break;
			dog.want = atan2(d.y, d.x);
			if (l > 42) { if (food != F_HAND) { st = D_BACK; food = F_NONE; } break; }                      // (out of its reach after all)
			if (food == F_WET) { st = D_LAP; left = 90; break; }
			if (nuts) nuts.Gone(foodN);
			st = D_EAT; left = 52; food = F_NONE;
			dog.Play1("Melee"); dog.Voice(3, 0.30, 1.2);
			break;
		}
		case D_EAT:
			dog.Frames("Melee");
			dog.highTo = 0.96 + 0.05 * sin(dog.age * 40.0);
			if (left % 16 == 8)
			{
				dog.pup.mo.A_StartSound("rsqas/pet_nut", CHAN_AUTO, 0, 0.4, ATTN_NORM, frandom[rsqasfx](0.9, 1.1));
				for (int i = 0; i < 4; i++) dog.pup.mo.A_SpawnParticle(0xC89A58, 0, 20, 1.0, 0, cos(dog.look) * 15, sin(dog.look) * 15, 20, frandom[rsqasfx](-0.5, 0.5), frandom[rsqasfx](-0.5, 0.5), 0.6, 0, 0, -0.14);
			}
			if (left <= 0) { st = D_LICK; left = 56; dog.Play1("Spawn"); }
			break;
		case D_LAP:                             // what he spilled
			dog.highTo = 0.90 + 0.05 * sin(dog.age * 30.0);
			if (foodWet) foodWet.alpha = max(0.0, foodWet.alpha - 0.012);
			if (left % 12 == 0) dog.pup.mo.A_StartSound("rsqas/pet_lick", CHAN_AUTO, 0, 0.14, ATTN_NORM, frandom[rsqasfx](1.7, 2.1));
			if (dog.age % 5 == 0) dog.Frames("Melee");
			if (left <= 0 || !foodWet || foodWet.alpha <= 0.03) { st = D_LICK; left = 56; food = F_NONE; foodWet = null; dog.Play1("Spawn"); }
			break;
		case D_LICK:                            // round the mouth, one side and the other, and up at him
			dog.highTo = 1; dog.tiltTo = 9 * sin(left * 13.0);
			if (left == 48 || left == 24) { dog.pup.mo.A_StartSound("rsqas/pet_lick", CHAN_AUTO, 0, 0.20, ATTN_NORM, frandom[rsqasfx](1.5, 1.7)); dog.Play1("Melee"); }
			if (left == 40 || left == 16) dog.Play1("Spawn");
			if (away < 140) dog.Face(mo.pos.xy);
			if (left == 6) dog.Voice(0, 0.22, 1.1);
			if (left <= 0) st = Smell(h) ? D_GO : D_BACK;
			break;
		case D_BACK:
			dog.highTo = 1;
			if (dog.age % 12 == 0 && Smell(h)) { st = D_GO; break; }
			if (Walk(mo, (BEDX, BEDY), 0.95)) { st = D_ROUND; spun = 0; dog.turn = 9; }
			break;
		case D_ROUND:                           // once round, as they do
			spun += 8; dog.want = dog.look + 8; dog.Frames("See");
			dog.at = (BEDX + 4 * cos(spun) - 4, BEDY + 4 * sin(spun), 0);
			if (spun >= 360) { st = D_DOWN; left = 60; dog.turn = 5; dog.want = BEDA; dog.Play1("Spawn"); Lies(); }
			break;
		case D_DOWN:
			if (left == 20) { dog.pup.mo.A_StartSound("rsqas/pet_snore", CHAN_BODY, 0, 0.22, ATTN_NORM, 0.7); dog.Puff(20, 24); }
			if (left <= 0) Sleep();
			break;
		}
		dog.Show(mo, off);
	}
}

// ---- THE CACODEMON AT THE WINDOW
class RSQAS_CacoToy : RSQAS_Toy
{
	const TALL = 45.0;
	const HX = 1531.0; const HY = 196.0; const HZ = 36.0;                  // between the glass and the end of the east couch, off the floor
	RSQAS_Pet caco;
	RSQAS_WindowToy road;
	int watched, glance, glanceAt, bored, hop; bool heavy1, wasNear; double lean, slide1, room1;
	int newest;                                 // the car it has just let go: not that one again

	override void Lay()
	{
		road = null; watched = newest = -1; glance = bored = hop = 0; glanceAt = 0; lean = slide1 = room1 = 0; wasNear = false; heavy1 = false;
		caco = RSQAS_Pet.Make("Cacodemon", (HX, HY, HZ), TALL, 0, true);
		if (!caco) return;
		caco.lit = caco.litTo = 200;
		for (int i = 0; i < room.toys.Size(); i++) { let w = RSQAS_WindowToy(room.toys[i]); if (w) road = w; }
	}
	override void Wipe() { if (caco) caco.Wipe(); caco = null; Super.Wipe(); }
	// which one: near, still coming, and rather a truck
	void Choose()
	{
		watched = -1; heavy1 = false;
		double best = -1;
		for (int i = 0; road && i < RSQAS_WindowToy.MOST; i++)
		{
			Vector3 p; int what, way1;
			[p, what, way1] = road.Seen(i);
			if (!what || i == newest) continue;
			double far1 = (p.y - HY) * way1;                                                          // minus: it has yet to come by
			if (far1 > (what > 1 ? 500 : 150) || far1 < -1500) continue;
			double worth = (what > 1 ? 3.2 : 1.0) * 1000 / (400 + abs(p.y - HY) + (p.x - HX) * 0.4);
			if (worth > best) { best = worth; watched = i; heavy1 = what > 1; }
		}
		if (watched >= 0 && heavy1) { hop = 14; if (Random[rsqasfx](0, 1)) caco.Voice(0, 0.16, 1.45); }        // a big one!
	}
	void Truck()                                // while it looks at some car: is one of the big ones coming?
	{
		for (int i = 0; i < RSQAS_WindowToy.MOST; i++)
		{
			Vector3 p; int what, way1;
			[p, what, way1] = road.Seen(i);
			double far1 = (p.y - HY) * way1;
			if (what > 1 && i != newest && far1 > -900 && far1 < 100) { newest = watched; Choose(); return; }
		}
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (!caco || !h.mo) return;
		if (!caco.Here()) return;
		let mo = h.mo;
		Vector2 apart = mo.pos.xy - caco.at.xy;
		double away = apart.Length();
		if (away > 900 || !RSQAS_WindowToy.Sees(mo.pos.xy)) return;                                    // (the road stands still then too)
		double leanTo = 0, slideTo = 0;
		if (watched >= 0 && road)
		{
			Vector3 p; int what, way1;
			[p, what, way1] = road.Seen(watched);
			double past = (p.y - HY) * way1;
			if (!what || past > (heavy1 ? 2100 : 620) || (heavy1 && what < 2)) { newest = watched; watched = -1; bored = heavy1 ? 40 : Random[rsqasfx](4, 18); }
			else
			{
				if (glance <= 0) caco.Face(p.xy);
				double k = clamp(past / 500, 0.0, 1.0) * (heavy1 ? 1.0 : 0.45);
				leanTo = way1 * k; slideTo = way1 * (4 * k + clamp(past / 300, -1.0, 1.0) * 3);
				if (!heavy1 && caco.age % 24 == 0) Truck();
			}
		}
		else if (bored > 0) bored--;
		else { Choose(); if (watched < 0) { bored = 20; caco.want = caco.age / 200 % 2 ? 55 : -55; } }                    // up the road, down the road
		// him: a glance, and back to the cars
		bool by1 = away < 74;
		if (by1 && !wasNear && caco.age >= glanceAt) { glance = 46; glanceAt = caco.age + 35 * 12; hop = 10; }
		if (by1 || away > 95) wasNear = by1;
		if (glance > 0) { glance--; caco.Face(mo.pos.xy); leanTo *= 0.3; }
		caco.turn = glance > 0 ? 9 : 6;
		if (hop > 0) hop--;
		lean += (leanTo - lean) * 0.06; slide1 += (slideTo - slide1) * 0.05;
		room1 += (clamp((44 - away) * 0.4, 0.0, 9.0) - room1) * 0.05;                                  // close by him it makes a little room, toward the couch
		caco.tiltTo = 15 * lean * caco.Toward(mo, caco.at + (0, 50, 0)) + 2 * sin(caco.age * 1.7);
		caco.wideTo = 1 + 0.018 * sin(caco.age * 3.1); caco.highTo = 1 - 0.018 * sin(caco.age * 3.1);
		caco.litTo = (caco.age % 170) < 8 ? 120 : 200;                                                  // it has one eye, and that must be shut sometimes
		caco.Frames("Spawn");
		caco.Show(mo, (1.6 * abs(lean) + (heavy1 && watched >= 0 ? 1.5 : 0.0), clamp(slide1 + room1, -10.0, 12.0), 1.8 * sin(caco.age * 2.4) + 3 * sin(hop * 12.8)));
	}
}
