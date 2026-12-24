// THE FLAME WHIP (2026-12-24; the owner: "rewrite the whip to be the same as the RSQ Castlevania whip in its behavior").
// The whip's item crash from RSQ Castlevania: its zscript/rscv/crash.zs (the gesture, the second button, Flame, Burn) and
// crashlooks.zs (its light) of 2026-12-21, for the whip alone, under this mod's names. Its vr/CRASH.md has the numbers.
//
// THE GESTURE:  1. hold the whip HIGH OVERHEAD;  2. KEEP IT THERE, still, for half a second (the pause is what keeps an
// overhead crack from ever being one): light gathers on it, the hand hums, and when it is ready the hand gets one clear
// pulse;  3. bring it DOWN HARD. Then the whip burns for ten seconds and every blow is half as hard again.
// THE SECOND BUTTON: hold the whip hand's alt fire half a second (the same light gathers), let go: the same, wherever the
// hand is. Let go early: nothing.
//
// WHAT IS DIFFERENT HERE. The price: 15 hearts in Castlevania, by its own rule: a game with no hearts in it (class
// SmallHeart, Simon's Destiny's) takes none. The Series has none, so here it is free (once every two seconds, and not while
// it burns). The damage keeps this mod's own kind, Whip (whip.zs DmgType has why; Castlevania's burning whip is holy).
// Its sounds were Simon's Destiny's own and are not in this repo: stock Doom's stand in (SNDINFO rsqwp/flame/*).
extend class RSQWP_Whip
{
	const FL_PRICE = 15;             // hearts, where there are hearts
	const FL_PAUSE = 17;             // held still at the top this long: half a second
	const FL_STILL_MPS = 0.5;        // a fist slower than this is still ...
	const FL_STILL_DEG = 2.5;        // ... and the controller turns less than this a tic (a wrist twirling the whip turns 4 and more)
	const FL_UNSTILL = 3;            // a tic that is not still takes this many off the count
	const FL_KEEP_M = 0.12;          // once up, it is up until it is this far under the height
	const FL_DROP_M = 0.30;          // brought down: at least this far under where it was held ...
	const FL_STROKE = 10;            // ... within this many tics of leaving the top
	const FL_SPAN = 4;               // its speed down is taken over this many tics
	const FL_REST = 70;              // nothing again from that hand for two seconds
	const FL_BURNS = 350;            // it burns for ten seconds
	const FL_HURT = 1.5;             // what every blow of the whip is multiplied by
	const FL_TINT = 0xFF8030;        // its light

	int     flStage[NW];             // 0 down   1 held high, counting   2 ready   3 coming down   4 spent or refused: nothing until lowered
	int     flSeen[NW];              // the tic this hand was last read
	int     flCalm[NW];              // tics held still at the top
	int     flStrokeAt[NW];          // the tic it left the top
	int     flRestAt[NW];            // nothing before this tic
	double  flTop[NW];               // the highest the fist has been since it was ready, metres over the floor
	double  flPeak[NW];              // the fastest it has come down in this stroke, m/s
	double  flZs[NW * FL_SPAN];      // its height over the last FL_SPAN tics, the newest first
	Vector3 flRel[NW];               // the fist against the body last tic, metres
	Vector3 flAim[NW];               // where the controller pointed last tic
	int     flBtn[NW];               // THE SECOND BUTTON: tics it has been held
	bool    flBtnOk[NW];             // ... and it is ready
	Actor   flTorch[MAXPLAYERS];     // the burning whip's light

	// while it burns, what the whip's blows are multiplied by (0: it is not burning). Read by chain.zs Draw and fx.zs Hurt.
	static clearscope double Aflame(PlayerPawn pmo)
	{
		let vk = pmo ? RSQWP_WhipWeapon(pmo.FindInventory("RSQWP_WhipWeapon")) : null;
		return vk && level.maptime < vk.flameUntil ? vk.flameHurt : 0;
	}

	// a player's own settings
	static bool FlSw(PlayerPawn pmo, Name n, bool dflt)
	{
		let c = RSQWP_CvKeep.Get(n, pmo.player);
		return c ? c.GetBool() : dflt;
	}
	static double FlNum(PlayerPawn pmo, Name n, double dflt, double lo, double hi)
	{
		let c = RSQWP_CvKeep.Get(n, pmo.player);
		return c ? clamp(c.GetFloat(), lo, hi) : dflt;
	}
	// the hearts (Castlevania's rule: no such thing in the game, and there are always enough)
	static clearscope class<Inventory> FlHeart() { Name n = 'SmallHeart'; class<Inventory> c = n; return c; }
	static int FlHearts(PlayerPawn pmo) { let c = FlHeart(); return c ? pmo.CountInv(c) : 99; }
	static bool FlPay(PlayerPawn pmo)
	{
		if (FlHearts(pmo) < FL_PRICE) return false;
		let c = FlHeart();
		if (c) pmo.TakeInventory(c, FL_PRICE);
		return true;
	}

	// HOW FAR THE FIST IS OVER THE EYES, metres: overhead is over YOUR head, standing or seated. No headset, or no sample
	// yet: -99, and the rule over the floor stands. relZ: the fist against the game's own eye, metres.
	static double FlOverEyes(PlayerPawn pmo, double relZ, double ps, double vu)
	{
		if (!pmo.player.PlayInVR) return -99;
		let adj = RSQWP_CvKeep.Find('vr_height_adjust');
		double hmdM = pmo.HmdPosition.y + (adj ? adj.GetFloat() : 0.0);
		if (hmdM < 0.3) return -99;
		let cb = RSQWP_CvKeep.Find('vr_crouch_use_button');
		if (!cb || cb.GetBool()) return relZ + pmo.ViewHeight * ps / vu - hmdM;    // the hands hang from a floor under the game's own eye height
		return relZ;                                                               // the view itself is at the headset's height
	}

	// where the light gathers: the handle's collar
	Vector3 FlPlace(PlayerPawn pmo, int h)
	{
		int i = pmo.PlayerNumber() * 2 + h;
		if (wstate[i] == ST_IDLE || wby[i] != pmo) return BodyHand(pmo, h);
		return ToMap(hb[i] + hd[i] * HANDLEN);
	}

	void FlameTick()
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			let pmo = playeringame[pn] ? PlayerPawn(players[pn].mo) : null;
			let vk = pmo && pmo.Health > 0 && players[pn].playerstate == PST_LIVE && rsqwp_on ? RSQWP_WhipWeapon(pmo.FindInventory("RSQWP_WhipWeapon")) : null;
			if (!vk)
			{
				FlDown(pn * 2); FlDown(pn * 2 + 1);
				flBtn[pn * 2] = 0; flBtn[pn * 2 + 1] = 0; flBtnOk[pn * 2] = false; flBtnOk[pn * 2 + 1] = false;
				FlDark(pn);
				continue;
			}
			for (int h = 0; h < 2; h++) FlHand(pmo, pn, h, vk);
			FlBurn(pmo, pn, vk);
		}
	}
	void FlDown(int s) { flStage[s] = 0; flCalm[s] = 0; }
	void FlDark(int pn) { if (flTorch[pn]) flTorch[pn].Destroy(); flTorch[pn] = null; }

	// ---- THE GESTURE, one hand, every tic ------------------------------------------------------------------------------
	void FlHand(PlayerPawn pmo, int pn, int h, RSQWP_WhipWeapon vk)
	{
		int s = pn * 2 + h;
		bool have = (h ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon) == vk && FlSw(pmo, 'rsqwp_flame', true);
		bool busy = level.maptime < vk.flameUntil;
		bool was = level.maptime - flSeen[s] == 1;
		flSeen[s] = level.maptime;
		if (!have || busy) { flBtn[s] = 0; flBtnOk[s] = false; }
		else if (FlButton(pmo, h, s, vk)) return;
		if (!have || busy || !RSQWP_Util.PoseGood(pmo, h)) { FlDown(s); flSeen[s] = 0; return; }

		// the fist: against the body (its feet across, its eyes up), and over the floor
		double ps = RSQWP_Util.PS(), vu = M2U();
		Vector3 fist = BodyHand(pmo, h), aimB, fw;
		[aimB, fw] = AimHandle(s, pmo, h);
		double eye = SteadyEye(pmo);
		Vector3 rel = (fist.x - pmo.pos.x, fist.y - pmo.pos.y, (fist.z - pmo.pos.z - eye) * ps) / vu;
		double z = rel.z + eye * ps / vu;
		double mps = was ? (rel - flRel[s]).Length() * TICRATE : 99.0;
		double turn = was ? acos(clamp(fw dot flAim[s], -1.0, 1.0)) : 99.0;
		// its speed downward, over FL_SPAN tics (a hand whose pose comes a frame late then reads a quarter too fast at most)
		double fall = was ? (flZs[s * FL_SPAN + FL_SPAN - 1] - z) / FL_SPAN * TICRATE : 0.0;
		flRel[s] = rel; flAim[s] = fw;
		for (int k = FL_SPAN - 1; k > 0; k--) flZs[s * FL_SPAN + k] = was ? flZs[s * FL_SPAN + k - 1] : z;
		flZs[s * FL_SPAN] = z;
		if (!was) { FlDown(s); return; }

		double high = FlNum(pmo, 'rsqwp_flame_height', 1.8, 1.0, 2.6), hard = FlNum(pmo, 'rsqwp_flame_down', 2.5, 1.0, 8.0);
		double over = FlSw(pmo, 'rsqwp_flame_from_head', true) ? FlOverEyes(pmo, rel.z, ps, vu) : -99;
		if (over > -90) high = z - over + FlNum(pmo, 'rsqwp_flame_over', 0.20, -0.2, 0.8);
		if (flStage[s] == 0)
		{
			if (z < high || level.maptime < flRestAt[s]) return;
			flStage[s] = 1; flCalm[s] = 0;
			return;
		}
		if (flStage[s] == 4)
		{
			if (z < high - FL_KEEP_M) FlDown(s);
			return;
		}
		if (flStage[s] == 1)
		{
			if (z < high - FL_KEEP_M) { FlDown(s); return; }
			if (mps > FL_STILL_MPS || turn > FL_STILL_DEG) { flCalm[s] = max(0, flCalm[s] - FL_UNSTILL); return; }
			flCalm[s]++;
			if (flCalm[s] >= 3) FlGather(pmo, h, double(flCalm[s]) / FL_PAUSE);
			if (flCalm[s] < FL_PAUSE) return;
			if (FlHearts(pmo) < FL_PRICE) { FlRefuse(pmo, h, s); return; }
			flStage[s] = 2; flTop[s] = z;
			FlReady(pmo, h);
			if (rsqwp_debug != 0) Console.Printf("T_WPW %d FLAME t%d: held high and still for %d tics (%.2f m over the floor%s): ready", s, level.maptime, flCalm[s], z, over > -90 ? String.Format(", %.2f m over the eyes", over) : "");
			return;
		}
		// ready (2), or coming down (3)
		FlGather(pmo, h, 1.0);
		if (flStage[s] == 2)
		{
			flTop[s] = max(flTop[s], z);
			if (mps <= FL_STILL_MPS * 2 && z >= high - FL_KEEP_M) return;        // it waits at the top for as long as it is held there
			flStage[s] = 3; flStrokeAt[s] = level.maptime; flPeak[s] = 0;
		}
		flPeak[s] = max(flPeak[s], fall);
		if (flTop[s] - z >= FL_DROP_M && flPeak[s] >= hard) { FlFire(pmo, h, s, vk, String.Format("brought down hard (%.2f m by now, at %.1f m/s)", flTop[s] - z, flPeak[s])); return; }
		if (level.maptime - flStrokeAt[s] < FL_STROKE)
		{
			if (mps <= FL_STILL_MPS && z >= high - FL_KEEP_M) flStage[s] = 2;     // only a wobble: it is still up there
			return;
		}
		if (rsqwp_debug != 0) Console.Printf("T_WPW %d FLAME t%d: lowered or moved off, not struck (%.2f m down, %.1f m/s at most; it wants %.2f m at %.1f m/s)", s, level.maptime, flTop[s] - z, flPeak[s], FL_DROP_M, hard);
		flStage[s] = 4;
	}

	// ---- THE SECOND BUTTON ----------------------------------------------------------------------------------------------
	// Held half a second and let go. The off hand has its own in the engine's list; when the main hand is bare, the main
	// hand's second button speaks for the whip in the off hand as well. True: this hand is busy with the button this tic.
	static bool FlBare(PlayerPawn pmo)
	{
		let w = pmo.player.ReadyWeapon;
		if (!w || w == pmo.player.OffhandWeapon) return true;
		String n = w.GetClassName();
		n = n.MakeLower();
		return n.IndexOf("fist") >= 0 || n ~== "RSQ_Hands" || n ~== "RSQ_Glove" || n ~== "Melee_Attacks" || n ~== "UBQS_ForceHand" || n.IndexOf("emptyhand") >= 0;
	}
	bool FlButton(PlayerPawn pmo, int h, int s, RSQWP_WhipWeapon vk)
	{
		if (!FlSw(pmo, 'rsqwp_flame_button', true)) { flBtn[s] = 0; flBtnOk[s] = false; return false; }
		bool alt = (pmo.player.cmd.buttons & (h ? BT_OFFHANDALTATTACK : BT_ALTATTACK)) != 0;
		if (h == 1 && !alt && (pmo.player.cmd.buttons & BT_ALTATTACK) && FlBare(pmo)) alt = true;
		if (!alt)
		{
			bool go = flBtn[s] >= FL_PAUSE && flBtnOk[s];
			flBtn[s] = 0; flBtnOk[s] = false;
			if (!go) return false;
			FlFire(pmo, h, s, vk, "the second button let go");
			return true;
		}
		if (flBtn[s] == 0 && level.maptime < flRestAt[s]) return false;
		flBtn[s]++;
		if (flBtn[s] == 1) { FlDown(s); flBtnOk[s] = false; }
		if (flBtn[s] >= 3 && (flBtn[s] < FL_PAUSE || flBtnOk[s])) FlGather(pmo, h, min(1.0, double(flBtn[s]) / FL_PAUSE));
		if (flBtn[s] == FL_PAUSE)
		{
			if (FlHearts(pmo) < FL_PRICE) FlRefuse(pmo, h, s);
			else
			{
				flBtnOk[s] = true;
				FlReady(pmo, h);
				if (rsqwp_debug != 0) Console.Printf("T_WPW %d FLAME t%d: the second button held for %d tics: ready", s, level.maptime, flBtn[s]);
			}
		}
		return true;
	}

	// ---- its moments --------------------------------------------------------------------------------------------------------
	void FlGather(PlayerPawn pmo, int h, double f)
	{
		f = clamp(f, 0.0, 1.0);
		Vector3 at = FlPlace(pmo, h), c = at - pmo.pos;
		RSQWP_FlameFx.Charge(pmo, at, f);
		for (int k = 0; k < 3; k++)
		{
			double an = frandom(0, 360), el = frandom(-60, 60), r = 28.0 - 14.0 * f;
			Vector3 o = (cos(an) * cos(el), sin(an) * cos(el), sin(el)) * r;
			pmo.A_SpawnParticle(FL_TINT, SPF_FULLBRIGHT, 8, 2.5 + 1.5 * f, 0, c.x + o.x, c.y + o.y, c.z + o.z, -o.x / 8, -o.y / 8, -o.z / 8, 0, 0, 0, 1.0, -1, -0.2);
		}
		if (level.maptime % 4 == 0) Buzz(pmo, h, (0.12 + 0.35 * f) * Feel(pmo), 4);
	}
	void FlReady(PlayerPawn pmo, int h)
	{
		pmo.A_StartSound("rsqwp/flame/ready", CHAN_AUTO, 0, 0.8);
		Buzz(pmo, h, 0.9 * Feel(pmo), 6);
		Vector3 at = FlPlace(pmo, h);
		RSQWP_FlameFx.Burst(at, FL_TINT, 16, 2.5, 3.0);
		RSQWP_FlameFx.Ready(at);
	}
	// too few hearts: a small buzz, and nothing more until the hand has been lowered
	void FlRefuse(PlayerPawn pmo, int h, int s)
	{
		flStage[s] = 4;
		pmo.A_StartSound("MENUBEEP", CHAN_AUTO, 0, 0.7);
		Buzz(pmo, h, 0.25 * Feel(pmo), 2);
		if (rsqwp_debug != 0) Console.Printf("T_WPW %d FLAME t%d: refused, %d hearts of %d", s, level.maptime, FlHearts(pmo), FL_PRICE);
	}
	void FlFire(PlayerPawn pmo, int h, int s, RSQWP_WhipWeapon vk, String why)
	{
		flStage[s] = 4; flRestAt[s] = level.maptime + FL_REST;
		if (!FlPay(pmo)) { FlRefuse(pmo, h, s); return; }
		Vector3 at = FlPlace(pmo, h);
		RSQWP_FlameFx.Release(pmo, at, 140, 70);
		vk.flameUntil = level.maptime + FL_BURNS;
		vk.flameHurt = FL_HURT;
		pmo.A_StartSound("rsqwp/flame/lit", CHAN_AUTO, 0, 1.0);
		pmo.A_StartSound("rsqwp/whip/crackheavy", CHAN_AUTO, 0, 0.8);
		pmo.A_SetBlend(0xFF7A20, 0.3, 14);
		RSQWP_FlameFx.Ring((pmo.pos.xy, pmo.floorz), 140, FL_TINT);
		RSQWP_FlameFx.Burst(at, 0xFFC040, 24, 4.0, 4.0);
		Buzz(pmo, h, 1.0 * Feel(pmo), 14);
		Count(pmo, TL_FLAME);
		if (rsqwp_debug != 0) Console.Printf("T_WPW %d FLAME t%d: %s: the whip burns for %d tics, its blows %.1f times as hard", s, level.maptime, why, FL_BURNS, FL_HURT);
	}

	// the whip burns: fire along the thong, a light at its end, a low hum in the hand
	void FlBurn(PlayerPawn pmo, int pn, RSQWP_WhipWeapon vk)
	{
		int left = vk.flameUntil - level.maptime;
		if (vk.flameUntil <= 0 || left > FL_BURNS)                                 // (more than it can have left: another map's clock)
		{
			vk.flameUntil = 0;
			FlDark(pn);
			return;
		}
		if (left <= 0)
		{
			vk.flameUntil = 0;
			FlDark(pn);
			pmo.A_StartSound("rsqwp/flame/out", CHAN_AUTO, 0, 0.8);
			if (rsqwp_debug != 0) Console.Printf("T_WPW FLAME t%d: burnt out", level.maptime);
			return;
		}
		int wh = vk.Hand(), i = pn * 2 + wh;
		bool drawn = (pmo.player.ReadyWeapon == vk || pmo.player.OffhandWeapon == vk) && wby[i] == pmo && wstate[i] != ST_IDLE;
		if (!drawn) { FlDark(pn); return; }
		int o = i * NP;
		double dying = min(1.0, left / 35.0);                                      // it sinks in its last second
		for (int k = 1; k <= NN; k++)
		{
			if (frandom(0, 1) > dying) continue;
			Vector3 q = ToMap(wp[o + k]) - pmo.pos;
			int t3 = (k + level.maptime) % 3;
			int col = t3 == 0 ? 0xFFD060 : t3 == 1 ? 0xFF7A18 : 0xFF3A08;
			pmo.A_SpawnParticle(col, SPF_FULLBRIGHT, 9, 4.5, 0, q.x + frandom(-1, 1), q.y + frandom(-1, 1), q.z + frandom(-1, 1), frandom(-0.2, 0.2), frandom(-0.2, 0.2), frandom(0.4, 1.1), 0, 0, 0.03, 0.95, -1, -0.3);
			if ((k + level.maptime) % 4 == 0) RSQWP_FlameFx.Ember(q + pmo.pos);
		}
		Vector3 tip = ToMap(wp[o + NN]);
		if (!flTorch[pn]) flTorch[pn] = Actor.Spawn("RSQWP_FlameTorch", tip, NO_REPLACE);
		if (flTorch[pn])
		{
			flTorch[pn].SetOrigin(tip, true);
			RSQWP_FakeLights.Attach(flTorch[pn], 'flame', DynamicLight.PointLight, FL_TINT, int((84 + 10 * sin(level.maptime * 31.0)) * dying), 0, DynamicLight.LF_ATTENUATE);
		}
		if (left % 30 == 0) Snd(tip, "rsqwp/flame/burn", 0.45);
		if (left % 8 == 0) Buzz(pmo, wh, 0.14 * Feel(pmo), 5);
	}
}

class RSQWP_FlameTorch : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP Radius 1; Height 1; }
	States { Spawn: TNT1 A -1; Stop; }
}

// ITS LIGHT (Castlevania's crashlooks.zs, the whip's colour of it: the pictures RVXF flare, RVXH halo, RVXR ring, RVXC seal,
// RVXB beam, drawn there by vr/fx/fxart.py). Added to the screen, full bright; nothing here hurts or decides anything.
class RSQWP_Fx : Actor
{
	Default
	{
		+NOBLOCKMAP; +NOGRAVITY; +NOINTERACTION; +BRIGHT; +NOTIMEFREEZE; +DONTSPLASH; +NOTONAUTOMAP;
		RenderStyle "Add";
		Radius 1; Height 1;
	}
	int life, age, tail;             // tail: it fades over its last so many tics (0: over its whole life)
	double s0, s1, a0, spin, fadeIn; // size from and to, its light, degrees a tic, the part of its life it comes up over
	Actor stick; Vector3 off;        // it stays on this, here
	Vector3 go;                      // or moves so far a tic
	States
	{
	Spawn:
		RVXF A -1 Bright;
		Stop;
	Pics:
		RVXH A 0; RVXR A 0; RVXC A 0; RVXB A 0;
		Stop;
	}
	override void Tick()
	{
		if (++age >= life) { Destroy(); return; }
		double f = double(age) / life;
		double sc = s0 + (s1 - s0) * (1.0 - (1.0 - f) * (1.0 - f));
		scale = (sc, sc);
		double rise = fadeIn > 0 ? min(1.0, f / fadeIn) : 1.0;
		double sink = tail > 0 ? min(1.0, double(life - age) / tail) : (1.0 - f) ** 1.3;
		alpha = a0 * rise * sink;
		if (spin != 0) { if (bFlatSprite) angle += spin; else roll += spin; }
		if (stick) SetOrigin(stick.pos + off, true);
		else if (!(go ~== (0, 0, 0))) SetOrigin(pos + go, true);
	}
}

class RSQWP_FxLight : Actor
{
	Default { +NOBLOCKMAP; +NOGRAVITY; +NOINTERACTION; +NOTIMEFREEZE; +NOTONAUTOMAP; Radius 1; Height 1; }
	int life, age, col, tail;
	double reach, flick;
	Actor stick; Vector3 off;
	States { Spawn: TNT1 A -1; Stop; }
	override void Tick()
	{
		if (++age >= life) { Destroy(); return; }
		double f = double(age) / life;
		double sink = tail > 0 ? min(1.0, double(life - age) / tail) : (1.0 - f) ** 0.8;
		double r = reach * min(1.0, age / 3.0) * sink * (1.0 + flick * sin(age * 47.0));
		RSQWP_FakeLights.Attach(self, 'fx', DynamicLight.PointLight, col, int(max(1.0, r)), 0, DynamicLight.LF_ATTENUATE);
		if (stick) SetOrigin(stick.pos + off, true);
	}
}

class RSQWP_FlameFx play
{
	const TINT = 0xFF8030;
	static bool On() { return rsqwp_flame_dazzle; }
	// a ring of sparks going out along the floor, and a burst of them
	static void Ring(Vector3 at, double radius, int col, int n = 48)
	{
		let c = Actor.Spawn("RSQWP_WhipTip", at + (0, 0, 2), NO_REPLACE);
		if (!c) return;
		double sp = radius / 14.0;
		for (int k = 0; k < n; k++)
		{
			double a = k * 360.0 / n;
			c.A_SpawnParticle(col, SPF_FULLBRIGHT, 14, 6, 0, 0, 0, 0, cos(a) * sp, sin(a) * sp, 0.4, 0, 0, 0, 1.0, -1, 0);
		}
	}
	static void Burst(Vector3 at, int col, int n, double speed = 3.0, double size = 3.0)
	{
		let c = Actor.Spawn("RSQWP_WhipTip", at, NO_REPLACE);
		if (!c) return;
		for (int k = 0; k < n; k++)
		{
			double a = frandom(0, 360), p = frandom(-70, 70), v = frandom(0.4, 1.0) * speed;
			c.A_SpawnParticle(col, SPF_FULLBRIGHT, 12, size, 0, 0, 0, 0, cos(a) * cos(p) * v, sin(a) * cos(p) * v, sin(p) * v, 0, 0, -0.1, 1.0, -1, -0.15);
		}
	}
	// one picture of light. flat: it lies on a floor
	static RSQWP_Fx Make(Vector3 at, Name spr, int life, double s0, double s1, double a0 = 1.0, bool flat = false, double spin = 0, double fadeIn = 0, int tail = 0)
	{
		let a = RSQWP_Fx(Actor.Spawn("RSQWP_Fx", at, NO_REPLACE));
		if (!a) return null;
		a.sprite = Actor.GetSpriteIndex(spr); a.frame = 0;
		a.life = max(2, life); a.s0 = s0; a.s1 = s1; a.a0 = a0; a.spin = spin; a.fadeIn = fadeIn; a.tail = tail;
		a.scale = (s0, s0); a.alpha = fadeIn > 0 ? 0.0 : a0;
		if (flat) { a.bFlatSprite = true; a.angle = frandom(0, 360); }
		else if (spin != 0) { a.bRollSprite = true; a.roll = frandom(0, 360); }
		return a;
	}
	static RSQWP_FxLight Light(Vector3 at, double reach, int life, double flick = 0, Actor stick = null, int tail = 0)
	{
		let a = RSQWP_FxLight(Actor.Spawn("RSQWP_FxLight", at, NO_REPLACE));
		if (!a) return null;
		a.col = TINT; a.reach = reach; a.life = life; a.flick = flick; a.tail = tail;
		if (stick) { a.stick = stick; a.off = at - stick.pos; }
		return a;
	}
	// it gathers (f: 0 to 1): light pulses on the whip, and a seal draws itself faintly under the feet
	static void Charge(PlayerPawn pmo, Vector3 at, double f)
	{
		if (!On()) return;
		int t = level.maptime;
		if (t % 3 == 0) Make(at, 'RVXH', 7, 0.08 + 0.30 * f, 0.04, 0.35 + 0.4 * f);
		if (f > 0.25 && t % 5 == 0) Make(at, 'RVXF', 7, 0.06, 0.12 + 0.30 * f, 0.8, false, 12);
		if (t % 6 == 0) Make((pmo.pos.xy, pmo.floorz + 1.5), 'RVXC', 9, 0.10 + 0.22 * f, 0.12 + 0.24 * f, 0.25 + 0.35 * f, true, 3);
	}
	// it is ready: one clear star
	static void Ready(Vector3 at)
	{
		if (!On()) return;
		Make(at, 'RVXF', 13, 0.12, 0.8, 1.0, false, 6);
		Make(at, 'RVXR', 10, 0.03, 0.16, 0.8);
		Light(at, 180, 10);
	}
	// it is let go. reach: how far it reaches (units). lasts: how long its seal stays under the feet (tics)
	static void Release(PlayerPawn pmo, Vector3 at, double reach, int lasts)
	{
		if (!On()) return;
		Vector3 feet = (pmo.pos.xy, pmo.floorz + 1.5);
		Make(at, 'RVXF', 18, 0.18, 0.72, 1.0, false, 4);                          // the star
		Make(at, 'RVXH', 6, 0.3, 1.0, 0.7);                                       // the bloom
		Light(at, 420, 26, 0, pmo);                                               // the room lit
		Make(feet, 'RVXR', 18, 0.08, reach / 220.0, 1.0, true);                   // two shock rings, one behind the other
		Make(feet, 'RVXR', 30, 0.04, reach * 1.6 / 220.0, 0.55, true);
		double far = clamp(reach * 0.45, 56.0, 110.0), turn0 = frandom(0, 60);    // columns of light in a ring ROUND him
		for (int k = 0; k < 6; k++)
			Make(feet + (cos(turn0 + k * 60) * far, sin(turn0 + k * 60) * far, 0), 'RVXB', 22 + 2 * k, 0.25, 1.15, 0.8);
		let s = Make(feet, 'RVXC', lasts, 0.12, reach / 238.0, 0.85, true, 1.6, 0.06, 24);
		if (s) { s.stick = pmo; s.off = (0, 0, pmo.floorz + 1.5 - pmo.pos.z); }
		Light(feet + (0, 0, 40), 150, lasts, 0.06, pmo, 24);
	}
	// a ball of fire's light on a link of the thong
	static void Ember(Vector3 at)
	{
		if (!On()) return;
		let m = Make(at, 'RVXH', 8, 0.17, 0.05, 0.55);
		if (m) m.go = (0, 0, 0.9);
	}
}

// WHAT THE WHIP SAYS ABOUT A PLAYER when another mod asks (service.zs RSQWP_Service has the list of questions).
extend class RSQWP_Whip
{
	// the answers about a player (RSQWP_Service); false: not a question of these
	int, bool Tell(PlayerPawn pmo, String req)
	{
		static const String COUNTS[] = { "count.out", "count.crack", "count.hit", "count.perfect", "count.ground", "count.touch", "count.shield",
			"count.aside", "count.back", "count.catch", "count.swing", "count.letgo", "count.flame", "count.wide", "count.lash" };
		int pn = pmo.PlayerNumber(), a = pn * 2, b = a + 1;
		for (int k = 0; k < TL_N; k++) if (req ~== COUNTS[k]) return tally[pn * TL_N + k], true;
		if (req ~== "swinging") return ((gHeld[a] || gHeld[b]) && pmo.pos.z > pmo.floorz + GR_FLOOR) ? 1 : 0, true;
		if (req ~== "swings") return tally[pn * TL_N + TL_SWING], true;
		if (req ~== "released")
		{
			int since = level.maptime - max(gLeft[a], gLeft[b]);
			return (max(gLeft[a], gLeft[b]) > 0 && since >= 0 && since <= RSQWP_Events.KEEP) ? since : -1, true;
		}
		if (req ~== "is.held") return wstate[a] == ST_OUT ? 1 : wstate[b] == ST_OUT ? 2 : 0, true;
		if (req ~== "is.out") return (rlTrig[a] || rlTrig[b]) ? 1 : 0, true;
		if (req ~== "is.shield") return (spOn[a] || spOn[b]) ? 1 : 0, true;
		if (req ~== "is.glint") return (gCand[a * GR_NC] || gCand[b * GR_NC]) ? 1 : 0, true;
		if (req ~== "is.caught") return (gHeld[a] || gHeld[b]) ? 1 : 0, true;
		if (req ~== "is.ready") return (flStage[a] == 2 || flStage[a] == 3 || flStage[b] == 2 || flStage[b] == 3 || flBtnOk[a] || flBtnOk[b]) ? 1 : 0, true;
		if (req ~== "is.burning")
		{
			let wp0 = RSQWP_WhipWeapon(pmo.FindInventory("RSQWP_WhipWeapon"));
			return Aflame(pmo) > 0 && wp0 ? wp0.flameUntil - level.maptime : 0, true;
		}
		return 0, false;
	}
}
