// RSQ_ArcadeSystems -- THEY TALK (owner 2026-12-23 12:06: "low chatter amoungst the guests"). No recorded word: it is what the monsters of the loaded game say anyway (each kind's
// own sounds for being about, and for seeing somebody, asked of its class), slowed down until it is talk, very quiet, from the mouth of whoever sits there.
//
// Somebody says two to five things, one over the end of the other, and somebody near him answers. Everyone has a pitch of his own and keeps it. When two fight in the ring there
// is more of it and it is louder. When the player makes a noise (a shot, a broken glass) it stops for a second, and comes back a voice at a time.
// Six voices at once at the very most. It goes under the radio with the room's other sounds (ambience.zs), and off with them: rsqas_ambience.
class RSQAS_ChatterToy : RSQAS_Toy
{
	const MOUTHS = 6; const HEARD = 430.0; const QUIET = 40; const LOW = 0.115;
	Actor mouth[MOUTHS]; int turn1;
	Array<RSQAS_BarFolk> who;
	RSQAS_BarFolk talks; int left, nextAt, stillTill, eased;
	RSQAS_BarToy bar; RSQAS_AmbienceToy amb;

	override void Lay()
	{
		for (int i = 0; i < MOUTHS; i++) mouth[i] = Put("RSQAS_AmbSpot", (620, 140, 48));
		who.Clear(); talks = null; left = 0; nextAt = level.maptime + 70; stillTill = 0; eased = 0; bar = null; amb = null;
	}
	void Look(Vector2 me)                       // who is near enough to be heard, and awake
	{
		who.Clear();
		for (int i = 0; i < room.toys.Size(); i++)
		{
			let b = RSQAS_BarToy(room.toys[i]); let l = RSQAS_LoungeToy(room.toys[i]); let o = RSQAS_OrderToy(room.toys[i]);
			if (b) { bar = b; for (int r = 0; r < RSQAS_BarToy.NPAL; r++) Ask(b.pal[r], me); Ask(b.keep, me); }
			else if (l) for (int r = 0; r < RSQAS_LoungeToy.FOLK; r++) Ask(l.pal[r], me);
			else if (o) for (int r = 0; r < o.guest.Size(); r++) Ask(o.guest[r], me);
			else if (!amb) amb = RSQAS_AmbienceToy(room.toys[i]);
		}
	}
	void Ask(RSQAS_BarFolk f, Vector2 me) { if (f && f.pup && f.pup.mo && !f.nap && f.doing != 4 && (f.at.xy - me).Length() < HEARD) who.Push(f); }
	void Say1(RSQAS_BarFolk f, double loud1)
	{
		let m = mouth[turn1]; turn1 = (turn1 + 1) % MOUTHS;
		if (!m || !f || !f.pup) return;
		let d = GetDefaultByType(f.pup.kind);
		Sound s = d.ActiveSound;
		if (s == "" || Random[rsqasamb](0, 3) == 0) s = d.SeeSound;
		if (s == "") s = d.ActiveSound;
		if (s == "") return;
		m.SetOrigin(f.at + (0, 0, f.tall * 0.8), false);
		double own = 0.54 + 0.02 * ((f.id * 7 + 60) % 11);                                              // 0.54 to 0.74: his voice
		m.A_StartSound(s, CHAN_BODY, CHANF_TRANSIENT, loud1 * frandom[rsqasamb](0.65, 1.0), 1.6, own * frandom[rsqasamb](0.94, 1.07));
	}
	override void Step(RSQAS_ToyHands h)
	{
		int now = level.maptime;
		if (now % 35 == 5) Look(h.mo.pos.xy);
		int live = bar ? bar.wasLive : 0;
		if ((h.mo.player.cmd.buttons & BT_ATTACK) || (bar && live != 3 && now - bar.loudAt < 2))      // everybody looks up
		{
			if (now >= stillTill) for (int i = 0; i < MOUTHS; i++) if (mouth[i]) mouth[i].A_StopSound(CHAN_BODY);
			stillTill = now + QUIET; eased = 0; left = 0;
		}
		if (now < stillTill || now < nextAt || !who.Size() || !RSQAS_AmbienceToy.Wanted()) return;
		eased = min(eased + 1, 8);
		if (left <= 0 || !talks)
		{
			int n = Random[rsqasamb](0, who.Size() - 1);
			if (talks) for (int k = 0; k < 3 && who.Size() > 1; k++)                                   // the answer comes from by him, if anybody is there
			{
				int o = Random[rsqasamb](0, who.Size() - 1);
				if (who[o] != talks && (who[o].at - talks.at).Length() < 90) { n = o; break; }
			}
			talks = who[n]; left = Random[rsqasamb](2, 5);
		}
		left--;
		double v = LOW * (live == 2 ? 1.55 : 1.0) * (0.55 + 0.45 * (amb ? amb.duck : 1.0)) * (0.4 + 0.6 * eased / 8.0);
		Say1(talks, v);
		int crowd = clamp(who.Size(), 1, 10);
		nextAt = now + (left > 0 ? Random[rsqasamb](7, 16) : Random[rsqasamb](10, 90 - crowd * 7)) * (live == 2 ? 2 : 3) / 3;
	}
}
