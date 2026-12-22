// RSQ GITD Neon -- BEACONS: DELETED 2026-12-21 (the rebuild lane; owner 2026-12-15 10:09: "well intentioned but disgusting", "just
// turn it off"; 2026-12-21 15:35: what cannot be reached may go). They marked exits, teleport destinations and unfound
// secrets with a ring on the floor and a column of light, and could not be switched on since 12-15.
// The two class names stay, empty: a savegame that holds a class which no longer exists does not load at all. A ring
// or a beam that a very old save still carries removes itself on its first tic.
class RSQNE_Ring : Actor
{
	int kind;
	Sector secret;
	double phase;
	RSQNE_Beam beam;
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP }
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
	override void Tick() { if (beam) beam.Destroy(); Destroy(); }
}

class RSQNE_Beam : VisualThinker
{
	double phase;
	override void Tick() { Destroy(); }
}
