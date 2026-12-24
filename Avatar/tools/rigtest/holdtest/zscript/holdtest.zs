// TEST ONLY (Avatar/tools/rigtest/holdtest/README.md): asks the avatar's hand-hold service as a machine of the break room would.
class HoldTestMark : Actor
{
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION }
	States { Spawn: TNT1 A -1; Stop; }
}

class HoldTestHandler : EventHandler
{
	Actor mk;
	Service sv; bool looked;
	override void WorldTick()
	{
		let pmo = players[consoleplayer].mo;
		if (pmo == null) return;
		int t = level.maptime;
		int role = CVar.FindCVar('ht_role').GetInt() ? 1 : 0;
		int from = CVar.FindCVar('ht_from').GetInt(), to = CVar.FindCVar('ht_to').GetInt();
		if (!looked)
		{
			looked = true;
			let it = ServiceIterator.Find("RSQ_HandHold");
			sv = it.Next();
		}
		if (t == from - 10 && CVar.FindCVar('ht_mark').GetInt())
		{
			// the controller as it is held now, moved ht_dist units on along the way the player faces (ht_far: 200 units, out of any reach)
			double far = CVar.FindCVar('ht_far').GetInt() ? 200.0 : CVar.FindCVar('ht_dist').GetFloat();
			Vector3 hp = role ? pmo.OffhandPos : pmo.AttackPos;
			mk = Actor.Spawn("HoldTestMark", (hp.x + cos(pmo.angle) * far, hp.y + sin(pmo.angle) * far, hp.z));
			mk.angle = role ? pmo.OffhandAngle : pmo.AttackAngle;
			mk.pitch = role ? pmo.OffhandPitch : pmo.AttackPitch;
			mk.roll = role ? pmo.OffhandRoll : pmo.AttackRoll;
			Console.Printf("HT marker angles %.1f %.1f %.1f, the player faces %.1f", mk.angle, mk.pitch, mk.roll, pmo.angle);
		}
		int r = -9;
		if (t >= from && t < to) r = sv ? sv.GetInt("hold", CVar.FindCVar('ht_pose').GetString(), role, 0, mk) : -1;
		if (t % 10 == 0 || t == from || t == to)
		{
			String s = String.Format("HT %d ask %d ", t, r);
			if (mk) s = s .. String.Format("mark %.1f %.1f %.1f ", mk.pos.x, mk.pos.y, mk.pos.z);
			Vector3 c = role ? pmo.OffhandPos : pmo.AttackPos;
			s = s .. String.Format("ctl %.1f %.1f %.1f ", c.x, c.y, c.z);
			let ti = ThinkerIterator.Create("Actor");
			Actor a;
			int seen = 0;
			while ((a = Actor(ti.Next())) && seen < 4000)
			{
				seen++;
				Name cn = a.GetClassName();
				if (cn == 'RSQAV_HandL' || cn == 'RSQAV_HandR' || cn == 'RSQAV_FArmL' || cn == 'RSQAV_FArmR')
					s = s .. String.Format("%s %.1f %.1f %.1f f%d %s ", cn, a.pos.x, a.pos.y, a.pos.z, a.frame, a.bOnlyVisibleInMirrors ? "mirror" : "seen");
			}
			Console.Printf("%s", s);
		}
	}
}
