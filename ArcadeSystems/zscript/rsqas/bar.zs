// RSQ_ArcadeSystems -- THE BAR (owner 2026-12-23 00:21, with his photographs: "what does this get us out of the forge? a bar? chairs? a PoS system?"; 01:07:
// "what happeend to the bar i asked for twice"; 01:12: "yeah and some neon glassware for the drinks, lol"; 01:16: "i would nthink people at the bar wouild want to
// watrch the fight?"). The models are tools/arcade/forge/bar.py's, the little pictures tools/arcade/bar_art.py's. NO WORDS in here: a drink's work and a price are drawn.
//
//   THIRTEEN GLASSES  one a monster tier, on the counter. Take hold of one, bring it to the mouth and tip it. The first of a visit is on the house, then gold.
//                     Let go over the counter: it stands. Let go anywhere else: it falls, and breaks. Each is there once, until the bartender pours it again.
//   WHAT THEY DO      RSQAS_Buzz, below: small things, the tier's own nature turned round, for the next map only.
//   THE BARTENDER     a monster. He wipes, fetches the empties, pours, and slides a glass along to a man who stands at a stool.
//                     (12:06: "craft cocktails") What he pours he makes: shaken, strained into the glass, something on the rim; three seconds of it (Mix). Press while he is
//                     at it, an empty hand over the counter, and he hurries.
//   THE REGULARS      (01:31: "as long as you can get a bartender back there and a few weirdos hanging out, im happy") two to four, others every visit, of any tier,
//                     each with one odd habit (RSQAS_BarFolk, EOdd). They drink; you may drink theirs, and they mind.
//   THE FIGHT         behind the glass of the south wall is the arena (arena.zs). They sit with their backs to it and watch the two screens over the bottles; at the
//                     bell, and at a big moment, some spin round to see it for themselves. The booths face it. Each has a side.
//   THE BETS          are laid with the bartender, on two coasters (arena.zs has the coins): he comes when a hand is on one, leans in, takes them up, pays them out.
//   THE REGISTER      touch the glass of it: ching, the drawer, and four things to buy. Touch one.
//   THE STOOLS        turn, when walked past or pushed.
// WHERE IT STANDS (01:46: "make it half octoagon off the bar, large, across from the bar so the abrtender and customers can watch"; /lanes BARROOM.md): everything on
// and round the counter is reckoned in THE BAR'S OWN FRAME: x across it, + the bartender's side, - the customers'; y along it, + toward its closed end; the middle of
// the model is 0, 0. ToRoom() puts that into the room, ToBar() brings it back. To move the bar, change BARX, BARY, BARTURN and nothing else.
// Without RSQ Score there is no gold: three drinks and one thing from the register a visit.

class RSQAS_PropBar : RSQAS_Prop {}
class RSQAS_PropBooth : RSQAS_Prop {}
class RSQAS_PropStool : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropRegister : RSQAS_Prop {}                                // frame A shut, B C D the drawer coming out
class RSQAS_PropDrink : RSQAS_Prop { Default { RenderStyle "Add"; +INTERPOLATEANGLES } }          // frame A full, B empty
class RSQAS_PropGlass0 : RSQAS_PropDrink {}
class RSQAS_PropGlass1 : RSQAS_PropDrink {}
class RSQAS_PropGlass2 : RSQAS_PropDrink {}
class RSQAS_PropGlass3 : RSQAS_PropDrink {}
class RSQAS_PropGlass4 : RSQAS_PropDrink {}
class RSQAS_PropGlass5 : RSQAS_PropDrink {}
class RSQAS_PropGlass6 : RSQAS_PropDrink {}
class RSQAS_PropGlass7 : RSQAS_PropDrink {}
class RSQAS_PropGlass8 : RSQAS_PropDrink {}
class RSQAS_PropGlass9 : RSQAS_PropDrink {}
class RSQAS_PropGlass10 : RSQAS_PropDrink {}
class RSQAS_PropGlass11 : RSQAS_PropDrink {}
class RSQAS_PropGlass12 : RSQAS_PropDrink {}
class RSQAS_PropShaker : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropStrainer : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropGarnish0 : RSQAS_Prop { Default { +INTERPOLATEANGLES } }                // a lime wheel, a cherry, a twist of orange: frame n sits on glass n's rim
class RSQAS_PropGarnish1 : RSQAS_PropGarnish0 {}
class RSQAS_PropGarnish2 : RSQAS_PropGarnish0 {}
class RSQAS_BarFlat : RSQAS_ToyPic { Default { +FLATSPRITE } }                                          // lying on something: the rag
class RSQAS_BarWet : RSQAS_BarFlat { Default { Alpha 0.7; } override void BeginPlay() { Super.BeginPlay(); A_SetRenderStyle(Alpha, STYLE_TranslucentStencil); } }        // and a drink, spilled

// ---- WHAT A DRINK DOES. One table: the price, and how many seconds of the next map it lasts (0: done at once; the brown one waits until it is needed).
//        tier       gold  secs   what
//    0   Common       10     0   10 health, past 100 (to 110)
//    1   Green        15   120   1 health every 2 seconds, to 100; acid and slime do half
//    2   Blue         20   120   whoever hits him from close by gets a shock (10, and it flinches), every 2 seconds at most
//    3   Purple       25   120   one blow in six does half as much again
//    4   Cyan         30    90   monsters within 6 meters move at half speed (no bosses)
//    5   Brown        40   600   once: when his health falls under 25, 40 come back
//    6   Yellow       25   180   fire does half
//    7   FireBlu      50   120   the blue one and the yellow one
//    8   Gray         60   120   25 armor now; explosions do half
//    9   Red         100     0   berserk, for all of the next map
//   10   Abyss        75    90   one hit in eight goes through him
//   11   Black       100   120   every hit does 85 in a hundred
//   12   White       150     0   150 health, 150 armor
class RSQAS_BarArmor : BasicArmorPickup { Default { Inventory.PickupMessage ""; Armor.SavePercent 50; Armor.SaveAmount 150; } }
class RSQAS_BarStone : BasicArmorBonus { Default { Inventory.PickupMessage ""; Armor.SavePercent 33.335; Armor.SaveAmount 25; Armor.MaxSaveAmount 200; } }

// He carries it out of the room himself: a plain item, so no map change strips it as one strips powers, and it is in his savegame. Its time runs on the
// next map only, and what is left of it when that map ends is gone.
class RSQAS_Buzz : Inventory
{
	int left[13];
	String at; bool onMap;
	Actor zap; int zapRest;
	Default { Inventory.MaxAmount 1; Inventory.InterHubAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE +INVENTORY.QUIET }
	States { Spawn: TNT1 A -1; Stop; }

	static int Price(int t) { static const int P[] = { 10, 15, 20, 25, 30, 40, 25, 50, 60, 100, 75, 100, 150 }; return P[clamp(t, 0, 12)]; }
	static int Lasts(int t) { static const int L[] = { 0, 120, 120, 120, 90, 600, 180, 120, 120, 1, 90, 120, 0 }; return L[clamp(t, 0, 12)] * 35; }

	static void Drink(PlayerPawn mo, int t)
	{
		if (!mo || mo.health <= 0) return;
		if (t == 0) mo.GiveBody(10, 110);
		else if (t == 8) mo.GiveInventory("RSQAS_BarStone", 1);
		else if (t == 12) { mo.GiveBody(150, 150); mo.GiveInventory("RSQAS_BarArmor", 1); }
		if (Lasts(t) < 1) return;
		let b = RSQAS_Buzz(mo.FindInventory("RSQAS_Buzz"));
		if (!b) { mo.GiveInventory("RSQAS_Buzz", 1); b = RSQAS_Buzz(mo.FindInventory("RSQAS_Buzz")); }
		if (b) b.left[clamp(t, 0, 12)] = Lasts(t);
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (!Owner || Owner.health <= 0) return;
		if (at != level.MapName)                    // another map
		{
			if (onMap) for (int i = 0; i < 13; i++) left[i] = 0;
			at = level.MapName; onMap = !RSQAS_Handler.IsRoom(at); zap = null; zapRest = 0;
			if (onMap && left[9]) { left[9] = 0; Owner.GiveInventory("PowerStrength", 1); }
		}
		if (!onMap) return;
		int t = level.maptime;
		if (left[1] && t % 70 == 0) Owner.GiveBody(1, 100);
		if (left[5] && Owner.health < 25) { left[5] = 0; Owner.GiveBody(40, 100); Owner.A_StartSound("rsqas/drink_gulp", CHAN_AUTO); }
		if (left[4] && t % 2 == 0)                  // a tic given back every other tic: half speed, and nothing on the monster to put right afterwards
		{
			let it = BlockThingsIterator.Create(Owner, 200);
			while (it.Next())
			{
				let m = it.thing;
				if (m && m.bIsMonster && !m.bFriendly && !m.bBoss && m.health > 0 && m.tics > 0 && Owner.Distance2D(m) < 200) m.tics++;
			}
		}
		if (zapRest > 0) zapRest--;
		if (zap)                                    // (not from inside ModifyDamage: one blow is over before the next)
		{
			let z = zap; zap = null;
			for (int i = 0; i < 8; i++) z.A_SpawnParticle(0x5AA0FF, SPF_FULLBRIGHT, 8, 4, 0, frandom[rsqasfx](-14, 14), frandom[rsqasfx](-14, 14), frandom[rsqasfx](10, z.height));
			z.DamageMobj(Owner, Owner, 10, 'Electric');
			if (z && z.health > 0 && !z.bBoss) { State p = z.FindState("Pain"); if (p) z.SetState(p); }
		}
		for (int i = 0; i < 13; i++) if (left[i] > 0) left[i]--;
	}
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!onMap || !Owner || damage <= 0 || damage >= 1000) return;
		double d = damage;
		if (passive)
		{
			if (source && source != Owner && source.bIsMonster && (left[2] || left[7]) && zapRest <= 0 && Owner.Distance2D(source) < 72 + source.radius) { zap = source; zapRest = 70; }
			if ((left[6] || left[7]) && damageType == 'Fire') d *= 0.5;
			if (left[1] && (damageType == 'Slime' || damageType == 'Poison' || damageType == 'Acid')) d *= 0.5;
			if (left[8] && (flags & DMG_EXPLOSION)) d *= 0.5;
			if (left[11]) d *= 0.85;
			if (left[10] && Random[rsqasbuzz](0, 7) == 0) d = 0;
		}
		else if (left[3] && Random[rsqasbuzz](0, 5) == 0) d *= 1.5;
		if (d != damage) newdamage = d <= 0 ? 0 : max(1, int(d));
	}
}

// ---- SOMEBODY AT THE BAR, or in the lounge (lounge.zs): a monster's own frames (toys.zs RSQAS_Puppet), seen from the side he has turned to us, in his tier's
// paint, and with an odd habit
class RSQAS_BarFolk play
{
	enum EOdd
	{
		ODD_STARE,      // his eyes are on the player, and he comes slowly round after him
		ODD_SLEEP,      // asleep, a puff at each breath; a loud noise wakes him
		ODD_HICCUP,     // hiccups, and now and then a ball of fire that hurts nobody comes with one
		ODD_SPIN,       // round and round on his stool
		ODD_FEED,       // half his drink goes to a very small friend on the counter
		ODD_CAR,        // plays with a matchbox car
		ODD_SLIDE,      // slides his glass to his neighbour, who slides it back
		ODD_BOWL,       // a Lost Soul, balanced on a stool like a bowling ball
		ODD_NONE,
		ODD_DRUNK,      // (all that is the bar's: Sot)
		ODD_BRAG,       // he won in the ring, and tells everybody
		ODD_GUITAR      // plays one that is not there
	}                   // (cast.zs EHabit has the same numbers)
	RSQAS_Puppet pup;
	Vector3 at;
	int age1;
	double look, want, turn, lean, leanTo, sink, bow, tall;
	int mood, doing, hop, slump, side;          // side: his fighter, 0 red 1 blue
	int tier, habit, clock, next1;              // tier 1 Common .. 13 White
	bool nap;
	TextureID bare, paint;                      // the last frame shown, and it in his tier's paint
	Actor ball; int ballT; double ballA;
	int id, like, hitRest; bool greeted, floats, limp;                 // who he is (cast.zs), and what he thinks of the player
	bool led;                                                          // another toy moves him tonight (dance.zs)
	Actor wear; double wearAt; double rise;                            // a paper hat, a bandage, a towel; and how far the music has lifted him

	static RSQAS_BarFolk Make(String k, Vector3 where, double a, int t = 1, int odd = ODD_NONE)
	{
		let p = RSQAS_Puppet.Make(k, where, 1.0);
		if (!p) return null;
		let f = new("RSQAS_BarFolk");
		f.pup = p; f.at = where; f.look = f.want = a; f.turn = 9; f.doing = -1; f.tier = t; f.habit = odd;
		f.tall = clamp(GetDefaultByType(p.kind).height, 40, 80);
		f.next1 = odd == ODD_SLEEP ? 1 : Random[rsqastoy](60, 260);
		f.id = -1; f.floats = (k == "Cacodemon" || k == "PainElemental" || k == "LostSoul") && odd != ODD_BOWL;
		return f;
	}
	// somebody of the cast (cast.zs), in his own size, color and habit, and what he has on tonight
	static RSQAS_BarFolk Person(RSQAS_Person who, Vector3 where, double a, int odd)
	{
		if (!who) return null;
		if (who.brag && odd != ODD_BOWL && odd != ODD_DRUNK) odd = ODD_BRAG;
		let f = Make(who.kind, where, a, who.tier, odd);
		if (!f) return null;
		f.id = who.id; f.side = who.side; f.like = RSQAS_Cast.Mood(who.id); f.limp = who.id == 2;
		if (f.pup.mo) f.pup.mo.scale = (f.pup.mo.scale.x * who.wide, f.pup.mo.scale.y * who.high);
		f.tall *= who.high;
		if (who.hat) f.Put("RQBRHAT", 0.97); else if (who.bandage) f.Put("RQBRBAND", 0.80); else if (who.id == 1) f.Put("RQBRTOWL", 0.52);
		return f;
	}
	void Put(String pic, double how)            // on him, so much of his height up
	{
		TextureID x = TexMan.CheckForTexture(String.Format("graphics/rsqas/bar/%s.png", pic), TexMan.Type_Any);
		if (!x.IsValid()) return;
		wear = Actor.Spawn("RSQAS_ToyPic", at, NO_REPLACE);
		if (wear) { wear.picnum = x; wear.scale = (0.42, 0.42); wearAt = how; }
	}
	// a fist? (a hand going fast, into him)
	bool Struck(RSQAS_ToyHands h)
	{
		if (hitRest > 0) { hitRest--; return false; }
		for (int i = 0; i < 2 && h.vr; i++)
		{
			if (!h.good[i] || h.going[i].Length() < 2.4 || (h.palm[i].xy - at.xy).Length() > 13 || h.palm[i].z < at.z + 6 || h.palm[i].z > at.z + tall + 4) continue;
			hitRest = 35; hop = 10; Act(3, 24); Voice(true, 0.8);
			if (pup.mo) pup.mo.A_StartSound("rsqas/bag", CHAN_AUTO, 0, 0.7);
			like = -1; greeted = true;
			RSQAS_Cast.Result(id, RSQAS_Cast.HIT_HIM);
			return true;
		}
		return false;
	}
	// a frame in a tier's paint (stats.zs RSQAS_Look has it for the front ones)
	static TextureID Painted(TextureID x, int t)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		if (t < 2 || !x.IsValid()) return x;
		String nm = TexMan.GetName(x);
		nm.Replace(String.Format("%c", 92), "^");
		TextureID p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s.png", COLOUR[clamp(t, 0, 13)], nm), TexMan.Type_Any);
		return p.IsValid() ? p : x;
	}
	void Act(int what, int n)                   // 0 stands, 1 walks, 2 throws his arms about, 3 winces, 4 falls down, 5 gets up again; n tics of it, 0 until told
	{
		State s;
		if (what == 0) s = pup.Of("Spawn");
		else if (what == 2) { s = pup.Of("Missile"); if (!s) s = pup.Of("Melee"); }
		else if (what == 3) s = pup.Of("Pain");
		else if (what == 4) s = pup.Of("Death");
		else if (what == 5) s = pup.Of("Raise");
		if (!s || !pup.Go(s)) pup.Go(pup.Of("See"));
		doing = what; mood = n;
		if (what) nap = false;
	}
	void Voice(bool hurt, double vol) { if (pup.mo) { let d = GetDefaultByType(pup.kind); pup.mo.A_StartSound(hurt ? d.PainSound : d.SeeSound, CHAN_VOICE, 0, vol); } }
	void Face(Vector2 p) { want = atan2(p.y - at.y, p.x - at.x); }
	// the habits he needs nobody else for. After whoever keeps him has said where he looks
	void Fidget(PlayerPawn who, bool loud)
	{
		clock++;
		turn = 9;
		bool by1 = (who.pos.xy - at.xy).Length() < 110;
		if (by1 && !greeted && !nap && mood <= 0 && like != 0)          // he knows him: a wave; or a growl, and his back
		{
			greeted = true;
			if (like > 0) { Act(2, 20); Voice(false, 0.4); } else { Act(3, 10); Voice(false, 0.7); }
		}
		if (like < 0 && by1 && habit != ODD_STARE) { Face(who.pos.xy); want += 150; }
		if (nap && habit != ODD_SLEEP && (loud || clock > next1)) { Act(3, 16); hop = 10; Voice(true, 0.4); next1 = clock + 60; }
		if (habit == ODD_BRAG && !nap && mood <= 0 && clock > next1)
		{
			Act(2, 26); hop = 20; Voice(false, 0.45); next1 = clock + Random[rsqastoy](120, 420);
		}
		if (habit == ODD_STARE) { turn = 1.3; Face(who.pos.xy); }
		else if (habit == ODD_SLEEP)
		{
			if (nap && loud) { Act(3, 16); hop = 10; Voice(true, 0.5); next1 = clock + 35 * Random[rsqastoy](12, 28); }
			else if (!nap && mood <= 0 && clock > next1) { Act(3, 0); nap = true; }
		}
		else if (habit == ODD_HICCUP && clock > next1 && mood <= 0)
		{
			Act(3, 6); hop = 10; Voice(true, 0.25);
			next1 = clock + Random[rsqastoy](50, 240);
			if (!ball && Random[rsqastoy](0, 2) == 0 && pup.mo)
			{
				ball = Actor.Spawn("RSQAS_ToyPic", at + (cos(look) * 12, sin(look) * 12, tall * 0.72), NO_REPLACE);
				if (ball) { ball.picnum = TexMan.CheckForTexture("BAL1A0", TexMan.Type_Any); ball.scale = (0.45, 0.45); ball.A_StartSound("imp/shotx", CHAN_AUTO, 0, 0.25); }
				ballT = 0; ballA = look;
			}
		}
		if (ball)
		{
			ballT++;
			if (ballT < 20) ball.SetOrigin(ball.pos + (cos(ballA) * 1.0, sin(ballA) * 1.0, 0.25), true);
			else if (ballT == 20) ball.picnum = TexMan.CheckForTexture("BAL1C0", TexMan.Type_Any);
			else if (ballT == 25) ball.picnum = TexMan.CheckForTexture("BAL1D0", TexMan.Type_Any);
			else if (ballT == 30) ball.picnum = TexMan.CheckForTexture("BAL1E0", TexMan.Type_Any);
			else if (ballT > 34) { ball.Destroy(); ball = null; }
		}
	}
	void Step(PlayerPawn who, bool walking)
	{
		if (!pup || !pup.mo) return;
		if (!nap)
		{
			pup.Step();
			if (mood > 0) mood--;
			if (mood <= 0) { int w = walking ? 1 : 0; if (doing != w || pup.ended) Act(w, 0); }
			look += clamp(Actor.DeltaAngle(look, want), -turn, turn);
		}
		lean += (leanTo - lean) * 0.1;
		sink += ((nap ? 11.0 : slump > 0 ? 7.0 : 0.0) - sink) * 0.12;
		bow += ((nap ? 7.0 : 0.0) - bow) * 0.12;
		if (slump > 0) slump--;
		double up = 0;
		if (hop > 0) { hop--; up = 6 * abs(sin(hop * 18.0)); }
		else if (walking && limp) up = 3 * abs(sin(age1 * 9.0));
		age1++;
		up += rise;
		if (floats) up += 16 + 3 * sin(age1 * 2.5);
		if (nap)
		{
			up += 0.8 * sin(clock * 4.0);           // in and out, 90 tics of it
			if (clock % 90 == 25) pup.mo.A_SpawnParticle(0xDCE6F5, SPF_FULLBRIGHT, 45, 2.6, 0, cos(look) * 9, sin(look) * 9, tall * 0.72, cos(look) * 0.1, sin(look) * 0.1, 0.3, 0, 0, 0, 0.7, -1, 0.05);
		}
		pup.mo.SetOrigin(at + (cos(look) * bow, sin(look) * bow - lean, up - sink), true);
		if (wear)
		{
			Vector2 d = who.pos.xy - pup.mo.pos.xy;
			double l = max(1.0, d.Length());
			wear.bInvisible = doing > 3;            // (not on one who lies there)
			wear.SetOrigin(pup.mo.pos + (d.x / l * 1.5, d.y / l * 1.5, tall * wearAt), true);
		}
		// the picture from where he is seen: sixteen of them, the front one 0, against the clock (a monster drawn from eight sides has each twice)
		State s = pup.cur;
		if (!s) return;
		double to = atan2(pup.mo.pos.y - who.pos.y, pup.mo.pos.x - who.pos.x);
		int r = int(floor((to - look + 180 + 11.25) / 22.5)) & 15;
		TextureID x; bool fl; Vector2 sc;
		[x, fl, sc] = s.GetSpriteTexture(r);
		if (!x.IsValid()) return;
		if (x != bare) { bare = x; paint = Painted(x, tier); }
		pup.mo.picnum = paint; pup.mo.bXFlip = fl;
	}
	void Wipe() { if (pup) pup.Wipe(); if (ball) ball.Destroy(); if (wear) wear.Destroy(); }
}

class RSQAS_BarToy : RSQAS_Toy
{
	const BARX = 620.0; const BARY = 170.0; const BARTURN = 90.0;
	const TOP = 31.0; const FRONT = -12.0; const BACK = 12.0; const END0 = -120.0; const END1 = 132.0;       // the counter: END1 is in the pillar, END0 is round, his way in
	const LANE = 0.0;                           // a glass slides behind the row of them
	const KEEPX = 28.0; const KEEP0 = -100.0; const KEEP1 = 104.0; const TAPY = 0.0;
	const SCRX = -4.6; const SCRY = 110.0; const SCRZ = 42.5;              // the register's glass (bar.py register: it leans, 39 to 46 up)
	const SEATX = -30.0; const SEATS = 6;
	const COASTX = -8.0; const COASTY = 12.0;   // the red coaster at + this, the blue one at -
	// in the room: the booths, and the little tables before them (lounge.zs lays those)
	const BOOTHS = 3; const BOOTHY = 72.0; const TABLEY = 48.0; const SIDEZ = 25.0; const WINDOWY = 36.0;
	const ROW = 13; const GIFT = 13; const REGS = 14; const NPAL = 5; const SLOTS = 19;     // the glasses: the thirteen, the one he slides along, the regulars' five
	const FREE_DRINKS = 3;                      // without RSQ Score
	const AGAIN = 35 * 20;                      // an empty stands this long before he comes for it
	const MAKING = 105; const POURS = 60; const TRIMS = 26;          // tics to go: when he begins, when it goes into the glass, when the garnish does
	enum EGlass { GG_GONE, GG_STAND, GG_HELD, GG_FALL, GG_SLIDE, GG_KEEP, GG_LIFT }
	enum EJob { JOB_NONE, JOB_FETCH, JOB_POUR, JOB_GIFT, JOB_SERVE }

	int age;
	bool begun;
	// the glasses
	Actor glass[SLOTS];
	int tier[SLOTS], gst[SLOTS], due[SLOTS]; bool full[SLOTS];
	Vector3 gpos[SLOTS], gvel[SLOTS], gto[SLOTS];
	int grab[2], sip[2], heldT[2]; bool spat[2];
	int had, giftSeat; bool gifted; double tipsy, sway;
	Array<Actor> wet;
	Array<Actor> tagBits; int tagged, tagFor, tagHold;
	// the bartender
	RSQAS_BarFolk keep, relief; int keepId, swapPh, swapT, swapAt; double rx, ry; double bx, by, keepTo, heading; int leg, legTo, waits; double boothAt; int betT, betSide, payT, wasTend; bool swept;
	Actor shaker, strainer, trim[SLOTS]; bool hurried;
	int job, jobK, pourT, wipeAt, sat; Actor rag;
	// the regulars
	RSQAS_BarFolk pal[NPAL]; Vector3 palAt[NPAL], cupFrom[NPAL]; int palId[NPAL], palCup[NPAL], sotN, sotPh, sotT; int palSeat[NPAL], palNext[NPAL], palT[NPAL], palOdd[NPAL], oddT[NPAL], mate[NPAL], turnT[NPAL];      // a seat: 0..5 a stool, 6..8 a booth
	RSQAS_Puppet pet; Actor car; double carY; int loudAt;
	int wasLive, shoutAt, pitHp[2];
	// the stools
	Actor stool[SEATS]; double spin[SEATS]; int creakAt[SEATS];
	// the register
	Actor till;
	String ware[4]; int cost[4]; bool gone4[4];
	bool shopOpen, onGlass[2], freeUsed; int openedAt, lastBuy, awayT;

	// ---- THE FRAME
	static Vector3 OutD(Vector3 d) { double c = cos(BARTURN), s = sin(BARTURN); return (d.x * c - d.y * s, d.x * s + d.y * c, d.z); }          // a direction
	static Vector3 InD(Vector3 d) { double c = cos(BARTURN), s = sin(BARTURN); return (d.x * c + d.y * s, -d.x * s + d.y * c, d.z); }
	static Vector3 ToRoom(Vector3 p) { return OutD(p) + (BARX, BARY, 0); }                                                                          // a place
	static Vector3 ToBar(Vector3 p) { return InD(p - (BARX, BARY, 0)); }

	static double BoothX(int i) { return 830 + 80 * i; }                                          // in the room
	static double SeatY(int i) { return 95 - 36 * clamp(i, 0, SEATS - 1); }                      // from here on in the bar's frame, along it
	// the row, in two parts: nothing stands near the coasters
	static double GlassY(int k) { return k < 6 ? 94 - 13 * k : -29 - 13 * (k - 6); }
	// between two glasses of the row, by each stool; a second such place by it (a small friend stands there), and a third (a neighbor's glass)
	static double Gap(int i) { static const double G[] = { 87.5, 61.5, 35.5, 0, -48.5, -87.5 }; return G[clamp(i, 0, 5)]; }
	static double Gap2(int i) { static const double G[] = { 74.5, 74.5, 48.5, -35.5, -35.5, -74.5 }; return G[clamp(i, 0, 5)]; }
	static double Gap3(int i) { static const double G[] = { 74.5, 48.5, 48.5, -35.5, -61.5, -100.5 }; return G[clamp(i, 0, 5)]; }
	static color Tint(int t)
	{
		static const int C[] = { 0xD6B280, 0x5CF23C, 0x3E7CFF, 0xD042FF, 0x46ECFF, 0xBE7032, 0xFFC420, 0xFF6A18, 0xB0B2BE, 0xFF281E, 0x7442FF, 0xE21E7A, 0xFFF6DE };
		color c0 = C[clamp(t, 0, 12)];
		return c0;
	}
	static Vector2 Flat2(Vector3 v) { return v.xy; }           // (the language will not take .xy of a function's answer)
	Vector3 Home(int k)
	{
		if (k < ROW) return (-6, GlassY(k), TOP);
		if (k == GIFT) return (LANE, SeatY(giftSeat), TOP);
		int s = palSeat[k - REGS];
		if (s >= SEATS) return ToBar((BoothX(s - SEATS) + 3, TABLEY - 2, SIDEZ));
		return (-9, Gap(max(0, s)), TOP);
	}

	// ---- THE MONEY
	Service Named(String n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	int Gold(PlayerPawn mo) { let b = Named("RS_ScoreService"); return b ? b.GetInt("gold", "", 0, 0, mo) : -1; }       // -1: there is none here
	bool Spend(PlayerPawn mo, int n) { let b = Named("RS_ScoreService"); return b && b.GetInt("gold.spend", "bar", n, 0, mo) >= 0; }

	// ---- LAYING IT
	void Come(int r, RSQAS_Person who, int seat)       // one of the cast (cast.zs) takes a seat
	{
		if (!who || r >= NPAL) return;
		int o = who.habit;
		if (seat >= SEATS && o != RSQAS_BarFolk.ODD_SLEEP && o != RSQAS_BarFolk.ODD_HICCUP) o = RSQAS_BarFolk.ODD_NONE;          // (a booth faces the ring: only what is done sitting back)
		if (o == RSQAS_BarFolk.ODD_GUITAR) o = RSQAS_BarFolk.ODD_NONE;
		palId[r] = who.id; palSeat[r] = seat; palOdd[r] = o;
		if (o == RSQAS_BarFolk.ODD_BOWL) return;                                                    // (it has no hands for a glass)
		tier[REGS + r] = who.drink; full[REGS + r] = true; gst[REGS + r] = GG_STAND;
	}
	void Begin()                                // once a visit; a saved room keeps its own
	{
		begun = true;
		let tonight = RSQAS_Cast.Tonight();
		let kp = RSQAS_Cast.Who(RSQAS_Cast.KEEPER, 0);
		keepId = kp ? kp.id : 0;
		swapAt = tonight && tonight.shift ? age + 35 * Random[rsqastoy](45, 130) : 0;               // (01:52: "one of three imps becasue they rotate shifts")
		for (int r = 0; r < NPAL; r++) { palSeat[r] = mate[r] = palId[r] = -1; palOdd[r] = RSQAS_BarFolk.ODD_NONE; }
		int n = 0;
		if (RSQAS_Cast.Who(RSQAS_Cast.DRUNK, 0)) Come(n++, RSQAS_Cast.Who(RSQAS_Cast.DRUNK, 0), 4);     // his own stool, always. (The two in the middle, by the coasters, are the player's)
		int s0 = Random[rsqastoy](0, 2);
		static const int FREE[] = { 0, 1, 5 };
		for (int i = 0; i < 2; i++) { let w = RSQAS_Cast.Who(RSQAS_Cast.BAR, i); if (w) Come(n++, w, FREE[(s0 + i) % 3]); }
		int e = RSQAS_Cast.Evening(), b0 = e == RSQAS_Cast.ALONE ? 2 : e == RSQAS_Cast.BARON ? 1 : Random[rsqastoy](0, 1);
		for (int i = 0; i < 1; i++) { let w = RSQAS_Cast.Who(RSQAS_Cast.BOOTH, i); if (w) Come(n++, w, SEATS + (b0 + i) % BOOTHS); }          // (one, not two: owner 2026-12-24 07:02, "way too crowded")
		for (int r = 0; r < n; r++)                 // whom he slides it to
		{
			if (palOdd[r] != RSQAS_BarFolk.ODD_SLIDE) continue;
			for (int q = 0; q < n; q++) if (q != r && palSeat[q] < SEATS && palOdd[q] != RSQAS_BarFolk.ODD_DRUNK && palOdd[q] != RSQAS_BarFolk.ODD_BOWL && (mate[r] < 0 || abs(palSeat[q] - palSeat[r]) < abs(palSeat[mate[r]] - palSeat[r]))) mate[r] = q;
			for (int q = 0; q < n; q++) if (mate[r] >= 0 && palOdd[q] == RSQAS_BarFolk.ODD_FEED && Gap2(palSeat[q]) == Gap3(palSeat[mate[r]])) mate[r] = -1;      // no room by him
			if (mate[r] < 0) palOdd[r] = RSQAS_BarFolk.ODD_NONE;
		}
		for (int k = 0; k < ROW; k++) { tier[k] = k; full[k] = true; gst[k] = GG_STAND; }
		bx = KEEPX; by = 20;
		Stock();
	}
	override void Lay()
	{
		if (!begun) Begin();
		Put("RSQAS_PropBar", (BARX, BARY, 0), BARTURN);
		shaker = Put("RSQAS_PropShaker", ToRoom((9, -15, TOP + 3.1)), BARTURN); strainer = Put("RSQAS_PropStrainer", ToRoom((9, -21, TOP + 0.3)), BARTURN);
		for (int k = 0; k < SLOTS; k++) trim[k] = null;
		till = Put("RSQAS_PropRegister", ToRoom((2, SCRY, TOP)), BARTURN);
		// (as high as this so that nobody jumps over it: behind there is the bartender's. The last ones shut his way in, to all but him)
		for (int i = 0; i <= 10; i++) { Vector3 b = ToRoom((0, END1 - 12 - i * 22.8, 0)); Block(b.x, b.y, 12, 120); }
		for (int i = 0; i < 4; i++) { Vector3 b = ToRoom((1 + min(i * 26, 65), END0 - 13, 0)); Block(b.x, b.y, 13, 120); }
		for (int b = 0; b < BOOTHS; b++)
		{
			Put("RSQAS_PropBooth", (BoothX(b), BOOTHY, 0), 180);
			for (int i = -1; i <= 1; i++) Block(BoothX(b) + i * 13.5, BOOTHY + 0.5, 8.5, 30);
		}
		for (int i = 0; i < SEATS; i++) { stool[i] = Put("RSQAS_PropStool", ToRoom((SEATX, SeatY(i), 0)), BARTURN + Random[rsqastoy](-40, 40)); spin[i] = 0; }
		bx = KEEPX; by = clamp(by, KEEP0, KEEP1); leg = legTo = waits = betT = payT = 0;
		keep = RSQAS_BarFolk.Person(RSQAS_Cast.Him(keepId), ToRoom((bx, by, 0)), 180 + BARTURN, RSQAS_BarFolk.ODD_NONE);
		if (!keep) keep = RSQAS_BarFolk.Make("DoomImp", ToRoom((bx, by, 0)), 180 + BARTURN);
		relief = null; swapPh = 0; sotPh = 0;
		keepTo = by; loudAt = -99; job = JOB_NONE; wipeAt = age + 100;
		rag = Actor.Spawn("RSQAS_BarFlat", ToRoom((7, by, TOP + 0.4)), NO_REPLACE);
		if (rag) { rag.picnum = TexMan.CheckForTexture("graphics/rsqas/bar/RQBRRAG.png", TexMan.Type_Any); rag.scale = (0.22, 0.22); all.Push(rag); }
		static const String TINY[] = { "Cacodemon", "BaronOfHell", "Demon", "Cyberdemon" };
		pet = null; car = null;
		for (int r = 0; r < NPAL; r++)
		{
			pal[r] = null;
			if (palSeat[r] < 0) continue;
			let who = RSQAS_Cast.Him(palId[r]);
			if (!who) continue;
			class<Actor> pc = who.kind;
			double high = (pc ? GetDefaultByType(pc).height : 56) * who.high, sy = SeatY(palSeat[r]);
			bool sofa1 = palSeat[r] >= SEATS;
			bool small = high <= 60 && who.kind != "Demon";
			Vector3 where = sofa1 ? (BoothX(palSeat[r] - SEATS) + 5, BOOTHY - 2, 19 - high * 0.32) : palOdd[r] == RSQAS_BarFolk.ODD_BOWL ? ToRoom((SEATX, sy, 21)) : ToRoom((SEATX - 3, sy, small ? 7 : 0));        // the small ones are up on the stool
			pal[r] = RSQAS_BarFolk.Person(who, where, sofa1 ? 270 : BARTURN, palOdd[r]);
			palAt[r] = where; palCup[r] = REGS + r;
			turnT[r] = 0;
			palNext[r] = age + 35 * Random[rsqastoy](4, 12); palT[r] = 0; oddT[r] = age + 35 * Random[rsqastoy](5, 12);
			if (palOdd[r] == RSQAS_BarFolk.ODD_FEED)
			{
				pet = RSQAS_Puppet.Make(TINY[Random[rsqastoy](0, 3)], ToRoom((-9.5, Gap2(palSeat[r]), TOP)), 0.13);
			}
			if (palOdd[r] == RSQAS_BarFolk.ODD_CAR)
			{
				car = Actor.Spawn("RSQAS_CardGlyph", ToRoom((-10, Gap(palSeat[r]), TOP)), NO_REPLACE);
				if (car) { car.picnum = Art("RQBRCAR"); car.angle = 180 + BARTURN; car.scale = (0.13, 0.13); all.Push(car); }
				carY = Gap(palSeat[r]);
			}
		}
		grab[0] = grab[1] = -1; tagged = tagFor = -1; sway = 0; wasLive = 0; shopOpen = false; awayT = 0;
		for (int k = 0; k < SLOTS; k++)
		{
			glass[k] = null;
			if (gst[k] == GG_GONE && !due[k]) continue;
			if (gst[k] != GG_GONE && gst[k] != GG_STAND) { gst[k] = GG_STAND; gpos[k] = Home(k); if (!full[k]) due[k] = age + AGAIN; }
			if (gpos[k].x == 0) gpos[k] = Home(k);
			Blow(k);
		}
		Write(ToRoom((SCRX, SCRY, 0)), 180 + BARTURN);
		Screen4();
	}
	void Blow(int k)                            // the glass itself
	{
		if (glass[k]) glass[k].Destroy();
		String n = "RSQAS_PropGlass" .. clamp(tier[k], 0, 12);
		class<Actor> c = n;
		if (c) glass[k] = Put(c, ToRoom(gpos[k]));
	}
	override void Wipe()
	{
		if (keep) keep.Wipe();
		if (relief) relief.Wipe();
		for (int r = 0; r < NPAL; r++) if (pal[r]) pal[r].Wipe();
		if (pet) pet.Wipe();
		for (int i = 0; i < wet.Size(); i++) if (wet[i]) wet[i].Destroy();
		wet.Clear(); Untag(); Super.Wipe();
	}

	override void Step(RSQAS_ToyHands h)
	{
		age++;
		let mo = h.mo;
		Vector3 me = ToBar(mo.pos);
		bool here = me.x > -90 && me.x < 10 && me.y > END0 - 25 && me.y < END1 + 10;         // he is at the counter
		tipsy = max(0.0, tipsy - 1.0 / (35 * 60));
		// (too many: the glasses swim, and the numbers with them. Never the view)
		double was = sway, much = clamp((tipsy - 3) / 4.0, 0.0, 1.0);
		sway = 0.45 * much * sin(age * 2.3);
		Shift(sign, sway - was); Shift(tagBits, sway - was);
		if (mo.player.cmd.buttons & BT_ATTACK) loudAt = level.maptime;        // his gun wakes them
		if (here) Stools(h);
		Hands(h);
		Glasses(much);
		Watch(h, here);
		Change(mo);
		Tend(mo, here);
		Tools();
		Shop(h, here);
		Tag(mo);
	}
	void Shift(Array<Actor> a, double dy) { if (dy != 0) for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].SetOrigin(a[i].pos + OutD((0, dy, 0)), true); }

	// ---- THE STOOLS: they turn, and stop
	void Stools(RSQAS_ToyHands h)
	{
		Vector3 me = ToBar(h.mo.pos), going = InD(h.mo.vel);
		for (int i = 0; i < SEATS; i++)
		{
			if (!stool[i]) continue;
			Vector2 c = (SEATX, SeatY(i)), r = me.xy - c;
			double l = r.Length();
			if (l > 1 && l < 25) spin[i] += (r.x * going.y - r.y * going.x) / l * 0.35;             // he brushes it going by
			for (int j = 0; j < 2 && h.vr; j++)
			{
				if (!h.good[j] || h.palm[j].z < 14 || h.palm[j].z > 42) continue;
				Vector3 q = ToBar(h.palm[j]), g = InD(h.going[j]);
				r = q.xy - c; l = r.Length();
				if (l > 2 && l < 13) spin[i] += (r.x * g.y - r.y * g.x) / l * 1.5;
			}
			spin[i] = clamp(spin[i], -26, 26) * 0.965;
			if (abs(spin[i]) < 0.08) { spin[i] = 0; continue; }
			stool[i].angle += spin[i];
			if (abs(spin[i]) > 2.5 && age > creakAt[i]) { creakAt[i] = age + Random[rsqastoy](30, 70); stool[i].A_StartSound("rsqas/stool_creak", CHAN_AUTO, 0, clamp(abs(spin[i]) * 0.08, 0.2, 0.9)); }
		}
	}

	// ---- THE GLASS IN HIS HAND
	int Price(PlayerPawn mo, int k) { return had == 0 || Gold(mo) < 0 ? 0 : RSQAS_Buzz.Price(tier[k]); }
	double Eye(PlayerPawn mo, bool head)
	{
		if (!head || mo.HmdPosition.y <= 0.3) return mo.player.viewz;
		double v = vr_vunits_per_meter;
		return mo.floorz + (mo.HmdPosition.y + vr_height_adjust) * (v > 0 ? v : 34.0) / level.pixelstretch;
	}
	void Hands(RSQAS_ToyHands h)
	{
		tagged = -1; hurried = false;
		for (int i = 0; i < 2; i++)
		{
			if (grab[i] >= 0) { Hold(h, i); continue; }
			if (!h.good[i]) continue;
			int best = -1; double close = h.vr ? 5.5 : 3.4;
			for (int k = 0; k < SLOTS; k++)
			{
				if (!glass[k] || (gst[k] != GG_STAND && gst[k] != GG_SLIDE && gst[k] != GG_LIFT)) continue;
				double d = h.Off(i, ToRoom(gpos[k]) + (0, 0, 3.6));
				if (d < close) { close = d; best = k; }
			}
			if (best < 0)
			{
				if (h.press[i] && OverIt(h, i)) hurried = true;
				continue;
			}
			tagged = best;
			h.Want(i);
			if (!h.press[i]) continue;
			if (best >= REGS && pal[best - REGS] && !pal[best - REGS].nap) { palT[best - REGS] = 0; RSQAS_Cast.Result(palId[best - REGS], RSQAS_Cast.STOLE); pal[best - REGS].Act(3, 25); pal[best - REGS].Voice(true, 0.7); }       // that was his
			grab[i] = best; gst[best] = GG_HELD; due[best] = 0; heldT[i] = sip[i] = 0; spat[i] = false;
			glass[best].A_StartSound("rsqas/glass_pick", CHAN_AUTO);
		}
	}
	void Hold(RSQAS_ToyHands h, int i)
	{
		int k = grab[i];
		let g = glass[k]; let mo = h.mo;
		if (!g || !h.good[i]) { grab[i] = -1; if (g) Stand(k, Home(k)); return; }
		tagged = k; heldT[i]++;
		double a = h.ang[i], p = h.pit[i], tip = 0;
		Vector3 at = h.palm[i];
		if (!h.vr)                              // no headset: it is held before him, and goes to his mouth by itself while USE is kept down
		{
			double e = mo.player.viewz;
			tip = full[k] && !spat[i] ? clamp((heldT[i] - 14) / 14.0, 0.0, 1.0) : 0;
			p = -75 * tip;
			at = (mo.pos.xy, e) + (cos(a) * (20 - 9 * tip), sin(a) * (20 - 9 * tip), -9 + 5 * tip);
		}
		Vector3 up = (cos(a) * sin(p), sin(a) * sin(p), cos(p));
		double roll = h.vr ? (i ? mo.OffhandRoll : mo.AttackRoll) : 0, level1 = up.z * cos(roll);
		Vector3 foot = at - up * 3.6;
		gpos[k] = ToBar(foot);
		g.SetOrigin(foot, true); g.angle = a; g.pitch = p; g.roll = -roll;
		if (full[k])
		{
			double z0 = Eye(mo, false), z1 = Eye(mo, true);
			bool atMouth = h.vr ? (at.xy - mo.pos.xy).Length() < 17 && at.z > min(z0, z1) - 13 && at.z < max(z0, z1) + 5 && level1 < 0.88 : tip >= 1;
			if (atMouth) { if (++sip[i] == 6) spat[i] = !Swallow(mo, k); }
			else
			{
				sip[i] = 0;
				if (level1 < -0.1) { full[k] = false; Splash(k, gpos[k], mo.floorz); if (keep) { keep.Act(3, 20); keep.Voice(true, 0.6); } }      // poured out on the floor
			}
		}
		if (h.grip[i]) { h.Want(i); h.Hold(i, "grip", at, true); return; }
		grab[i] = -1;
		g.pitch = 0; g.roll = 0;
		Vector3 v = h.going[i];
		Vector3 in1 = ToBar(at);
		bool onTop = in1.x > FRONT - 2 && in1.x < BACK + 2 && in1.y > END0 - 1 && in1.y < END1 + 1 && gpos[k].z > TOP - 5 && gpos[k].z < TOP + 11;
		if (!h.vr) { Stand(k, Home(k)); return; }
		if (onTop && v.Length() < 2.2) { Stand(k, (clamp(gpos[k].x, -9, 9), clamp(gpos[k].y, END0 + 4, SCRY - 13), TOP)); return; }
		for (int b = 0; b < BOOTHS; b++) if (v.Length() < 2.2 && (at.xy - (BoothX(b), TABLEY)).Length() < 10 && abs(foot.z - SIDEZ) < 8) { Stand(k, (in1.xy, SIDEZ)); return; }          // on a little table
		gst[k] = GG_FALL; gvel[k] = InD(v + mo.vel);
	}
	// down on the counter; back in its own place if that is near
	void Stand(int k, Vector3 at)
	{
		if ((at.xy - Flat2(Home(k))).Length() < 4.5) at = Home(k);
		else for (int j = 0; j < SLOTS; j++) if (j != k && gst[j] == GG_STAND && (gpos[j].xy - at.xy).Length() < 4) { at.x = gpos[j].x < -3 ? -0.5 : -8; break; }
		gst[k] = GG_STAND; gpos[k] = at;
		due[k] = !full[k] || (at.xy - Flat2(Home(k))).Length() > 1 ? age + AGAIN : 0;
		if (glass[k]) { glass[k].pitch = 0; glass[k].A_StartSound("rsqas/glass_set", CHAN_AUTO); }
	}
	bool Swallow(PlayerPawn mo, int k)
	{
		int n = Price(mo, k);
		if (Gold(mo) < 0 ? had >= FREE_DRINKS : (n > 0 && !Spend(mo, n))) { Say("*usefail", mo); return false; }
		had++; tipsy += 1;
		full[k] = false;
		mo.A_StartSound("rsqas/drink_gulp", CHAN_AUTO);
		color c0 = Tint(tier[k]);
		for (int i = 0; i < 14; i++) glass[k].A_SpawnParticle(c0, SPF_FULLBRIGHT, 26, 1.6, 0, frandom[rsqasfx](-3, 3), frandom[rsqasfx](-3, 3), 4, frandom[rsqasfx](-0.3, 0.3), frandom[rsqasfx](-0.3, 0.3), frandom[rsqasfx](0.2, 0.7));
		RSQAS_Buzz.Drink(mo, tier[k]);
		for (int r = 0; r < NPAL; r++) if (pal[r] && !pal[r].nap && k != REGS + r && wasLive != 2) { pal[r].Act(2, 22); pal[r].hop = 10; if (r == 0) pal[r].Voice(false, 0.4); }            // they are for it
		return true;
	}

	// ---- THE GLASSES
	void Glasses(double much)
	{
		for (int i = wet.Size() - 1; i >= 0; i--)
		{
			if (wet[i]) { wet[i].alpha -= 0.002; if (wet[i].alpha > 0.02) continue; wet[i].Destroy(); }
			wet.Delete(i);
		}
		for (int k = 0; k < SLOTS; k++)
		{
			let g = glass[k];
			if (!g) continue;
			g.bInvisible = gst[k] == GG_GONE;
			if (gst[k] == GG_GONE) continue;
			g.frame = full[k] ? 0 : 1;
			g.alpha = (full[k] ? 0.86 : 0.6) + 0.14 * sin(age * 4 + k * 28);
			double s = 1 + 0.10 * much * sin(age * 3.1 + k * 47);
			g.scale = (s, s);
			if (gst[k] == GG_SLIDE) Slide(k);
			else if (gst[k] == GG_FALL) { Fall(k); continue; }
			if (gst[k] == GG_HELD) continue;
			g.SetOrigin(ToRoom(gpos[k] + (0, gst[k] == GG_STAND ? 1.1 * much * sin(age * 2.3 + k * 40) : 0, 0)), true);
		}
	}
	// out of its place into the lane, along the counter, slower and slower by its own weight, and into the place it was meant for
	void Slide(int k)
	{
		Vector3 to = gto[k], p = gpos[k];
		double d = to.y - p.y, far = abs(d);
		if (far > 0.05 && abs(p.x - LANE) > 0.1) p.x += clamp(LANE - p.x, -1.5, 1.5);
		else if (far > 0.05) { double v = min(min(3.0, sqrt(0.09 * far) + 0.06), far); p.y += d < 0 ? -v : v; }
		else if (abs(p.x - to.x) > 0.1) { p.y = to.y; p.x += clamp(to.x - p.x, -1.5, 1.5); }
		else { p = to; gst[k] = GG_STAND; due[k] = full[k] ? 0 : age + AGAIN; if (glass[k]) glass[k].A_StartSound("rsqas/glass_clink", CHAN_AUTO, 0, 0.5); }
		gpos[k] = (p.x, p.y, TOP);
	}
	void Fall(int k)
	{
		let g = glass[k];
		Vector3 v = gvel[k], p = gpos[k];
		v.z -= 0.75;
		gvel[k] = v;
		Vector3 q = p + v, w = ToRoom(q), w0 = ToRoom(p);          // (in the bar's frame, and in the room)
		double floor0 = level.PointInSector(w0.xy).floorplane.ZatPoint(w0.xy);
		if (w.y < WINDOWY + 1 || !level.IsPointInLevel((w.xy, p.z))) { Smash(k, p, floor0); return; }       // the window, or a wall
		bool onTop = q.x > FRONT - 1 && q.x < BACK + 1 && q.y > END0 && q.y < END1;
		double low = level.PointInSector(w.xy).floorplane.ZatPoint(w.xy);
		if (onTop && p.z >= TOP && q.z <= TOP)
		{
			if (v.xy.Length() < 1.6 && v.z > -4.5) Stand(k, (clamp(q.x, -9, 9), clamp(q.y, END0 + 4, SCRY - 13), TOP)); else Smash(k, (q.xy, TOP), TOP);
			return;
		}
		if (q.z <= low) { Smash(k, (q.xy, low), low); return; }
		if (onTop && q.z < TOP) { Smash(k, p, low); return; }                  // against the front of it
		if (v.Length() > 2.5) for (int n = 0; n <= NPAL; n++)           // and one thrown at somebody
		{
			let f = n < NPAL ? pal[n] : keep;
			if (!f || (w.xy - f.at.xy).Length() > 14 || w.z > f.at.z + f.tall) continue;
			f.Act(3, 30); f.Voice(true, 0.9);
			f.like = -1; RSQAS_Cast.Result(f.id, RSQAS_Cast.THREW);
			Smash(k, q, low);
			return;
		}
		gpos[k] = q;
		if (g) { g.pitch += 19; g.SetOrigin(w, true); }
	}
	void Smash(int k, Vector3 at, double low)
	{
		gst[k] = GG_GONE; gpos[k] = at; loudAt = level.maptime;
		due[k] = k == GIFT ? 0 : age + AGAIN + 35 * 5;
		let g = glass[k];
		if (!g) return;
		g.SetOrigin(ToRoom(at), false); g.pitch = 0;
		g.A_StartSound("rsqas/glass_smash", CHAN_AUTO); g.A_StartSound("rsqas/ice", CHAN_AUTO, 0, 0.7);
		for (int i = 0; i < 16; i++) g.A_SpawnParticle(i % 3 ? Tint(tier[k]) : Tint(12), SPF_FULLBRIGHT, 24, 1.3, 0, 0, 0, 1, frandom[rsqasfx](-1.4, 1.4), frandom[rsqasfx](-1.4, 1.4), frandom[rsqasfx](0.6, 2.4), 0, 0, -0.2);
		if (full[k]) Splash(k, at, low);
		full[k] = false;
	}
	void Splash(int k, Vector3 at, double low)
	{
		let g = glass[k];
		if (g) for (int i = 0; i < 18; i++) g.A_SpawnParticle(Tint(tier[k]), SPF_FULLBRIGHT, 26, 1.9, 0, 0, 0, 2, frandom[rsqasfx](-1, 1), frandom[rsqasfx](-1, 1), frandom[rsqasfx](0.4, 2.0), 0, 0, -0.2);
		let w = Actor.Spawn("RSQAS_BarWet", ToRoom((at.xy, low + 0.3)), NO_REPLACE);
		if (!w) return;
		w.picnum = TexMan.CheckForTexture("graphics/rsqas/bar/RQBRWET.png", TexMan.Type_Any);
		w.SetShade(Tint(tier[k])); w.angle = Random[rsqasfx](0, 359); w.scale = (0.4, 0.4);
		wet.Push(w);
	}

	// ---- THE REGULARS, AND THE FIGHT
	// a glass within the drunk's reach that has been left there: not one of the row in its place
	int LeftBy(int seat)
	{
		int best = -1; double close = 24;
		for (int k = 0; k < SLOTS; k++)
		{
			if (gst[k] != GG_STAND || !full[k] || !glass[k] || Far(gpos[k]) || (k < ROW && (gpos[k].xy - Flat2(Home(k))).Length() < 1)) continue;
			double d = (gpos[k].xy - (-9, Gap(seat))).Length();
			if (d < close) { close = d; best = k; }
		}
		return best;
	}
	// THE DRUNK (01:52: "always one same monster at the bar with a drinking problem"): he sways; every third glass he sleeps, every fifth he falls off, and is up again.
	// True: he is on the floor
	bool Sot(int r, RSQAS_BarFolk f)
	{
		if (sotPh == 0)
		{
			f.at = palAt[r] + (1.8 * sin(age * 1.7), 1.0 * sin(age * 1.1), 0);
			return false;
		}
		sotT++;
		if (sotPh == 1)                         // over backwards, and there he lies
		{
			double u = min(1.0, sotT / 10.0);
			f.at = palAt[r] + (0, -20 * u, -palAt[r].z * u * u);
			if (sotT == 10) { loudAt = level.maptime; if (f.pup.mo) f.pup.mo.A_StartSound("rsqas/bag", CHAN_AUTO); }
			if (sotT > 35 * 8) { sotPh = 2; sotT = 0; f.Act(5, 50); }
		}
		else if (sotT > 50) { sotPh = 0; f.at = palAt[r]; f.Act(2, 20); f.Voice(false, 0.4); palNext[r] = age + 35 * 4; }
		return true;
	}
	void Watch(RSQAS_ToyHands h, bool here)
	{
		let mo = h.mo;
		let pit = RSQAS_ArenaToy.Find();
		int live = pit ? pit.Live() : 0;
		if (live == 2)
		{
			if (wasLive != 2)                   // the bell: each has his money on one of them
			{
				for (int n = 0; n <= NPAL; n++) { let f = n < NPAL ? pal[n] : keep; if (f) { let w = RSQAS_Cast.Him(f.id); f.side = w && Random[rsqastoy](0, 3) ? w.side : Random[rsqastoy](0, 1); } }          // (each has his color, mostly)
				for (int r = 0; r < NPAL; r++) if (Random[rsqastoy](0, 1)) turnT[r] = 35 * Random[rsqastoy](15, 80);         // some turn their stools to the window, for a while or for all of it
				for (int s = 0; s < 2; s++) pitHp[s] = pit.mon[s] ? pit.mon[s].health : 0;
			}
			for (int s = 0; s < 2; s++)
			{
				int n = pit.mon[s] ? pit.mon[s].health : 0;
				if (n < pitHp[s] - 9 && age > shoutAt) Shout(s);
				pitHp[s] = n;
			}
		}
		else if (wasLive == 2 && live == 3 && pit) Over(pit.Won());

		bool loud = level.maptime - loudAt < 3;
		Bets(pit, live);
		if (pet) { pet.Step(); if (pet.ended) pet.Go(pet.Of("See")); }
		for (int r = 0; r < NPAL; r++)
		{
			let f = pal[r];
			if (!f) continue;
			int k = REGS + r, o = f.habit;
			bool sofa1 = palSeat[r] >= SEATS;
			int s = palSeat[r];
			bool drunk = o == RSQAS_BarFolk.ODD_DRUNK;
			f.Struck(h);
			if (drunk && Sot(r, f)) { f.Step(mo, false); continue; }
			double own = sofa1 ? 270 : BARTURN;                                                     // where he looks when nothing is on: the ring, or the screens
			bool fight = live == 2 || (live == 3 && f.hop > 0), home1 = gst[k] == GG_STAND && (gpos[k].xy - Flat2(Home(k))).Length() < 1;
			if (turnT[r] > 0) turnT[r]--;
			bool round1 = fight && (sofa1 || turnT[r] > 0);                                           // he sees it with his own eyes
			f.leanTo = live == 2 && round1 && !f.nap && o != RSQAS_BarFolk.ODD_BOWL ? 5 : 0;
			if (round1) f.Face((f.at.x * 0.4 + 996 * 0.6, -200));
			else if (!sofa1 && fight) f.Face((f.at.x < BARX ? 568 : 672, 247));                       // on the screen over the bottles
			else if (sofa1) f.want = own + ((age / 220 + r) % 3 == 0 ? 25 : (age / 220 + r) % 3 == 1 ? -25 : 0);
			else if (palT[r] == 0 && (mo.pos.xy - f.at.xy).Length() < 80 && (age / 140 + r) % 3) f.Face(mo.pos.xy);        // a look at who has come in, now and then
			else if ((age / 300 + r) % 2) f.Face((f.at.x < BARX ? 568 : 672, 247));
			else f.want = own;
			f.Fidget(mo, loud);
			if (palT[r] > 0) f.want = own;
			else if (!fight && !drunk) Habit(r, f, o, home1);
			if (!sofa1 && stool[s] && o != RSQAS_BarFolk.ODD_BOWL)          // the stool turns with him, and he with it when it is pushed
			{
				if (!f.nap || spin[s] != 0) f.look += spin[s];
				stool[s].angle = f.look;
			}
			// he drinks (not while they fight, nor asleep)
			if (palT[r] == 0 && age > palNext[r] && (live != 2 || drunk) && !f.nap)
			{
				int c0 = home1 && full[k] ? k : drunk ? LeftBy(s) : -1;                         // (the drunk takes whatever is put near him)
				if (c0 >= 0 && glass[c0]) { palT[r] = 1; palCup[r] = c0; cupFrom[r] = gpos[c0]; gst[c0] = GG_LIFT; due[c0] = 0; }
			}
			k = palCup[r];
			if (palT[r] > 0 && gst[k] == GG_LIFT && glass[k])
			{
				int t = ++palT[r];
				double u = t < 16 ? t / 16.0 : t < 40 ? 1.0 : max(0.0, (56 - t) / 16.0);
				u = u * u * (3 - 2 * u);
				Vector3 foot = cupFrom[r], lip = ToBar(f.at + (cos(own) * 9, sin(own) * 9, f.tall * 0.72));
				bool feeds = o == RSQAS_BarFolk.ODD_FEED && pet && pet.mo;
				double toPet = foot.y < Gap2(max(0, s)) ? 1 : -1;
				if (feeds) lip = (-9.5, Gap2(max(0, s)) - 4 * toPet, TOP + 5 + abs(sin(t * 20.0)));
				gpos[k] = foot + (lip - foot) * u;
				glass[k].angle = feeds ? BARTURN + 90 * toPet : own; glass[k].pitch = (feeds ? 60 : -65) * u;
				if (feeds && t > 15 && t < 41) pet.mo.SetOrigin((pet.mo.pos.xy, TOP + 1.6 * abs(sin(t * 24.0))), true);                     // it is glad of it
				if (t == 30) { full[k] = false; glass[k].A_StartSound("rsqas/drink_gulp", CHAN_AUTO, 0, 0.5); }
				if (t >= 56) { palT[r] = 0; glass[k].angle = 0; Stand(k, foot); due[k] = age + 35 * 8; palNext[r] = age + 35 * (drunk ? Random[rsqastoy](3, 8) : Random[rsqastoy](16, 34)); if (feeds) pet.mo.SetOrigin((pet.mo.pos.xy, TOP), true);
					if (drunk)
					{
						sotN++;
						if (sotN % 5 == 0) { sotPh = 1; sotT = 0; f.Act(4, 35 * 10); f.Voice(true, 0.6); }
						else if (sotN % 3 == 0) { f.Act(3, 0); f.nap = true; f.next1 = f.clock + 35 * Random[rsqastoy](15, 30); }
					}
				}
			}
			else palT[r] = 0;
			f.Step(mo, false);
		}
	}
	// the habits that need the bar
	void Habit(int r, RSQAS_BarFolk f, int o, bool home1)
	{
		int k = REGS + r, s = clamp(palSeat[r], 0, SEATS - 1);
		if (o == RSQAS_BarFolk.ODD_SPIN)
		{
			double go = 7 + 7 * sin(age * 0.6);         // faster, slower, faster
			f.turn = 30; f.look += go; f.want = f.look;
			if (go > 13 && age > creakAt[s]) { creakAt[s] = age + Random[rsqastoy](50, 110); if (stool[s]) stool[s].A_StartSound("rsqas/stool_creak", CHAN_AUTO, 0, 0.5); }
		}
		else if (o == RSQAS_BarFolk.ODD_BOWL)
		{
			double tip = 1 + min(abs(spin[s]) * 0.12, 1.5);                                          // it all but falls. Turn the stool under it and see
			f.at = ToRoom((SEATX + 2.2 * tip * sin(age * 3.1), SeatY(s) + 2.4 * tip * cos(age * 2.3), 21 + 0.6 * abs(sin(age * 3.1))));
			f.turn = 40; f.look += 1.2 + spin[s]; f.want = f.look;
			if (abs(spin[s]) > 8 && age > oddT[r]) { oddT[r] = age + 60; f.hop = 10; f.Voice(true, 0.5); }
		}
		else if (o == RSQAS_BarFolk.ODD_CAR && car)
		{
			double y = Gap(s) + 12 * sin(age * 1.5), d = abs(y - Gap(s)), z = home1 && d < 6 ? 11.5 * cos(d * 15) : 0;           // over his own glass, every time
			car.bXFlip = y < carY; carY = y;
			Vector3 it = ToRoom((-10, y, TOP + z));
			car.SetOrigin(it, true);
			if (age % 200 < 150) f.Face(it.xy);
		}
		else if (o == RSQAS_BarFolk.ODD_SLIDE && mate[r] >= 0 && pal[mate[r]] && gst[k] == GG_STAND && glass[k] && age > oddT[r])
		{
			let q = pal[mate[r]];
			Vector3 there = (-9, Gap3(palSeat[mate[r]]), TOP);
			bool over1 = (gpos[k].xy - there.xy).Length() < 1;
			if (!home1 && !over1) return;
			let by1 = home1 ? f : q;
			if (by1.nap) return;                        // (asleep on it: it stays where it is)
			by1.Act(2, 12);
			gto[k] = home1 ? there : Home(k); gst[k] = GG_SLIDE;
			glass[k].A_StartSound("rsqas/glass_set", CHAN_AUTO, 0, 0.6);
			oddT[r] = age + (home1 ? Random[rsqastoy](90, 170) : 35 * Random[rsqastoy](5, 14));
		}
	}
	void Shout(int s)                           // s has been hit
	{
		shoutAt = age + Random[rsqastoy](18, 60);
		int n = Random[rsqastoy](0, NPAL);
		let f = n < NPAL ? pal[n] : keep;
		if (!f || f.nap || (f == keep && job != JOB_NONE)) return;
		if (n < NPAL && Random[rsqastoy](0, 1)) turnT[n] = 35 * Random[rsqastoy](3, 8);              // that he has to see
		if (f.side == s) { f.Act(3, 12); f.Voice(true, 0.35); }
		else { f.Act(2, 18); f.hop = 10; f.Voice(false, 0.4); }
	}
	void Over(int w)
	{
		bool yes = false, no = false;
		loudAt = level.maptime;
		for (int n = 0; n <= NPAL; n++)
		{
			let f = n < NPAL ? pal[n] : keep;
			if (!f || f.nap) continue;
			if (n < NPAL) turnT[n] = 35 * 6;
			if (f.side == w) { yes = true; f.Act(2, 70); f.hop = 80; continue; }
			no = true;
			int k = REGS + n;
			if (n < NPAL && gst[k] == GG_STAND && glass[k] && Random[rsqastoy](0, 1))          // off the counter with it
			{
				f.Act(2, 16); f.Voice(false, 0.6);
				gst[k] = GG_FALL; due[k] = 0; gpos[k] = (gpos[k].x - 4, gpos[k].y, gpos[k].z + 1); gvel[k] = (-1.6, frandom[rsqastoy](-0.8, 0.8), 2.4);
			}
			else { f.Act(3, 60); f.slump = 35 * 5; }
		}
		if (yes) Say("rsqas/crowd_cheer", till);
		if (no) Say("rsqas/crowd_groan", till);
	}

	// ---- THE BARTENDER
	int NextDue()
	{
		for (int k = SLOTS - 1; k >= 0; k--) if (due[k] > 0 && age >= due[k] && (gst[k] == GG_STAND || gst[k] == GG_GONE)) return k;
		return -1;
	}
	bool Far(Vector3 p) { return p.x < FRONT - 20; }                                               // not on the counter: at a booth
	static double Table(Vector3 p) { Vector3 q = ToRoom(p); int b = int((q.x - 790) / 80); return BoothX(clamp(b, 0, BOOTHS - 1)); }      // whose table that is
	int SeatBy(PlayerPawn mo)                   // the free stool he stands at
	{
		for (int i = 0; i < SEATS; i++)
		{
			bool taken = false;
			for (int r = 0; r < NPAL; r++) if (palSeat[r] == i) taken = true;
			if (!taken && (Flat2(ToBar(mo.pos)) - (SEATX, SeatY(i))).Length() < 24) return i;
		}
		return -1;
	}
	// THE BETS. The coins and the money are arena.zs's; this is only what he does about them
	void Bets(RSQAS_ArenaToy pit, int live)
	{
		if (betT > 0) betT--;
		if (payT > 0) payT--;
		if (pit && pit.tend > 0)                 // (arena.zs says what he should be at, and where on the counter)
		{
			betSide = pit.tendAt.x > BARX ? 1 : 0;
			if (pit.tend == 1) betT = 40;                                                               // a hand is on a coaster
			else if (pit.tend != wasTend) { payT = 150; swept = false; }                              // 2: no more bets, up with them. 3: and there it is
		}
		wasTend = pit ? pit.tend : 0;
		wasLive = live;
	}
	// HIS WAY OUT, round the counter's open end, to a booth: leg 0 behind the bar, 1 its corner, 2 past the end, 3 behind the booth, 4 by its little table
	Vector2 Stop1(int n)
	{
		if (n < 2) return (KEEPX, END0 - 13);
		Vector3 p = n == 2 ? ToRoom((-74, END0 - 13, 0)) : n == 3 ? (boothAt + 32, 94, 0) : (boothAt + 29, 54, 0);
		p = ToBar(p);
		return p.xy;
	}
	bool Walk(PlayerPawn mo)
	{
		Vector2 to = (KEEPX, keepTo), me = Flat2(ToBar(mo.pos));
		if (leg != legTo) to = Stop1(leg + (legTo > leg ? 1 : -1));
		else if (leg > 0) return false;
		Vector2 d = to - (bx, by);
		double l = d.Length(), pace = (leg > 0 || legTo > 0 || payT > 0 || betT > 0 ? 1.4 : 0.95) * (keepId == 0 ? 1.4 : 1.0);
		if (l <= pace)
		{
			bx = to.x; by = to.y;
			if (leg == legTo) return false;
			leg += legTo > leg ? 1 : -1;
			return true;
		}
		heading = atan2(d.y, d.x);
		if (leg > 0 && waits < 120 && (me - (bx, by) - d * (14 / l)).Length() < 22) { waits++; heading = atan2(me.y - by, me.x - bx); return true; }        // after you
		if (waits > 0 && age % 4 == 0) waits--;
		bx += d.x / l * pace; by += d.y / l * pace;
		return true;
	}
	// THE CHANGE OF SHIFT: the next imp steps out of the air by the counter's end, comes round; a word between the two; and the first one goes the same way
	bool Step1(Vector2 to)                      // the relief, a step on; true when he is there
	{
		Vector2 d = to - (rx, ry);
		double l = d.Length();
		if (l < 1.2) { rx = to.x; ry = to.y; return true; }
		rx += d.x / l * 1.1; ry += d.y / l * 1.1;
		relief.want = atan2(d.y, d.x) + BARTURN;
		return false;
	}
	void Fog(Vector2 p) { Vector3 at = ToRoom((p, 0)); Actor.Spawn("TeleportFog", at, ALLOW_REPLACE); }
	void Change(PlayerPawn mo)
	{
		if (!keep) return;
		if (swapPh == 0)
		{
			if (swapAt <= 0 || age < swapAt || job != JOB_NONE || leg != 0 || legTo != 0 || wasLive == 2 || betT > 0 || payT > 0 || mo.pos.x < 452) return;
			swapAt = 0;
			let w = RSQAS_Cast.Who(RSQAS_Cast.KEEPER, 1);
			if (!w || w.id == keepId) return;
			rx = -74; ry = END0 - 13;
			relief = RSQAS_BarFolk.Person(w, ToRoom((rx, ry, 0)), 90, RSQAS_BarFolk.ODD_NONE);
			if (!relief) return;
			Fog((rx, ry)); swapPh = 1; swapT = 0;
			return;
		}
		if (!relief) { swapPh = 0; return; }
		bool walks = false;
		if (swapPh == 1 || swapPh == 2)         // in: round the end, and up to the other
		{
			walks = true;
			if (Step1(swapPh == 1 ? (KEEPX, END0 - 13) : (KEEPX, KEEP0 - 2))) { if (swapPh == 1) swapPh = 2; else { walks = false; if (abs(by - keepTo) < 1.5) { swapPh = 3; swapT = 60; relief.Act(2, 24); relief.hop = 10; relief.Voice(false, 0.5); } } }
		}
		else if (swapPh == 3)
		{
			relief.want = BARTURN + 90;
			if (swapT == 34) { keep.Act(2, 24); keep.hop = 10; keep.Voice(false, 0.5); }
			if (--swapT <= 0)
			{
				let o = keep; keep = relief; relief = o;
				double x = bx, y = by; bx = rx; by = ry; rx = x; ry = y;
				let w = RSQAS_Cast.Who(RSQAS_Cast.KEEPER, 1); if (w) keepId = w.id;
				swapPh = 4; wipeAt = age + 20;
			}
		}
		else                                    // out
		{
			walks = true;
			if (Step1(swapPh == 4 ? (KEEPX, END0 - 13) : (-74, END0 - 13)))
			{
				if (swapPh == 4) swapPh = 5;
				else { Fog((rx, ry)); relief.Wipe(); relief = null; swapPh = 0; return; }
			}
		}
		relief.at = ToRoom((rx, ry, 0));
		relief.Step(mo, walks);
	}
	void Tend(PlayerPawn mo, bool here)
	{
		if (!keep) return;
		bool walking = Walk(mo);
		if (walking) { }
		else if (job == JOB_FETCH)
		{
			int k = jobK;
			legTo = 0;
			if (gst[k] != GG_STAND && gst[k] != GG_GONE) job = JOB_NONE;                      // somebody has it
			else if (k == GIFT) { gst[k] = GG_GONE; due[k] = 0; job = JOB_NONE; }
			else
			{
				if (gst[k] == GG_GONE) { gpos[k] = (bx - 8, by, TOP); if (!glass[k]) Blow(k); }
				gst[k] = GG_KEEP; job = JOB_POUR; pourT = MAKING; keepTo = TAPY;
				if (glass[k]) { glass[k].bInvisible = false; glass[k].pitch = 0; glass[k].A_StartSound("rsqas/glass_pick", CHAN_AUTO, 0, 0.6); }
			}
		}
		else if (job == JOB_POUR)
		{
			int k = jobK;
			let g = glass[k];
			gpos[k] = (9, TAPY, TOP);
			Mix(k, g, here);
			if (pourT <= 0 && k != GIFT && keepId == 1 && Random[rsqastoy](0, 5) == 0)                       // (and the one who drops them)
			{
				Smash(k, (17, by, 1), 0);
				keep.Act(3, 26); keep.Voice(true, 0.6); job = JOB_NONE; wipeAt = age + 60;
			}
			else if (pourT <= 0)
			{
				full[k] = true;
				if (Far(Home(k))) { job = JOB_SERVE; boothAt = Table(Home(k)); legTo = 4; } else Push1(k);          // the booth's he brings
			}
		}
		else if (job == JOB_SERVE)
		{
			Stand(jobK, Home(jobK));
			keep.Act(2, 14); legTo = 0; job = JOB_NONE; wipeAt = age + 70;
		}
		else if (job == JOB_GIFT)
		{
			int k = GIFT;
			tier[k] = Random[rsqastoy](0, 6); full[k] = false; gpos[k] = (9, TAPY, TOP);
			Blow(k); gst[k] = GG_KEEP; job = JOB_POUR; jobK = k; pourT = MAKING;
		}
		else
		{
			int k = NextDue();
			if (swapPh > 0 && swapPh < 4) keepTo = KEEP0 + 26;                                    // he waits for the next one
			else if (payT > 0 || betT > 0) keepTo = betSide ? -COASTY : COASTY;                       // the money first
			else if (k >= 0)
			{
				Vector3 it = gst[k] == GG_GONE ? Home(k) : gpos[k];
				job = JOB_FETCH; jobK = k; keepTo = Far(it) ? KEEP0 : clamp(it.y, KEEP0, KEEP1);
				if (Far(it)) { boothAt = Table(it); legTo = 4; }
			}
			else
			{
				// a man at a stool, and nothing in him yet: one comes along the counter
				int s = here && !gifted && had == 0 && grab[0] < 0 && grab[1] < 0 ? SeatBy(mo) : -1;
				sat = s >= 0 ? sat + 1 : 0;
				if (sat > 50) { gifted = true; sat = 0; giftSeat = s; job = JOB_GIFT; keepTo = TAPY; }
				else if (age > wipeAt) { keepTo = Random[rsqastoy](-85, 85); wipeAt = age + 35 * Random[rsqastoy](7, 15); }
			}
		}
		if ((job == JOB_POUR || job == JOB_SERVE) && walking) gpos[jobK] = (bx + 9 * cos(heading), by + 9 * sin(heading), TOP + 4);          // in his hand
		bool money = (payT > 0 || betT > 0) && job == JOB_NONE;
		if (walking) keep.want = heading + BARTURN;
		else if (money && here) keep.Face(mo.pos.xy);
		else if (job == JOB_NONE && (wasLive == 2 || keepId == 2)) keep.Face((996, -200));                            // over their heads, at the ring
		else if (here) keep.Face(mo.pos.xy);
		else keep.want = 180 + BARTURN;
		if (money && !walking && payT > 0 && !swept) { swept = true; keep.Act(2, 20); payT = min(payT, 60); }           // a sweep of the arm
		keep.leanTo = money && !walking ? 9 : wasLive == 2 && job == JOB_NONE ? 4 : 0;                // (over the counter to him)
		keep.at = ToRoom((bx, by, 0));
		keep.Step(mo, walking);
		if (rag)                                // round and round, where he stands
		{
			rag.bInvisible = walking || money || abs(by) < 20 || job != JOB_NONE || wasLive == 2 || (age / 160) % 3 == 2;
			rag.SetOrigin(ToRoom((7.5 + 2 * cos(age * 8), by + 6 * sin(age * 8), TOP + 0.4)), true);
			rag.angle = 20 * sin(age * 8);
		}
	}
	bool OverIt(RSQAS_ToyHands h, int i) { Vector3 q = h.vr ? ToBar(h.palm[i]) : InD(h.way[i]); return q.x > (h.vr ? FRONT - 12 : 0.3); }
	// A DRINK IS MADE: he shakes it, strains it into the glass, and puts something on the rim. pourT is what is left of it. (One that is full already has only been moved)
	void Mix(int k, Actor g, bool here)
	{
		int was = pourT;
		if (was == MAKING && full[k]) { pourT = 12; if (g) g.A_StartSound("rsqas/glass_set", CHAN_AUTO, 0, 0.7); return; }
		if (hurried && here && !full[k] && was < MAKING - 6 && was > 3) { pourT = 3; Dress(k); return; }                    // he is told to get on with it
		pourT -= keepId == 0 ? 2 : 1;                                                             // (the quick one)
		if (full[k] || !g) return;
		if (was > POURS + 8 && (was / 9) != (pourT / 9))
		{
			if (was > MAKING - 9 && keep) keep.Act(2, 40);
			g.A_StartSound("rsqas/ice", CHAN_AUTO, 0, 0.42, ATTN_NORM, frandom[rsqasfx](1.10, 1.32));
		}
		if (was > POURS && pourT <= POURS) g.A_StartSound("rsqas/pour", CHAN_AUTO);
		if (pourT < POURS && pourT > TRIMS + 4) for (int i = 0; i < 2; i++) g.A_SpawnParticle(Tint(tier[k]), SPF_FULLBRIGHT, 8, 1.3, 0, frandom[rsqasfx](-0.25, 0.25), frandom[rsqasfx](-0.25, 0.25), 11 - i * 0.6, 0, 0, -1.1);
		if (pourT <= TRIMS) { Dress(k); g.A_StartSound("rsqas/glass_clink", CHAN_AUTO, 0, 0.4); }
	}
	void Dress(int k)                           // it is full, and something is on its rim
	{
		full[k] = true;
		if (trim[k]) trim[k].Destroy();
		String n = "RSQAS_PropGarnish" .. (tier[k] + 1) % 3;
		class<Actor> c = n;
		if (!c || !glass[k]) return;
		trim[k] = Put(c, glass[k].pos + (0, 0, 7), glass[k].angle);
		if (trim[k]) trim[k].frame = clamp(tier[k], 0, 12);
	}
	void Tools()                                // the shaker and the strainer, in his hands or by the tap; and what is on the glasses goes where they go
	{
		for (int k = 0; k < SLOTS; k++)
		{
			let t = trim[k];
			if (!t) continue;
			let g = glass[k];
			if (!g || !full[k] || gst[k] == GG_GONE) { t.Destroy(); trim[k] = null; continue; }
			double over = gst[k] == GG_KEEP && job == JOB_POUR && jobK == k ? clamp((pourT - TRIMS + 10) * 0.7, 0.0, 7.0) : 0;          // it comes down on it
			t.SetOrigin(g.pos + (0, 0, over), true); t.angle = g.angle; t.pitch = g.pitch; t.roll = g.roll; t.scale = g.scale;
		}
		if (!shaker || !strainer) return;
		bool at1 = job == JOB_POUR && !full[jobK] && abs(by - TAPY) < 2 && pourT > 0;
		Vector3 s = (9.0, -15, TOP + 3.1), f = (9.0, -21, TOP + 0.3);
		double sp = 0, fp = 0, a = 180 + BARTURN, sr = 0;
		if (at1 && pourT > POURS + 8)           // shaken, by his shoulder
		{
			double w = sin(age * 85.0);
			s = (19.5 - 1.5 * w, by + 4 + 2.6 * w, TOP + 15 + 1.8 * w); sp = 62 + 16 * w; sr = 14;
		}
		else if (at1)                           // over the glass, its mouth down: the mouth is 4.7 from its middle
		{
			double u = clamp((POURS + 8 - pourT) / 8.0, 0.0, 1.0), back = clamp((pourT - TRIMS) / 6.0, 0.0, 1.0);
			sp = 62 + 50 * u * back;
			double lz = 11.6 + 3 * (1 - u * back);
			s = (9 + sin(sp) * 4.7, TAPY, TOP + lz - cos(sp) * 4.7 / level.pixelstretch);
			f = (9 + sin(sp) * 0.1, TAPY, TOP + lz); fp = -sp;
		}
		shaker.SetOrigin(ToRoom(s), true); shaker.angle = a; shaker.pitch = sp; shaker.roll = sr;
		strainer.SetOrigin(ToRoom(f), true); strainer.angle = at1 && pourT <= POURS + 8 ? a + 180 : a + 60; strainer.pitch = fp;
	}
	void Push1(int k)                           // from his hand, along the counter
	{
		gst[k] = GG_SLIDE; gto[k] = Home(k); due[k] = 0; job = JOB_NONE; wipeAt = age + 70;
		if (keep) keep.Act(2, 14);
		if (glass[k]) glass[k].A_StartSound("rsqas/glass_set", CHAN_AUTO);
	}

	// ---- THE REGISTER. What it has: two of RSQ Gadgets' tools, something for his health or his armor, rounds for the gun in his hand; now and then a life.
	static int Worth(String k)
	{
		static const String WHAT[] = { "RSQGA_Mine", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_SentryGun", "RSQGA_Teleporter", "RSQGA_Swarmers", "RSQGA_Emergency", "RSQGA_Beacon",
			"Medikit", "GreenArmor", "BlueArmor", "ammo", "life" };
		static const int G[] = { 100, 150, 200, 200, 200, 200, 250, 300, 350, 400, 400, 100, 150, 300, 100, 1200 };
		for (int i = 0; i < WHAT.Size(); i++) if (k == WHAT[i]) return G[i];
		return 250;
	}
	void Stock()
	{
		Array<String> tool, pick;
		let ga = Named("RSQGA_Service");
		if (ga) { String l = ga.GetString("list"); if (l != "") l.Split(tool, ","); }
		while (pick.Size() < 2 && tool.Size()) { int j = Random[rsqastoy](0, tool.Size() - 1); pick.Push(tool[j]); tool.Delete(j); }
		static const String KIT[] = { "Medikit", "GreenArmor", "BlueArmor" };
		int first = Random[rsqastoy](0, 2);
		while (pick.Size() < 3) { pick.Push(KIT[first]); first = (first + 1) % 3; }
		pick.Push("ammo");
		if (Named("RS_ScoreService") && Random[rsqastoy](0, 3) == 0) pick[0] = "life";
		for (int i = 0; i < 4; i++) { ware[i] = pick[i]; cost[i] = Worth(pick[i]); gone4[i] = false; }
	}
	class<Ammo> Rounds(PlayerPawn mo, int n)    // what the gun in that hand fires
	{
		Weapon w = n ? mo.player.OffhandWeapon : mo.player.ReadyWeapon;
		if (!w) return null;
		return w.AmmoType1;
	}
	bool Refill(PlayerPawn mo)
	{
		bool some = false;
		for (int n = 0; n < 2; n++)
		{
			class<Ammo> c = Rounds(mo, n);
			if (!c || (n == 1 && c == Rounds(mo, 0))) continue;
			let has = mo.FindInventory(c);
			if (has && has.Amount >= has.MaxAmount) continue;
			mo.GiveInventory(c, max(5, GetDefaultByType(c).MaxAmount / 5));
			some = true;
		}
		return some;
	}
	bool HandOver(PlayerPawn mo, String k)
	{
		if (k == "life") { let b = Named("RS_ScoreService"); return b && b.GetInt("givelife", "", 1, 0, mo) >= 0; }
		if (k == "ammo") return Refill(mo);
		if (k.Left(5) ~== "rsqga") { let g = Named("RSQGA_Service"); return g && g.GetInt("give", k, 1, 0, mo) > 0; }
		class<Actor> c = k;
		if (!c) return false;
		let a = Actor.Spawn(c, ToRoom((-32, SCRY - 10, 36)), ALLOW_REPLACE);                  // over the counter to him
		if (a) a.vel = OutD((-1, 0, 2));
		return a != null;
	}
	// a picture in the middle of a place on the screen, as large as fits
	Actor Fit(TextureID x, double cx, double cz, double w, double h, double t)
	{
		if (!x.IsValid()) return null;
		Vector2 sz = TexMan.GetScaledSize(x), o = TexMan.GetScaledOffset(x);
		double s = min(w / max(1.0, sz.x), h / max(1.0, sz.y));
		let g = Actor.Spawn("RSQAS_CardGlyph", page.At(cx - sz.x * s * 0.5 + o.x * s, cz + sz.y * s * 0.5 - o.y * s, t), NO_REPLACE);
		if (g) { g.angle = page.facing; g.picnum = x; g.scale = (s, s); sign.Push(g); }
		return g;
	}
	TextureID Art(String n) { return TexMan.CheckForTexture(String.Format("graphics/rsqas/bar/%s.png", n), TexMan.Type_Any); }
	void Screen4()
	{
		Rub();
		let mo = players[consoleplayer].mo;
		Fit(Art(shopOpen ? "RQBRSCR4" : "RQBRSCR1"), 0, SCRZ, 11.4, 7.2, 0);
		if (!shopOpen || !mo) { Fit(Art("RQBRCOIN"), 0, SCRZ, 5, 5, 0.2); Shift(sign, sway); return; }
		int g = Gold(mo);
		for (int i = 0; i < 4; i++)
		{
			double cx = i % 2 ? 2.8 : -2.8, cz = SCRZ + (i / 2 ? -1.75 : 1.75);
			String k = ware[i];
			TextureID x;
			if (k == "ammo") { class<Ammo> c = Rounds(mo, 0); if (!c) c = Rounds(mo, 1); String a = "Clip"; if (c) a = c.GetClassName(); x = RSQAS_Toy.ItemPic(a); }
			else if (k == "life") x = RSQAS_Toy.ItemPic("Soulsphere");
			else x = RSQAS_Toy.ItemPic(k);
			if (!x.IsValid()) x = Art("RQBRBOX");
			Fit(x, cx, cz + (g < 0 ? 0.0 : 0.5), 4.4, g < 0 ? 2.7 : 1.8, 0.2);
			if (g >= 0)                         // a coin and a number, red when he has not got it
			{
				String s = String.Format("%d", cost[i]);
				double wide = s.Length() * 0.93 + 1.1;
				Fit(Art("RQBRCOIN"), cx - wide * 0.5 + 0.45, cz - 1.0, 0.9, 0.9, 0.3);
				page.Text(s, g >= cost[i] ? "Y" : "R", 0.058, cx - wide * 0.5 + 1.1, cz - 0.55, 0.3, sign);
			}
			if (gone4[i] || (g < 0 && freeUsed)) Fit(Art("RQBRSOLD"), cx, cz, 5.4, 3.3, 0.5);
		}
		Shift(sign, sway);
	}
	void Shop(RSQAS_ToyHands h, bool here)
	{
		if (!till) return;
		Vector3 me = ToBar(h.mo.pos);
		if (age % 3 == 0) { int f = till.frame; if (shopOpen && f < 3) till.frame = f + 1; else if (!shopOpen && f > 0) till.frame = f - 1; }
		if (shopOpen)
		{
			awayT = (me.xy - (-20, SCRY)).Length() > 70 ? awayT + 1 : 0;
			if (awayT > 50) { shopOpen = false; awayT = 0; Screen4(); Say("rsqas/register_key", till); return; }
		}
		for (int i = 0; i < 2; i++)
		{
			bool on = false; double px = 0, pz = 0;
			if (h.good[i] && here && grab[i] < 0)
			{
				Vector3 q = ToBar(h.palm[i]), way = InD(h.way[i]);
				if (h.vr) { px = SCRY - q.y; pz = q.z; on = abs(q.x - SCRX) < 3; }
				else if (way.x > 0.2)           // where he looks on it
				{
					double e = (SCRX - me.x) / way.x;
					px = SCRY - (me.y + way.y * e); pz = h.mo.player.viewz + way.z * e;
					on = e > 0 && e < 72;
				}
				on = on && abs(px) < 6.2 && abs(pz - SCRZ) < 4.2;
			}
			bool fresh = h.vr ? on && !onGlass[i] : on && h.press[i];
			onGlass[i] = on;
			if (!fresh) continue;
			if (!shopOpen) { shopOpen = true; openedAt = age; awayT = 0; Screen4(); Say("rsqas/register_ching", till); return; }
			if (age < openedAt + 14 || age < lastBuy + 14) continue;
			lastBuy = age;
			Buy(h.mo, (pz < SCRZ ? 2 : 0) + (px > 0 ? 1 : 0));
			return;
		}
	}
	void Buy(PlayerPawn mo, int i)
	{
		Say("rsqas/register_key", till);
		int g = Gold(mo);
		if (gone4[i] || (g < 0 ? freeUsed : g < cost[i]) || !HandOver(mo, ware[i])) { Say("*usefail", mo); return; }       // (nothing is taken for what he has no room for)
		if (g < 0) freeUsed = true; else Spend(mo, cost[i]);
		gone4[i] = true;
		Say("rsqas/register_ching", till);
		if (keep && job == JOB_NONE) keep.Act(2, 16);
		Screen4();
	}

	// ---- OVER THE GLASS HE HAS A HAND ON: what it does, and what it costs (nothing, when it is on the house)
	void Untag() { for (int i = 0; i < tagBits.Size(); i++) if (tagBits[i]) tagBits[i].Destroy(); tagBits.Clear(); }
	void Tag(PlayerPawn mo)
	{
		int k = tagged >= 0 && full[tagged] ? tagged : -1;
		if (k < 0 && tagged < 0 && tagHold > 0) { tagHold--; return; }
		int n = k < 0 ? 0 : Price(mo, k), g = n > 0 ? Gold(mo) : 0;
		int key = k < 0 ? -1 : k * 1000 + n * 2 + (g < n ? 1 : 0);
		if (k >= 0) tagHold = 8;
		if (key == tagFor) return;
		tagFor = key;
		Untag();
		if (k < 0) return;
		Vector3 at = ToRoom(gst[k] == GG_STAND ? gpos[k] : Home(k));
		let i = Actor.Spawn("RSQAS_ToyPic", (at.xy, TOP + 15), NO_REPLACE);
		if (i) { i.picnum = Art(String.Format("RQBRI%02d", clamp(tier[k], 0, 12))); i.scale = (0.17, 0.17); tagBits.Push(i); }
		if (n > 0)
		{
			double f = atan2(mo.pos.y - at.y, mo.pos.x - at.x);
			let p = new("RSQAS_Page");
			p.mid = (at.xy, 0); p.near = (cos(f), sin(f)); p.right = (-sin(f), cos(f)); p.facing = f;
			p.size = 1; p.eye = 0; p.stretch = level.pixelstretch;
			String s = String.Format("%d", n);
			double wide = s.Length() * 2.4 + 2.8;
			let c = p.Flat("graphics/rsqas/bar/RQBRCOIN.png", -wide * 0.5, TOP + 14.4, 0, 2.4, 2.4);
			if (c) tagBits.Push(c);
			p.Text(s, g >= n ? "Y" : "R", 0.15, -wide * 0.5 + 2.8, TOP + 14.4, 0, tagBits);
		}
		Shift(tagBits, sway);
	}
}
