// YOUR BODY IN A MIRROR (with the torso on: rsqtr_vest).
//
// What the engine draws in a map mirror (Line_Mirror), measured in a frame dump of a mirror room
// with Brutal Doom, BD_VoxelPack and Brutal Doom Quest:
//   - every actor, your own pawn's sprite included: the sprite marine, holding its sprite gun
//   - the torso and the helmet (world actors; the helmet only there: +ONLYVISIBLEINMIRRORS)
//   - NOT what your hands hold. A held gun and the hands are psprites, drawn once after the
//     scene at the controllers (hw_weapon.cpp PreparePlayerSprites3D), never inside a mirror.
//
// So with the torso on, a STAND-IN follows each psprite layer that the load order draws with a
// model: a world actor, +ONLYVISIBLEINMIRRORS (your own view never draws it, a mirror does),
// wearing that layer's model through A_ChangeModel with the layer's own sprite and frame, so it
// shows the gun and the hands as they are this tic, firing frames and all. And the sprite marine
// is hidden in mirrors (+INVISIBLEINMIRRORS on your pawn), so the mirror shows one body, not two.
//
// THE POSE IS THE RENDERER'S, REDONE FOR THE WORLD. A held model is drawn (r_data/models.cpp
// RenderHUDModel) at the controller's pose, shrunk to 0.01 of a metre per model unit, moved
// (0, 5, 30) cm in the controller's frame, scaled and offset by its MODELDEF block, turned 90
// degrees, turned by the block's angle offsets and scaled by vr_weaponScale; the left
// controller's model is mirrored (auto-reverse, unless the weapon is NoAutoReverse). A world
// actor applies the same MODELDEF scale and offset in another order. Stand() solves for the
// actor's place, angles and scale (a negative height mirrors it, for the right controller,
// whose HUD model is mirrored against the world's) so the two match; the block's Scale and
// Offset come from RSQTRLAY (tools/measure_pickups.py --layers), because a running game cannot
// read a MODELDEF.
//
// What it cannot copy (report, 10-27):
//   - per-layer moves made in ui code at draw time (Weapon.ModifyBobLayer3D): Brutal Doom
//     Quest places its gun hand and support hand on each gun that way, and its reload layers;
//     the stand-ins show those layers where the controller is, without that move (exact for
//     the guns whose hands are baked in place, a few centimetres off on the others)
//   - a layer's x/y offsets (the renderer turns them into small turns), the walking bob and the
//     frame-to-frame blend of a model's animation
//   - anything drawn as a flat sprite: only layers with a measured model are stood in for
class RSQTR_LayerTable play
{
	Array<String> lines;
	Map<Name, int> first;

	static RSQTR_LayerTable Load()
	{
		let t = new("RSQTR_LayerTable");
		int l = -1;
		while ((l = Wads.FindLump("RSQTRLAY", l + 1, Wads.AnyNamespace)) >= 0)
		{
			Array<String> ls;
			Map<Name, int> here;
			Wads.ReadLump(l).Split(ls, "\n");
			int nl = ls.Size();
			for (int i = 0; i < nl; i++)
			{
				String s = ls[i];
				s.StripRight();
				if (s.Length() == 0 || s.Left(2) == "//") continue;
				int sp = s.IndexOf(" ");
				if (sp <= 0) continue;
				Name c = s.Left(sp);
				// a later table (a later file) wins for the classes it lists
				if (!here.CheckKey(c)) { here.Insert(c, 1); t.first.Insert(c, t.lines.Size()); }
				t.lines.Push(s);
			}
		}
		return t;
	}

	// The MODELDEF Scale (x y z) and Offset (x y z) the engine draws class c's sprite frame with,
	// left in sc and off (this VM passes no vectors by reference).
	// (performance 2026-12-14: each class's rows are split once, on its first Find, into the arrays below; same answers)
	Vector3 sc, off;
	int hand;                        // ... and whether that block draws a hand (a row's tenth word, tools/held.py): 1 "H", the body's own; 2 "h", another set's, alone
	Array<int> eHand;
	Map<Name, int> runAt;            // class -> its parsed rows (start) in the arrays
	Map<Name, int> runN;             // ... and how many
	Array<int> eSpr, eLo;            // sprite index; frames listed, bit k = letter 65 + k (k < 32)
	Array<String> eFr;               // the frames as written (a frame past bit 31)
	Array<double> eSx, eSy, eSz, eOx, eOy, eOz;
	private void Parse(Name c)
	{
		int at = eSpr.Size(), n = 0;
		for (int i = first.Get(c); i < lines.Size(); i++)
		{
			Array<String> t;
			lines[i].Split(t, " ", TOK_SKIPEMPTY);
			if (t.Size() < 9 || Name(t[0]) != c) break;
			int lo = 0;
			for (uint k = 0; k < t[2].Length(); k++) { int b = t[2].ByteAt(k) - 65; if (b >= 0 && b < 32) lo |= 1 << b; }
			eSpr.Push(Actor.GetSpriteIndex(Name(t[1]))); eLo.Push(lo); eFr.Push(t[2]);
			eSx.Push(t[3].ToDouble()); eSy.Push(t[4].ToDouble()); eSz.Push(t[5].ToDouble());
			eOx.Push(t[6].ToDouble()); eOy.Push(t[7].ToDouble()); eOz.Push(t[8].ToDouble());
			eHand.Push(t.Size() > 9 ? (t[9].ByteAt(0) == 0x48 ? 1 : 2) : 0);
			n++;
		}
		runAt.Insert(c, at); runN.Insert(c, n);
	}
	bool Find(Name c, SpriteID spr, int frame)
	{
		if (!first.CheckKey(c)) return false;
		if (!runAt.CheckKey(c)) Parse(c);
		int at = runAt.Get(c), end = at + runN.Get(c);
		String fr = "";
		if (frame < 0 || frame >= 32) fr = String.Format("%c", 65 + frame);
		for (int i = at; i < end; i++)
		{
			if (eSpr[i] != spr) continue;
			if (fr == "" ? (eLo[i] & (1 << frame)) == 0 : eFr[i].IndexOf(fr) < 0) continue;
			sc = (eSx[i], eSy[i], eSz[i]);
			off = (eOx[i], eOy[i], eOz[i]);
			hand = eHand[i];
			return true;
		}
		return false;
	}
}

class RSQTR_MirrorBody : EventHandler
{
	transient Array<RSQTR_HeldShow> shows;    // one per layer id with a model
	private transient Array<RSQTR_LayerMemo> memo;   // per layer id: the frame last looked up, and its block
	private transient RSQTR_LayerTable table;
	private transient int lastWant;            // 0 none yet (a new level or a load), 1 off, 2 on
	transient int handIn[2];                   // how many hands the stand-ins draw at each controller (0 the gun hand's, 1 the other's): rsqav/handler.zs leaves the body's own closed hand out of the mirror then

	override void WorldTick()
	{
		// (beside RSQ Tactical Rig the holsters are its own, rig.zs Outranked, but the body is this one, and so is what its hands hold)
		let p = players[consoleplayer];
		let pmo = p ? p.mo : null;
		// "the torso is on" is RSQ Avatar's own torso now (2026-12-21: it was the rig's, rsqtr_vest): the piece exists while it is worn
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		// (whether or not the holsters are on: 2026-12-22, with Holsters off the gun was missing from the mirror)
		bool want = pmo && pmo.health > 0 && av && av.parts[RSQAV_Handler.P_TORSO] != null;
		// THE RIG'S OWN MIRROR SHOWS WHAT YOU HOLD (owner 2026-12-15 03:42: "it would be extremely helpful if we could see
		// weapons in hand in mirror"): while the copy of you stands (RSQTR_Mirror.upTic: the Mirror, Show On My Body, the
		// Tutorial's figure) the stand-ins are made with the torso off too, and the copy wears their reflections
		// (mirror.zs Held). They are still seen by no one but a mirror; the sprite marine is hidden only with the torso on.
		let mir = RSQTR_Mirror(RSQTR_CvKeep.Handler("RSQTR_Mirror"));
		// WHAT YOU HOLD IS COPIED ONLY WHERE SOMETHING REFLECTS (2026-12-22): most maps have no mirror, and the copies cost a little every tic
		let wm = RSQAV_WallMirror(RSQTR_CvKeep.Handler("RSQAV_WallMirror"));
		bool held = (want && wm && wm.Any()) || (pmo && pmo.health > 0 && RSQTR_Rig.Flag("rsqtr_on", p, true) && mir && mir.upTic > 0 && level.maptime - mir.upTic <= 2);
		// WITH RS ENGINE'S OWN BODY WORN the engine draws the body and what it holds in every mirror, and in the floating copy (enginemirror.zs): nothing to stand in for.
		// An engine that has the body and not the copy: the stand-ins are there for the copy to look at, and in no mirror
		bool eb = held && av && av.EngineBody(pmo);
		if (eb && RSQTR_EngineMirror.Ask(pmo)) held = false;

		// THE SPRITE MARINE leaves the mirror while the torso stands in for it. Set when that
		// changes, and on the first tic of a level or a load (the pawn and its flag carry over
		// from the last level, and a save holds the flag), so it never sticks either way.
		if (pmo && lastWant != (want ? 2 : 1))
		{
			pmo.bINVISIBLEINMIRRORS = want;
			lastWant = want ? 2 : 1;
		}

		for (int i = 0; i < shows.Size(); i++) if (shows[i]) shows[i].used = false;
		handIn[0] = handIn[1] = 0;
		if (held)
		{
			if (!table) table = RSQTR_LayerTable.Load();
			bool steady = (p.WeaponState & WF_TWOHANDSTABILIZED) != 0;
			for (let s = p.psprites; s; s = s.Next)
			{
				if (s.ID >= PSprite.TARGETCENTER) break;
				if (!s.CurState || !s.Caller) continue;
				bool off = s.Caller == p.OffhandWeapon;
				if (steady && off) continue;          // the renderer hides the off hand's layers then
				// what it is for a mirror: a weapon can wear another class's models (Brutal Wolfenstein's Gun Look), and a hand that
				// bends has a frozen twin (its Moving Fingers). own.zs HeldAs
				Name cls; SpriteID spr; int fr;
				[cls, spr, fr, off] = RSQAV_Own.HeldAs(p, s, off);
				if (cls == 'None') continue;
				// the table is searched only when the layer's frame changes
				let m = MemoFor(s.ID);
				if (m.cls != cls || m.spr != spr || m.fr != fr)
				{
					m.cls = cls; m.spr = spr; m.fr = fr;
					m.ok = table.Find(cls, spr, fr);
					if (m.ok) { m.sc = table.sc; m.off = table.off; m.hand = table.hand; }
				}
				if (!m.ok) continue;                  // no model: a flat sprite is not stood in for
				if (m.hand == 2 && av && av.parts[(off == RSQTR_Body.LeftHanded()) ? RSQAV_Handler.P_HAND_R : RSQAV_Handler.P_HAND_L] != null) continue;      // the body shows its own hand there
				let sh = ShowFor(s.ID, pmo);
				if (!sh) continue;
				sh.Stand(pmo, s, off, m.sc, m.off, cls, spr, fr);
				sh.bINVISIBLEINMIRRORS = eb;
				if (m.hand == 1) handIn[off ? 1 : 0]++;
				sh.used = true;
			}
		}
		for (int i = 0; i < shows.Size(); i++) if (shows[i] && !shows[i].used) shows[i].bINVISIBLE = true;
	}

	private RSQTR_LayerMemo MemoFor(int id)
	{
		for (int i = 0; i < memo.Size(); i++) if (memo[i].id == id) return memo[i];
		let m = new("RSQTR_LayerMemo");
		m.id = id;
		memo.Push(m);
		return m;
	}

	private RSQTR_HeldShow ShowFor(int id, Actor pmo)
	{
		for (int i = 0; i < shows.Size(); i++) if (shows[i] && shows[i].layer == id) return shows[i];
		let sh = RSQTR_HeldShow(Actor.Spawn("RSQTR_HeldShow", pmo.pos));
		if (!sh) return null;
		sh.layer = id;
		shows.Push(sh);
		return sh;
	}
}

class RSQTR_LayerMemo play
{
	int id;
	Name cls;
	SpriteID spr;
	int fr;
	bool ok;
	int hand;
	Vector3 sc, off;
}

// A world copy of one psprite layer, seen only in mirrors.
class RSQTR_HeldShow : Actor
{
	int layer;
	bool used;
	bool offHand;      // the layer is the off hand's (Stand)
	Name wearing;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		+ONLYVISIBLEINMIRRORS
		+INTERPOLATEANGLES       // (as the arms have: without it a gun turned 35 times a second beside an arm that glided, 2026-12-22)
		Radius 1; Height 1;
	}
	States { Spawn: TNT1 A -1; Stop; }
	private bool turned;                 // the angles it had last tic are good: the next ones are the nearest of the two answers there are
	// this model with its X axis along F and its Y along L
	void Face(Vector3 F, Vector3 L, bool fresh)
	{
		double a, p, r;
		[a, p, r] = RSQAV_M.AxesToEuler(F, L, turned && !fresh, angle, pitch, roll);
		angle = a; pitch = p; roll = r;
		turned = true;
	}

	// The renderer's controller frame turned into the map: x right, y up, z back (GL axes,
	// hw_openxrdevice.cpp GetHandTransform: yaw, then pitch, then roll).
	static Vector3 Turn(double yaw, double pitch, double roll, Vector3 q)
	{
		double c = cos(roll), s = sin(roll);
		q = (q.x * c - q.y * s, q.x * s + q.y * c, q.z);
		c = cos(pitch); s = sin(pitch);
		q = (q.x, q.y * c - q.z * s, q.y * s + q.z * c);
		c = cos(yaw); s = sin(yaw);
		q = (q.x * c + q.z * s, q.y, -q.x * s + q.z * c);
		return (q.x, -q.z, q.y);                 // GL (x, up, -mapY) to map (x, y, z)
	}

	void Stand(PlayerPawn pmo, PSprite s, bool off, Vector3 sc, Vector3 ofs, Name cls, SpriteID spr, int fr)
	{
		let p = pmo.player;
		offHand = off;
		bool fresh = bINVISIBLE || cls != wearing;             // it was not here last tic: no gliding from where it was
		if (cls != wearing)
		{
			wearing = cls;
			A_ChangeModel(cls);
			SetModelFlag(MDL_USEACTORPITCH | MDL_USEACTORROLL);
		}
		sprite = spr;
		frame = fr;

		Vector3 at = off ? pmo.OffhandPos : pmo.AttackPos;
		double ya = off ? pmo.OffhandAngle : pmo.AttackAngle;
		double pi = off ? pmo.OffhandPitch : pmo.AttackPitch;
		double ro = -(off ? pmo.OffhandRoll : pmo.AttackRoll);
		// THE SAME HAND THE ARM WAS SOLVED FOR (2026-12-22, his PC: "some hands are disconnected from arms"). The fields above are the last frame's,
		// against another place of the body than this tic's; the arm has them put right, and a steadied gun's turn (rsqav/handler.zs)
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		int side = off == RSQTR_Body.LeftHanded() ? 0 : 1;             // 0 the right hand, 1 the left
		if (av && av.ctlTic == level.maptime + 1 && (side ? av.ctlHas1 : av.ctlHas0))
		{
			at = side ? av.ctlAt1 : av.ctlAt0;
			at.z /= RSQTR_Body.Ps();
			Vector3 e = side ? av.ctlE1 : av.ctlE0;
			ya = e.x - 90.0; pi = -e.y; ro = -e.z * RSQAV_M.ROLL_SIGN;
		}
		// the left controller's model is mirrored (hw_vrmodes.cpp GetWeaponTransform)
		let w = off ? p.OffhandWeapon : p.ReadyWeapon;
		bool rev = (off != RSQTR_Body.LeftHanded()) && (!w || !w.bNoAutoReverse);

		let cu = RSQTR_CvKeep.Find("vr_vunits_per_meter"), cw = RSQTR_CvKeep.Find("vr_weaponScale");
		double cm = (cu ? cu.GetFloat() : 34.0) * 0.01;    // map units per HUD model unit
		double k = cm * (cw ? cw.GetFloat() : 1.0);

		Vector3 R = Turn(ya, pi, ro, (1, 0, 0)), U = Turn(ya, pi, ro, (0, 1, 0)), B = Turn(ya, pi, ro, (0, 0, 1));
		double sg = sc.x * sc.y < 0 ? -1 : 1;
		Vector3 F = B * -sg;
		Vector3 L = rev ? R * -sg : R * sg;
		Vector3 Up = rev ? U : -U;
		Scale = (k, rev ? k : -k);
		Face(F, L, fresh);

		// where the renderer puts the model's offset point, less where the world would
		Vector3 cust = (vr_3dweaponOffsetX, vr_3dweaponOffsetY, vr_3dweaponOffsetZ);
		Vector3 q = (0, 5, 30) + (ofs.x, ofs.z, ofs.y) + (sc.x * -cust.x, sc.z * cust.y, sc.y * cust.z);
		if (rev) q.x = -q.x;
		Vector3 h = Turn(ya, pi, ro, q);
		h.z /= RSQTR_Body.Ps();
		Vector3 hud = at + h * cm;
		Vector3 wrl = (F * ofs.x + U * ofs.z + L * ofs.y) * k;
		RSQTR_Carry.Put(self, hud - wrl, !fresh);
		if (fresh) ClearInterpolation();
		Alpha = s.alpha;
		bINVISIBLE = false;
	}

	static double CVarF(Name n) { let c = RSQTR_CvKeep.Find(n); return c ? c.GetFloat() : 0; }
}
