// RSQ Gadgets -- THE TURRETS, IN SECTIONS (owner 2026-12-24 14:24: "modularity, which is good for the turrets when i want to expand them alter, and on-item
// displays and such"; the picks: "One heavy rotating, one light fast rotating, the single barrel cannon", "Three separate gadgets").
//
//   RSQGA_Turret      what a turret IS: its numbers, its pictures, its sound, where its joints are. A new one is a new class of this and nothing else has to
//                     know: they are found by themselves (RSQGA_Handler.TurretNo). No() is its number; the forge's measures (forged.zs) are for 0 to 2, and
//                     a later one answers Rise, Pivot, Joint, Show and Muzzle itself.
//   RSQGA_SentryPart  a section that stands on a joint of the head and turns with it: "barrel", "top", "side", "under", "magazine". It may change what the
//                     turret does (Rate, Hurt, Far) and work every tic (Work). Bolt one on with RSQGA_SentryOut.Bolt: one a joint, the newest stays.
//                     The barrel is the first of them, and always there.
//   RSQGA_Figure      one figure of the counter on its side: the rounds left, green, yellow, orange, red.
class RSQGA_Turret abstract play
{
	abstract int No();
	abstract class<RSQGA_Tool> Tool();
	virtual Name Pic(int part) { return part == 0 ? 'QGB1' : part == 1 ? 'QGT1' : 'QGR1'; }		// 0 the base, 1 the head, 2 the barrel
	virtual String Skin() { return "1"; }		// its letter for a look (looks.zs)
	virtual int HeadParts() { return 1; }		// surfaces of the head, and of the base
	virtual int BaseParts() { return 1; }
	virtual int Whole() { return 250; }			// health
	virtual int Mag() { return 100; }			// rounds: one magazine, no more (never over 255: RSQGA_SentryOut.Pack)
	virtual int Every() { return 4; }			// tics from shot to shot
	virtual double Far() { return 1500; }
	virtual double Turn() { return 11; }		// degrees a tic at most
	virtual double Loose() { return 1.4; }		// its shots stray this much
	virtual double SpinUp() { return 0; }		// a tic; 0: it has nothing to spin
	virtual int Hurt() { return 3 * random[RSQGA_Shot](1, 5); }
	virtual int Blast() { return 0; }			// each shot goes off where it lands
	virtual double BlastFar() { return 0; }
	virtual Sound Bang() { return "rsqga/fire"; }
	virtual double BangPitch() { return 1.0; }
	// the forge's measures, map units about the pivot
	virtual double Rise(int f) { return RSQGA_F.Rise(No(), f); }
	virtual double Pivot() { return RSQGA_F.Pivot(No()); }
	virtual double SnapUp() { return 3; }		// one of the old heads stands this much higher on it
	virtual double Muzzle() { return RSQGA_F.Muzzle(No()); }
	virtual Vector3 Show() { return RSQGA_F.Show(No()); }
	virtual double ShowHigh() { return RSQGA_F.ShowHigh(No()); }
	virtual Vector3 Joint(Name j)
	{
		int n = No();
		if (j == 'top') return RSQGA_F.Jtop(n);
		if (j == 'side') return RSQGA_F.Jside(n);
		if (j == 'under') return RSQGA_F.Junder(n);
		if (j == 'magazine') return RSQGA_F.Jmagazine(n);
		return RSQGA_F.Jbarrel(n);
	}
	// v, about the pivot, on a head turned this way (pitch: down is more, as the engine has it)
	static Vector3 Turned(Vector3 v, double yaw, double pit)
	{
		double x = v.x * cos(pit) + v.z * sin(pit), z = v.z * cos(pit) - v.x * sin(pit);
		return (x * cos(yaw) - v.y * sin(yaw), x * sin(yaw) + v.y * cos(yaw), z);
	}
}

// THE CANNON: one barrel, a shell every three quarters of a second that goes off where it lands, a long way
class RSQGA_TurretCannon : RSQGA_Turret
{
	override int No() { return 0; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_SentryGun"; }
	override int HeadParts() { return 2; }
	override int Mag() { return 30; }
	override int Every() { return 26; }
	override double Far() { return 1900; }
	override double Turn() { return 8; }
	override double Loose() { return 0.4; }
	override int Hurt() { return random[RSQGA_Shot](45, 65); }
	override int Blast() { return 34; }
	override double BlastFar() { return 80; }
	override double SnapUp() { return 2.8; }
	override Sound Bang() { return "rsqga/cannon"; }
}

// THE HEAVY GATLING: slow to turn and slow to start, and then nothing stands in front of it
class RSQGA_TurretHeavy : RSQGA_Turret
{
	override int No() { return 1; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_SentryHeavy"; }
	override Name Pic(int part) { return part == 0 ? 'QGB2' : part == 1 ? 'QGT2' : 'QGR2'; }
	override String Skin() { return "2"; }
	override int BaseParts() { return 2; }
	override int Whole() { return 400; }
	override int Mag() { return 200; }
	override int Every() { return 3; }
	override double Turn() { return 3.5; }
	override double Loose() { return 2.0; }
	override double SpinUp() { return 0.03; }
	override int Hurt() { return 4 * random[RSQGA_Shot](1, 5); }
	override double SnapUp() { return 4.5; }
	override Sound Bang() { return "rsqga/heavy"; }
}

// THE LIGHT GATLING: on them at once, a stream of small ones, not for long and not from far
class RSQGA_TurretLight : RSQGA_Turret
{
	override int No() { return 2; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_SentryLight"; }
	override Name Pic(int part) { return part == 0 ? 'QGB3' : part == 1 ? 'QGT3' : 'QGR3'; }
	override String Skin() { return "3"; }
	override int Whole() { return 160; }
	override int Mag() { return 180; }
	override int Every() { return 2; }
	override double Far() { return 1100; }
	override double Turn() { return 18; }
	override double Loose() { return 1.8; }
	override double SpinUp() { return 0.25; }
	override int Hurt() { return 2 * random[RSQGA_Shot](1, 5); }
	override double BangPitch() { return 1.3; }
}

class RSQGA_SentryPart : Actor
{
	RSQGA_SentryOut home;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	virtual Name Joint() { return 'top'; }
	virtual bool AtPivot() { return false; }		// its mesh is made about the head's pivot, not about its joint
	virtual double Rate() { return 1; }				// times the shots
	virtual double Hurt() { return 1; }				// ... the damage
	virtual double Far() { return 1; }				// ... the reach
	virtual void Bolted() {}
	virtual void Work() {}
	virtual void Dress(String look) {}
	virtual bool Hides() { return false; }			// gone while one of the old heads stands on it
	States { Spawn: TNT1 A -1; Stop; }
}

// QGR1 to QGR3: A-D four turns of the barrel, E-H the same and its flash
class RSQGA_SentryBarrel : RSQGA_SentryPart
{
	override Name Joint() { return 'barrel'; }
	override bool AtPivot() { return true; }
	override bool Hides() { return true; }
	override void Work()
	{
		if (!home || !home.tur) return;
		sprite = GetSpriteIndex(home.tur.Pic(2));
		frame = (level.maptime < home.flashTill ? 4 : 0) + (int(home.turned) & 3);
	}
	override void Dress(String look) { if (home && home.tur) RSQGA_Looks.Wear(self, 0, home.tur.Skin(), look); }
	States { Spawn: QGR1 A -1; Stop; Frames: QGR1 ABCDEFGH 0; QGR2 ABCDEFGH 0; QGR3 ABCDEFGH 0; Stop; }
}

class RSQGA_Figure : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT +INTERPOLATEANGLES }
	States { Spawn: QGNG A -1; Stop; Frames: QGNG ABCDEFGHIJ 0; QGNY ABCDEFGHIJ 0; QGNO ABCDEFGHIJ 0; QGNR ABCDEFGHIJ 0; Stop; }
	// what is left, in colours: share 0 to 1
	static Name Tint(double share) { return share > 0.5 ? 'QGNG' : share > 0.25 ? 'QGNY' : share > 0.1 ? 'QGNO' : 'QGNR'; }
}
