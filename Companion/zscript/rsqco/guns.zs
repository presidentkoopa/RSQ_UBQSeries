// RSQ Companion -- HIS GUNS (owner 2026-12-23 12:41: "we can develop a custom inventory for thewm with certain weapons so they
// can upgrade them as well they way we do with our systesm"; 13:15: "we need to get him an inventory too"; 13:53: "continue,
// forge is ready").
//
// He is an actor, not a player, so he cannot fire a Weapon class. A weapon pack that wants him to carry its guns says so in
// a lump named RSQCOGUN: for each gun the pieces to show (plain actors of the pack's own), where his wrists go, and the
// gun's own numbers. The format is Forge2's as it ships (Forge2 docs/COMPANION_GUNS.md, read 2026-12-23 13:56; first pack:
// Vanilla Doom VR 0.99.10, eight guns and nine attachments). Every RSQCOGUN lump of every loaded pack is read, once a map.
// A word at the end of a line that this does not know is skipped, as that page asks.
//
// THE FRAME of a gun: centimetres, x along the aim with the trigger at 0, y left, z up with the bore at 0. A piece's own 0
// is the gun's 0, unless the line says how it moves.
//
// WITH NO SUCH LUMP LOADED he has what he always had: Doom II's shotgun, this pack's own three pieces (Built()).
//
// A SECOND WAY TO FIRE (`alt` lines, in a gun's block; NOT COMPILED, NOT RUN). A gun without them is as it was. Each is a line of the gun's own with `alt` before it:
//   alt shot hitscan ... | missile ... | melee ...     as `shot`; without this line there is no second way
//   alt rate 40                    tics to the next shot, of either kind. Without it: the gun's
//   alt sound fire <sound>
//   alt use 2 [second]             what a shot takes: rounds of the magazine, and of the gun's ammo. `second`: of the Weapon's second kind of ammo, and none of the magazine
//   alt fires <Service> | none     without it: the gun's own `fires`. That Service hears "fire" as ever, with 'alt' as its nameArg; and before he chooses it is asked
//                                  "alt" (GetInt, the gun's class, him as objectArg): less than nothing means not now
//   alt when near 300 far 100 crowd 3 big 400
//                                  near, far: no further and no nearer than this, both kept. crowd: so many of them together. big: health, or a boss. Of these two one is
//                                  enough. All of it so: he fires this way. No `when`: the one that is worth more against what is before him (marine.zs Worth)
// Which of the two: sharpguns.zs GaWay. In a duel never.
//
// HIS GRENADES FROM A PACK (a line of its own, outside every gun; nades.zs):
//   nade <ammo> <Service>          the item his grenades are, and who makes one

class RSQCO_GunBit
{
	enum EMove { M_STILL, M_SLIDE, M_HINGE, M_SPIN, M_MAG, M_FLASH }
	String cls;         // the actor to show
	int move;
	double a, b, c;     // slide: a cm back. hinge: a degrees open, about the point (b, c) = (x, z). spin: a degrees a tic, about
	                    // the line z = b. mag: (a, b, c) the way it comes out
}

class RSQCO_GunMount
{
	String place;
	Vector3 at;
	int size;
	int on;             // the piece it rides, -1 the gun
}

class RSQCO_Gun
{
	enum EShot { S_HITSCAN, S_MISSILE, S_MELEE }
	String weapon;      // the player's Weapon class this is
	String title;
	Array<RSQCO_GunBit> pieces;
	Array<RSQCO_GunMount> mounts;
	Vector3 main, off;  // his right wrist, his left
	int offOn;          // the piece his left hand rides, -1 the gun
	double butt, muzzle;
	int shot;
	int pellets; double spread, high; int dmgLo, dmgHi, dmgStep;       // hitscan (and melee: dmgLo, dmgHi; reach in `reach`)
	String missile; int missiles;                                      // missile
	int burst;                                                         // how far it bursts, units; 0 it does not; -1 the table does not say
	double reach;                                                      // melee, cm
	int rate, mag, reload;
	int takes;                                                         // how much of its ammo a shot is; 0: as Doom's gun of its kind (a word of the table)
	bool always;                                                       // his from the start, and never dry (a word of the table)
	bool big;                                                          // the one for the big ones and for a crowd, no other: a BFG by another name (`big yes`)
	String fires;                                                      // a Service of the pack's own that sends its shots (marine.zs GfFire); "" he does it as Doom does
	String sndFire, sndCycle, sndReload, sndIdle;
	RSQCO_Gun gaAlt;                                                   // the second way to fire; null: it has none
	bool gaIs, gaShot, gaFires;                                        // this one IS the second way of a gun; its shot was written; its Service was
	bool gaSecond;                                                     // it takes the Weapon's second kind of ammo
	int gaTakes;                                                       // rounds of the magazine a shot takes; -1 not written
	bool gaWhen; int gaNear, gaFar, gaCrowd, gaBig;                    // `when`; 0 not said

	int Piece(String c)
	{
		for (int i = 0; i < pieces.Size(); i++) if (pieces[i].cls ~== c) return i;
		return -1;
	}
}

// an attachment: a piece that goes on a mount of a gun, and what it gives
class RSQCO_GunFit
{
	String item, title, cls, place;
	int sizeLo, sizeHi;
	double quiet, longer, spread, kick, hurt;
	int more;
	bool light, laser;
}

class RSQCO_Guns
{
	Array<RSQCO_Gun> guns;
	Array<RSQCO_GunFit> fits;
	int lumps;
	String naAmmo, naFires;         // a pack's grenades (nades.zs); "" none

	// the shotgun he has always had, as one of these (body.zs and marine.zs had these numbers written into them)
	static RSQCO_Gun Built()
	{
		let g = new("RSQCO_Gun");
		g.weapon = "Shotgun"; g.title = "Shotgun";
		static const String cl[] = { "RSQCO_GunBody", "RSQCO_GunPump", "RSQCO_GunFlash" };
		for (int i = 0; i < 3; i++)
		{
			let p = new("RSQCO_GunBit");
			p.cls = cl[i];
			p.move = i == 1 ? RSQCO_GunBit.M_SLIDE : i == 2 ? RSQCO_GunBit.M_FLASH : RSQCO_GunBit.M_STILL;
			p.a = i == 1 ? 8.0 : 0;
			g.pieces.Push(p);
		}
		g.main = (-8.39, -6.12, -0.64);
		g.off = (30.0, -2.35, -8.39); g.offOn = 1;
		g.butt = 24.5; g.muzzle = 72.0;
		g.shot = RSQCO_Gun.S_HITSCAN; g.pellets = 7; g.spread = 5.6; g.high = 0.8; g.dmgLo = 5; g.dmgHi = 15; g.dmgStep = 5;
		g.rate = 36; g.mag = 0; g.reload = 0;
		g.sndFire = "weapons/shotgf";
		return g;
	}

	static String Unquote(String ln)
	{
		int a = ln.IndexOf("\"");
		if (a < 0) return "";
		int b = ln.IndexOf("\"", a + 1);
		return b > a ? ln.Mid(a + 1, b - a - 1) : ln.Mid(a + 1);
	}

	// what a gun's lines and those of its second way have in common. p[0] is w; false: it is none of these
	private bool ShotWord(RSQCO_Gun g, String w, Array<String> p)
	{
		int n = p.Size();
		if (w == "shot" && n >= 3)
		{
			if (p[1] == "hitscan" && n >= 6)
			{
				g.shot = RSQCO_Gun.S_HITSCAN;
				g.pellets = p[2].ToInt(); g.spread = p[3].ToDouble(); g.dmgLo = p[4].ToInt(); g.dmgHi = p[5].ToInt();
				for (int k = 6; k + 1 < n; k += 2)
				{
					if (p[k] == "step") g.dmgStep = max(1, p[k + 1].ToInt());
					else if (p[k] == "high") g.high = p[k + 1].ToDouble();
				}
			}
			else if (p[1] == "missile" && n >= 5) { g.shot = RSQCO_Gun.S_MISSILE; g.missile = p[2]; g.missiles = max(1, p[3].ToInt()); g.spread = p[4].ToDouble(); if (n >= 7 && p[5] == "burst") g.burst = max(0, p[6].ToInt()); }
			else if (p[1] == "melee" && n >= 5) { g.shot = RSQCO_Gun.S_MELEE; g.reach = p[2].ToDouble(); g.dmgLo = p[3].ToInt(); g.dmgHi = p[4].ToInt(); }
			else return true;                                   // (a shot he can not read)
			g.gaShot = true;
			return true;
		}
		if (w == "fires") { g.fires = p[1]; return true; }
		if (w == "rate") { g.rate = max(1, p[1].ToInt()); return true; }
		if (w == "sound")
		{
			for (int k = 1; k + 1 < n; k += 2)
			{
				if (p[k] == "fire") g.sndFire = p[k + 1]; else if (p[k] == "cycle") g.sndCycle = p[k + 1];
				else if (p[k] == "reload") g.sndReload = p[k + 1]; else if (p[k] == "idle") g.sndIdle = p[k + 1];
			}
			return true;
		}
		return false;
	}
	// a line that began with `alt`, that word taken off it
	private void AltWord(RSQCO_Gun g, Array<String> p)
	{
		int n = p.Size();
		if (n < 2) return;
		if (g.gaAlt == null)
		{
			g.gaAlt = new("RSQCO_Gun");
			g.gaAlt.gaIs = true; g.gaAlt.gaTakes = -1;
			g.gaAlt.offOn = -1; g.gaAlt.dmgStep = 1; g.gaAlt.missiles = 1; g.gaAlt.burst = -1;
		}
		let o = g.gaAlt;
		String w = p[0];
		if (w == "fires") { o.gaFires = true; o.fires = p[1] == "none" ? "" : p[1]; return; }
		if (ShotWord(o, w, p)) return;
		if (w == "use")
		{
			o.gxUse = max(0, p[1].ToInt());
			o.gaTakes = o.gxUse;
			if (n >= 3 && p[2] == "second") { o.gaSecond = true; o.gaTakes = 0; }
		}
		else if (w == "when")
		{
			for (int k = 1; k + 1 < n; k += 2)
			{
				int v = max(0, p[k + 1].ToInt());
				if (p[k] == "near") o.gaNear = v; else if (p[k] == "far") o.gaFar = v;
				else if (p[k] == "crowd") o.gaCrowd = v; else if (p[k] == "big") o.gaBig = v; else continue;
				o.gaWhen = true;
			}
		}
	}
	// the whole gun is read: what the second way does not say is the gun's own. (It is never in his hands: only its shot is asked for, so it has no pieces)
	static void GaSettle(RSQCO_Gun g)
	{
		let o = g.gaAlt;
		if (o == null) return;
		if (o.shot == RSQCO_Gun.S_MISSILE) { class<Actor> mc = o.missile; if (!mc) o.gaShot = false; }
		if (!o.gaShot) { g.gaAlt = null; return; }
		o.weapon = g.weapon; o.title = g.title .. " (alt)";
		o.main = g.main; o.off = g.off; o.butt = g.butt; o.muzzle = g.muzzle;
		o.mag = g.mag; o.reload = g.reload; o.always = g.always;
		if (!o.gaFires) o.fires = g.fires;
		if (o.rate < 1) o.rate = g.rate;
		if (o.sndFire == "" && o.shot != RSQCO_Gun.S_MISSILE) o.sndFire = g.sndFire;      // (a missile is heard as it is made)
		if (o.gaTakes < 0)
		{
			o.gaTakes = o.shot == RSQCO_Gun.S_MELEE ? 0 : 1;
			o.gxUse = o.shot == RSQCO_Gun.S_MELEE ? 0 : o.pellets >= 14 ? 2 : o.missile ~== "BFGBall" ? 40 : 1;      // (marine.zs UseOf)
		}
		o.gxMade = true;                                        // (UseOf reads gxUse then; it is in no table, so nothing takes it for a gun he made out)
	}

	void ReadLump(String s)
	{
		Array<String> lines;
		s.Replace("\r", "");
		s.Split(lines, "\n");
		Array<String> p;
		RSQCO_Gun g = null;
		RSQCO_GunFit f = null;
		for (int i = 0; i < lines.Size(); i++)
		{
			String ln = lines[i];
			p.Clear();
			ln.Split(p, " ", TOK_SKIPEMPTY);
			if (p.Size() < 2 || p[0].Left(2) == "//") continue;
			String w = p[0];
			int n = p.Size();
			if (w == "gun") { g = new("RSQCO_Gun"); f = null; g.weapon = p[1]; g.title = p[1]; g.offOn = -1; g.dmgStep = 1; g.missiles = 1; g.burst = -1; guns.Push(g); continue; }
			if (w == "attach") { f = new("RSQCO_GunFit"); g = null; f.item = p[1]; f.title = p[1]; f.spread = 1; f.kick = 1; f.hurt = 1; fits.Push(f); continue; }
			if (w == "nade") { if (n >= 3) { naAmmo = p[1]; naFires = p[2]; } continue; }
			if (f != null)
			{
				if (w == "name") f.title = Unquote(ln);
				else if (w == "piece") f.cls = p[1];
				else if (w == "place" && n >= 4) { f.place = p[1]; f.sizeLo = p[2].ToInt(); f.sizeHi = p[3].ToInt(); }
				else if (w == "gives")
				{
					for (int k = 1; k + 1 < n; k += 2)
					{
						double v = p[k + 1].ToDouble();
						if (p[k] == "quiet") f.quiet = v; else if (p[k] == "long") f.longer = v; else if (p[k] == "spread") f.spread = v;
						else if (p[k] == "kick") f.kick = v; else if (p[k] == "hurt") f.hurt = v; else if (p[k] == "more") f.more = int(v);
						else if (p[k] == "light") f.light = v > 0; else if (p[k] == "laser") f.laser = v > 0;
					}
				}
				continue;
			}
			if (g == null) continue;
			if (w == "alt") { p.Delete(0); AltWord(g, p); continue; }
			if (w == "name") g.title = Unquote(ln);
			else if (w == "piece")
			{
				let pc = new("RSQCO_GunBit");
				pc.cls = p[1];
				if (n >= 3)
				{
					String how = p[2];
					if (how == "slide" && n >= 4) { pc.move = RSQCO_GunBit.M_SLIDE; pc.a = p[3].ToDouble(); }
					else if (how == "hinge" && n >= 6) { pc.move = RSQCO_GunBit.M_HINGE; pc.a = p[3].ToDouble(); pc.b = p[4].ToDouble(); pc.c = p[5].ToDouble(); }
					else if (how == "spin" && n >= 5) { pc.move = RSQCO_GunBit.M_SPIN; pc.a = p[3].ToDouble(); pc.b = p[4].ToDouble(); }
					else if (how == "mag" && n >= 6) { pc.move = RSQCO_GunBit.M_MAG; pc.a = p[3].ToDouble(); pc.b = p[4].ToDouble(); pc.c = p[5].ToDouble(); }
					else if (how == "flash") pc.move = RSQCO_GunBit.M_FLASH;
				}
				g.pieces.Push(pc);
			}
			else if (w == "main" && n >= 4) g.main = (p[1].ToDouble(), p[2].ToDouble(), p[3].ToDouble());
			else if (w == "off" && n >= 4)
			{
				g.off = (p[1].ToDouble(), p[2].ToDouble(), p[3].ToDouble());
				if (n >= 6 && p[4] == "on") g.offOn = g.Piece(p[5]);
			}
			else if (w == "butt") g.butt = p[1].ToDouble();
			else if (w == "muzzle") g.muzzle = p[1].ToDouble();
			else if (ShotWord(g, w, p)) continue;
			else if (w == "always") g.always = true;
			else if (w == "big") g.big = true;
			else if (w == "takes") g.takes = max(0, p[1].ToInt());
			else if (w == "mag")
			{
				g.mag = p[1].ToInt();
				if (n >= 4 && p[2] == "reload") g.reload = p[3].ToInt();
			}
			else if (w == "mount" && n >= 6)
			{
				let mt = new("RSQCO_GunMount");
				mt.place = p[1]; mt.at = (p[2].ToDouble(), p[3].ToDouble(), p[4].ToDouble()); mt.size = p[5].ToInt();
				mt.on = (n >= 8 && p[6] == "on") ? g.Piece(p[7]) : -1;
				g.mounts.Push(mt);
			}
		}
	}

	// a gun is his to carry only if every piece of it is a class that is really loaded, and it has a body
	bool Whole(RSQCO_Gun g)
	{
		if (g.pieces.Size() == 0 || g.rate < 1) return false;
		for (int i = 0; i < g.pieces.Size(); i++)
		{
			class<Actor> c = g.pieces[i].cls;
			if (!c) return false;
		}
		if (g.shot == RSQCO_Gun.S_MISSILE) { class<Actor> mc = g.missile; if (!mc) return false; }
		return true;
	}

	static RSQCO_Guns Load(bool say)
	{
		let o = new("RSQCO_Guns");
		int l = -1;
		while ((l = Wads.FindLump("RSQCOGUN", l + 1)) >= 0) { o.ReadLump(Wads.ReadLump(l)); o.lumps++; }
		Weed(o, say);
		// THE OWNER'S TWO WEAPON SETS, Vanilla Doom Guns and Weapons of Saturn (tools/take_sets.py): their guns are written down here, so that neither has to be built again and nothing
		// more is loaded. A gun whose class is not there is passed over; a set with a table of its own is served by that one
		if (o.guns.Size() == 0 && (l = Wads.FindLump("RSQCOSET", 0)) >= 0)
		{
			o.ReadLump(Wads.ReadLump(l));
			for (int i = o.guns.Size() - 1; i >= 0; i--) { class<Weapon> wc = o.guns[i].weapon; if (!wc) o.guns.Delete(i); }
			Weed(o, say);
		}
		// HE ALWAYS HAS GUNS THAT FIT THE GAME (the owner, 2026-12-28: "He should always use relevant wrapons"). No pack has a table for him: Doom's own, and what
		// else you carry he makes out by himself and shows as the nearest of these (sharpguns.zs GxMake)
		if (o.guns.Size() == 0 && (l = Wads.FindLump("RSQCOSTD", 0)) >= 0) { o.ReadLump(Wads.ReadLump(l)); o.std = true; Weed(o, say); }
		if (say)
		{
			String list = "";
			for (int i = 0; i < o.guns.Size(); i++) list = list .. (i ? ", " : "") .. o.guns[i].title;
			Console.Printf("RSQCO GUNS %d lumps, %d guns%s, %d attachments: %s", o.lumps, o.guns.Size(), o.std ? " (Doom's own)" : "", o.fits.Size(), list == "" ? "none (he carries his own shotgun)" : list);
		}
		return o;
	}
	bool std;                       // Doom's own guns, for want of a table
	private static void Weed(RSQCO_Guns o, bool say)
	{
		for (int i = o.guns.Size() - 1; i >= 0; i--)
		{
			GaSettle(o.guns[i]);
			if (o.Whole(o.guns[i])) continue;
			if (say) Console.Printf("RSQCO GUNS %s left out: a piece of it is not loaded", o.guns[i].weapon);
			o.guns.Delete(i);
		}
	}

	RSQCO_Gun Find(String weapon)
	{
		for (int i = 0; i < guns.Size(); i++) if (guns[i].weapon ~== weapon) return guns[i];
		return null;
	}
}
