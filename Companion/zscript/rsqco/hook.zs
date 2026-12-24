// RSQ Companion -- HIS HOOK (work order F1; owner 2026-12-23 14:03: "the series has the shieldsaw, grapple,all sorts of shit.
// do deep dives here, i want to see some wild shit").
//
// WITH RSQ GRAPPLE LOADED, WHEN YOU HOOK AWAY HE HOOKS AFTER YOU. Your hook throws you across a gap or up onto a ledge; your
// trail through the air is nothing he can walk, and until now he waited out his ladder and was then put beside you unseen.
// Now: once your hook has done something (its service says when: series.zs Hooked) and you have landed somewhere he cannot
// simply walk to, he throws a claw of his own at where you stand, and is drawn along its chain to you.
//
// WHAT IS RSQ GRAPPLE'S (read 2026-12-23: Grapple/zscript/rsqgr/core.zs head and Fire, claw.zs; nothing of it is changed):
//   the claw's pictures     jpalomo's, RSGH open in flight and RSGK shut on the bite (claw.zs 80-88), named here in his own
//                           claw's states: with RSQ Grapple not loaded those pictures are not there, and neither is his hook
//   the chain               RSQ Grapple's own link actor, RSQGR_Link, made by name, in its gunmetal (TRNSLATE RSQGR_Gunmetal);
//                           jpalomo's spacing of 5 units (claw.zs CHAIN_STEP is a third of it), 96 links at most
//   the claw's speed, reach 40 units a tic, 780 units (core.zs head)
//   the sounds              rsqgr/fire as it leaves, rsqgr/hit/terrain as it bites
// WHAT IS THIS LANE'S: HOOK_PULL (your own hook flings you and lets physics land you; he is not a player and has to arrive,
// so he is drawn straight along the chain at a set speed with his weight off), and when he may do it (HookWanted).
// His own claw cannot be RSQ Grapple's RSQGR_Claw: that one is laid from a PlayerPawn's hand by RSQ Grapple's handler.
// Menu: His Hook.

class RSQCO_Claw : Actor
{
	Default
	{
		Radius 4;
		Height 4;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		+FORCEXYBILLBOARD
		RenderStyle "Normal";
	}
	States
	{
	Spawn:
		RSGK A -1;
		Stop;
	Open:
		RSGH A -1;
		Stop;
	}
}

extend class RSQCO_Marine
{
	const HOOK_SPEED = 40.0;    // the claw, units a tic
	const HOOK_REACH = 780.0;
	const HOOK_PULL = 22.0;     // he, along the chain, units a tic
	const HOOK_AFTER = 70;      // tics after your hook last did something that he may follow by hook
	const HOOK_EVERY = 105;     // tics between two of his
	const HOOK_NEAR = 160.0;    // nearer than this he walks
	const HOOK_ARRIVE = 44.0;   // from where you stood: he lets go
	const HOOK_LONGEST = 70;    // tics on the chain at most
	const HOOK_LINK = 5.0;
	const HOOK_LINKS = 96;

	int hookPhase;              // 0 none, 1 his claw is flying, 2 he is on the chain
	int hookTic, hookNext, hookStuck, nHook;
	Actor hookClaw;
	Array<Actor> hookLinks;
	Vector3 hookFrom, hookAt, hookDir;
	double hookFar, hookFlown;
	transient CVar cvHook;

	// where the chain leaves him: his left hand, when he has a body
	Vector3 HookHand()
	{
		if (body != null && body.part[RSQCO_Body.P_HAND_L] != null) return body.part[RSQCO_Body.P_HAND_L].pos;
		return pos + (0, 0, height * 0.7);
	}

	void HookChain(Vector3 a, Vector3 b)
	{
		Vector3 d = b - a;
		double total = d.Length();
		int want = total > HOOK_LINK ? min(int(total / HOOK_LINK), HOOK_LINKS) : 0;
		while (hookLinks.Size() > want)
		{
			Actor old = hookLinks[hookLinks.Size() - 1];
			if (old != null) old.Destroy();
			hookLinks.Pop();
		}
		if (want == 0) return;
		String linkName = "RSQGR_Link";         // (by name at run time: without RSQ Grapple there is no such class)
		class<Actor> lc = linkName;
		if (!lc) return;
		for (int k = 0; k < want; k++)
		{
			Vector3 q = a + d * ((k + 1.0) / (want + 1.0));
			if (k >= hookLinks.Size()) hookLinks.Push(null);
			Actor l = hookLinks[k];
			if (l == null)
			{
				l = Spawn(lc, q, NO_REPLACE);
				hookLinks[k] = l;
				if (l != null) l.A_SetTranslation('RSQGR_Gunmetal');
			}
			else l.SetOrigin(q, false);         // (its own Tick is empty, so it has no last place to glide from)
		}
	}

	void HookEnd(String why)
	{
		if (hookClaw != null) hookClaw.Destroy();
		hookClaw = null;
		for (int k = 0; k < hookLinks.Size(); k++) if (hookLinks[k] != null) hookLinks[k].Destroy();
		hookLinks.Clear();
		bNoGravity = false;
		if (hookPhase != 0) Say(String.Format("HOOK over: %s", why));
		hookPhase = 0;
		hookNext = level.maptime + HOOK_EVERY;
	}

	// may he throw it now?
	bool HookWanted()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_GRAPPLE] || leader == null) return false;
		if (cvHook == null) cvHook = CVar.FindCVar("rsqco_hook");
		if (cvHook != null && !cvHook.GetBool()) return false;
		int now = level.maptime;
		if (now < hookNext || HallNoHook() || isDown || staying || NotYours() || !OnFloor() || leader.health <= 0) return false;
		int since = hand.series.Hooked(leader);
		if (since < 0 || since > HOOK_AFTER) return false;                          // you have not hooked just now
		if (leader.pos.z > leader.floorz + 4.0) return false;                       // you are still in the air: wait to see where you land
		double gap = Distance3D(leader);
		if (gap < HOOK_NEAR || gap > HOOK_REACH) return false;
		if (directOk && abs(leader.pos.z - pos.z) <= MaxStepHeight) return false;   // he can walk it
		return CheckSight(leader);
	}

	// every tic, before he thinks. True: the hook has him this tic, and nothing else moves him.
	bool HookTick()
	{
		int now = level.maptime;
		if (hookPhase == 0)
		{
			if (!HookWanted()) return false;
			hookFrom = HookHand();
			hookAt = leader.pos + (0, 0, 8.0);
			Vector3 d = hookAt - hookFrom;
			hookFar = d.Length();
			if (hookFar < 1.0) return false;
			hookDir = d / hookFar;
			hookFlown = 0;
			hookClaw = Spawn("RSQCO_Claw", hookFrom, NO_REPLACE);
			if (hookClaw == null) return false;
			hookClaw.SetStateLabel("Open");
			hookPhase = 1;
			hookTic = now;
			vel.xy = (0, 0);
			A_StartSound("rsqgr/fire", CHAN_AUTO, CHANF_OVERLAP);
			Say(String.Format("HOOK thrown: you are %d off and %d up", hookFar, leader.pos.z - pos.z));
			return true;
		}
		if (isDown || leader == null || hookClaw == null) { HookEnd("lost"); return false; }
		wantYaw = atan2(hookDir.y, hookDir.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = hookAt;
		wantGesture = 2;                                                            // his left hand up: the chain runs from it
		if (hookPhase == 1)
		{
			vel.xy = (0, 0);
			hookFlown = min(hookFlown + HOOK_SPEED, hookFar);
			Vector3 clawAt = hookFrom + hookDir * hookFlown;
			hookClaw.SetOrigin(clawAt, true);
			HookChain(HookHand(), clawAt);
			if (hookFlown >= hookFar)
			{
				hookClaw.SetStateLabel("Spawn");                                    // shut: it has bitten
				A_StartSound("rsqgr/hit/terrain", CHAN_AUTO, CHANF_OVERLAP);
				hookPhase = 2;
				hookTic = now;
				hookStuck = 0;
				bNoGravity = true;
			}
			lastPos = pos;
			return true;
		}
		// on the chain
		Vector3 to = hookAt - pos;
		double left = to.Length();
		if ((pos - lastPos).Length() < 2.0) hookStuck++; else hookStuck = 0;
		lastPos = pos;
		if (left < HOOK_ARRIVE || now > hookTic + HOOK_LONGEST || hookStuck > 6)
		{
			String why = left < HOOK_ARRIVE ? "he is with you" : hookStuck > 6 ? "something is in the way" : "too long on it";
			vel = (vel.x * 0.3, vel.y * 0.3, 0);
			HookEnd(why);
			heftS = 0; heftV = 0;
			Settle();
			nHook++;
			return false;
		}
		vel = to / left * min(HOOK_PULL, left);
		HookChain(HookHand(), hookAt);
		return true;
	}
}
