// RSQ Texture Lights: THE FLASHLIGHT AND FLARES IN THE FIELD (experimental, 2026-12-18).
//
// The series plays with the game's dynamic lights off, so a flashlight and a flare made of dynamic lights light
// nothing. Here they are lights of the field: every wall, floor, ceiling and thing works them out for its own pixels
// (tools/field/torch.glsl) from a few numbers in RSTLHDR row 254.
//   A BEAM   (a flashlight): a real cone from the lens. A hot middle, a soft edge between the inner and the outer
//            angle, a faint spill round it, fading with the distance out to its reach. And THE BOUNCE: the spot the
//            beam lands on throws a little of its light back on what is round it, as a lit wall does in a dark room.
//   A FLARE  a point light that follows an actor, with a reach, a color and a strength; the shader makes it waver.
// Nothing here knows RSQ FnF. Any mod asks by name (service.zs sends every request that starts "torch." here):
//   let it = ServiceIterator.Find("RSTL_Service"); Service s; while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') break;
//
//   s.GetInt("torch.ready")                       1: the field shows beams and flares now (make no light of your own);
//                                                 0: it does not (make your own). -1: no Texture Lights of this age.
//   s.GetInt("torch.beam", numbers, id)           every tic while the flashlight is on. id 0 to 7 (the player's number).
//       numbers, one space between: "x y z  dx dy dz  inner outer reach  rgb strength  [mx my mz  ax ay az  [hx hy hz]]"
//         x y z        the lens, map units          dx dy dz     where it points (map units, any length)
//         inner outer  the cone's half angles, degrees: full light inside inner, none past outer
//         reach        map units                    rgb          the color as one number (0xRRGGBB, written in decimal)
//         strength     1 is a full light (a low battery, a warm-up: less)
//         mx my mz     how far the lens will move in this tic, and ax ay az how far the direction will turn (the
//                      difference of two unit vectors): the beam is placed again every FRAME along them, so it stays
//                      on the hand between tics. Left out: worked out here from the last tic's.
//         hx hy hz     where the beam's middle lands (the bounce comes from there). Left out: no bounce.
//       returns 1: shown, make no light of your own. 0: not shown.
//       A beam not told again for 3 tics goes out by itself.
//   s.GetInt("torch.beam.off", "", id)            it is off now.
//   s.GetInt("torch.flare", numbers, 0, 0, actor) the actor gives light until "torch.flare.off" or it is gone. Tell it
//       again whenever a number changes (the light eases to the new numbers over a few tics).
//       numbers: "zofs reach rgb strength [mx my mz]"
//         zofs         the light's height over the actor's place
//         reach        map units (a dynamic light of intensity r lights 2 r: send 2 r)
//         mx my mz     for an actor that is PLACED each tic and has no motion of its own (a light held in a hand): how
//                      far it will move in this tic. Left out: the actor is followed as the engine draws it.
//       returns 1: shown. 0: not shown (and forgotten).
//   s.GetInt("torch.flare.off", "", 0, 0, actor)
//   s.GetInt("torch.cards")                       1: this version also takes a beam and a flare BY OBJECT (2026-12-23):
//   s.GetInt("torch.beam.card", "", id, 0, card)   / s.GetInt("torch.flare.card", "", 0, 0, card): the same numbers on an
//                                                  actor's own fields (TorchAsk says which); the text doors stay.
//
// Up to 2 beams (the player's own first, then the nearest) and 8 flares (the nearest) are shown at once.
// THE NUMBERS, RSTLHDR row 254 (x = the column; read in the shader as RF_H(x, 254)):
//   0            red = beams shown (0 to 2), green = flares shown (0 to 8), blue = the map's pixel stretch x 100
//   8 + 16 b     beam b (0, 1), 12 texels:
//     +0 +1 +2   the lens: x, y, z, each (v + 32768) x 256 as one 24-bit number (red the high byte)
//     +3 +4 +5   the direction: x, y, z, each (v + 1) x 8388607.5 as one 24-bit number
//     +6         the color, its brightest channel 255
//     +7         red = inner angle x 4, green = outer angle x 4, blue = reach / 8
//     +8         red = strength x 64, green = the bounce's strength x 255, blue = the bounce's reach / 4
//     +9 +10 +11 the bounce's place: x, y, z as the lens
//   64 + 8 f     flare f (0 to 7), 5 texels:
//     +0         red = reach / 4, green = strength x 64, blue = a number of its own (the waver's phase)
//     +1 +2 +3   its place: x, y, z as the lens
//     +4         its color
// Every texel of a shown light is written every tic (a few dozen fills), so nothing is kept about what the canvas
// holds; with nothing shown one texel is written. While Smooth Flashlight is on, the places and directions are also
// written every frame (RenderOverlay: 6 fills a beam, 3 a moving flare), a frame ahead.
// TEST without any other mod: rstl_torchtest 1 (a flashlight from your eyes), 2 (a flare that follows you), 3 (both).

extend class RSTL_Handler
{
	const TQ_BEAMS = 8;             // beams kept: an id is 0 to 7
	const TQ_SHOWN = 2;             // beams the shaders are given
	const TQ_KEPT = 24;             // flares kept
	const TQ_FLARES = 8;            // flares the shaders are given
	const TQ_ROW = 254;
	ui transient int tqHead;      // how many beams and flares are painted (field.zs, what is not there)
	const TQ_STALE = 3;             // a beam not told again for this many tics is out
	const TQ_TEST = 7;              // the id of rstl_torchtest's beam

	// ---- beams ----
	Vector3 tqPos[TQ_BEAMS], tqDir[TQ_BEAMS], tqMv[TQ_BEAMS], tqDv[TQ_BEAMS], tqBnc[TQ_BEAMS];
	double tqIn[TQ_BEAMS], tqOut[TQ_BEAMS], tqReach[TQ_BEAMS], tqStr[TQ_BEAMS], tqBncS[TQ_BEAMS], tqBncR[TQ_BEAMS];
	int tqCol[TQ_BEAMS], tqAt[TQ_BEAMS];          // tqAt: maptime + 1 when last told, 0 off
	// ---- flares ----
	Array<Actor> tqfAct;
	Array<double> tqfZ, tqfReach, tqfStr;         // as told
	Array<double> tqfNowReach, tqfNowStr, tqfNowR, tqfNowG, tqfNowB;      // as shown: eased toward what was told
	Array<double> tqfMx, tqfMy, tqfMz;            // a placed actor's move this tic
	Array<int> tqfCol, tqfLed, tqfSeed;
	int tqTestAt;

	clearscope bool TorchLit(int i)
	{
		return i >= 0 && i < TQ_BEAMS && tqAt[i] > 0 && level.maptime + 1 - tqAt[i] <= TQ_STALE && tqStr[i] > 0.004;
	}

	// how a beam's light falls with the distance (the shader's own sum: torch.glsl RT_Fall)
	static double TorchFall(double d, double reach)
	{
		double t = clamp(d / max(reach, 1.0), 0.0, 1.0);
		double k = 1.0 - t * t;
		return k * k * (0.45 + 0.55 / (1.0 + d * d / (400.0 * 400.0)));
	}

	void TorchDrop(int k)
	{
		tqfAct.Delete(k); tqfZ.Delete(k); tqfReach.Delete(k); tqfStr.Delete(k); tqfCol.Delete(k); tqfLed.Delete(k); tqfSeed.Delete(k);
		tqfNowReach.Delete(k); tqfNowStr.Delete(k); tqfNowR.Delete(k); tqfNowG.Delete(k); tqfNowB.Delete(k);
		tqfMx.Delete(k); tqfMy.Delete(k); tqfMz.Delete(k);
	}

	int TorchAsk(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		bool ok = rstl_on && rstl_torch && FieldMode();
		if (request ~== "torch.ready") return ok ? 1 : 0;

		if (request ~== "torch.beam.off")
		{
			if (intArg >= 0 && intArg < TQ_BEAMS) tqAt[intArg] = 0;
			return ok ? 1 : 0;
		}
		if (request ~== "torch.beam")
		{
			int i = intArg;
			if (i < 0 || i >= TQ_BEAMS) return 0;
			if (!ok) { tqAt[i] = 0; return 0; }
			Array<String> v;
			stringArg.Split(v, " ");
			int vn = v.Size();
			if (vn < 11) return 0;
			Vector3 p = (v[0].ToDouble(), v[1].ToDouble(), v[2].ToDouble());
			Vector3 d = (v[3].ToDouble(), v[4].ToDouble(), v[5].ToDouble());
			Vector3 mv = (0, 0, 0), dv = (0, 0, 0), hit = (0, 0, 0);
			if (vn >= 17)
			{
				mv = (v[11].ToDouble(), v[12].ToDouble(), v[13].ToDouble());
				dv = (v[14].ToDouble(), v[15].ToDouble(), v[16].ToDouble());
			}
			if (vn >= 20) hit = (v[17].ToDouble(), v[18].ToDouble(), v[19].ToDouble());
			return TorchBeamSet(i, p, d, vn >= 17, mv, dv, v[6].ToDouble(), v[7].ToDouble(), v[8].ToDouble(), v[9].ToInt(), v[10].ToDouble(), vn >= 20, hit);
		}
		// THE SAME, TOLD BY OBJECT (owner's work order item 15, 2026-12-23; codereads/FlashFlare.md step 1): the numbers ride
		// on a card, an actor of the teller's own that this mod reads only by the engine's own fields (no class of the
		// teller is named here): where it stands the lens, Vel the direction, Prev how far the lens will move this tic,
		// SpawnPoint how far the direction will, Scale the inner and outer angles, Speed the reach, Score the colour,
		// Alpha the strength, special1 1 when the beam's middle lands, WorldOffset where. No text is made or taken apart.
		if (request ~== "torch.cards") return 1;
		if (request ~== "torch.beam.card")
		{
			int i = intArg;
			if (i < 0 || i >= TQ_BEAMS) return 0;
			if (!ok) { tqAt[i] = 0; return 0; }
			Actor c = Actor(objectArg);
			if (!c) return 0;
			return TorchBeamSet(i, c.pos, c.Vel, true, c.Prev, c.SpawnPoint, c.Scale.X, c.Scale.Y, c.Speed, c.Score, c.Alpha, c.special1 != 0, c.WorldOffset);
		}
		if (request ~== "torch.flare.card")
		{
			// target the flare, specialf1 its height over the flare's feet, Speed the reach, Score the colour, Alpha the
			// strength, special1 1 when a hand carries it, Vel how far the hand will carry it this tic
			Actor c = Actor(objectArg);
			Actor a = c ? c.target : null;
			if (!a) return 0;
			if (!ok) { int k0 = tqfAct.Find(a); if (k0 < tqfAct.Size()) TorchDrop(k0); return 0; }
			return TorchFlareSet(a, c.specialf1, c.Speed, c.Score, c.Alpha, c.special1 != 0, c.Vel);
		}

		if (request ~== "torch.flare" || request ~== "torch.flare.off")
		{
			Actor a = Actor(objectArg);
			if (!a) return 0;
			int k = tqfAct.Find(a);
			bool have = k < tqfAct.Size();
			if (!ok || request ~== "torch.flare.off")
			{
				if (have) TorchDrop(k);
				return 0;
			}
			Array<String> v;
			stringArg.Split(v, " ");
			int vn = v.Size();
			if (vn < 4) return 0;
			Vector3 mv = (0, 0, 0);
			if (vn >= 7) mv = (v[4].ToDouble(), v[5].ToDouble(), v[6].ToDouble());
			return TorchFlareSet(a, v[0].ToDouble(), v[1].ToDouble(), v[2].ToInt(), v[3].ToDouble(), vn >= 7, mv);
		}
		return -1;
	}

	// a beam's numbers, from the text or from a card: what both doors do with them (the text door's own lines)
	int TorchBeamSet(int i, Vector3 p, Vector3 d, bool hasMove, Vector3 mv, Vector3 dv, double inn, double outr, double reach, int col, double str, bool lands, Vector3 hit)
	{
			int now = level.maptime + 1;
			bool fresh = tqAt[i] <= 0 || now - tqAt[i] > 1;        // not told last tic: nothing is carried over
			double dl = d.Length();
			if (dl < 0.0001) return 0;
			d /= dl;
			if (hasMove) { }
			else if (!fresh && now - tqAt[i] == 1)
			{
				mv = p - tqPos[i]; dv = d - tqDir[i];
				if (mv.Length() > 48 || dv.Length() > 0.45) { mv = (0, 0, 0); dv = (0, 0, 0); }      // a teleport, a snap turn
			}
			tqPos[i] = p; tqDir[i] = d; tqMv[i] = mv; tqDv[i] = dv;
			tqIn[i] = clamp(inn, 0.0, 60.0);
			tqOut[i] = clamp(outr, tqIn[i] + 0.5, 63.0);
			tqReach[i] = clamp(reach, 16.0, 2040.0);
			tqCol[i] = col & 0xFFFFFF;
			tqStr[i] = clamp(str, 0.0, 3.9);
			// THE BOUNCE: a soft light a little in front of where the beam lands, as strong as the beam is there and as
			// wide as its spot. It is eased, so a beam that crosses an edge (the near wall, then the far one) does not
			// make the room blink; a jump too far to slide fades out where it was and comes up where it is.
			double bs = 0, br = tqBncR[i];
			Vector3 bp = tqBnc[i];
			if (lands)
			{
				double hd = (hit - p).Length();
				if (hd > 1 && hd < tqReach[i])
				{
					bs = TorchFall(hd, tqReach[i]) * tqStr[i];
					br = clamp(hd * tan(tqOut[i]) * 2.5 + 120.0, 120.0, 440.0);
					bp = hit - d * min(hd * 0.5, 10.0 + br * 0.05);
				}
			}
			if (fresh || tqBncS[i] <= 0.02) { tqBnc[i] = bp; tqBncR[i] = br; tqBncS[i] = fresh ? bs : min(bs, 0.02 + bs * 0.4); }
			else if (bs > 0 && (bp - tqBnc[i]).Length() > 160) tqBncS[i] *= 0.45;
			else
			{
				if (bs > 0) { tqBnc[i] += (bp - tqBnc[i]) * 0.45; tqBncR[i] += (br - tqBncR[i]) * 0.3; }
				tqBncS[i] += (bs - tqBncS[i]) * 0.4;
			}
			tqAt[i] = now;
			return 1;
	}

	// a flare's numbers, from the text or from a card (the text door's own lines)
	int TorchFlareSet(Actor a, double zofs, double reach, int col, double str, bool led, Vector3 mv)
	{
			int k = tqfAct.Find(a);
			bool have = k < tqfAct.Size();
			if (!have)
			{
				if (tqfAct.Size() >= TQ_KEPT) TorchDrop(0);       // the oldest
				k = tqfAct.Size();
				tqfAct.Push(a); tqfZ.Push(0); tqfReach.Push(0); tqfStr.Push(0); tqfCol.Push(0); tqfLed.Push(0);
				tqfSeed.Push((level.maptime * 53 + k * 97) & 255);
				tqfNowReach.Push(0); tqfNowStr.Push(0); tqfNowR.Push(0); tqfNowG.Push(0); tqfNowB.Push(0);
				tqfMx.Push(0); tqfMy.Push(0); tqfMz.Push(0);
			}
			tqfZ[k] = zofs;
			tqfReach[k] = clamp(reach, 0.0, 1020.0);
			tqfCol[k] = col & 0xFFFFFF;
			tqfStr[k] = clamp(str, 0.0, 3.9);
			if (led)
			{
				tqfLed[k] = 1;
				if (mv.Length() > 48) mv = (0, 0, 0);
				tqfMx[k] = mv.x; tqfMy[k] = mv.y; tqfMz[k] = mv.z;
			}
			else tqfLed[k] = 0;
			if (!have)
			{
				// a new light comes up from a third, not from nothing (it may be an old one in a new actor: a flare thrown)
				int c = tqfCol[k];
				tqfNowReach[k] = tqfReach[k]; tqfNowStr[k] = tqfStr[k] * 0.35;
				tqfNowR[k] = (c >> 16) & 255; tqfNowG[k] = (c >> 8) & 255; tqfNowB[k] = c & 255;
			}
			return 1;
	}

	void TorchTick()
	{
		if (!(rstl_torch && FieldMode()))
		{
			// the field is off: whoever told us makes a light of their own from their next ask on
			if (tqfAct.Size()) { for (int k = tqfAct.Size() - 1; k >= 0; k--) TorchDrop(k); }
			for (int i = 0; i < TQ_BEAMS; i++) tqAt[i] = 0;
			return;
		}
		for (int k = tqfAct.Size() - 1; k >= 0; k--)
		{
			if (!tqfAct[k]) { TorchDrop(k); continue; }
			int c = tqfCol[k];
			tqfNowReach[k] += (tqfReach[k] - tqfNowReach[k]) * 0.35;
			tqfNowStr[k] += (tqfStr[k] - tqfNowStr[k]) * 0.35;
			tqfNowR[k] += (((c >> 16) & 255) - tqfNowR[k]) * 0.35;
			tqfNowG[k] += (((c >> 8) & 255) - tqfNowG[k]) * 0.35;
			tqfNowB[k] += ((c & 255) - tqfNowB[k]) * 0.35;
		}
		if (rstl_torchtest > 0) TorchTest();
		else if (tqTestAt) { tqTestAt = 0; TorchAsk("torch.beam.off", "", TQ_TEST, 0, null); let pm = players[consoleplayer].mo; if (pm) TorchAsk("torch.flare.off", "", 0, 0, pm); }
		if (rstl_debug && level.maptime % 35 == 11)
		{
			int nb = 0;
			for (int i = 0; i < TQ_BEAMS; i++) if (TorchLit(i)) nb++;
			if (nb || tqfAct.Size()) Console.Printf("RSTL torch t%d: %d beams, %d flares", level.maptime, nb, tqfAct.Size());
			for (int i = 0; i < TQ_BEAMS; i++) if (TorchLit(i))
				Console.Printf("RSTL torch beam %d: lens (%.1f %.1f %.1f) toward (%.3f %.3f %.3f), %.1f/%.1f degrees, reach %.0f, color %06x x %.2f, bounce %.2f at (%.0f %.0f %.0f) reach %.0f",
					i, tqPos[i].x, tqPos[i].y, tqPos[i].z, tqDir[i].x, tqDir[i].y, tqDir[i].z, tqIn[i], tqOut[i], tqReach[i], tqCol[i], tqStr[i], tqBncS[i], tqBnc[i].x, tqBnc[i].y, tqBnc[i].z, tqBncR[i]);
			for (int k = 0; k < tqfAct.Size(); k++) if (tqfAct[k])
				Console.Printf("RSTL torch flare %d: %s at (%.0f %.0f %.0f) + %.0f, reach %.0f (now %.0f), color %06x x %.2f%s",
					k, tqfAct[k].GetClassName(), tqfAct[k].pos.x, tqfAct[k].pos.y, tqfAct[k].pos.z, tqfZ[k], tqfReach[k], tqfNowReach[k], tqfCol[k], tqfNowStr[k], tqfLed[k] ? ", carried" : "");
		}
	}

	// TEST (rstl_torchtest): a flashlight from the first player's eyes along the view (1), a flare that follows them
	// (2), both (3). So the field's beam and flare can be looked at with no other mod loaded.
	// + 4: THE FRAME PAINTER'S OWN TEST. The test beam claims it will turn a quarter of its length to the left in
	// this tic, and never does. With Smooth Flashlight on, the spot is then drawn off to the left of where the eyes
	// point (by more the later in the tic a frame falls); with it off, dead ahead. So a spot that jumps aside when
	// Smooth Flashlight is switched on proves that a canvas painted from RenderOverlay reaches the shaders.
	void TorchTest()
	{
		let pm = players[consoleplayer].mo;
		if (!pm || !pm.player) return;
		tqTestAt = level.maptime + 1;
		if (rstl_torchtest & 1)
		{
			Vector3 eye = (pm.pos.x, pm.pos.y, pm.player.viewz - 6);
			Vector3 d = (cos(pm.angle) * cos(pm.pitch), sin(pm.angle) * cos(pm.pitch), -sin(pm.pitch));
			eye += (cos(pm.angle - 90) * 8, sin(pm.angle - 90) * 8, 0);
			FLineTraceData t;
			pm.LineTrace(pm.angle, 1152, pm.pitch, TRF_SOLIDACTORS, pm.player.viewz - pm.pos.z - 6, 0, 8, t);
			String s = String.Format("%.3f %.3f %.3f %.5f %.5f %.5f 6 14 1152 %d 1", eye.x, eye.y, eye.z, d.x, d.y, d.z, 0xFFDCA8);
			double turn = (rstl_torchtest & 4) ? 0.25 : 0.0;
			if (t.HitType != TRACE_HitNone || turn > 0)
				s = s .. String.Format(" %.3f %.3f %.3f %.5f %.5f 0", pm.vel.x, pm.vel.y, 0.0, cos(pm.angle + 90) * turn, sin(pm.angle + 90) * turn);
			if (t.HitType != TRACE_HitNone) s = s .. String.Format(" %.2f %.2f %.2f", t.HitLocation.x, t.HitLocation.y, t.HitLocation.z);
			TorchAsk("torch.beam", s, TQ_TEST, 0, null);
		}
		else TorchAsk("torch.beam.off", "", TQ_TEST, 0, null);
		if (rstl_torchtest & 2) TorchAsk("torch.flare", String.Format("20 280 %d 1", 0xFF4A1A), 0, 0, pm);
		else TorchAsk("torch.flare.off", "", 0, 0, pm);
	}

	// ======================================================================================================
	// The painter (ui)
	// ======================================================================================================
	ui transient int tqNB, tqNF;                    // beams and flares in the canvas now
	ui transient int tqBeamId[TQ_SHOWN];
	ui transient Actor tqFlareAct[TQ_FLARES];
	ui transient double tqFlareZ[TQ_FLARES], tqFlareMx[TQ_FLARES], tqFlareMy[TQ_FLARES], tqFlareMz[TQ_FLARES];
	ui transient int tqFlareLed[TQ_FLARES], tqFlareMoves[TQ_FLARES];
	ui transient bool tqMoves;                      // something shown moves between tics
	ui transient double tqMs, tqDt;                 // the last frame's clock, and a frame's length in tics
	ui transient int tqFrames, tqPainted;           // (the debug line: frames seen, frames painted)

	// a number 0 to 16777215 as one texel (red the high byte)
	ui void TorchPut(int x, double val)
	{
		int q = clamp(int(val + 0.5), 0, 16777215);
		Fill(fCh, x, TQ_ROW, x + 1, TQ_ROW + 1, 0xFF000000 | q);
	}

	ui void TorchPutAt(int x, Vector3 p)
	{
		TorchPut(x, (p.x + 32768.0) * 256.0);
		TorchPut(x + 1, (p.y + 32768.0) * 256.0);
		TorchPut(x + 2, (p.z + 32768.0) * 256.0);
	}

	// a beam's lens and direction, f of a tic on from where it was told
	ui void TorchBeamPose(int slot, double f)
	{
		int i = tqBeamId[slot], x = 8 + slot * 16;
		TorchPutAt(x, tqPos[i] + tqMv[i] * f);
		Vector3 d = tqDir[i] + tqDv[i] * f;
		double dl = d.Length();
		d = dl > 0.0001 ? d / dl : tqDir[i];
		TorchPut(x + 3, (d.x + 1.0) * 8388607.5);
		TorchPut(x + 4, (d.y + 1.0) * 8388607.5);
		TorchPut(x + 5, (d.z + 1.0) * 8388607.5);
	}

	// where a flare's light is, f of a tic on. An actor with motion of its own is drawn by the engine between where it
	// was and where it is; one placed each tic is where it was put, and moves on as its mod said it would.
	ui Vector3 TorchFlareAt(int slot, double f)
	{
		Actor a = tqFlareAct[slot];
		Vector3 p;
		if (tqFlareLed[slot]) p = a.pos + (tqFlareMx[slot], tqFlareMy[slot], tqFlareMz[slot]) * f;
		else
		{
			Vector3 mv = a.pos - a.prev;
			p = mv.Length() > 64 ? a.pos : a.prev + mv * clamp(f, 0.0, 1.0);
		}
		return p + (0, 0, tqFlareZ[slot]);
	}

	// Called from HeaderPaint (field.zs) every tic, the canvas ready. Everything shown is written whole.
	ui void TorchPaint()
	{
		tqNB = 0; tqNF = 0; tqMoves = false;
		let cam = players[consoleplayer].camera;
		if (rstl_on && rstl_torch && cam)
		{
			// the beams: this player's own first, then the nearest
			if (TorchLit(consoleplayer)) tqBeamId[tqNB++] = consoleplayer;
			while (tqNB < TQ_SHOWN)
			{
				int best = -1; double bd = 1e18;
				for (int i = 0; i < TQ_BEAMS; i++)
				{
					if (!TorchLit(i) || (tqNB > 0 && tqBeamId[0] == i)) continue;
					double d2 = (tqPos[i] - cam.pos).LengthSquared();
					if (d2 < bd) { bd = d2; best = i; }
				}
				if (best < 0 || bd > 2400.0 * 2400.0) break;
				tqBeamId[tqNB++] = best;
			}
			// the flares: the nearest
			Array<int> pick; Array<double> pd;
			for (int k = 0; k < tqfAct.Size(); k++)
			{
				Actor a = tqfAct[k];
				if (!a || tqfNowReach[k] < 4 || tqfNowStr[k] < 0.004) continue;
				double d = (a.pos - cam.pos).Length();
				if (d > 1600 + tqfNowReach[k]) continue;
				int at = pd.Size();
				while (at > 0 && pd[at - 1] > d) at--;
				if (at >= TQ_FLARES) continue;
				pd.Insert(at, d); pick.Insert(at, k);
				if (pd.Size() > TQ_FLARES) { pd.Pop(); pick.Pop(); }
			}
			tqNF = pick.Size();
			for (int s = 0; s < tqNF; s++)
			{
				int k = pick[s];
				tqFlareAct[s] = tqfAct[k]; tqFlareZ[s] = tqfZ[k]; tqFlareLed[s] = tqfLed[k];
				tqFlareMx[s] = tqfMx[k]; tqFlareMy[s] = tqfMy[k]; tqFlareMz[s] = tqfMz[k];
			}
			for (int s = tqNF; s < TQ_FLARES; s++) tqFlareAct[s] = null;
			double f0 = rstl_torchsmooth ? clamp(tqDt, 0.0, 1.0) * 0.5 : 0.0;      // the first frame after a tic is about half a frame into it
			for (int s = 0; s < tqNB; s++)
			{
				int i = tqBeamId[s], x = 8 + s * 16;
				TorchBeamPose(s, f0);
				if (tqMv[i].Length() > 0.01 || tqDv[i].Length() > 0.00002) tqMoves = true;
				int c = tqCol[i];
				double m = max(1.0, max((c >> 16) & 255, max((c >> 8) & 255, c & 255)));
				Fill(fCh, x + 6, TQ_ROW, x + 7, TQ_ROW + 1, 0xFF000000 | (int(((c >> 16) & 255) * 255 / m) << 16) | (int(((c >> 8) & 255) * 255 / m) << 8) | int((c & 255) * 255 / m));
				Fill(fCh, x + 7, TQ_ROW, x + 8, TQ_ROW + 1, 0xFF000000 | (clamp(int(tqIn[i] * 4 + 0.5), 0, 255) << 16) | (clamp(int(tqOut[i] * 4 + 0.5), 1, 255) << 8) | clamp(int(tqReach[i] / 8 + 0.5), 1, 255));
				double str = tqStr[i] * (m / 255.0) * clamp(rstl_torchlight, 0.0, 2.0);
				double bnc = tqBncS[i] * (m / 255.0) * clamp(rstl_torchlight, 0.0, 2.0) * clamp(rstl_torchbounce, 0.0, 1.0) * 0.3;
				Fill(fCh, x + 8, TQ_ROW, x + 9, TQ_ROW + 1, 0xFF000000 | (clamp(int(str * 64 + 0.5), 0, 255) << 16) | (clamp(int(bnc * 255 + 0.5), 0, 255) << 8) | clamp(int(tqBncR[i] / 4 + 0.5), 1, 255));
				TorchPutAt(x + 9, tqBnc[i]);
			}
			for (int s = 0; s < tqNF; s++)
			{
				int k = pick[s], x = 64 + s * 8;
				double str = tqfNowStr[k] * clamp(rstl_flarelight, 0.0, 2.0);
				Fill(fCh, x, TQ_ROW, x + 1, TQ_ROW + 1, 0xFF000000 | (clamp(int(tqfNowReach[k] / 4 + 0.5), 1, 255) << 16) | (clamp(int(str * 64 + 0.5), 0, 255) << 8) | tqfSeed[k]);
				TorchPutAt(x + 1, TorchFlareAt(s, f0));
				Fill(fCh, x + 4, TQ_ROW, x + 5, TQ_ROW + 1, 0xFF000000 | (clamp(int(tqfNowR[k] + 0.5), 0, 255) << 16) | (clamp(int(tqfNowG[k] + 0.5), 0, 255) << 8) | clamp(int(tqfNowB[k] + 0.5), 0, 255));
				Actor a = tqFlareAct[s];
				tqFlareMoves[s] = (tqFlareLed[s] ? (abs(tqFlareMx[s]) + abs(tqFlareMy[s]) + abs(tqFlareMz[s]) > 0.01) : ((a.pos - a.prev).Length() > 0.01)) ? 1 : 0;
				if (tqFlareMoves[s]) tqMoves = true;
			}
		}
		if (rstl_debug && level.maptime % 35 == 12) Console.Printf("RSTL torch paint t%d: %d beams %d flares, a frame %.2f of a tic, moves %d, %d frames (%d painted) since the last line", level.maptime, tqNB, tqNF, tqDt, tqMoves, tqFrames, tqPainted);
		if (level.maptime % 35 == 12) { tqFrames = 0; tqPainted = 0; }
		tqHead = (tqNB << 16) | (tqNF << 8);
		Fill(fCh, 0, TQ_ROW, 1, TQ_ROW + 1, 0xFF000000 | tqHead | clamp(int(level.pixelstretch * 100 + 0.5), 50, 255));
	}

	// BETWEEN TICS. The game ticks 35 times a second and a headset draws 72 to 144 frames in that second; the
	// flashlight in the hand is drawn from the controller every frame. A beam placed once a tic would step along the
	// wall behind it. So every frame the places and directions of what moves are written again for the NEXT frame
	// (a canvas painted now is read by the frame after this one): the tic's own, carried on along its motion.
	override void RenderOverlay(RenderEvent e)
	{
		BenchFrame();      // guard.zs
		double ms = MSTimeF();
		double dt = (ms - tqMs) * 0.035;
		tqMs = ms;
		tqFrames++;
		if (dt > 0 && dt < 2) tqDt += (dt - tqDt) * 0.2; else tqDt = 0.4;
		if (!tqMoves || !rstl_torchsmooth || !fInit || !fCh || !uXf || automapactive || !rstl_torch || !FieldMode()) return;
		double f = clamp(e.FracTic + tqDt, 0.0, 1.6);
		tqPainted++;
		fCh.SetTransform(uXf);
		for (int s = 0; s < tqNB; s++)
		{
			int i = tqBeamId[s];
			if (tqMv[i].Length() > 0.01 || tqDv[i].Length() > 0.00002) TorchBeamPose(s, f);
		}
		for (int s = 0; s < tqNF; s++) if (tqFlareAct[s] && tqFlareMoves[s]) TorchPutAt(64 + s * 8 + 1, TorchFlareAt(s, f));
		fCh.ClearTransform();
	}
}
