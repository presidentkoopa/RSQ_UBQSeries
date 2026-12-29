// WHAT THIS MOD DOES WHILE RS ENGINE'S OWN BODY IS WORN (handler.zs EngineBody). That body is posed by the engine at every picture; the pieces here are put away. But its holsters are THIS
// mod's: what is in them, which hand takes what, the lamp, the rules, all of RSQ Tactical Rig. So the rig is hung on that body: it turns with the engine's torso, is measured from where the engine
// has the eyes over it, and the holsters and the guns in them are given to the engine's body to draw on its bones (RSA_HolsterService, by name: QuestZDoom 17.3 has none of it, and asks nothing).
extend class RSQAV_Handler
{
	transient Service ehSv, ehBody;
	transient bool ehLooked;
	transient int ehTic; transient bool ehOk;

	private Service EhService(PlayerPawn pmo)
	{
		if (!EngineBody(pmo)) return null;
		if (!ehLooked)
		{
			ehLooked = true;
			ehSv = ServiceIterator.Find(/*keep*/"RSA_HolsterService").Next();
			ehBody = ServiceIterator.Find(/*keep*/"RSA_RSQAV_BodyService").Next();
		}
		if (!ehSv) return null;
		if (ehTic != level.maptime + 1) { ehTic = level.maptime + 1; ehOk = ehSv.GetInt("ready", "", 0, 0, pmo) != 0; }
		return ehOk ? ehSv : null;
	}
	// the engine's torso: its way (999: no such body), and the point the rig's places are measured from
	double EngineYaw(PlayerPawn pmo)
	{
		let sv = EhService(pmo);
		double y = sv ? sv.GetDouble("yaw", "", 0, 0, pmo) : 1e9;
		return y < 1e8 ? y : 999;
	}
	bool, Vector3 EngineOrigin(PlayerPawn pmo)
	{
		let sv = EhService(pmo);
		if (!sv) return false, (0, 0, 0);
		Vector3 o = (sv.GetDouble("origin.x", "", 0, 0, pmo), sv.GetDouble("origin.y", "", 0, 0, pmo), sv.GetDouble("origin.z", "", 0, 0, pmo));
		return o.x < 1e8, o;
	}
	bool EngineHolstersOn(PlayerPawn pmo)
	{
		if (!B(cvHolsters, true) || pmo.health <= 0 || !EhService(pmo)) return false;
		let rig = RSQTR_Rig.Get();
		return rig && !rig.Seated();
	}
	bool, Vector3 EngineGrip(PlayerPawn pmo, int m)
	{
		let sv = EhService(pmo);
		Array<String> v;
		if (sv) sv.GetString("grip", "", m, 0, pmo).Split(v, " ", TOK_SKIPEMPTY);
		if (v.Size() != 3) return false, (0, 0, 0);
		return true, (v[0].ToDouble(), v[1].ToDouble(), v[2].ToDouble());
	}
	Vector3 EngineLookShift(PlayerPawn pmo)
	{
		let sv = EhService(pmo);
		double b = sv ? sv.GetDouble("lookback", "", 0, 0, pmo) : 0, y = b > 0 && b < 1e8 ? EngineYaw(pmo) : 999;
		return y < 900 ? (-cos(y) * b, -sin(y) * b, 0) : (0, 0, 0);
	}
	// recentred by the rig's key: the engine's torso turns with it
	void EngineRecenter(PlayerPawn pmo)
	{
		if (!EhService(pmo)) return;
		let t = ServiceIterator.Find(/*keep*/"VRTorsoService").Next();
		if (t) t.GetInt("recenter", "", pmo.PlayerNumber());
	}

	// the same as Holsters (handler.zs), with the engine's body to draw them. A gun is placed in its holster's own frame: x out of the body, z up, centimetres
	private void EngineHolsters(PlayerInfo p, PlayerPawn pmo)
	{
		let sv = EhService(pmo);
		let rig = RSQTR_Rig.Get();
		if (!sv || !rig) return;
		for (int h = 0; h < 2 && ehBody; h++)
		{
			int at = rig.HoverRegion(h);
			// at any place on the rig, holster, pouch or pocket, the gun in this hand may touch the body: everywhere else it stops at it
			if (at >= 0) ehBody.GetInt("through", "", h, pmo.PlayerNumber() + 1);
			if (at >= 0 && RSQTR_Rig.IsGunRegion(at) && rig.WornIcon(at)) ehBody.GetInt("spread", "", h, pmo.PlayerNumber() + 1);
		}
		bool on = EngineHolstersOn(pmo) && rig.WornReady(p), blue = B(cvArmor, true) && RSQAV_Own.Armored(pmo);
		double upm = max(1.0, F(cvVu, 34.0));
		for (int m = 0; m < 5; m++)
		{
			int r = on ? rig.WornRegion(pmo, m) : -1;
			if (r < 0) { gunPrev[m] = false; continue; }
			// an empty holster on the chest is not there until a hand comes to it
			if (m >= 2 && m < 4 && !rig.WornIcon(r) && !rig.HandIsAt(r)) { gunPrev[m] = false; continue; }
			bool big = m < 4 && rig.WornBig(r), plate = big || (m >= 2 && m < 4 && !rig.WornIcon(r));
			sv.GetInt("show", "", m, (plate ? 1 : 0) + (rig.HandIsAt(r) || (m == 4 && rig.HandIsAt(9 - r)) ? 2 : 0) + (blue ? 4 : 0), pmo);
			double pile = 0;
			for (int k = 0; k < (m == 4 ? 2 : 1); k++)
			{
				int rr = m == 4 ? 4 + k : r;
				let ic = rig.WornIcon(rr);
				if (!ic) continue;
				double metres, half;
				[metres, half] = rig.WornSize(rr, m == 4 ? 2 : m >= 2 ? 1 : 0);
				Vector3 at, f, u;
				if (m == 4)
				{
					// across the back: the butt over its own shoulder, the muzzle at the other hip, the second gun over the first. (Seen from behind, his left is this frame's -y)
					double sg = -rig.WornSide(pmo, rr);
					f = (0, -sg * 0.4226, -0.9063); u = (0, -sg * 0.9063, 0.4226);
					at = RSQAV_EngineMounts.Lock(m) + RSQAV_EngineMounts.Away(m) * (pile + half * 100.0) + (0, sg * 2.0, 28.0 - metres * 45.3);
					pile += half * 200.0;
				}
				else
				{
					f = RSQAV_EngineMounts.F(m); u = RSQAV_EngineMounts.U(m);
					at = big ? RSQAV_EngineMounts.Lock(m) + RSQAV_EngineMounts.Away(m) * (half * 100.0) : RSQAV_EngineMounts.Mid(m);
				}
				double ga, gp, gr; int gi = m + k;
				[ga, gp, gr] = RSQAV_M.AxesToEuler(f, u cross f, false, 0, 0, 0);
				rig.WornHang(rr, sv, m, at, metres, ga, gp, gr, 100.0 / upm, pmo);
			}
		}
	}
}
