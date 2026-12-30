// GEAR ON THE BODY (2026-12-28, the owner: "weaponsets should take advantage of the avatar when possible, maybe as a toggle option"; RS_Forge2 docs/GEAR_PLAN.md).
// What is worn, and when, is in the GEARWORN lists (gear_list.zs); where a place is on each body, in gear_data.zs. What sits on the trunk goes with the torso piece, in the same tic, as the holsters do.
// What sits on a forearm goes with the forearm: as an actor when that is one, and as a layer when the body's pieces carry the arm as layers (armlayer.zs), so the two never part when you swing.
// RS Engine's own bodies wear the same gear by themselves; this one is not worn there then (handler.zs EngineBody).
extend class RSQAV_Handler
{
	transient Array<RSQAV_GearItem> gearList;
	transient bool gearRead;
	transient int gearBody;
	transient CVar cvGear;

	void GearOff()
	{
		for (int i = 0; i < gearList.Size(); i++) if (gearList[i]) gearList[i].Off();
		for (int h = 0; h < 2; h++)
		{
			if (armNow[h]) armNow[h].gear = false;
			RSQAV_ArmNow.Layer(players[consoleplayer], RSQAV_ArmNow.GEAR_LAYER + h, null, 'RQAV', 0);
		}
	}

	private void WearGear(PlayerInfo p, PlayerPawn pmo, Vector3 neck, double by, double s, double ps, bool wantTorso, bool wantArms, bool rightMain)
	{
		if (!gearRead || gearBody != body)
		{
			GearOff(); gearList.Clear();
			gearRead = true; gearBody = body;
			RSQAV_GearItem.Read(gearList, RSQAV_GearSeats.Body(body));
		}
		if (gearList.Size() == 0) return;
		if (!cvGear) cvGear = CVar.FindCVar('rsqav_gear');
		bool on = !cvGear || cvGear.GetBool();
		bool laid[2]; laid[0] = false; laid[1] = false;
		for (int i = 0; i < gearList.Size(); i++)
		{
			let g = gearList[i];
			int c; Vector3 at, o, u;
			[c, at, o, u] = RSQAV_GearSeats.Seat(body, g.place);
			if (!on || c < 0 || (c == 0 ? !wantTorso : !wantArms || arm[c - 1] == null) || !RSQAV_GearItem.Wins(gearList, i, pmo)) { g.Off(); continue; }
			Vector3 root = neck; double a = by, pt = geLp, rl = geLr, lk = 1.0;
			if (c > 0)
			{
				let fore = parts[c == 1 ? P_FARM_R : P_FARM_L];
				if (!fore) { g.Off(); continue; }
				root = arm[c - 1].mid; a = arm[c - 1].lower.angle; pt = arm[c - 1].lower.pitch; rl = arm[c - 1].lower.roll;
				if (fore.Scale.x > 0) lk = fore.Scale.y / fore.Scale.x;      // a forearm drawn longer than it was made: the gear moves along with it and keeps its shape
			}
			Vector3 ax = RSQAV_M.AxX(a, pt), ay = RSQAV_M.AxY(a, pt, rl), az = RSQAV_M.AxZ(a, pt, rl);
			at.z *= lk;
			Vector3 x = ax * o.x + ay * o.y + az * o.z, z = ax * u.x + ay * u.y + az * u.z, v = root + (ax * at.x + ay * at.y + az * at.z) * s;
			bool made = !g.worn;
			if (made)
			{
				g.worn = Actor.Spawn(g.cls, (v.x, v.y, v.z / ps));
				if (!g.worn) continue;
				g.had = false;
			}
			double ga, gp, gr;
			[ga, gp, gr] = RSQAV_M.AxesToEuler(x, z cross x, g.had, g.pa, g.pp, g.pr);
			g.pa = ga; g.pp = gp; g.pr = gr; g.had = true;
			double k = s * RSQAV_GearSeats.Cm(body) / 8.0;                    // (gear is modelled with 8 units a centimetre)
			g.worn.Scale = (k, k);
			g.worn.angle = ga; g.worn.pitch = gp; g.worn.roll = gr;
			Vector3 mp = (v.x, v.y, v.z / ps);
			RSQTR_Carry.Put(g.worn, mp, !made && (mp - g.worn.pos).Length() < 96.0);

			// the forearm is drawn with the hand, carried by the pieces: so is this. The actor stays for mirrors, where no held model is drawn
			int role = c > 0 && (c == 1) != rightMain ? 1 : 0;
			let n = c > 0 ? armNow[role] : null;
			State held = n && n.on && n.hand == 0 && rightMain && !laid[role] ? g.worn.FindState("Held") : null;
			// a cannon beside your own head stood in the corner of the eye: what sits on a shoulder is for mirrors
			g.worn.bOnlyVisibleInMirrors = held != null || g.place == 'shoulder_right' || g.place == 'shoulder_left';
			if (held)
			{
				laid[role] = true;
				n.seatAt = at; n.seatOut = o; n.seatUp = u; n.seatSize = s;
				RSQAV_ArmNow.Layer(p, RSQAV_ArmNow.GEAR_LAYER + role, g.worn, 'RQAV', held.frame);
				let lp = p.FindPSprite(RSQAV_ArmNow.GEAR_LAYER + role);
				if (lp) lp.Sprite = held.sprite;
			}
		}
		for (int h = 0; h < 2; h++)
		{
			if (armNow[h]) armNow[h].gear = laid[h];
			if (!laid[h]) RSQAV_ArmNow.Layer(p, RSQAV_ArmNow.GEAR_LAYER + h, null, 'RQAV', 0);
		}
	}
}
