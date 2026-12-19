// RSQ Texture Lights -- FIELD: LAMPS THAT ARE THINGS (owner 2026-12-18 20:05: "BD22 decorations need to 'illuminate'").
// Until now only textures gave light: a tech lamp, a candelabra, a torch or a burning barrel standing in a room gave
// none (their light was a dynamic light, and the field replaces those). Now a decoration that is a light joins the
// lamp list (core.zs rX ...) as a lamp of its own at its head, and is painted into the field like any other: it lights
// the floor, the walls and the monsters round it, in its color, with no dynamic light.
// WHICH THINGS: by NAME, so that a mod's own version counts without a list of mods: the thing's class, every class it
// is built on, and the class it replaces are looked at for a word (TechLamp, Candelabra, Torch, BurningBarrel ...).
// Brutal Doom 22 VR Reloaded's voxel decorations (TechLamp2VOX on TechLamp21, ColumnVOX on Column1, CandelabraVOX ...)
// are found this way. A name with Broken, Dead, Destroyed, Unlit or Off in it is no light.
// Looked for every 2 seconds (a lamp that a mod spawns later, or that is destroyed and goes dark, is kept up with).
// Lamps That Are Things (rstl_thinglamps); rstl_debug says what was found.
extend class RSTL_Handler
{
	const F_THING = 16;             // a lamp that is a thing (not read from a texture: show.zs leaves its place alone)
	Array<Actor> tlAct;
	Array<int> tlRec;
	// each class's answer, worked out once (optimization lane 2026-12-19, plan B1): before this every corpse piece,
	// decoration and flying gib ran up to six ThingLight string searches every 2 seconds, again and again, and the walk
	// grew with every kill. A class's answer never changes (its name, its parents', its replacee's), so the lamps found
	// are exactly the same. Not saved: it is filled again in the first walk after a load.
	transient Map<Name, int> tlKnown;        // class name -> index into the three arrays below
	transient Array<int> tlkCol, tlkReach;
	transient Array<double> tlkStr;

	// the light a class name stands for: color, reach, strength; 0 reach: not a light
	static int, int, double ThingLight(String n)
	{
		n = n.MakeLower();
		if (n.IndexOf("broken") >= 0 || n.IndexOf("dead") >= 0 || n.IndexOf("destroyed") >= 0 || n.IndexOf("unlit") >= 0 || n.IndexOf("gib") >= 0) return 0, 0, 0;
		if (n.IndexOf("techlamp2") >= 0) return 0xC8DCFF, 224, 0.9;
		if (n.IndexOf("techlamp") >= 0) return 0xC8DCFF, 288, 1.0;
		if (n.IndexOf("candelabra") >= 0) return 0xFFC878, 240, 0.9;
		if (n.IndexOf("candle") >= 0) return n.IndexOf("evil") >= 0 ? 0x70FF50 : 0xFFC878, 104, 0.7;
		if (n.IndexOf("eviley") >= 0) return 0x70FF50, 112, 0.7;
		if (n.IndexOf("floatingskull") >= 0) return 0xFF7030, 112, 0.7;
		if (n.IndexOf("torch") >= 0)
		{
			int c = n.IndexOf("blue") >= 0 ? 0x5080FF : n.IndexOf("green") >= 0 ? 0x50FF60 : n.IndexOf("red") >= 0 ? 0xFF5030 : 0xFFA040;
			return c, n.IndexOf("short") >= 0 ? 208 : 264, 1.0;
		}
		if (n.IndexOf("burningbarrel") >= 0 || n.IndexOf("firebarrel") >= 0 || n.IndexOf("brazier") >= 0 || n.IndexOf("firebull") >= 0 || n.IndexOf("cauldron") >= 0) return 0xFF9030, 232, 1.0;
		if (n == "column" || n.Left(6) == "column" && n.Length() <= 10) return 0xFFF0B0, 256, 1.0;      // Doom's mercury lamp is "Column" (BD22: Column1, ColumnVOX)
		if (n.IndexOf("lantern") >= 0 || n.IndexOf("chandelier") >= 0 || n.IndexOf("floorlamp") >= 0 || n.IndexOf("streetlight") >= 0) return 0xFFE8C0, 232, 0.9;
		return 0, 0, 0;
	}

	void ThingLamps()
	{
		if (!built) return;
		// a lamp that is gone or was destroyed goes dark
		for (int k = tlAct.Size() - 1; k >= 0; k--)
		{
			Actor a = tlAct[k];
			if (a && !(a.bShootable && a.health <= 0) && rstl_thinglamps) continue;
			if (!(rFlags[tlRec[k]] & F_DEAD)) Kill(tlRec[k]);
			tlAct.Delete(k); tlRec.Delete(k);
		}
		if (!rstl_thinglamps || !FieldMode()) return;
		let ti = ThinkerIterator.Create("Actor");
		Actor a;
		int found = 0;
		while (a = Actor(ti.Next()))
		{
			if (a.bIsMonster || a.bMissile || a.player || a is "Inventory" || a.bNoInteraction || !a.CurSector) continue;
			if (tlAct.Find(a) < tlAct.Size()) continue;
			int col = 0, reach = 0; double str = 0;
			Name cn = a.GetClassName();
			if (tlKnown.CheckKey(cn))
			{
				int ki = tlKnown.Get(cn);
				col = tlkCol[ki]; reach = tlkReach[ki]; str = tlkStr[ki];
			}
			else
			{
				class<Actor> c = a.GetClass();
				for (int up = 0; up < 6 && c && reach <= 0; up++)
				{
					[col, reach, str] = ThingLight(c.GetClassName());
					if (reach <= 0) { let r = Actor.GetReplacee(c); if (r && r != c) [col, reach, str] = ThingLight(r.GetClassName()); }
					c = (class<Actor>)(c.GetParentClass());
				}
				tlKnown.Insert(cn, tlkCol.Size());
				tlkCol.Push(col); tlkReach.Push(reach); tlkStr.Push(str);
			}
			if (reach <= 0 || rX.Size() >= MAXREC) continue;
			Vector3 p = (a.pos.x, a.pos.y, a.pos.z + max(8.0, a.Height * 0.85));
			tlAct.Push(a); tlRec.Push(rX.Size());
			rX.Push(p.x); rY.Push(p.y); rZ.Push(p.z); rNx.Push(0); rNy.Push(0);
			rCol.Push(col); rReach.Push(reach); rStr.Push(str);
			rFlags.Push(F_FLAT | F_CEIL | F_THING); rSec.Push(a.CurSector.Index()); rLine.Push(-1); rTex.Push(0); rHalf.Push(32);
			nLamps++; found++;
			if (rstl_debug) Console.Printf("RSTL thing lamp: %s at (%.0f %.0f %.0f), color %06x, reach %d", a.GetClassName(), p.x, p.y, p.z, col, reach);
		}
		if (found) { lampSig++; yieldDirty = true; }
	}

	// A TEXTURE PACK'S OWN DYNAMIC LIGHTS, PUT OUT (D3TX, OTEX for Classic Doom, Heretex: each carries Marisa Kirisame's
	// Texture Lights, whose LightTextureHandler stands a real dynamic light at every lamp of every wall when a map
	// starts). The field gives that light now, from the same table (core.zs ReadTable reads their LTEXDEFS), so with the
	// field on theirs are switched off: deactivated, never destroyed (their script still holds them). Only lights of
	// exactly the two classes it spawns, and only ones no map placed. Texture Packs' Lights (rstl_packlights).
	int packOff;
	void PackLightsOff()
	{
		if (!rstl_packlights || !FieldMode() || packLamps <= 0) return;
		String hn = "LightTextureHandler";
		class<EventHandler> hc = hn;
		if (!hc || !EventHandler.Find(hc)) return;
		for (int pass = 0; pass < 2; pass++)
		{
			let ti = ThinkerIterator.Create(pass ? "SpotLightAttenuated" : "PointLightAttenuated");
			Actor a;
			while (a = Actor(ti.Next()))
			{
				if (a.bDormant || a.SpawnFlags != 0 || a.tid != 0) continue;
				if (a.GetClassName() != (pass ? 'SpotLightAttenuated' : 'PointLightAttenuated')) continue;
				a.Deactivate(null);
				packOff++;
			}
		}
		if (rstl_debug && level.maptime < 200) Console.Printf("RSTL texture pack: %d lamps read from its own table, %d of its dynamic lights put out", packLamps, packOff);
	}
}
