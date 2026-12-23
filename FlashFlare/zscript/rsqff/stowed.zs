// RSQ FnF -- THE FLARE AND THE FLASHLIGHT SHOWN ON THE BODY (owner 11-04 19:0x: "Always show flare, flashlight ... Toggle
// show ___ on/off in each mod's options").
//   SHOW FLARE (rsqff_show_flare, each player's own, on): while you carry a flare, one hangs at the chest pocket, upright,
//     cap up, leaning a little forward (as the Tactical Rig hangs it). With RSQ Tactical Rig's flare holster on, the rig
//     draws it there instead (it reads this same row by name) and the pocket shows nothing.
//   SHOW FLASHLIGHT (rsqff_show_torch, on): while the flashlight is on its clip (not in the hand), it hangs there, lens up.
// Both are drawn for every player on every machine (positions from the synced pawn); the body's yaw is the pocket's and
// the clip's own (handler.zs / torch.zs ShownYaw). One actor each per player, never in play.
class RSQFF_Shown : EventHandler
{
	const FLARE_LEAN = 15;     // degrees the flare leans forward from upright (the rig's STOW_FLARE_LEAN)
	const TORCH_LEAN = 10;
	Actor flare[MAXPLAYERS];
	Actor torch[MAXPLAYERS];

	static bool UFlag(PlayerInfo p, Name n, bool d) { let c = RSQFF_CvKeep.Get(n, p); return c ? c.GetBool() : d; }
	static bool SFlag(Name n, bool d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetBool() : d; }

	// RSQ Tactical Rig's flare holster holds (and draws) the flares for this player: the rig's own answer ("flare.home", owner
	// 11-11, RSQFF_Geo.RigFlareHome: the pocket is off then), else, from a rig too old to answer, its flare holster row
	static bool RigHolster(PlayerInfo p)
	{
		let it = RSQFF_Lookup.Find("RSQTR_RigService");
		let s = it.Next();
		if (!s) return false;
		int v = s.GetInt("flare.home", "", 0, 0, p.mo);
		if (v >= 0) return v == 1;
		return UFlag(p, "rsqtr_flare_holster", true);
	}

	// (called by RSQFF_Handler.WorldTick, after RSQFF_Torches: handler.zs ONE TIC FOR THE THREE)
	void FfTick()
	{
		let hd = RSQFF_Handler(RSQFF_CvKeep.Handler("RSQFF_Handler"));
		let th = RSQFF_Torches.Get();
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			PlayerPawn pmo = (playeringame[n] && players[n].mo) ? PlayerPawn(players[n].mo) : null;
			bool alive = pmo && pmo.health > 0 && pmo.player.playerstate == PST_LIVE;
			// the flare at the pocket
			bool wantF = alive && hd && rsqff_on && UFlag(players[n], "rsqff_show_flare", true)
				&& pmo.CountInv("RSQFF_Ammo") > 0 && !RigHolster(players[n]);
			if (wantF)
			{
				double by = hd.ShownYaw(pmo);
				flare[n] = Place(flare[n], "RSQFF_Stowed", RSQFF_Geo.Pocket(pmo, by), by, -(90 - FLARE_LEAN), (pmo.Vel.x, pmo.Vel.y, 0));
			}
			else if (flare[n]) flare[n].bINVISIBLE = true;
			// the flashlight on its clip
			// on the helmet (Flashlight Mount: Helmet) it is always there, lens forward, turning with the head
			bool helm = RSQFF_Torches.Helmet();
			bool wantT = alive && th && RSQFF_Torches.FlOn() && UFlag(players[n], "rsqff_show_torch", true)
				&& (helm || th.phase[n] == RSQFF_Torches.T_NONE);
			if (wantT && helm && !RSQFF_Torches.Chest()) torch[n] = Place(torch[n], "RSQFF_TorchStowed", RSQFF_Torches.HelmetAt(pmo), pmo.angle, pmo.pitch, (pmo.Vel.x, pmo.Vel.y, 0));
			else if (wantT)
			{
				double by = th.ShownYaw(pmo);
				torch[n] = Place(torch[n], "RSQFF_TorchStowed", RSQFF_Torches.Clip(pmo, by), by, -(90 - TORCH_LEAN), (pmo.Vel.x, pmo.Vel.y, 0));
			}
			else if (torch[n]) torch[n].bINVISIBLE = true;
		}
	}

	// 2026-12-12 code read: the place is worked out in WorldTick from the body BEFORE it moves this tic, and SetOrigin(at,
	// true) drew it sliding from last tic's place to this one while the view slid from here to a tic on -- a full tic
	// behind (about 8 units walking, 16 running): the flashlight on its clip and the flare in its pocket floated behind
	// you and caught up when you stopped. Now led by the move the body makes this tic (move = its Vel.xy): Prev = the
	// place now, Pos = a tic on, as the cone is (torch.zs Beam). Prev = now also stops a slide when it is shown again.
	static Actor Place(Actor a, Class<Actor> c, Vector3 at, double yaw, double pitch, Vector3 move)
	{
		if (!a) a = Actor.Spawn(c, at, NO_REPLACE);
		if (!a) return null;
		a.SetOrigin(at + move, true);
		a.Prev = at;
		a.angle = yaw;
		a.pitch = pitch;
		a.bINVISIBLE = false;
		return a;
	}
}

// THE FLASHLIGHT ON ITS CLIP: torch.md3 (tools/gen_torch.py --stowed), the flashlight alone, lens +x, centred, a
// 12 cm pocket light (MODELDEF.torch, Scale 0.21). Never in play.
class RSQFF_TorchStowed : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		QFFT E -1;
		Stop;
	}
}
