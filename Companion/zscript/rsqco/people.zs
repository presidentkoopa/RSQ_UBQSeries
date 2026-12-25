// RSQ Companion: WHO HE IS (work order B3: personalities as numbers). Run on the rig: notes/TO_TEST.md.
//
// Quake III Arena's bots are one brain and a small file of numbers each (notes/FURTHEST.md 2): how fast they react, how well they aim, how far
// they keep, how bold they are. This is that, for him. One choice in his options, His Character (rsqco_person):
//   0 HIMSELF    the marine he has been. Every number below is 1 or 0: nothing changes
//   1 ROOKIE     slow to react, his aim wanders, hangs back, backs off a lot, calls a retreat early
//   2 VETERAN    quick, steady, keeps the right distance, throws less and better
//   3 MANIAC     goes right in, fists and hook first, never backs off, calls nothing off
//   4 GUARDIAN   stays close to you and takes what is nearest to YOU
// HOW: tune.zs reads his settings once a second and PeTune then turns some of them; Leash, Nearer and BackOdds (trust.zs) and his aim ask here.
// He says nothing and is dressed the same: you tell by how he fights. In a 1 v 1 or a hunt he is himself (that has its own skill).
// EVERY NUMBER HERE IS THIS LANE'S OWN.
extend class RSQCO_Marine
{
	enum EPerson { PE_HIM, PE_ROOKIE, PE_VETERAN, PE_MANIAC, PE_GUARDIAN, PE_COUNT }
	int person;
	transient CVar cvPerson;

	private double PeOf(double rookie, double veteran, double maniac, double guardian)
	{
		if (duelOn || against) return 1.0;
		return person == PE_ROOKIE ? rookie : person == PE_VETERAN ? veteran : person == PE_MANIAC ? maniac : person == PE_GUARDIAN ? guardian : 1.0;
	}
	double PeLeash() { return PeOf(0.8, 1.15, 1.6, 0.55); }      // how far from you he fights
	double PeNear() { return PeOf(1.3, 1.0, 0.45, 1.0); }        // his distance from what he fights
	double PeBack() { return PeOf(2.2, 1.0, 0.0, 0.7); }         // how often he backs off
	// degrees his gun is off just now: it wanders, slowly, and the two waves never quite meet
	double PeMiss()
	{
		if (person != PE_ROOKIE || duelOn) return 0;
		return (sin(level.maptime * 5.3 + born) + sin(level.maptime * 8.9)) * 1.6;
	}
	// (brain.zs BnWorth) what is on YOU comes first, for the guardian; what is nearest HIM, for the maniac
	double PeWorth(Actor mo)
	{
		if (person == PE_GUARDIAN) return 45.0 * clamp((512.0 - mo.Distance2D(leader)) / 384.0, 0.0, 1.0);
		if (person == PE_MANIAC) return 30.0 * clamp((512.0 - Distance2D(mo)) / 384.0, 0.0, 1.0);
		return 0;
	}

	// (tune.zs, once a second, after his settings are read)
	void PeTune()
	{
		if (cvPerson == null) cvPerson = CVar.FindCVar("rsqco_person");
		int was = person;
		person = cvPerson != null ? clamp(cvPerson.GetInt(), 0, PE_COUNT - 1) : 0;
		if (person != was)
		{
			static const String WHO[] = { "himself", "the rookie", "the veteran", "the maniac", "the guardian" };
			Say(String.Format("WHO he is %s", WHO[person]));
		}
		if (person == PE_HIM || duelOn || against) return;
		REACT = int(REACT * PeOf(2.4, 0.6, 0.7, 1.0));
		SG_WEAK = int(clamp(SG_WEAK * PeOf(1.5, 1.0, 0.0, 1.2), 0.0, 95.0));
		BN_SHARE = clamp(BN_SHARE * PeOf(0.6, 1.1, 1.6, 0.8), 0.0, 1.0);
		HKK_EVERY = int(HKK_EVERY * PeOf(2.0, 1.0, 0.4, 2.5));
		NADE_EVERY = int(NADE_EVERY * PeOf(0.7, 1.4, 0.5, 1.5));
		HOLD_OUT *= PeOf(0.9, 1.0, 1.2, 0.75);
		HOLD_IN = HOLD_OUT * 0.625;
	}
}
