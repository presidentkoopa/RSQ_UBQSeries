// RSQ_ArcadeSystems -- WHAT THERE IS TO DO IN THE BREAK ROOM (owner 2026-12-22 22:53: "brainstorm other things to do with the break room ...
// maybe we have a random monster in there as apunchying bag for players who want to let off some steam? the gunbench is a cool idea ... i
// wasn't keen on the crane game idea until now ... and an air hocket table would fuckin rule ... give it to a friendly chaingunner").
//
//   south wall, west to east   THE PUNCHING BAG (RSQAS_BagToy), a couch, an arcade cabinet (touch it: the ranking), the hall of the
//                              dead, THE GADGET MACHINE (RSQAS_GadgetToy), THE GUN BENCH (RSQAS_BenchToy)
//   by the green hall          THE CRANE (RSQAS_CraneToy)
//   west wall                  LUCKY CLAW, the bestiary (RSQAS_BestiaryToy), AIR HOCKEY: two monsters at it until he takes a paddle (RSQAS_HockeyToy)
//   east wall                  THE GUN KIOSK (RSQAS_GunKioskToy), the radio, THE KNIFE SWITCH by the red hall (RSQAS_SwitchToy)
//   by the red hall            THE BAR (RSQAS_BarToy); its window looks on the arena (RSQAS_ArenaToy). The couches, plants and lamps are RSQAS_LoungeToy
//
// The furniture is tools/arcade/props.py's. Every hand is read once a tic, here (RSQAS_ToyHands), and handed to each toy. Without a headset
// there is one hand, a little ahead of his eyes, and the use key is its grip and its push. Nothing here is in a savegame: Lay() puts it all
// up again. Not in a net game.
class RSQAS_Prop : RSQAS_CardGlyph { Default { -WALLSPRITE } }
class RSQAS_PropCab : RSQAS_Prop {}
class RSQAS_PropBench : RSQAS_Prop {}
class RSQAS_PropPad : RSQAS_Prop {}
class RSQAS_PropCrane : RSQAS_Prop {}
class RSQAS_PropStick : RSQAS_Prop {}
class RSQAS_PropButton : RSQAS_Prop {}
class RSQAS_PropButton2 : RSQAS_Prop {}
class RSQAS_PropCable : RSQAS_Prop {}
class RSQAS_PropClaw : RSQAS_Prop {}
class RSQAS_PropBeam : RSQAS_Prop {}
class RSQAS_PropTrolley : RSQAS_Prop {}
class RSQAS_PropGlass : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.8; } }
class RSQAS_PropHockey : RSQAS_Prop {}
class RSQAS_PropPuck : RSQAS_Prop {}
class RSQAS_PropMallet : RSQAS_Prop {}
class RSQAS_PropMallet2 : RSQAS_Prop {}
class RSQAS_ToyPic : RSQAS_CardGlyph { Default { -WALLSPRITE } }       // a picture that turns to him, standing on its own foot

// what a player cannot walk through, where a piece of furniture stands
class RSQAS_ToyBlock : Actor
{
	Default { Radius 12; Height 40; +SOLID +NOGRAVITY +DONTSPLASH +NOSAVEGAME }
	States { Spawn: TNT1 A -1; Stop; }
}

// THE HANDS, read once a tic
class RSQAS_ToyHands play
{
	PlayerPawn mo;
	bool vr, good[2], grip[2], press[2], wasGrip[2];
	Vector3 palm[2], going[2], rel1[2], rel2[2], way[2];
	double ang[2], pit[2], rol[2], lastAngle;        // as an actor's: the way he points, and down is plus
	bool on[32];                // which hand is on which thing already
	bool wanted[2];             // its grip was asked for last tic
	// CROSS-2, TABLE-3, TABLE-4, TABLE-X1 (code read 2026-12-24): A HAND HELD STILL IS NOT A SWING. A menu, a load, a turn and the engine's stand-in for the hands
	// all moved it from one tic to the next: for a tic or two after them a hand has no speed
	int seen, held, calm;       // the last tic looked at (gametic: it runs on in a menu); how long the stand-in has been there; tics for which a hand has no speed
	bool stand, turned;         // this tic: both hands are the engine's stand-in; he snap-turned
	Vector2 bodyWas, step1, step2;

	// once a tic, by whichever comes first: Read below, or the route map and the memory card, which feel a hand for themselves
	void Pulse(PlayerPawn who)
	{
		if (gametic == seen) return;
		if (calm > 0) calm--;
		if (gametic != seen + 1) calm = 3;                                      // (a menu or a load came between)
		seen = gametic;
		stand = false;
		if (who.OverrideAttackPosDir && who.AttackPos != who.OffhandPos) held = 0;
		else if (vr && held < 5) { held++; calm = 3; stand = true; }            // (both hands in his middle, hw_vrmodes.cpp 437. Not for ever: with no headset they may always be so)
		turned = abs(Actor.DeltaAngle(lastAngle, who.angle)) > 6;               // (a snap turn moves the hands without a swing)
		lastAngle = who.angle;
		if (turned) calm = max(calm, 2);                                        // (the hands may come a tic after the angle)
		step2 = step1; step1 = who.pos.xy - bodyWas; bodyWas = who.pos.xy;
		if (step1.Length() > 40) step1 = (0, 0);
	}
	// PC hangs a hand on the eye as last drawn, part of a step behind his feet (gl_openvr.cpp 1282): that much of its speed along his own way is not the hand's
	Vector3 Steady(Vector3 g)
	{
		Vector2 b = step1.Length() > step2.Length() ? step1 : step2;
		double l = b.Length();
		if (!vr || l < 0.5) return g;
		Vector2 u = b / l;
		double take = clamp(g.x * u.x + g.y * u.y, -0.25 * l, 0.25 * l);
		return (g.x - u.x * take, g.y - u.y * take, g.z);
	}
	// for the route map and the memory card (handboard.zs, memcard.zs Feel); null where the toys are not at work
	static RSQAS_ToyHands Now()
	{
		let ty = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		let hd = ty ? ty.hands : null;
		if (!hd || !hd.mo) return null;
		hd.Pulse(hd.mo);
		return hd;
	}

	void Read(PlayerPawn who)
	{
		mo = who;
		Pulse(mo);
		// (what was asked for is given back, or a grip would stay taken from his guns where nothing else gives it back: the route map only does while it hangs there)
		for (int i = 0; i < 2; i++) if (wanted[i]) { wanted[i] = false; RSQAS_Grips.Ready(i, false); }
		if (stand) { for (int i = 0; i < 2; i++) { going[i] = (0, 0, 0); press[i] = false; } return; }
		vr = mo.OverrideAttackPosDir;
		for (int i = 0; i < 2; i++)
		{
			if (!vr && i == 1) { good[i] = false; grip[i] = false; press[i] = false; continue; }
			Vector3 at;
			if (vr) { at = i ? mo.OffhandPos : mo.AttackPos; ang[i] = (i ? mo.OffhandAngle : mo.AttackAngle) + 90; pit[i] = -(i ? mo.OffhandPitch : mo.AttackPitch); rol[i] = i ? mo.OffhandRoll : mo.AttackRoll; }      // (the engine keeps a hand's yaw less 90, and up is plus: hw_openxrdevice.cpp 590)
			else { at = (mo.pos.xy, mo.player.viewz); ang[i] = mo.angle; pit[i] = mo.pitch; }
			way[i] = (cos(ang[i]) * cos(pit[i]), sin(ang[i]) * cos(pit[i]), -sin(pit[i]));
			palm[i] = at + way[i] * (vr ? 1.5 : 30);
			Vector3 rel = palm[i] - mo.pos;
			if (!good[i] || calm > 0) { rel1[i] = rel; rel2[i] = rel; }
			going[i] = turned ? (0, 0, 0) : (rel - rel2[i]) * 0.5;                 // over two tics: a slow frame gives one of them nothing
			if (going[i].Length() > 14) going[i] = (0, 0, 0);                    // tracking lost
			going[i] = Steady(going[i]);
			rel2[i] = rel1[i]; rel1[i] = rel;
			good[i] = true;
			grip[i] = vr ? RSQAS_Grips.Down(i) : (mo.player.cmd.buttons & BT_USE) != 0;
			press[i] = grip[i] && !wasGrip[i];
			wasGrip[i] = grip[i];
		}
	}
	// how far hand i is from a point (without a headset: how far his look passes it by, when it is in reach)
	double Off(int i, Vector3 at)
	{
		if (!good[i]) return 9999;
		if (vr) return (palm[i] - at).Length();
		Vector3 e = (mo.pos.xy, mo.player.viewz), d = at - e;
		double far = d dot way[i];
		if (far < 0 || far > 72) return 9999;
		return (d - way[i] * far).Length();
	}
	// a hand has just come onto this point (without a headset: use is pressed on it). `id` 0..15, one for each thing that is touched
	bool Touched(int i, Vector3 at, double near, int id)
	{
		bool now = Off(i, at) < near;
		int k = id * 2 + i;
		if (!vr) return now && press[i];
		bool fresh = now && !on[k];
		on[k] = now;
		return fresh;
	}
	// this hand could take hold here: its grip is ours while it is
	void Want(int i) { if (vr) { wanted[i] = true; RSQAS_Grips.Ready(i, true); } }

	// ---- THE HAND HE SEES STAYS ON WHAT HE HOLDS (owner 2026-12-23 09:28: "when we rack the pistol, our hand rides the slide"). RSQ Avatar draws it there: a
	// service found by the name (RSQ_HandHold; its contract is at the foot of Avatar/zscript/rsqav/handler.zs), asked again every tic. `at`: where the closed
	// fingers go round it; without `there` only the pose, the hand stays his. It turns as his own hand turns. While it is his the gun in that hand is put away.
	const FISTX = -0.7; const FISTZ = -0.8;         // the hollow of the closed hand, from the controller, along the aim and up (measured off models/rsqav/hand_r.md3)
	Actor mark[2];
	transient Array<Service> who2; transient bool looked;
	void Hold(int i, String pose, Vector3 at = (0, 0, 0), bool there = false)
	{
		if (!vr || !good[i]) return;
		if (!looked) { looked = true; let it = ServiceIterator.Find("RSQ_HandHold"); Service s; while (s = it.Next()) who2.Push(s); }
		if (who2.Size() == 0) return;
		if (there)
		{
			if (!mark[i]) mark[i] = Actor.Spawn("RSQAS_HoldMark", at, NO_REPLACE);
			if (!mark[i]) return;
			double a = ang[i], p = pit[i], r = rol[i];
			Vector3 z = (sin(p) * cos(a), sin(p) * sin(a), cos(p)) * cos(r) - (-sin(a), cos(a), 0) * sin(r);
			Vector3 o = way[i] * FISTX + z * FISTZ;
			mark[i].SetOrigin(at - (o.x, o.y, o.z / level.pixelstretch), false);
			mark[i].angle = a - 90; mark[i].pitch = -p; mark[i].roll = r;
		}
		for (int k = 0; k < who2.Size(); k++)
		{
			if (!who2[k]) continue;
			// (a thing just out of the drawn arm's reach, a paddle far up the table: the hand is his own again, but it has not let go: closed, and no gun in it)
			if (who2[k].GetInt("hold", pose, i, 0, there ? mark[i] : null) || (there && who2[k].GetInt("hold", pose, i, 0, null))) { RSQAS_HandsFull.Hide(mo, i); return; }
		}
	}
}
class RSQAS_HoldMark : Actor { Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOSAVEGAME Radius 1; Height 1; } States { Spawn: TNT1 A -1; Stop; } }

// THE GUN IS PUT AWAY while its hand holds something: everything that weapon draws (a set's own free hand too) is there and is not drawn, stands still, and does not
// fire. It is not taken off the player: RSQ Avatar's arms hang on the other hand's weapon and its picture. RSQ Avatar's own layers (71270 to 71279) are left alone.
// A layer's flags can only be set from a layer's own state, so this has one; and only a CustomInventory's state may be a layer's (RSQ Miniboss's RSQMB_WCItem
// does the same; as a plain Inventory it stopped the game, 2026-12-23).
class RSQAS_HandsFull : CustomInventory
{
	const LAYER = 71980;
	int till[2], idle;
	Array<PSprite> hid, shut, back; Array<int> whose;
	Default { +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE Inventory.MaxAmount 1; }
	static void Hide(PlayerPawn mo, int h)
	{
		let it = RSQAS_HandsFull(mo.FindInventory("RSQAS_HandsFull"));
		if (!it) { mo.GiveInventory("RSQAS_HandsFull", 1); it = RSQAS_HandsFull(mo.FindInventory("RSQAS_HandsFull")); }
		if (it) it.till[h] = level.maptime + 2;
	}
	override void Travelled() { Super.Travelled(); till[0] = till[1] = 0; }
	override void DoEffect()
	{
		Super.DoEffect();
		PlayerInfo p = Owner ? Owner.player : null;
		if (!p) return;
		idle++;
		for (int h = 0; h < 2; h++)
		{
			Weapon w = h ? p.OffhandWeapon : p.ReadyWeapon;
			bool on = till[h] >= level.maptime && till[h] <= level.maptime + 2 && w;
			if (on)
			{
				idle = 0;
				for (PSprite ps = p.psprites; ps; ps = ps.Next)
				{
					if (ps.Caller != w || (ps.ID >= 71270 && ps.ID < 71280)) continue;
					int k = 0; while (k < hid.Size() && hid[k] != ps) k++;
					if (k == hid.Size()) { hid.Push(ps); whose.Push(h); shut.Push(ps); }
					if (ps.Tics >= 0) ps.Tics = 2;
				}
				if (h) p.WeaponState &= ~(WF_OFFHANDREADY | WF_OFFHANDREADYALT); else p.WeaponState &= ~(WF_WEAPONREADY | WF_WEAPONREADYALT);
			}
			else for (int k = hid.Size() - 1; k >= 0; k--) if (whose[k] == h) { if (hid[k]) back.Push(hid[k]); hid.Delete(k); whose.Delete(k); }
		}
		if (shut.Size() + back.Size() > 0) { if (!p.FindPSprite(LAYER)) p.SetPSprite(LAYER, FindState("Work"), false, self); idle = 0; }
		else if (idle > 35) { if (p.FindPSprite(LAYER)) p.SetPSprite(LAYER, null); Destroy(); }
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Use:
		TNT1 A 0;
		Fail;
	Work:
		TNT1 A 1
		{
			let it = RSQAS_HandsFull(invoker);
			if (!it) return;
			for (int i = 0; i < it.shut.Size(); i++) if (it.shut[i]) { A_OverlayFlags(it.shut[i].ID, PSPF_RENDERSTYLE | PSPF_FORCESTYLE, true); A_OverlayRenderStyle(it.shut[i].ID, STYLE_None); }
			for (int i = 0; i < it.back.Size(); i++) if (it.back[i]) A_OverlayFlags(it.back[i].ID, PSPF_RENDERSTYLE | PSPF_FORCESTYLE, false);
			it.shut.Clear(); it.back.Clear();
		}
		Loop;
	}
}

// A MONSTER'S PICTURE that goes through a monster's own frames
class RSQAS_Puppet play
{
	Actor mo;
	class<Actor> kind;
	State cur;
	int left;
	bool ended;
	double hang; bool flies;                        // how far this picture hangs under its own foot, in its dots; and whether he is one who hovers

	// OUT OF THE FLOOR (owner 2026-12-24 15:15: "some monsters are in the floor"). Doom's monsters are drawn four or five dots lower than they stand. In a map the engine lifts a real
	// monster's picture out (hw_sprites.cpp PerformSpriteClipAdjustment); these are pictures only, and it does not. So it is done here, for the eye alone (WorldOffset): where he stands does
	// not change, so whatever is reckoned from his place stays right. Only for one whose feet are on the floor, not on a stool or in the air.
	void Feet()
	{
		if (!mo) return;
		double up = flies || abs(mo.pos.z - mo.CurSector.floorplane.ZAtPoint(mo.pos.xy)) > 1.0 ? 0 : hang * abs(mo.scale.y);
		mo.WorldOffset = (mo.WorldOffset.xy, up);
	}

	static RSQAS_Puppet Make(String what, Vector3 at, double size)
	{
		class<Actor> c = RSQAS_Game.Here(what);
		if (!c) return null;
		class<Actor> r = Actor.GetReplacement(c);
		let p = new("RSQAS_Puppet");
		p.mo = Actor.Spawn("RSQAS_ToyPic", at, NO_REPLACE);
		if (!p.mo) return null;
		p.kind = r ? r : c;
		if (!p.Go(p.Of("See")) && !p.Go(p.Of("Spawn"))) { p.kind = c; if (!p.Go(p.Of("See"))) p.Go(p.Of("Spawn")); }
		let d = GetDefaultByType(p.kind);
		p.mo.scale = (d.scale.x * size, d.scale.y * size);
		p.flies = d.bFloat || d.bNoGravity;
		p.Feet();
		return p;
	}
	State Of(StateLabel l) { return kind ? GetDefaultByType(kind).FindState(l) : null; }
	bool Go(State s)
	{
		if (!s) return false;
		State old = cur;
		cur = s; ended = false;
		if (Frame()) return true;
		cur = old;
		return false;
	}
	bool Frame()                                    // the first picture from here on that shows something
	{
		for (int i = 0; i < 16 && cur; i++)
		{
			TextureID x; bool fl;
			[x, fl] = RSQAS_Look.Of(cur, 0);
			int w = 0, h = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (cur.Tics != 0 && w > 4)
			{
				if (mo) { mo.picnum = x; mo.bXFlip = fl; }
				Vector2 sz = TexMan.GetScaledSize(x), o = TexMan.GetScaledOffset(x);
				hang = max(0, sz.y - o.y);
				Feet();
				left = cur.Tics < 0 ? 100000 : clamp(cur.Tics, 2, 20);
				return true;
			}
			cur = cur.NextState;
		}
		return false;
	}
	void Step()
	{
		Feet();                                     // (his size and his place may have changed since: he dances, he sits down)
		if (ended || !cur || --left > 0) return;
		cur = cur.NextState;
		if (!cur || !Frame()) ended = true;
	}
	void Wipe() { if (mo) mo.Destroy(); }
}

class RSQAS_Toy play
{
	// another mod's service. By its own name at once; only when no class has that name is the list of all of them walked, as it always was before (some 170 times the work)
	static Service Svc(String n)
	{
		class<Service> c = n;
		if (c) { let s = Service.Find(c); if (s) return s; }
		let it = ServiceIterator.Find(n);
		return it ? it.Next() : null;
	}
	RSQAS_Toys room;
	Array<Actor> all;
	RSQAS_Page page;
	Array<Actor> sign;
	bool shut, taken;                           // out of order; somebody else is at it (order.zs sets them, each toy's own Step reads them)
	virtual bool Mark(int n, bool s, bool t) { shut = s; taken = t; return true; }          // n: which alley or lane of it, for a toy that has several and keeps this itself; false: not that one
	virtual void Bowled(int n, int how, bool his) {}          // on bowling lane n: 1 a strike, 2 a spare, 3 a ball in the gutter (bowling.zs tells every toy)
	Actor Put(class<Actor> c, Vector3 at, double a = 0) { let g = Actor.Spawn(c, at, NO_REPLACE); if (g) { g.angle = a; all.Push(g); } return g; }
	void Block(double x, double y, double r, double h) { let b = Actor.Spawn("RSQAS_ToyBlock", (x, y, 0), NO_REPLACE); if (b) { b.A_SetSize(r, h); all.Push(b); } }
	Actor Pic(String tex, Vector3 at, double sc)
	{
		TextureID x = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		if (!x.IsValid()) return null;
		let g = Actor.Spawn("RSQAS_ToyPic", at, NO_REPLACE);
		if (g) { g.picnum = x; g.scale = (sc, sc); all.Push(g); }
		return g;
	}
	void Say(String s, Actor who = null) { let a = who ? who : (all.Size() ? all[0] : null); if (a) a.A_StartSound(s, CHAN_AUTO); }
	void Write(Vector3 at, double facing)
	{
		page = new("RSQAS_Page");
		page.mid = at; page.near = (cos(facing), sin(facing)); page.right = (-sin(facing), cos(facing)); page.facing = facing;
		page.size = 1; page.eye = 0; page.stretch = level.pixelstretch;
	}
	void Rub() { for (int i = 0; i < sign.Size(); i++) if (sign[i]) sign[i].Destroy(); sign.Clear(); }
	// ANOTHER MOD'S BODY IN A PLACE OF IT (seats.zs): a game that has places answers these
	RSQAS_Seat sitter[2];
	virtual int HisSeat() { return -1; }                    // the player's own, -1 none
	virtual bool SeatFree(int s) { return false; }
	virtual bool SitDown(int s, Actor who) { return false; }
	virtual void StandUp(int s) { if (sitter[s]) sitter[s].Gone(); sitter[s] = null; }
	virtual void Lay() {}
	virtual void Step(RSQAS_ToyHands h) {}
	virtual void Wipe() { Rub(); for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].Destroy(); all.Clear(); }
	// the picture an item lies on the floor with
	static TextureID ItemPic(String what)
	{
		TextureID x; bool fl;
		class<Actor> c = RSQAS_Game.Here(what);
		if (!c) return x;
		for (int k = 0; k < 2; k++)
		{
			class<Actor> r = k ? c : Actor.GetReplacement(c);
			State s = r ? GetDefaultByType(r).SpawnState : null;
			for (int i = 0; i < 4 && s; i++)
			{
				[x, fl] = RSQAS_Look.Of(s, 0);
				int w = 0, h = 0;
				if (x.IsValid()) [w, h] = TexMan.GetSize(x);
				if (w > 4) return x;
				s = s.NextState;
			}
		}
		return x;
	}
}

// ---- THE PUNCHING BAG: a monster, a different one each time, that stands there and takes it. Fists, guns, anything. Beaten to death it falls
// as it falls in the game, and another walks up. Over its head: how hard the last one was; under that, in yellow, the hardest there has been.
class RSQAS_Bag : Actor
{
	Default { Health 100000; Radius 20; Height 56; Mass 100000; +SOLID +SHOOTABLE +NOBLOOD +DONTTHRUST +NEVERTARGET +NOSAVEGAME +DONTSPLASH }
	States { Spawn: TNT1 A -1; Stop; }
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (r && r.bagToy && damage > 0) r.bagToy.Hit(damage, inflictor && inflictor != source ? inflictor.vel.xy : (0, 0));
		return 0;
	}
}
class RSQAS_BagToy : RSQAS_Toy
{
	const BAGX = 244.0; const BAGY = -150.0;
	const HARD = 1.1;           // a hand going this far in a tic is a punch
	const BESTVAR = "rsqas_punch";
	RSQAS_Bag body;
	RSQAS_Puppet pup;
	Vector2 knock, shove;
	int hp, calm, sum, sumAt, down, cool[2];
	String kindNow;

	override void Lay()
	{
		Write((BAGX, BAGY, 0), 45);
		Fresh();
	}
	void Fresh()
	{
		static const String KINDS[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Cacodemon", "HellKnight", "BaronOfHell", "Revenant", "Fatso", "Archvile", "Cyberdemon" };
		if (pup) pup.Wipe();
		if (body) body.Destroy();
		String k = KINDS[Random[rsqastoy](0, 11)];
		if (k == kindNow) k = "DoomImp";
		TextureID have = RSQAS_Toy.ItemPic(k);
		if (!have.IsValid()) k = kindNow == "DoomImp" ? "ZombieMan" : "DoomImp";              // (Doom 1 has no pictures of Doom 2's)
		kindNow = k;
		pup = RSQAS_Puppet.Make(k, (BAGX, BAGY, 0), 1.0);
		body = RSQAS_Bag(Actor.Spawn("RSQAS_Bag", (BAGX, BAGY, 0), NO_REPLACE));
		if (!pup || !body) return;
		let d = GetDefaultByType(pup.kind);
		body.A_SetSize(clamp(d.radius, 16, 34), clamp(d.height, 40, 110));
		hp = clamp(d.health, 60, 1500);
		down = 0; knock = (0, 0); shove = (0, 0);
	}
	void Hit(int n, Vector2 dir)
	{
		if (!pup || down) return;
		n = min(n, 9999);
		if (dir.Length() > 0.1) shove += dir / dir.Length() * clamp(n * 0.12, 1.0, 7.0);
		sum = level.maptime - sumAt < 4 ? sum + n : n;                         // a shotgun's pellets are one blow
		sumAt = level.maptime;
		hp -= n;
		let cv = CVar.FindCVar(BESTVAR);
		if (cv && sum > cv.GetInt()) cv.SetInt(sum);
		Rub();
		String s = String.Format("%d", sum), b = String.Format("%d", cv ? cv.GetInt() : sum);
		double top = body ? body.height + 26 : 90;
		page.Text(s, "R", 0.9, -int(s.Length()) * 7.2, top + 14, 0, sign);
		page.Text(b, "Y", 0.45, -int(b.Length()) * 3.6, top, 0, sign);
		let d = GetDefaultByType(pup.kind);
		if (hp <= 0)
		{
			down = 1;
			if (!pup.Go(pup.Of("Death"))) pup.ended = true;
			if (pup.mo) pup.mo.A_StartSound(d.DeathSound, CHAN_VOICE);
			if (body) body.bSolid = false;
			return;
		}
		pup.Go(pup.Of("Pain"));
		calm = 12;
		if (pup.mo) pup.mo.A_StartSound(d.PainSound, CHAN_VOICE);
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (!pup || !pup.mo || !body) return;
		pup.Step();
		if (down) { down++; if (down > 35 * 4) { Rub(); Fresh(); } return; }
		if (calm > 0 && --calm == 0) pup.Go(pup.Of("See"));
		if (pup.ended) pup.Go(pup.Of("See"));
		knock += shove; shove = shove * 0.78 - knock * 0.10;
		pup.mo.SetOrigin((BAGX + knock.x, BAGY + knock.y, 0), true);
		if (sign.Size() && level.maptime - sumAt > 35 * 6) Rub();
		for (int i = 0; i < 2; i++)
		{
			if (cool[i] > 0) { cool[i]--; continue; }
			if (!h.good[i]) continue;
			double go = h.going[i].Length();
			if (!h.vr) { if (!h.press[i] || (h.palm[i].xy - (BAGX, BAGY)).Length() > body.radius + 26) continue; go = 2.0; }
			else if (go < HARD || (h.palm[i].xy - (BAGX, BAGY)).Length() > body.radius + 5 || h.palm[i].z < 4 || h.palm[i].z > body.height + 6) continue;
			cool[i] = 9;
			pup.mo.A_StartSound("rsqas/bag", CHAN_AUTO, 0, clamp(0.4 + go * 0.2, 0.5, 1.0));
			Hit(int(go * go * 9) + 1, h.vr ? h.going[i].xy : h.way[i].xy);
		}
	}
	override void Wipe() { if (pup) pup.Wipe(); if (body) body.Destroy(); Super.Wipe(); }
}

// ---- (THE CRANE, LUCKY CLAW, is claw.zs)

// ---- (AIR HOCKEY is hockey.zs)

// ---- THE GUN BENCH (owner, 09:09: "a fun interface in the break room where you could better examine your weapons?"; 22:53, of the UAC rifle: "our gold
// standard for all weaponsets, so it might be an angle to introduce things like weapon customization").
// One of his guns floats over the bench, turning: the gun itself, whatever set it is from. The two gold pads go through what he carries. Take hold of
// it and it turns with the hand; carry it off and it is the gun in his hand. On the board behind: its name, and with Gun Bonsai VR its level and
// how far it is to the next.
// ATTACHMENTS: any gun whose set answers a ForgeBenchService (the UAC rifle does; Forge 2 can give every set it makes one) has a line on the board for
// each place it can take something: touch the line, and the next thing he has goes on there.
//   GetInt("places", gun) a bit for each place he has something for; GetString("on", gun, place) what is on it; GetInt("next", gun, place) the next one goes on
class RSQAS_BenchToy : RSQAS_Toy
{
	const BNX = 330.0; const BNY = -240.0;
	const GUNZ = 34.0;
	Actor gun;
	Weapon shown;
	int which, hand, spin, looked;
	bool carried;
	Array<int> place;           // the attachment lines on the board, top to bottom
	// RIP'S GUNS COME AFTER HIS OWN (the owner, 2026-12-25: his yes), with RSQ Companion loaded, asked by name: RSQCO_Service "gun.class", "gun.object", "offer". Which of
	// Rip's this is, -1 one of his own. A gun of Rip's is only shown; one of his own, carried off the bench to Rip's chest and let go there, is the gun Rip has from then on
	int ripGun; String ripClass;

	override void Lay()
	{
		Put("RSQAS_PropBench", (BNX, BNY, 0));
		Put("RSQAS_PropPad", (BNX + 34, BNY + 4, 25)); Put("RSQAS_PropPad", (BNX - 34, BNY + 4, 25));
		for (int i = -1; i <= 1; i++) Block(BNX + i * 30, BNY + 1, 14, 26);
		Write((BNX, BNY - 9.4, 0), 90);
		hand = -1; which = 0; shown = null; ripGun = -1;
	}
	// a gun that can be shown: it has a picture or a model to lie on the floor with
	static bool Shows(Inventory v)
	{
		let w = Weapon(v);
		if (!w || w.bPowered_Up) return false;
		String n = w.GetClassName();
		TextureID x = RSQAS_Toy.ItemPic(n);
		return x.IsValid();
	}
	Weapon Nth(PlayerPawn mo, int n)
	{
		int k = 0;
		Weapon first;
		for (let v = mo.Inv; v; v = v.Inv)
		{
			if (!Shows(v)) continue;
			let w = Weapon(v);
			if (!first) first = w;
			if (k == n) return w;
			k++;
		}
		which = 0;
		return first;
	}
	// Rip's guns, one after another; "" no more of them
	static String RipHas(int k)
	{
		let r = Ask("RSQCO_Service");
		return r && r.GetInt("here") == 1 ? r.GetString("gun.class", "", k) : "";
	}
	void TakeRip(int k)
	{
		ripGun = k; ripClass = RipHas(k); shown = null;
		if (gun) gun.Destroy();
		gun = null;
		class<Actor> gc = ripClass;
		Rub(); place.Clear();
		if (!gc) { ripGun = -1; return; }
		gun = Actor.Spawn(gc, (BNX, BNY + 3, GUNZ), NO_REPLACE);
		if (gun) { gun.bSpecial = false; gun.bNoGravity = true; gun.bDropped = false; gun.vel = (0, 0, 0); gun.bNoInteraction = true; }
		String nm = GetDefaultByType(gc).GetTag();
		double sc = min(0.42, 80.0 / (16.0 * max(1, int(nm.Length()))));
		page.Text(nm, "W", sc, -int(nm.Length()) * 8 * sc, 64, 1, sign);
		page.Text("RIP", "G", 0.22, 27, 47, 1, sign);                    // (beside the gun: it lay across it, play5)
		let r = Ask("RSQCO_Service"); let gb = Ask("RSQGB_Service");
		Object rec = r ? r.GetObject("gun.object", "", k) : null;
		int lv = gb && rec ? gb.GetInt("friend.level", "", consoleplayer, 0, rec) : -1;
		if (lv < 0) return;
		page.Text(String.Format("%d", lv), "Y", 0.5, -40, 56, 1, sign);
		double xp = clamp(gb.GetInt("friend.xp.permille", "", consoleplayer, 0, rec) / 1000.0, 0.0, 1.0);
		let b = page.Flat("graphics/rsqas/RQSC07.png", -22, 54, 0.6, 62, 3); if (b) sign.Push(b);
		if (xp > 0.01) { b = page.Flat("graphics/rsqas/RQSC02.png", -22, 54, 1, 62 * xp, 3); if (b) sign.Push(b); }
	}
	void Take(PlayerPawn mo, int by)
	{
		int n = 0, more = 0;
		for (let v = mo.Inv; v; v = v.Inv) if (Shows(v)) n++;
		while (more < 4 && RipHas(more) != "") more++;
		if (n + more < 1) { if (gun) gun.Destroy(); gun = null; shown = null; ripGun = -1; Rub(); return; }
		which = (which + by + n + more) % (n + more);
		if (which >= n) { TakeRip(which - n); return; }
		ripGun = -1;
		shown = Nth(mo, which);
		if (gun) gun.Destroy();
		gun = null;
		if (!shown) return;
		Name gn = shown.GetClassName();
		class<Actor> gc = gn;
		if (!gc) return;
		gun = Actor.Spawn(gc, (BNX, BNY + 3, GUNZ), NO_REPLACE);
		if (gun) { gun.bSpecial = false; gun.bNoGravity = true; gun.bDropped = false; gun.vel = (0, 0, 0); gun.bNoInteraction = true; }          // GOLD-1 (code read 2026-12-24): the bench's own hand moves it; no hand of RSQ Distance Grab's takes it
		Tell();
	}
	static Service Ask(String nm) { return RSQAS_Toy.Svc(nm); }
	Service Bench(out int bits)
	{
		let it = ServiceIterator.Find("ForgeBenchService");
		Service s;
		while (s = it.Next()) { bits = s.GetInt("places", "", 0, 0, shown); if (bits) return s; }
		bits = 0;
		return null;
	}
	void Tell()
	{
		Rub(); place.Clear();
		if (!shown) return;
		String nm = shown.GetTag();
		double sc = min(0.42, 80.0 / (16.0 * max(1, int(nm.Length()))));
		page.Text(nm, "W", sc, -int(nm.Length()) * 8 * sc, 64, 1, sign);
		let gb = Ask("RSQ_MeleeUpgradeService");
		int lv = gb ? gb.GetInt("weapon.level", "", 0, 0, shown) : -1;
		if (lv >= 0)
		{
			String l = String.Format("%d", lv);
			page.Text(l, "Y", 0.5, -40, 56, 1, sign);
			double xp = clamp(gb.GetInt("weapon.xp", "", 0, 0, shown) / 1000.0, 0.0, 1.0);
			let b = page.Flat("graphics/rsqas/RQSC07.png", -22, 54, 0.6, 62, 3); if (b) sign.Push(b);
			if (xp > 0.01) { b = page.Flat("graphics/rsqas/RQSC02.png", -22, 54, 1, 62 * xp, 3); if (b) sign.Push(b); }
		}
		int bits; Service s; s = Bench(bits);
		int lines = 0;
		for (int i = 0; i < 9; i++) if (bits & (1 << i)) lines++;
		drop = lines > 8 ? 4.7 : 5.6;          // nine lines: the fifth row would sink behind the bench's top
		for (int i = 0; i < 9 && s; i++)       // (place 8 is the front end, what the other hand holds)
		{
			if (!(bits & (1 << i))) continue;
			String on = s.GetString("on", "", i, 0, shown);
			double z = LineZ(place.Size()), x = LineX(place.Size());
			let b = page.Flat(on == "" ? "graphics/rsqas/RQSC07.png" : "graphics/rsqas/RQSC09.png", x, z, 0.6, 42, 4.4); if (b) sign.Push(b);
			double k = min(0.2, 40.0 / (16.0 * max(1, int(on.Length()))));
			if (on != "") page.Text(on, "W", k, x + 1, z - 0.8, 1.2, sign);
			place.Push(i);
		}
	}
	double drop;                // from one row of lines to the next
	double LineZ(int n) { return 49.0 - (n / 2) * drop; }
	double LineX(int n) { return n % 2 ? 1.0 : -43.0; }
	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		bool here = (mo.pos.xy - (BNX, BNY + 30)).Length() < 90;
		if (ripGun >= 0) { if (++looked % 35 == 1 && hand < 0 && (!gun || RipHas(ripGun) != ripClass)) Take(mo, 0); if (!gun) return; }
		else if (!shown || shown.owner != mo || !gun) { if (++looked % 20 == 1) Take(mo, 0); if (!gun) return; }
		if (here && hand < 0)
			for (int i = 0; i < 2; i++)
			{
				// (as he faces the bench his left is the east end)
				if (h.Touched(i, (BNX + 34, BNY + 4, 27), 5, 1)) { Take(mo, -1); Say("rsqas/bench"); return; }
				if (h.Touched(i, (BNX - 34, BNY + 4, 27), 5, 2)) { Take(mo, 1); Say("rsqas/bench"); return; }
				for (int k = 0; k < place.Size(); k++)
				{
					if (!h.Touched(i, page.At(LineX(k) + 21, LineZ(k) - 2.2, 3), 4.2 * drop / 5.6, 3 + k)) continue;
					int bits; Service s; s = Bench(bits);
					if (s && s.GetInt("next", "", place[k], 0, shown)) { Say("rsqas/bench"); Tell(); }
					return;
				}
				if (h.Off(i, gun.pos + (0, 0, 2)) < 11)
				{
					h.Want(i);
					if (h.press[i]) { hand = i; carried = false; Say("rsqas/bench"); break; }
				}
			}
		if (hand >= 0)
		{
			gun.SetOrigin(h.palm[hand] - (0, 0, 2), true);
			gun.angle = h.ang[hand]; gun.pitch = h.pit[hand];
			carried = (gun.pos.xy - (BNX, BNY + 3)).Length() > 34;
			if (h.grip[hand]) { h.Want(hand); return; }
			hand = -1;
			let r = shown ? Ask("RSQCO_Service") : null;
			if (r && r.GetInt("offer", "", 0, 0, gun, shown.GetClassName()) == 1) Say("rsqas/bench");         // (at Rip's chest: he has one like it now)
			else if (carried && shown) mo.player.PendingWeapon = shown;
			gun.pitch = 0;
		}
		spin++;
		Vector3 to = (BNX, BNY + 3, GUNZ + 1.2 * sin(spin * 3.0));
		gun.vel = (0, 0, 0);
		gun.SetOrigin(gun.pos + (to - gun.pos) * 0.25, true);
		gun.angle += 1.4;
	}
	override void Wipe() { if (gun) gun.Destroy(); Super.Wipe(); }
}

// ---- THE REST OF THE FURNITURE
class RSQAS_CornerToy : RSQAS_Toy
{
	const CAX = -152.0; const WALLY = -242.0;
	RSQAS_Puppet pup;
	double walk;
	override void Lay()
	{
		Put("RSQAS_PropCab", (CAX, WALLY, 0)); Block(CAX, WALLY, 13, 54);
		static const String WHO[] = { "ZombieMan", "DoomImp", "Demon", "Revenant", "HellKnight", "ChaingunGuy" };
		String k = WHO[Random[rsqastoy](0, 5)];
		TextureID have = RSQAS_Toy.ItemPic(k);
		if (!have.IsValid()) k = "DoomImp";
		pup = RSQAS_Puppet.Make(k, (CAX, WALLY - 1.5, 28), 0.22);
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (pup && pup.mo)                          // the game nobody is playing
		{
			pup.Step();
			if (pup.ended) pup.Go(pup.Of("See"));
			walk += 2.2;
			pup.mo.SetOrigin((CAX + 5.5 * sin(walk), WALLY - 1.5, 28), true);
		}
		for (int i = 0; i < 2; i++)
		{
			if (h.Touched(i, (CAX, WALLY + 6, 28), 9, 12)) EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_ranking");
		}
	}
	override void Wipe() { if (pup) pup.Wipe(); Super.Wipe(); }
}

class RSQAS_Toys : EventHandler
{
	transient RSQAS_Handler roomH;      // found once, not every tic on every map (code read 2026-12-23)
	Array<RSQAS_Toy> toys;
	RSQAS_BagToy bagToy;
	RSQAS_ToyHands hands;
	bool up;
	const SIDE_ROOMS = 0;       // 1: the bar, arena, lounge, bowling room, bathrooms and road are in the map (mkroom.py SIDE_ROOMS) and what stands in them is laid

	override void OnRegister() { SetOrder(-5); }        // before RSQ Avatar's: a hand it draws on a thing is told where the thing is this tic
	override void WorldLoaded(WorldEvent e) { if (!e.IsSaveGame) { toys.Clear(); bagToy = null; up = false; } }
	void Add(RSQAS_Toy t) { t.room = self; toys.Push(t); t.Lay(); }
	void Lay()
	{
		hands = new("RSQAS_ToyHands");
		bagToy = new("RSQAS_BagToy");
		// (THE PUNCHING BAG is out: he took it off the plan, 2026-12-24 07:24. Its class stays; Add(bagToy) here brings it back)
		// THE CLEAN ROOM (owner 2026-12-26: "keep the main room w holograms, and tunnels, otherwise, streamline that shit"; he picked the plan with only what a run uses).
		// SIDE_ROOMS 0: the map is the main room and its halls (tools/arcade/mkroom.py SIDE_ROOMS, the same switch), and only CLEAN is laid. 1: all of it, as on 2026-12-25.
		static const String CLEAN[] = { "RSQAS_CornerToy", "RSQAS_PassToy", "RSQAS_BestiaryToy", "RSQAS_AmbienceToy", "RSQAS_SecretToy", "RSQAS_StoneToy", "RSQAS_GadgetToy", "RSQAS_GunKioskToy", "RSQAS_SwitchToy", "RSQAS_PartsToy", "RSQAS_LockersToy" };
		static const String MORE[] = { "RSQAS_BenchToy", "RSQAS_CraneToy", "RSQAS_ArenaToy", "RSQAS_HockeyToy", "RSQAS_PoolToy", "RSQAS_BowlToy", "RSQAS_SkiToy", "RSQAS_BarToy", "RSQAS_LoungeToy", "RSQAS_BathToy", "RSQAS_PokerToy", "RSQAS_WindowToy", "RSQAS_SmokeToy", "RSQAS_FanToy", "RSQAS_NutToy", "RSQAS_SoulToy", "RSQAS_PinkyToy", "RSQAS_CacoToy", "RSQAS_CheerToy", "RSQAS_StuckToy", "RSQAS_DanceToy", "RSQAS_ClutterToy", "RSQAS_OrderToy", "RSQAS_ChatterToy" };                 // (theirs are later files: by name)
		for (int i = 0; i < CLEAN.Size(); i++) { class<RSQAS_Toy> c = CLEAN[i]; if (c) { let t = RSQAS_Toy(new(c)); if (t) Add(t); } }
		if (SIDE_ROOMS) for (int i = 0; i < MORE.Size(); i++) { class<RSQAS_Toy> c = MORE[i]; if (c) { let t = RSQAS_Toy(new(c)); if (t) Add(t); } }
		up = true;
	}
	// a room loaded from a save: what each had used up stays used up
	void Again()
	{
		if (!up) return;
		for (int i = 0; i < toys.Size(); i++) { toys[i].Wipe(); toys[i].Lay(); }
	}
	override void WorldTick()
	{
		if (multiplayer) return;
		if (!roomH) roomH = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		let h = roomH;
		if (!h || !h.inRoom || h.leaving) return;
		if (!up) { if (level.maptime >= 6) Lay(); return; }
		let mo = players[consoleplayer].mo;
		if (!mo || mo.health <= 0) return;
		hands.Read(mo);
		for (int i = 0; i < toys.Size(); i++) toys[i].Step(hands);
	}
	override void InterfaceProcess(ConsoleEvent e)
	{
		if (e.Name ~== "rsqas_ranking") Menu.SetMenu('RSQAS_Ranking');
		else if (e.Name ~== "rsqas_passpage") Menu.SetMenu('RSQAS_PassShot');
	}
}
