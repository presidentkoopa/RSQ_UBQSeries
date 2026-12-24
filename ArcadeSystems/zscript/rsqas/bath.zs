// RSQ_ArcadeSystems -- THE TWO BATHROOMS (owner 2026-12-24 11:23: "oh fuck we need a bathroom, with a glowing neon wash your hands that the polayer sees on their way out but not on the way
// in"; 11:50: "two monster-neutral bathrooms please, comfortable and clean. maybe a towel attendant"). South of the break room, the way in between the big plant and the snake plant.
//
//   THE STALL DOORS    swing both ways: walk into one, or push it with a hand. It falls shut behind him
//   THE TOILETS        press the button on top: it flushes
//   THE TAPS           run while a hand is under them. The bottle beside each gives soap, and then it foams
//   THE MIRRORS        are real ones (line special 182, the engine's own): the map's, room_bath.py. What is in them is not this mod's business
//   WASH YOUR HANDS    over each room's door, on the inside
//   THE ATTENDANT      a hell knight with a towel over his arm. Wet hands: he holds one out, take it. Whoever has flushed and comes out unwashed is growled at
// The rooms are the map's, in OTEX (tools/arcade/room_bath.py); what stands in them came out of the Forge (tools/arcade/forge/bath.py; owner 14:07: "otex and the fortge").
class RSQAS_BathBasin : RSQAS_Prop {}
class RSQAS_BathToilet : RSQAS_Prop {}
class RSQAS_BathDoor : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_BathFrame : RSQAS_Prop {}
class RSQAS_BathSconce : RSQAS_Prop {}
class RSQAS_BathSconceLit : RSQAS_Prop {}
class RSQAS_BathTowels : RSQAS_Prop {}
class RSQAS_BathTowel : RSQAS_Prop {}
class RSQAS_BathRoll : RSQAS_Prop {}
class RSQAS_BathSeat : RSQAS_Prop {}
class RSQAS_BathSign : RSQAS_Prop {}
class RSQAS_BathSignLit : RSQAS_Prop {}
class RSQAS_BathDoorV : RSQAS_BathDoor {}
class RSQAS_BathToiletV : RSQAS_Prop {}
class RSQAS_BathNeon : RSQAS_Prop { Default { RenderRadius 200; } }                      // the lines of tube, a room's to each color (forge/bath.py neon), and what they throw on the wall
class RSQAS_BathHalo : RSQAS_BathNeon { Default { RenderStyle "Add"; } }
class RSQAS_BathNeonE0 : RSQAS_BathNeon {}
class RSQAS_BathHaloE0 : RSQAS_BathHalo {}
class RSQAS_BathNeonE1 : RSQAS_BathNeon {}
class RSQAS_BathHaloE1 : RSQAS_BathHalo {}
class RSQAS_BathNeonE2 : RSQAS_BathNeon {}
class RSQAS_BathHaloE2 : RSQAS_BathHalo {}
class RSQAS_BathNeonV0 : RSQAS_BathNeon {}
class RSQAS_BathHaloV0 : RSQAS_BathHalo {}
class RSQAS_BathNeonV1 : RSQAS_BathNeon {}
class RSQAS_BathHaloV1 : RSQAS_BathHalo {}
class RSQAS_BathNeonV2 : RSQAS_BathNeon {}
class RSQAS_BathHaloV2 : RSQAS_BathHalo {}
class RSQAS_BathNeonW2 : RSQAS_BathNeon {}
class RSQAS_BathHaloW2 : RSQAS_BathHalo {}
class RSQAS_BathSpot : Actor { Default { Radius 1; Height 1; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOSAVEGAME } States { Spawn: TNT1 A -1; Stop; } }

class RSQAS_BathToy : RSQAS_Toy
{
	const MX = -372.0; const X0 = -308.0; const Y0 = -490.0; const Y1 = -284.0;          // (room_bath.py; the left room is the right one turned round in MX)
	const SINKY = -298.0; const SINKZ = 30.0;                                            // a basin's middle, and the counter it stands on
	const STALL = 53.0; const LEAF = 40.0; const OPENS = 100.0;
	const DOORS = 6; const TAPS = 4;
	Actor door[DOORS], tap[TAPS], button[DOORS], towel;
	double turn[DOORS], spin[DOORS]; bool shutNow[DOORS]; int creak1[DOORS];
	int run[TAPS]; bool runs[TAPS], onSoap[TAPS * 2], onFlush[DOORS * 2]; int flushAt[DOORS];
	int foam, washed; bool wet, dirty, offered, inside;
	RSQAS_BarFolk him; bool begun; int age;

	static double Side(int k, double x) { return k ? 2 * MX - x : x; }                    // k: 0 the right room, 1 the left
	static double SinkX(int t) { return Side(t / 2, t % 2 ? -203.0 : -251.0); }
	static double SoapX(int t) { return SinkX(t) - 17; }                                 // (the basins are not turned round: the bottle is at the same hand in both rooms)

	override void Lay()
	{
		for (int k = 0; k < 2; k++)
		{
			double q = k ? 90 : -90;
			Put("RSQAS_BathSign", (Side(k, -307.7), -332, 95), q); Put("RSQAS_BathSignLit", (Side(k, -307.7), -332, 95), q);
			Put("RSQAS_BathFrame", (Side(k, -224), -282.2, 73), 180);
			Lamp((Side(k, -291), -282.1, 76), 180); Lamp((Side(k, -161), -282.1, 76), 180);
			for (int i = 0; i < 3; i++)
			{
				Put(k ? "RSQAS_BathToiletV" : "RSQAS_BathToilet", (Side(k, X0 + STALL * i + 27), Y0, 0));
				Put("RSQAS_BathRoll", (Side(k, X0 + STALL * i + 52), Y0 + 26, 27), -q);
			}
			Put("RSQAS_BathSeat", (Side(k, -165), -356, 0), -q);
		}
		for (int c = 0; c < 3; c++) for (int k = 0; k < 4; k++)
		{
			class<Actor> n = String.Format("RSQAS_Bath%s%s%d", k & 1 ? "Halo" : "Neon", k > 1 ? "V" : "E", c);
			if (n) Put(n, (Side(k / 2, -227), -387, 0));
		}
		Put("RSQAS_BathNeonW2", (MX, -340, 0)); Put("RSQAS_BathHaloW2", (MX, -340, 0));
		for (int t = 0; t < TAPS; t++) Put("RSQAS_BathBasin", (SinkX(t), SINKY, SINKZ), 180);
		Put("RSQAS_BathTowels", (MX - 30, -389, 31)); Put("RSQAS_BathTowels", (MX + 30, -389, 31));
		Lamp((MX - 36, -421.9, 76), 0); Lamp((MX + 36, -421.9, 76), 0);
		for (int d = 0; d < DOORS; d++)
		{
			int k = d / 3; double x = X0 + STALL * (d % 3);
			door[d] = Put(k ? "RSQAS_BathDoorV" : "RSQAS_BathDoor", (Side(k, x + 7), Y0 + 66, 0), k ? 180 : 0);
			turn[d] = spin[d] = 0; shutNow[d] = true; creak1[d] = 0; flushAt[d] = -999;
			button[d] = Put("RSQAS_BathSpot", (Side(k, x + 27), Y0 + 4.3, 34));
		}
		for (int t = 0; t < TAPS; t++) { tap[t] = Put("RSQAS_BathSpot", (SinkX(t), SINKY + 3.4, 37)); run[t] = 0; runs[t] = false; }
		towel = Put("RSQAS_BathTowel", (MX, -374, 40)); if (towel) towel.bInvisible = true;
		offered = false; inside = false; foam = 0;
		if (!begun) { begun = true; wet = dirty = false; washed = 0; }
		him = RSQAS_BarFolk.Make(RSQAS_Cast.Drawn("HellKnight"), (MX, -409, 0), 90);
		if (him) { him.like = 1; him.Put("RQBRTOWL", 0.52); }
	}
	void Lamp(Vector3 at, double a) { Put("RSQAS_BathSconce", at, a); Put("RSQAS_BathSconceLit", at, a); }
	override void Wipe()
	{
		for (int t = 0; t < TAPS; t++) if (tap[t]) tap[t].A_StopSound(CHAN_BODY);
		if (him) him.Wipe();
		him = null; Super.Wipe();
	}
	// is hand i at this place, and was it not a tic ago (without a headset: use is pressed on it)
	bool Came(RSQAS_ToyHands h, int i, Vector3 at, double near, out bool was)
	{
		if (!h.good[i]) { was = false; return false; }
		if (!h.vr) return h.press[i] && h.Off(i, at) < near + 3;
		bool now = h.Off(i, at) < near, fresh = now && !was;
		was = now;
		return fresh;
	}

	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		age++;
		bool near = mo.pos.y < -150 && mo.pos.x < -100 && mo.pos.x > -680;
		if (!near) { for (int t = 0; t < TAPS; t++) if (runs[t]) Water(t, false); if (towel) towel.bInvisible = true; offered = false; return; }
		bool in1 = mo.pos.y < -270 && (mo.pos.x > -320 || mo.pos.x < -424);
		for (int d = 0; d < DOORS; d++) Swing(d, h);
		if (foam > 0) foam--;
		if (in1) for (int i = 0; i < 2; i++)
		{
			for (int t = 0; t < TAPS; t++)
			{
				bool was = onSoap[t * 2 + i];
				if (Came(h, i, (SoapX(t), SINKY + 5, 38.5), 4.5, was)) { foam = 35 * 6; if (tap[t]) tap[t].A_StartSound("rsqas/lava_bloop", CHAN_AUTO, 0, 0.35, ATTN_NORM, 1.8); }
				onSoap[t * 2 + i] = was;
			}
			for (int d = 0; d < DOORS; d++)
			{
				bool was = onFlush[d * 2 + i];
				if (button[d] && Came(h, i, (button[d].pos.xy, 37), 6.0, was) && age > flushAt[d] + 35 * 5)
				{
					flushAt[d] = age; dirty = true; washed = 0;
					button[d].A_StartSound("rsqas/bath_flush", CHAN_BODY, 0, 0.8, ATTN_NORM, frandom[rsqasfx](0.95, 1.05));
				}
				onFlush[d * 2 + i] = was;
			}
		}
		for (int t = 0; t < TAPS; t++) Sink(t, h, in1);
		Attend(h, in1);
	}

	// ---- A DOOR: its hinge at the left, 0 shut, plus is out into the room. What comes against it, his body or a hand, pushes it to the other side; then it falls shut
	void Swing(int d, RSQAS_ToyHands h)
	{
		if (!door[d]) return;
		int k = d / 3; double hx = Side(k, X0 + STALL * (d % 3) + 7), hy = Y0 + 66;
		bool held = false;
		for (int q = 0; q < 3; q++)
		{
			Vector2 p; double keep;
			if (q == 0) { p = h.mo.pos.xy; keep = 15; }
			else if (h.vr && h.good[q - 1] && h.palm[q - 1].z < 74) { p = h.palm[q - 1].xy; keep = 3.5; }
			else continue;
			Vector2 r = p - (hx, hy); if (k) r.x = -r.x;
			double l = r.Length();
			if (l < 3 || l > LEAF + keep * 0.6) continue;
			double off = l * sin(Actor.DeltaAngle(turn[d], atan2(r.y, r.x)));           // how far it is from the leaf, plus on the side the room is when it is shut
			if (abs(off) >= keep || cos(Actor.DeltaAngle(turn[d], atan2(r.y, r.x))) < 0) continue;
			double push = asin(min(1.0, (keep - abs(off)) / max(l, keep)));
			turn[d] = clamp(turn[d] + (off > 0 ? -1 : 1) * min(push + 1, 14), -OPENS, OPENS);
			spin[d] = 0; held = true;
		}
		if (held)
		{
			if (shutNow[d] && age > creak1[d]) { creak1[d] = age + 50; door[d].A_StartSound("rsqas/stool_creak", CHAN_AUTO, 0, 0.3, ATTN_NORM, 0.8); }
			if (abs(turn[d]) > 6) shutNow[d] = false;
		}
		else if (turn[d] != 0)
		{
			spin[d] = spin[d] * 0.90 - turn[d] * 0.012;
			turn[d] += spin[d];
			if (abs(turn[d]) < 0.6 && abs(spin[d]) < 0.5)
			{
				turn[d] = spin[d] = 0;
				if (!shutNow[d]) { shutNow[d] = true; door[d].A_StartSound("rsqas/lamp_click", CHAN_AUTO, 0, 0.5, ATTN_NORM, 0.7); }
			}
		}
		door[d].angle = k ? 180 - turn[d] : turn[d];
	}

	// ---- A TAP
	void Water(int t, bool on)
	{
		runs[t] = on;
		if (!tap[t]) return;
		if (on) tap[t].A_StartSound("rsqas/bath_tap", CHAN_BODY, CHANF_LOOPING, 0.45); else tap[t].A_StopSound(CHAN_BODY);
	}
	void Sink(int t, RSQAS_ToyHands h, bool in1)
	{
		if (!tap[t]) return;
		Vector3 at = tap[t].pos; bool under = false;
		for (int i = 0; i < 2 && in1; i++)
		{
			if (!h.good[i]) continue;
			if (h.vr) { Vector3 q = h.palm[i] - at; if (abs(q.x) < 7 && abs(q.y) < 7 && q.z < 3 && q.z > -13) under = true; }
			else if (h.press[i] && h.Off(i, at - (0, 0, 4)) < 11) run[t] = 35 * 4;
		}
		if (under) run[t] = max(run[t], 14);
		if (run[t] > 0) run[t]--;
		if ((run[t] > 0) != runs[t]) Water(t, run[t] > 0);
		if (!runs[t]) return;
		for (int n = 0; n < 2; n++) tap[t].A_SpawnParticle(n ? 0xD8F4FF : 0x9FD8EC, SPF_FULLBRIGHT, 8, 1.5, 0, frandom[rsqasfx](-0.25, 0.25), frandom[rsqasfx](-0.25, 0.25), -n * 0.6, 0, 0, -1.1, 0, 0, -0.05, 0.75, 0, 0);
		if (age % 3 == 0) tap[t].A_SpawnParticle(0xE8FAFF, SPF_FULLBRIGHT, 7, 1.0, 0, 0, 0, -10, frandom[rsqasfx](-0.4, 0.4), frandom[rsqasfx](-0.4, 0.4), 0.35, 0, 0, -0.12, 0.6, 0, 0);
		if (!under && h.vr) return;
		wet = true;
		if (foam > 0 && age % 2 == 0) tap[t].A_SpawnParticle(0xFFFFFF, SPF_FULLBRIGHT, 26, frandom[rsqasfx](1.0, 2.6), 0, frandom[rsqasfx](-4, 4), frandom[rsqasfx](-4, 4), -frandom[rsqasfx](3, 8), 0, 0, 0.05, 0, 0, 0.006, 0.8, -1, 0.03);
		if (++washed > 50) dirty = false;
	}

	// ---- THE ATTENDANT
	void Attend(RSQAS_ToyHands h, bool in1)
	{
		if (!him) return;
		let mo = h.mo;
		double far = (mo.pos.xy - him.at.xy).Length();
		if (in1 && !inside) inside = true;
		bool here = !in1 && mo.pos.y < -262 && abs(mo.pos.x - MX) < 50;
		if (here && inside)                                                              // he has just come out
		{
			inside = false;
			if (dirty) { him.Act(3, 26); him.hop = 10; him.Voice(false, 0.6); him.greeted = true; }
			else if (wet) { offered = true; him.Act(2, 20); him.Voice(false, 0.3); him.greeted = true; }
		}
		if (!in1 && mo.pos.y > -200) offered = false;
		if (offered && towel)
		{
			towel.SetOrigin((MX, -374, 40 + 0.8 * sin(age * 4.0)), true);
			for (int i = 0; i < 2; i++)
			{
				if (!h.good[i] || (h.vr ? h.Off(i, towel.pos) > 8 : !h.press[i] || h.Off(i, towel.pos) > 14)) continue;
				offered = false; wet = false;
				towel.A_StartSound("rsqas/leaf_rustle", CHAN_AUTO, 0, 0.9, ATTN_NORM, 0.7);
				him.Act(2, 14);
				break;
			}
		}
		if (towel) towel.bInvisible = !offered;
		if (far < 260 && !in1) him.Face(mo.pos.xy); else him.want = 90 + 10 * sin(age * 0.6);
		him.Struck(h);
		him.Fidget(mo, false);
		him.Step(mo, false);
	}
}
