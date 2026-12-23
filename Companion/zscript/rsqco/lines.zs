// RSQ_Companion -- lines.
//
// A map's doors, lifts and teleporters are line specials. Whatever format the map was made in, at run time a line holds
// the engine's own special number and args (checked on the rig on doom2.wad: HANDOFF.md, N3), so one table serves every map.
// A special's name is its number in ZScript.

class RSQCO_Lines
{
	enum EFamily
	{
		FAM_NONE,
		FAM_DOOR,       // opens a way and lets it close again, or leaves it open
		FAM_LIFT,       // a platform that comes down, waits, and goes back up
		FAM_TELE,       // moves whoever crosses it
		FAM_EXIT,       // ends the map
		FAM_OTHER       // everything else: floors, ceilings, lights, scripts. Never the companion's to run
	};

	static clearscope int Family(Line l)
	{
		int sp = l.special;
		if (sp == 0) return FAM_NONE;
		if (sp == Door_Raise || sp == Door_LockedRaise || sp == Door_Open) return FAM_DOOR;
		if (sp == Generic_Door) return (l.args[2] == 0 || l.args[2] == 1) ? FAM_DOOR : FAM_OTHER;      // its kinds 0 and 1 open; the others close
		if (sp == Plat_DownWaitUpStay || sp == Plat_DownWaitUpStayLip) return FAM_LIFT;
		if (sp == 70 || sp == Teleport_NoFog || sp == Teleport_Line) return FAM_TELE;                   // 70: Teleport
		if (sp == Exit_Normal || sp == Exit_Secret || sp == Teleport_NewMap || sp == Teleport_EndGame) return FAM_EXIT;
		return FAM_OTHER;
	}

	static clearscope bool Repeats(Line l)
	{
		return (l.flags & Line.ML_REPEAT_SPECIAL) != 0;
	}

	// the key it asks for, 0 for none. On the rig a locked door's lock was in its args, with locknumber 0 (N7).
	static clearscope int Lock(Line l)
	{
		if (l.special == Door_LockedRaise) return l.args[3];
		if (l.special == Generic_Door) return l.args[4];
		return l.locknumber;
	}

	// the first sector the line works: its tag's, or its own back sector when the tag is 0
	static Sector Works(Line l)
	{
		if (l.args[0] == 0) return l.backsector;
		let it = level.CreateSectorTagIterator(l.args[0], l);
		int s = it.Next();
		if (s < 0 || s >= level.Sectors.Size()) return null;
		return level.Sectors[s];
	}
}
