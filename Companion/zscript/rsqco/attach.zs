// RSQ Companion: ATTACHMENTS ON HIS GUN (work order A6: "Attachments shown on his gun and counted (quiet, spread, long)").
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// WHICH HE HAS: THE OWNER'S WORD (2026-12-24 02:02, asked which attachments he gets: "Every one you carry"). The same
// rule as his guns: an attachment whose item is in your pockets, he has one of. It goes on the FIRST FREE MOUNT of the
// gun in his hands that it fits, in the order the weapon pack lists its attachments; one that finds no mount on this
// gun is not on it (two sights that both want the top rail: the first listed has it).
//
// EVERYTHING ELSE IS THE WEAPON PACK'S, from its RSQCOGUN lump as Forge2 ships it (guns.zs reads it; Forge2
// docs/COMPANION_GUNS.md, "Attachments", read 2026-12-24):
//   mount  <place> <x> <y> <z> <size> [on <piece>]   in a gun's block: where that place is, and the piece it rides
//   attach <item>, piece <actor>, place <place> <size> <most>   "it goes on a mount of that place whose size is from
//                                                    <size> to <most>"; "put its 0 on the mount"
//   gives  quiet   "0 to 1, how much of the noise it eats (0.85: wake nothing)"
//          long    "cm the muzzle moves ahead"
//          spread, kick, hurt   "times the gun's"
//          more    "rounds more in the magazine"
//          light, laser   "it has one"
// HOW EACH IS COUNTED HERE:
//   spread   his shot's scatter times it (marine.zs Fire). Several multiply.
//   hurt     his shot's damage times it. (No attachment of Vanilla Doom VR 0.99.10 gives it.)
//   kick     how far his gun jumps back and up when it fires, times it (body.zs).
//   more     added to his magazine. (None in that pack gives it either.)
//   long     his muzzle is that many centimetres further out: his flash, his laser and his shots start there. The most of them.
//   quiet    the page gives one point, 0.85 wakes nothing. So: at FIT_SILENT (0.85) or over his shot wakes no monster;
//            under it, it is heard out to FIT_HEARD times what is left (FIT_HEARD IS THIS LANE'S OWN: the page does not say
//            how far a gun is heard). And his gun's own sound is played that much more quietly. The most of them.
//   laser    nothing more: he has a laser on every gun already (His Laser). light: NOT MADE (a dynamic light on him is a
//            cost in every frame; the series' own lighting mod is the place for it).
// WHAT IS SEEN: the attachment's own piece, an actor of the weapon pack, with its 0 on the mount, riding the piece the
// mount is on (a slide going back, a magazine coming out, barrels dropping open, a spinning barrel): body.zs.
// Looked for again every FIT_EVERY tics and when his gun changes. Menu: His Attachments. With no RSQCOGUN lump: nothing.

extend class RSQCO_Marine
{
	const FIT_EVERY = 35;
	const FIT_SILENT = 0.85;        // Forge2's page: "0.85: wake nothing"
	const FIT_HEARD = 2048.0;       // this lane's own: how far an unquietened shot of his is taken to be heard, for the part-quiet case

	int fitTic;
	RSQCO_Gun fitFor;
	Array<RSQCO_GunFit> fitOn;      // what is on the gun in his hands
	Array<int> fitAt;               // ...and which of its mounts each is on
	double fitSpread, fitHurt, fitKick, fitQuiet, fitLong;
	int fitMore, nFitted;
	transient CVar cvFits;

	bool FitsOn()
	{
		if (hand == null || hand.guns == null || leader == null) return false;
		if (cvFits == null) cvFits = CVar.FindCVar("rsqco_fits");
		return cvFits == null || cvFits.GetBool();
	}

	// (a number that was never set counts as 1)
	double FitBy(double x) { return x > 0 ? x : 1.0; }

	// once a tic, before he thinks (marine.zs Tick)
	void FitTick()
	{
		int now = level.maptime;
		RSQCO_Gun g = Gun();
		if (g == fitFor && now < fitTic) return;
		fitFor = g;
		fitTic = now + FIT_EVERY;
		Array<RSQCO_GunFit> was;
		was.Copy(fitOn);
		fitOn.Clear(); fitAt.Clear();
		fitSpread = 1; fitHurt = 1; fitKick = 1; fitQuiet = 0; fitLong = 0; fitMore = 0;
		if (g != null && FitsOn())
		{
			for (int i = 0; i < hand.guns.fits.Size(); i++)
			{
				RSQCO_GunFit f = hand.guns.fits[i];
				class<Inventory> item = f.item;
				if (item == null || leader.CountInv(item) <= 0) continue;                  // you do not carry it
				int spot = -1;
				for (int k = 0; k < g.mounts.Size() && spot < 0; k++)
				{
					RSQCO_GunMount mt = g.mounts[k];
					if (!(mt.place ~== f.place) || mt.size < f.sizeLo || mt.size > f.sizeHi) continue;
					if (fitAt.Find(k) != fitAt.Size()) continue;                            // that mount is taken
					spot = k;
				}
				if (spot < 0) continue;                                                     // nowhere on this gun for it
				fitOn.Push(f); fitAt.Push(spot);
				fitSpread *= FitBy(f.spread); fitHurt *= FitBy(f.hurt); fitKick *= FitBy(f.kick);
				fitQuiet = max(fitQuiet, f.quiet); fitLong = max(fitLong, f.longer); fitMore += f.more;
			}
		}
		bool same = was.Size() == fitOn.Size();
		for (int i = 0; same && i < was.Size(); i++) if (was[i] != fitOn[i]) same = false;
		if (body != null) body.SetFits(fitOn, fitAt, fitLong, fitKick);
		if (!same)
		{
			nFitted++;
			String list = "";
			for (int i = 0; i < fitOn.Size(); i++) list = list .. (i > 0 ? ", " : "") .. fitOn[i].title .. " on " .. g.mounts[fitAt[i]].place;
			Say(String.Format("ATTACHMENTS on his %s: %s (spread x%.2f, kick x%.2f, hurt x%.2f, quiet %.2f, muzzle %.1f cm out, %d more rounds)", g != null ? g.title : "nothing", list == "" ? "none" : list, fitSpread, fitKick, fitHurt, fitQuiet, fitLong, fitMore));
		}
	}

	// his shot is heard: all of it, part of it, or not at all (marine.zs Fire)
	void FitAlert()
	{
		if (fitQuiet >= FIT_SILENT) return;
		if (fitQuiet <= 0) { SoundAlert(leader); return; }
		SoundAlert(leader, false, FIT_HEARD * (1.0 - fitQuiet / FIT_SILENT));
	}
}
