// THE WALL MIRROR: face a plain wall, press, and that wall is a mirror until you press again.
//
// QuestZDoom has had real mirrors all along: a wall line with special 182 (Line_Mirror) is drawn by reflecting the eye
// through it (hw_portal.cpp HWMirrorPortal), once for each of your eyes, so it has depth in a headset, and every piece of
// this body and what its hands hold is in it (mirrorbody.zs). Map makers hardly ever place one. But the renderer asks the
// line for its special every frame (hw_walls.cpp:1346) and a script may write it, so any plain wall of any map can be one.
//
// WHY NOT RS_AVATAR'S (its mirror.zs, a camera picture on a panel that follows you): measured beside this one on stock
// 17.3, 2026-12-22. A camera picture is no mirror to the engine (hw_sprites.cpp:839), so it shows the sprite marine and
// not your body; it is one flat picture for both eyes; and its two actors are one machine's own, so it is for playing alone.
// Its size settings are not needed here: the wall is the mirror.
//
// WHAT IT COSTS: what the mirror shows is drawn as a scene of its own, for each eye, while the wall is in view, and
// nothing when it is not. So there is one at a time: the next one takes the last one's place.
//
// IN A NETGAME the wall is found on the machine that pressed (its headset is there) and the line's number goes to all of
// them, so every machine changes the same line on the same tic. Everyone sees the mirror.
class RSQAV_WallMirror : EventHandler
{
	const LINE_MIRROR = 182;
	const NEAR_ENOUGH = 768.0;       // map units: further off you are too small in it to see anything
	const WIDE_ENOUGH = 48.0;        // a wall narrower than you shows half of you

	// kept in a saved game, as the line's special is
	bool up;
	int wall;

	// is there anything here that reflects? (mirrorbody.zs: what your hands hold is copied for a mirror only where there is one)
	private transient int looked;    // 0 not yet, 1 no, 2 yes
	bool Any()
	{
		if (up) return true;
		if (!looked)
		{
			looked = 1;
			for (int i = 0; i < level.lines.Size(); i++) if (level.lines[i].special == LINE_MIRROR) { looked = 2; break; }
			for (int i = 0; looked == 1 && i < level.sectors.Size(); i++)
				if (level.sectors[i].GetPlaneReflectivity(Sector.floor) > 0 || level.sectors[i].GetPlaneReflectivity(Sector.ceiling) > 0) looked = 2;
		}
		return looked == 2;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name == "rsqav_wallmirror")
		{
			if (e.Player == consoleplayer && Mine()) Ask();
		}
		else if (e.Name == "rsqav_wallmirror_set")
		{
			if (Mine()) Put(e.Args[0] - 1);
		}
	}

	// ONE ANSWER. Two packs with a body can be loaded together, each with this under a name of its own: the first of them answers. (Not
	// "who has the holsters", rig.zs StandDown: RSQ Tactical Rig has those beside any body, and no wall mirror. Seen on the rig, 2026-12-22)
	private transient int answer;      // 0 not asked yet, 1 no, 2 yes
	private bool Mine()
	{
		if (!answer)
		{
			answer = 2;
			for (int i = 0; i < AllClasses.Size(); i++)
			{
				let c = (class<StaticEventHandler>)(AllClasses[i]);
				if (!c) continue;
				String n = c.GetClassName();
				if (n.IndexOf("WallMirror") < 0 || !EventHandler.Find(c)) continue;
				answer = c == GetClass() ? 2 : 1;
				break;
			}
		}
		return answer == 2;
	}

	private void Ask()
	{
		let pmo = players[consoleplayer].mo;
		if (!pmo) return;
		int i = Find(pmo);
		if (up && (i < 0 || i == wall)) { EventHandler.SendNetworkEvent("rsqav_wallmirror_set", 0); return; }
		if (i < 0) { pmo.A_Print("No plain wall there. Face a flat wall and try again.", 3); return; }
		let c = RSQTR_CvKeep.Find("gl_mirrors");
		if (c && !c.GetBool()) { pmo.A_Print("Mirrors are off in the game's display options.", 4); return; }
		EventHandler.SendNetworkEvent("rsqav_wallmirror_set", i + 1);
	}

	private void Put(int i)
	{
		if (up && wall >= 0 && wall < level.lines.Size() && level.lines[wall].special == LINE_MIRROR) level.lines[wall].special = 0;
		up = false;
		if (i < 0 || i >= level.lines.Size() || !Plain(level.lines[i])) return;
		level.lines[i].special = LINE_MIRROR;
		wall = i;
		up = true;
	}

	// a wall with nothing behind it, nothing to do, and a picture on it (the engine makes a mirror of no other)
	private bool Plain(Line l)
	{
		return l.special == 0 && !l.sidedef[1] && l.sidedef[0] && l.sidedef[0].GetTexture(Side.mid).IsValid() && l.delta.Length() >= WIDE_ENOUGH;
	}

	// The wall you face. Straight ahead first, then further and further to the sides, and of those the first that you stand
	// SQUARE to: a mirror shows you yourself only when the line from you straight to its plane lands on it. When none does,
	// the first there was (you see yourself after a step to the side).
	private int Find(PlayerPawn pmo)
	{
		static const int SIDES[] = { 0, 7, -7, 14, -14, 22, -22, 32, -32, 45, -45, 60, -60 };
		int first = -1;
		for (int k = 0; k < 13; k++)
		{
			FLineTraceData d;
			if (!pmo.LineTrace(pmo.angle + SIDES[k], NEAR_ENOUGH, 0, TRF_THRUACTORS, pmo.height * 0.7, data: d)) continue;
			let l = d.HitLine;
			if (d.HitType != TRACE_HitWall || !l) continue;
			int i = l.Index();
			if (!(up && i == wall) && !Plain(l)) continue;
			double n = l.delta.Length();
			double along = ((pmo.pos.xy - l.v1.p) dot l.delta) / n;
			if (along > 12 && along < n - 12) return i;
			if (first < 0) first = i;
		}
		return first;
	}
}
