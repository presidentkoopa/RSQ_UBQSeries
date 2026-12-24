// RSQ_ArcadeSystems -- THE ASHTRAYS (owner 2026-12-23 12:06: "ashtrays here and there with some cigarettes smouldering in them (our player avatar has cigarettes) ...
// classy, smoky"). Seven of amber glass (tools/arcade/forge/dressing.py), in each the Avatar's own cigarette, its coal alight, a thread of smoke going up from it.
//
// Take hold of the cigarette and it is his. At his mouth the coal comes up; away from it again, and he blows the smoke out. That is all it does. Back over its ashtray it
// lies down in it; let go anywhere else it falls, goes out, and after a while another lies in the glass. Without a headset: USE takes it, it goes to his mouth by itself.
// The smoke is two pictures of sixteen frames (tools/arcade/dressing_art.py), and only within FAR of him.
class RSQAS_PropAshtray : RSQAS_Prop {}
class RSQAS_PropCig : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_SmokeCurl : RSQAS_ToyPic { Default { RenderStyle "Add"; Alpha 0; } }
class RSQAS_SmokeCoal : RSQAS_ToyPic { Default { +FORCEXYBILLBOARD RenderStyle "Add"; Alpha 0.8; } }

class RSQAS_SmokeToy : RSQAS_Toy
{
	const TRAYS = 7; const FAR = 230.0; const HALFLONG = 1.45;          // (the cigarette is 2.9 from end to end)
	const T_BAR1 = 0; const T_GAME = 4;
	const FRAMES = 16; const EACH = 4;
	enum ECig { C_RESTS, C_HELD, C_FALLS, C_LIES }
	static const double TX[] = { 544.0, 655.5, 906.5, -222.0, 1084.0, 1448.0, 738.0 };          // (the second one on the bar: 8 west of the plan's 664, where one of the regulars has his glass)
	static const double TY[] = { 160.0, 160.0,  50.5, -200.0,  160.0,  250.0, 392.0 };
	static const double TZ[] = { 31.02, 31.02, 25.02, 14.07, 24.03, 14.07, 14.07 };
	static const double TA[] = { 200.0, 290.0, 110.0, 20.0, 290.0, 200.0, 110.0 };                // which of its four rests the cigarette lies in

	Actor tray[TRAYS], cig[TRAYS], coal[TRAYS], curl[TRAYS * 2];
	Vector3 foot[TRAYS], at[TRAYS], going[TRAYS];
	double yaw[TRAYS], dip[TRAYS], heat[TRAYS];
	int how[TRAYS], since[TRAYS], hand[TRAYS], drag[TRAYS];
	int breath; TextureID film[FRAMES], puffPic;

	static String Art(String n) { return String.Format("graphics/rsqas/dress/%s.png", n); }
	// the thirteen's bartender leaves the place by the first stool to whoever sits there with a little friend or a car: then it stands by the free one
	double FirstX()
	{
		for (int i = 0; i < room.toys.Size(); i++)
		{
			let b = RSQAS_BarToy(room.toys[i]);
			if (!b) continue;
			for (int r = 0; r < RSQAS_BarToy.NPAL; r++)
				if (b.palSeat[r] >= 0 && b.palSeat[r] < 2 && (b.palOdd[r] == RSQAS_BarFolk.ODD_FEED || b.palOdd[r] == RSQAS_BarFolk.ODD_CAR || b.palOdd[r] == RSQAS_BarFolk.ODD_SLIDE)) return 584.5;
		}
		return TX[T_BAR1];
	}
	override void Lay()
	{
		for (int k = 0; k < FRAMES; k++) film[k] = TexMan.CheckForTexture(Art(String.Format("RQDRSM%02d", k)), TexMan.Type_Any);
		puffPic = TexMan.CheckForTexture(Art("RQDRPUFF"), TexMan.Type_Any);
		breath = 0;
		for (int n = 0; n < TRAYS; n++)
		{
			tray[n] = cig[n] = coal[n] = curl[n * 2] = curl[n * 2 + 1] = null;
			Vector3 p = (n == T_BAR1 ? FirstX() : TX[n], TY[n], TZ[n]);
			if (n == T_GAME)                    // on the table game's own top, wherever that stands: beside its screen
			{
				for (int i = 0; i < room.toys.Size(); i++) { let l = RSQAS_LoungeToy(room.toys[i]); if (l && l.thing[RSQAS_LoungeToy.T_GAME]) { Vector3 g = l.thing[RSQAS_LoungeToy.T_GAME].pos; p = (g.x + 16, g.y + 6, TZ[n]); } }
			}
			if (!level.IsPointInLevel(p + (0, 0, 1))) continue;                                        // (a map without that room)
			foot[n] = p;
			tray[n] = Put("RSQAS_PropAshtray", p, TA[n] - 20);                                         // (its rests are at 20, 110, 200, 290)
			cig[n] = Put("RSQAS_PropCig", p);
			coal[n] = Pic(Art("RQDRCOAL"), p, 0.026);
			for (int k = 0; k < 2; k++) { let c = Actor.Spawn("RSQAS_SmokeCurl", p, NO_REPLACE); if (c) { c.picnum = film[k * 7]; c.bXFlip = k; c.scale = k ? (0.15, 0.115) : (0.11, 0.095); all.Push(c); curl[n * 2 + k] = c; } }
			let q = coal[n];
			if (q) { coal[n] = Actor.Spawn("RSQAS_SmokeCoal", p, NO_REPLACE); if (coal[n]) { coal[n].picnum = q.picnum; coal[n].scale = q.scale; all.Push(coal[n]); } q.bInvisible = true; }
			Rest(n);
		}
	}
	void Rest(int n)                            // in its rest: over the rim, the coal inside
	{
		how[n] = C_RESTS; since[n] = 0; hand[n] = -1; drag[n] = 0; heat[n] = 0; going[n] = (0, 0, 0);
		yaw[n] = TA[n] + 180; dip[n] = 13;
		at[n] = foot[n] + (cos(TA[n]) * 2.3, sin(TA[n]) * 2.3, 1.14);
		Show(n, true);
	}
	Vector3 Tip(int n) { return at[n] + (cos(yaw[n]) * cos(dip[n]), sin(yaw[n]) * cos(dip[n]), -sin(dip[n]) / level.pixelstretch) * HALFLONG; }
	void Show(int n, bool near1)
	{
		if (!cig[n]) return;
		cig[n].SetOrigin(at[n], how[n] != C_RESTS); cig[n].angle = yaw[n]; cig[n].pitch = dip[n];
		bool lit = how[n] != C_LIES || since[n] < 140;
		Vector3 t = Tip(n);
		if (coal[n])
		{
			coal[n].bInvisible = !lit || !near1;
			coal[n].alpha = clamp(0.62 + 0.14 * sin(level.maptime * 2.7 + n * 70) + heat[n] * 0.4 - (how[n] == C_LIES ? since[n] / 140.0 : 0.0), 0.0, 1.0);
			double s = 0.026 * (1 + 0.6 * heat[n]);
			coal[n].scale = (s, s); coal[n].SetOrigin(t, how[n] != C_RESTS);
		}
		for (int k = 0; k < 2; k++)
		{
			let c = curl[n * 2 + k];
			if (!c) continue;
			c.bInvisible = !lit || !near1 || how[n] == C_FALLS;
			if (c.bInvisible) continue;
			int f = (level.maptime / (EACH + k) + n * 5 + k * 7) % FRAMES;
			if (film[f].IsValid()) c.picnum = film[f];
			double away = players[consoleplayer].mo ? (players[consoleplayer].mo.pos.xy - at[n].xy).Length() : 0.0;
			c.alpha = (k ? 0.20 : 0.34) * clamp((FAR - away) / 60.0, 0.0, 1.0) * (how[n] == C_HELD ? 0.6 : 1.0) * (how[n] == C_LIES ? max(0.0, 1 - since[n] / 140.0) : 1.0);
			c.SetOrigin(t, how[n] != C_RESTS);
		}
	}
	double Eye(PlayerPawn mo)                   // his real head's height, when there is one (bar.zs)
	{
		if (mo.HmdPosition.y <= 0.3) return mo.player.viewz;
		double v = vr_vunits_per_meter;
		return mo.floorz + (mo.HmdPosition.y + vr_height_adjust) * (v > 0 ? v : 34.0) / level.pixelstretch;
	}
	bool Busy(int i)                            // that hand has a glass
	{
		for (int k = 0; k < room.toys.Size(); k++) { let b = RSQAS_BarToy(room.toys[k]); if (b) return b.grab[i] >= 0; }
		return false;
	}
	void Held(RSQAS_ToyHands h, int n)
	{
		int i = hand[n]; let mo = h.mo;
		if (!h.good[i]) { Rest(n); return; }
		since[n]++;
		double a = h.ang[i], p = h.pit[i], tip1 = 0;
		Vector3 q = h.palm[i];
		if (!h.vr)
		{
			double e = mo.player.viewz;
			tip1 = clamp((since[n] - 12) / 12.0, 0.0, 1.0) * (since[n] < 60 ? 1.0 : clamp(1 - (since[n] - 60) / 10.0, 0.0, 1.0));
			p = 0; q = (mo.pos.xy, e) + (cos(a) * (19 - 9 * tip1), sin(a) * (19 - 9 * tip1), -8 + 4.5 * tip1);
		}
		Vector3 w = (cos(a) * cos(p), sin(a) * cos(p), -sin(p));
		at[n] = q + (w.x, w.y, w.z / level.pixelstretch) * 0.8;
		yaw[n] = a; dip[n] = p;
		double z0 = mo.player.viewz, z1 = Eye(mo);
		bool mouth = h.vr ? (q.xy - mo.pos.xy).Length() < 16 && q.z > min(z0, z1) - 12 && q.z < max(z0, z1) + 4 : tip1 >= 1;
		if (mouth) { drag[n]++; heat[n] = min(1.0, heat[n] + 0.07); }
		else
		{
			if (drag[n] > 7) breath = clamp(drag[n] / 2, 8, 22);                                       // and out with it
			drag[n] = 0; heat[n] = max(0.0, heat[n] - 0.03);
		}
		if (h.grip[i]) { h.Want(i); h.Hold(i, "grip", q, true); return; }
		if (drag[n] > 7) breath = clamp(drag[n] / 2, 8, 22);
		if (!h.vr || (at[n] - foot[n]).Length() < 8) { Rest(n); return; }                            // back in its glass
		how[n] = C_FALLS; since[n] = 0; hand[n] = -1; heat[n] = 0; drag[n] = 0; going[n] = h.going[i] + mo.vel;
	}
	void Falls(int n)
	{
		Vector3 v = going[n]; v.z -= 0.75; v.x *= 0.97; v.y *= 0.97; going[n] = v;
		Vector3 q = at[n] + v;
		if (!level.IsPointInLevel((q.xy, at[n].z))) { q = (at[n].xy, q.z); going[n] = (0, 0, v.z); }
		double low = level.PointInSector(q.xy).floorplane.ZatPoint(q.xy) + 0.15;
		dip[n] += 23; yaw[n] += 5;
		if (q.z <= low || ++since[n] > 200) { q.z = low; dip[n] = 0; how[n] = C_LIES; since[n] = 0; }
		at[n] = q;
	}
	void Exhale(PlayerPawn mo)
	{
		if (breath <= 0) return;
		breath--;
		double a = mo.angle, z = Eye(mo) - 4 - mo.pos.z;
		if (puffPic.IsValid()) mo.A_SpawnParticleEx(0xFFFFFF, puffPic, STYLE_Translucent, 0, Random[rsqasfx](45, 75), 2.5, 0, cos(a) * 7, sin(a) * 7, z, cos(a) * 0.9 + frandom[rsqasfx](-0.12, 0.12) + mo.vel.x, sin(a) * 0.9 + frandom[rsqasfx](-0.12, 0.12) + mo.vel.y, frandom[rsqasfx](-0.02, 0.12), -cos(a) * 0.012, -sin(a) * 0.012, 0.002, 0.20, -1, 0.28, frandom[rsqasfx](0, 360), frandom[rsqasfx](-1.5, 1.5));
	}
	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		Exhale(mo);
		for (int n = 0; n < TRAYS; n++)
		{
			if (!cig[n]) continue;
			double away = (mo.pos.xy - at[n].xy).Length();
			bool near1 = away < FAR;
			if (how[n] == C_HELD) Held(h, n);
			else if (how[n] == C_FALLS) Falls(n);
			else if (how[n] == C_LIES) { if (++since[n] > 35 * 20) Rest(n); }
			else if (away < 90) for (int i = 0; i < 2; i++)
			{
				if (!h.good[i] || Busy(i) || h.Off(i, at[n]) > (h.vr ? 4.2 : 2.6)) continue;
				h.Want(i);
				if (!h.press[i]) continue;
				bool other = false;
				for (int k = 0; k < TRAYS; k++) if (how[k] == C_HELD && hand[k] == i) other = true;
				if (other) continue;
				how[n] = C_HELD; hand[n] = i; since[n] = 0; drag[n] = 0;
				break;
			}
			if (near1 || how[n] != C_RESTS) Show(n, near1);
			else if (coal[n] && !coal[n].bInvisible) { coal[n].bInvisible = true; for (int k = 0; k < 2; k++) if (curl[n * 2 + k]) curl[n * 2 + k].bInvisible = true; }
		}
	}
}
