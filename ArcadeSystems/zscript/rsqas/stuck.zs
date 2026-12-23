// RSQ_ArcadeSystems -- A CHAIR THAT IS TOO SMALL FOR HIM (owner 2026-12-23 14:27, of the ideas for the guests: "i love all your ideas, maybe not 4 right now").
//
// A mancubus sits in a tub chair by himself at the lounge's west wall, and it does not let him go: he bulges over its arms. He breathes, shifts from one side to the other
// and it creaks; now and then he puts his weight into it, gets a little way up, the chair with him, hangs there and trembles, falls back, and sighs.
//   TAKE HIM BY THE ARM (the grip, left or right of him) and pull: he comes a little, it groans, and then he is out of it like a cork, with the chair still on his behind.
//   He waddles once round, backs up, sits down again: stuck. Without a headset: look at him from close by and hold use.
// The chair is this toy's own, nobody else's seat. While it walks nothing stands in the way there; it is a thing to bump into again when he sits and the player is clear of it.
// He is one of the evening's people when one of his kind has nothing else to do, else somebody new. Where this game has no mancubus, cast.zs says who instead.
class RSQAS_PropTight : RSQAS_Prop { Default { +INTERPOLATEANGLES } }          // MODELDEF.guests

class RSQAS_StuckToy : RSQAS_RollToy
{
	const CHX = 1190.0; const CHY = 306.0; const FACES = 0.0;                    // the chair, and the way it faces: east, into the room
	const SEATZ = 16.8; const ROUND = 30.0;                                      // (lounge.zs CHAIRTOP); how wide a round he walks
	const ARMOUT = 25.0; const ARMFWD = 5.0; const ARMZ = 27.0;                  // where an arm of his is
	const INTO = 6.0; const NEAR1 = 8.0; const BIG = 0.86;                                          // how far before the chair's middle he sits (his belly hides the seat); his size
	const BEHIND = 25.0; const CARRY = 12.0;                                     // the chair on his behind: how far back from him, how high
	const ENOUGH = 46.0;                                                         // so much pulling and he is loose
	enum EIs { IS_SITTING, IS_SHIFTING, IS_STRAINING, IS_HELD, IS_LOOSE, IS_WALKING, IS_BACK }
	bool begun; int whoId; String kindName;
	RSQAS_BarFolk fat; Actor chair, solid1; Vector2 full; double high, seatHigh;
	int what, t, clock1, nextShift, nextStrain, waited, breath;
	int hand, armOf; Vector3 from; double tug, strain; Vector2 pullWay;          // the hand that has him, which arm, where it took it
	Vector2 fwd, lft;                                                            // before him, and to his left
	int sideOf; double walked1; Vector2 leftAt; int creakAt;
	double lift, tilt1, tall, rock, lean1;                                       // this tic's: how far up, how far over, how squashed; the chair's own rocking, plus is back; and sideways

	void Begin()
	{
		begun = true; whoId = -1; kindName = "Fatso";
		let c = RSQAS_Cast.Tonight();
		if (!c) return;
		kindName = c.folk[27].kind;                                              // (27, 28 and 29 are of his kind: cast.zs)
		int first1 = Random[rsqastoy](0, 2);
		for (int k = 0; k < 3 && whoId < 0; k++) { int i = 27 + (first1 + k) % 3; if (c.folk[i].place < 0) { whoId = i; c.folk[i].place = RSQAS_Cast.PLACES; } }      // busy: nobody else asks for him
	}
	override void Lay()
	{
		Super.Lay();
		fat = null; chair = null; solid1 = null;
		if (!Floor0(CHX, CHY) || !Floor0(CHX + 32, CHY - 60) || !Floor0(CHX - 28, CHY + 58)) return;
		if (!begun) Begin();
		fwd = (cos(FACES), sin(FACES)); lft = (-sin(FACES), cos(FACES));
		let p = whoId >= 0 ? RSQAS_Cast.Him(whoId) : null;
		if (p) kindName = p.kind;
		class<Actor> k = kindName;
		high = (k ? GetDefaultByType(k).height : 64) * (p ? p.high : 1.0) * BIG;
		seatHigh = SEATZ - high * 0.32;
		Vector3 at = (CHX + fwd.x * INTO, CHY + fwd.y * INTO, seatHigh);
		if (p) fat = RSQAS_BarFolk.Person(p, at, FACES, RSQAS_BarFolk.ODD_NONE); else fat = RSQAS_BarFolk.Make(kindName, at, FACES);
		if (!fat || !fat.pup || !fat.pup.mo) { fat = null; return; }
		full = fat.pup.mo.scale * BIG;
		chair = Put("RSQAS_PropTight", (CHX, CHY, 0), FACES - 90);
		solid1 = Actor.Spawn("RSQAS_ToyBlock", (CHX, CHY, 0), NO_REPLACE);
		if (solid1) { solid1.A_SetSize(13, 30); all.Push(solid1); }
		laid = true;
		Now1(IS_SITTING); clock1 = 0; hand = -1; tug = strain = 0; breath = Random[rsqastoy](0, 90);
		nextShift = Random[rsqastoy](60, 160); nextStrain = 35 * Random[rsqastoy](7, 14);
	}
	override void Wipe() { if (fat) fat.Wipe(); fat = null; Super.Wipe(); }
	void Now1(int w) { what = w; t = 0; }
	void Holds(State s, int tics) { if (s && fat.pup.Go(s)) { fat.pup.left = 100000; fat.doing = 2; fat.mood = tics; } }
	void Creak(double vol, double pit) { if (chair && clock1 > creakAt) { creakAt = clock1 + 9; chair.A_StartSound("rsqas/stool_creak", CHAN_AUTO, 0, vol, ATTN_NORM, pit + frandom[rsqastoy](-0.05, 0.05)); } }
	void Thud(double vol) { if (chair) { chair.A_StartSound("rsqas/lane_drop", CHAN_AUTO, 0, vol, ATTN_NORM, 0.75); chair.A_StartSound("rsqas/stool_creak", CHAN_AUTO, 0, vol * 0.7, ATTN_NORM, 0.75); } }
	void Sigh()
	{
		let g = fat.pup.mo; let d = GetDefaultByType(fat.pup.kind);
		Sound s = d.ActiveSound;
		if (s == "") s = d.PainSound;
		if (s != "") g.A_StartSound(s, CHAN_VOICE, 0, 0.45, ATTN_NORM, 0.55);
		for (int i = 0; i < 3; i++) g.A_SpawnParticle(0xDCE6F5, SPF_FULLBRIGHT, 40 + i * 6, 2.4 + i * 0.5, 0, cos(fat.look) * 12, sin(fat.look) * 12, fat.tall * 0.62, cos(fat.look) * (0.25 + i * 0.08), sin(fat.look) * (0.25 + i * 0.08), 0.12, 0, 0, 0, 0.45, -1, 0.05);
	}
	Vector3 Arm(int k) { Vector2 a = (CHX, CHY) + fwd * ARMFWD + lft * (k ? -ARMOUT : ARMOUT); return (a.x, a.y, ARMZ); }

	override void Step(RSQAS_ToyHands h)
	{
		if (!laid || !fat || !fat.pup || !fat.pup.mo || !h.mo) return;
		if ((h.mo.pos.xy - (CHX, CHY)).Length() > 620) return;                   // he is not here: it can wait
		clock1++; t++;
		lift = tilt1 = tall = rock = lean1 = 0;
		Vector2 at = (CHX, CHY) + fwd * INTO, chairAt = (CHX, CHY);
		double looks = FACES, z = seatHigh, chairZ = 0;
		bool walks = false;
		double snug = what <= IS_HELD ? 1.0 : 0.0;                               // how deep in the chair
		switch (what)
		{
		case IS_SITTING:
			looks = FACES + 14 * sin(clock1 * 0.7);
			if (clock1 > nextStrain) Now1(IS_STRAINING); else if (clock1 > nextShift) Now1(IS_SHIFTING);
			Taken(h);
			break;
		case IS_SHIFTING:                                                        // one side, and the other
			{
				double u = sin(min(t, 44) * 180.0 / 44);
				tilt1 = 7 * u * sin(t * 16.4); lift = 1.2 * u * abs(sin(t * 16.4)); lean1 = tilt1 * 0.45;
				if (t == 6 || t == 28) Creak(0.3, 0.85);
				if (t > 44) { Now1(IS_SITTING); nextShift = clock1 + Random[rsqastoy](90, 260); }
				Taken(h);
			}
			break;
		case IS_STRAINING: Strains(); if (t < 78 || t > 100) Taken(h); break;
		case IS_HELD: Held(h); break;
		case IS_LOOSE:                                                           // out like a cork
			{
				double u = min(1, t / 14.0);
				lift = 12 * 4 * u * (1 - u) * 0.8; tall = t < 14 ? 0.13 * sin(u * 180) : -0.15 * sin(min(1, (t - 14) / 8.0) * 180); z = seatHigh * (1 - u);
				at = (CHX, CHY) + fwd * (INTO + 14 * u); looks = FACES; chairAt = at - fwd * (INTO + (BEHIND - INTO) * u); chairZ = CARRY * u + lift; rock = -24 * u;
				snug = 1 - u;
				if (t == 1) Holds(RSQAS_Bend.Hands(fat.pup, 0), 20);
				if (t == 14 && fat.pup.mo) { fat.pup.mo.A_StartSound("rsqas/lane_drop", CHAN_AUTO, 0, 0.6, ATTN_NORM, 0.8); Creak(0.5, 1.1); }
				if (t >= 24) { Now1(IS_WALKING); walked1 = 0; waited = 0; }
			}
			break;
		case IS_WALKING:
			{
				// a circle that begins and ends at the chair's place; if the player stands in it he waits a while
				double was = walked1, more = walked1 + 2.1;
				Vector2 q = OnRound(more);
				double off1 = (h.mo.pos.xy - q).Length();
				bool blocked = off1 < 36 && off1 < (h.mo.pos.xy - OnRound(was)).Length() && waited < 105;
				if (blocked) waited++; else walked1 = more;
				at = OnRound(walked1); looks = FACES - sideOf * walked1; z = 0; walks = !blocked;
				double st1 = walked1 * 9.0;
				if (blocked) { tilt1 = 3 * sin(t * 6.0); looks += 10 * sin(t * 4.0); }
				else
				{
					tilt1 = 10 * sin(st1); lift = 2.2 * abs(cos(st1)); tall = -0.05 * abs(sin(st1));
					if (int(was * 9.0 / 180 + 0.5) != int(st1 / 180 + 0.5))      // a foot comes down
					{
						fat.pup.mo.A_StartSound("rsqas/step_carpet", CHAN_AUTO, 0, 0.7, ATTN_NORM, 0.6);
						if (int(st1 / 180 + 0.5) % 2) Creak(0.28, 1.15);
					}
				}
				Vector2 w = (cos(looks), sin(looks));
				chairAt = at - w * BEHIND; chairZ = CARRY + lift * 1.3; rock = -24 + 3 * cos(st1); lean1 = tilt1 * 1.3;
				if (walked1 >= 360) { Now1(IS_BACK); leftAt = at; }
			}
			break;
		case IS_BACK:                                                            // he looks behind him, wriggles, and lets himself fall
			{
				double u = RSQAS_Bend.Ease((t - 22) / 9.0);
				looks = FACES + (t < 20 ? 25 * sin(t * 18.0) : 0);
				at = (CHX, CHY) + fwd * INTO; z = seatHigh * u; chairAt = at - fwd * (BEHIND + (INTO - BEHIND) * u); chairZ = CARRY * (1 - u); rock = -24 * (1 - u);
				tilt1 = t < 22 ? 6 * sin(t * 33.0) : 0; lean1 = tilt1 * 1.2; tall = t < 31 ? 0.05 * u : -0.24 * exp(-(t - 31) / 9.0) * cos((t - 31) * 24.0);
				snug = u;
				if (t == 10) Creak(0.4, 1.0);
				if (t == 31) { Thud(0.9); if (chair) chair.A_StartSound("rsqas/lava_bloop", CHAN_AUTO, 0, 0.5, ATTN_NORM, 0.6); }
				if (t == 60) Sigh();
				if (t > 75) { Now1(IS_SITTING); nextShift = clock1 + 70; nextStrain = clock1 + 35 * Random[rsqastoy](14, 30); }
			}
			break;
		}
		if (what <= IS_HELD)                                                     // the squeeze: he runs over at the sides; and he breathes
		{
			chairAt -= fwd * (20 * sin(-rock));                                  // (it tips on its foot; its seat stays under him)
			tall += -0.07 + 0.016 * sin((clock1 + breath) * 3.4);
			if (solid1 && !solid1.bSolid && max(abs(h.mo.pos.x - CHX), abs(h.mo.pos.y - CHY)) > 34) solid1.bSolid = true;
		}
		// he is a flat picture and always turned to whoever looks: it has to stand on the near side of the seat, or the seat is seen empty before him. From behind the chair hides him
		Vector2 eye = h.mo.pos.xy - (CHX, CHY);
		eye = eye / max(1.0, eye.Length());
		at += (eye * NEAR1 - fwd * INTO) * (snug * RSQAS_Bend.Ease((eye.x * fwd.x + eye.y * fwd.y + 0.7) / 0.8));
		fat.at = (at.x, at.y, z); fat.rise = lift; fat.want = fat.look = looks;
		fat.Step(h.mo, walks);
		RSQAS_Bend.To(fat.pup.mo, full, tilt1, 1 - tall * 1.3, 1 + tall);
		if (chair)
		{
			chair.SetOrigin((chairAt.x, chairAt.y, chairZ + (what <= IS_HELD ? lift : 0.0)), true);
			chair.angle = (what >= IS_LOOSE ? looks : FACES) - 90;
			chair.roll = rock; chair.pitch = Across(h.mo.pos.xy, lean1);
		}
	}
	// a picture leans to the left or the right of whoever looks at it; the chair under it has to go the same way: seen from behind it is the other one
	double Across(Vector2 eye, double much) { Vector2 d = eye - fat.at.xy; double a = fat.look; return (d.x * cos(a) + d.y * sin(a) >= 0 ? 1.0 : -1.0) * much; }
	Vector2 OnRound(double a) { return (CHX, CHY) + fwd * (INTO + 14 + ROUND * sin(a)) + lft * (-sideOf * ROUND * (1 - cos(a))) - fwd * (14 * min(1, a / 360)); }

	// ---- HE TRIES
	void Strains()
	{
		if (t == 4) Holds(RSQAS_Bend.Hands(fat.pup, 0), 74);
		if (t == 10) RSQAS_Bend.Voice(fat.pup.mo, fat.pup.kind, true, 0.35, 0.7);
		if (t == 22 || t == 40 || t == 54 || t == 68) Creak(0.3 + t * 0.006, 0.8 + t * 0.005);
		if (t < 20) { double u = RSQAS_Bend.Ease(t / 18.0); tall = -0.09 * u; rock = -4 * u; }       // he gathers himself
		else if (t < 80)
		{
			double u = RSQAS_Bend.Ease((t - 20) / 34.0), k = min(1, (t - 20) / 30.0);
			lift = 8.5 * u + k * frandom[rsqasfx](-0.35, 0.35); tall = -0.09 + 0.19 * u; rock = -4 - 9 * u;
			tilt1 = k * (4.5 * sin(t * 13.0) + frandom[rsqasfx](-0.6, 0.6)); lean1 = tilt1 * 0.9;
		}
		else if (t < 86) { double u = (t - 80) / 6.0; lift = 8.5 * (1 - u * u); tall = 0.10 * (1 - u); rock = -13 * (1 - u); }
		else tall = -0.20 * exp(-(t - 86) / 8.0) * cos((t - 86) * 26.0);         // down, and it goes through all of him
		if (t == 86) { Thud(0.8); fat.Act(0, 0); }
		if (t == 112) Sigh();
		if (t > 112) tall -= 0.05 * sin(min(1, (t - 112) / 60.0) * 180);
		if (t > 175) { Now1(IS_SITTING); nextStrain = clock1 + 35 * Random[rsqastoy](14, 34); nextShift = clock1 + Random[rsqastoy](80, 200); }
	}

	// ---- HE IS HELPED. A hand could take one of his arms: does it?
	void Taken(RSQAS_ToyHands h)
	{
		if ((h.mo.pos.xy - (CHX, CHY)).Length() > 90) return;
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i]) continue;
			int k = h.Off(i, Arm(0)) <= h.Off(i, Arm(1)) ? 0 : 1;
			double o = h.Off(i, Arm(k));
			if (!h.vr) o = min(o, h.Off(i, (CHX, CHY, 36)));                     // (his middle will do)
			if (o > (h.vr ? 10.0 : 17.0)) continue;
			h.Want(i);
			if (!h.press[i]) continue;
			hand = i; armOf = k; from = h.palm[i]; tug = strain = 0;
			Now1(IS_HELD);
			Holds(RSQAS_Bend.Hands(fat.pup, 0), 35 * 60);
			Pulse(h.mo, i, 0.3, 3); Creak(0.3, 0.9);
			return;
		}
	}
	void LetGo1()
	{
		if (tug > 0.35) Thud(0.4 + tug * 0.4);
		hand = -1; tug = 0; fat.Act(0, 0);
		Now1(IS_SITTING); nextShift = clock1 + 12; nextStrain = max(nextStrain, clock1 + 35 * 6);
	}
	void Held(RSQAS_ToyHands h)
	{
		Vector2 d = h.mo.pos.xy - (CHX, CHY);
		if (hand < 0 || !h.good[hand] || !h.grip[hand] || d.Length() > 100) { LetGo1(); return; }
		h.Want(hand);
		d = d / max(1.0, d.Length());
		double to = 1;                                                           // (use, held: a steady pull)
		if (h.vr)
		{
			Vector3 g = h.palm[hand] - from;
			to = clamp((g.x * d.x + g.y * d.y + max(0, g.z) * 0.6 - 1.5) / 11.0, 0.0, 1.0);
		}
		tug += (to - tug) * 0.25;
		strain = max(0, strain + (tug > 0.3 ? tug : -0.4));
		double near = min(1, strain / ENOUGH), shakes = tug * (0.4 + near);
		// he comes toward the hand, and the chair comes with him
		lift = 7 * tug + 3 * near + shakes * frandom[rsqasfx](-0.4, 0.4); tall = 0.05 * tug + 0.10 * near; rock = -(5 * tug + 9 * near);
		tilt1 = RSQAS_Bend.Toward(lft * (armOf ? -1.0 : 1.0), 8 * tug, fat.at.xy, h.mo.pos.xy) + shakes * 2.5 * sin(t * 23.0); lean1 = tilt1 * 0.8;
		if (h.vr)                                                                // his fingers stay round the arm
		{
			Vector3 a = Arm(armOf);
			h.Hold(hand, "grip", (a.x + d.x * 9 * tug, a.y + d.y * 9 * tug, a.z + lift), true);
		}
		if (tug > 0.3 && t % max(5, 15 - int(near * 9)) == 0) { Creak(0.3 + near * 0.5, 0.8 + near * 0.5); Pulse(h.mo, hand, 0.2 + near * 0.5, 4); }
		if (t % 30 == 12 && tug > 0.3) RSQAS_Bend.Voice(fat.pup.mo, fat.pup.kind, true, 0.35, 0.75 + near * 0.3);
		if (strain < ENOUGH) return;
		Pulse(h.mo, hand, 0.9, 6);
		hand = -1; tug = strain = 0;
		sideOf = d.x * lft.x + d.y * lft.y > 0 ? 1 : -1;                     // round by the side the player is not on
		if (solid1) solid1.bSolid = false;
		if (chair) chair.A_StartSound("rsqas/lava_bloop", CHAN_AUTO, 0, 1.0, ATTN_NORM, 1.7);
		fat.pup.mo.A_StartSound("rsqas/glass_pick", CHAN_AUTO, 0, 0.6, ATTN_NORM, 0.6);
		RSQAS_Bend.Voice(fat.pup.mo, fat.pup.kind, false, 0.7, 1.1);
		Now1(IS_LOOSE);
	}
}
