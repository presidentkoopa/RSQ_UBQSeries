// RSQ Companion: ON STAGE. RSQ Controls' training hall has a room of his (RSQCLASS, room 21: a round motion capture stage). The owner, 2026-12-24 17:21: "we have movement mechancis from
// RSQ Companion, motion capped code, look into that"; 17:23: "his room should be after yours". Asked by name, as everything of his is (series.zs RSQCO_Service); nothing here does anything
// until a room asks.
//   GetInt "stage"    objectArg: a thing to stand on. He walks there, turns to you and stays till it is asked with none. Returns 1 once he is there
//   GetInt "do"       "<a move of his table>", intArg 1 for his whole body (0: his left arm and the rest of him, his right hand keeping the gun). Returns how many tics it takes, 0 no
//   GetInt "busy"     1 while such a move plays
//   GetInt "fall"     he goes DOWN and stays down till you press Use on him: no clock, no monster to blame
//   GetInt "orders" / "bumps" / "poses"    how many he has taken so far;  "sent" 1 on his way to where you pointed
extend class RSQCO_Marine
{
	Actor stOn;
	bool stDown;
	int stLook; double stWas;       // when it is next asked whether he gets any nearer, and how far he was

	int StageDo(String move, bool whole)
	{
		if (body == null || isDown || body.shotOn) return 0;
		double yaw = leader != null ? AngleTo(leader) : angle;
		if (whole) body.DoMove(move, yaw, 1.0); else if (!body.DoArm(move, yaw, 1.0)) return 0;
		return body.MoveIn(move) ? body.mv.len[body.shotClip] : 0;
	}
	void StageFall()
	{
		if (isDown) return;
		stOn = null; psOn = false; idOn = false; bmOn = false; staying = false;
		if (body != null) body.shotOn = false;
		GoDown(null);
		downDuel = true;                // (nobody is to blame: only your hand gets him up, and it is no test of trust)
		stDown = true;
	}
	bool StageThere() { return stOn != null && (stOn.pos.xy - pos.xy).Length() < 12.0; }
	// Once a tic, before anything else he might do. True while the stage has him
	bool StageTick()
	{
		if (stOn != null && InHall() && HallRoom() != HA_R_RIP) stOn = null;        // you have left his room
		if (stOn == null || isDown) return false;
		Vector2 way = stOn.pos.xy - pos.xy;
		double off = way.Length();
		bool going = off > 8.0 && (body == null || !body.shotOn);
		// no nearer in two seconds (a shut door between, or you were put here and he was not): he is put there
		if (going && level.maptime >= stLook)
		{
			if (stLook > level.maptime - 3 && off > stWas - 24.0) { HallPut(stOn.pos.xy); way = stOn.pos.xy - pos.xy; off = max(way.Length(), 0.01); going = off > 8.0; }
			stLook = level.maptime + 70; stWas = off;
		}
		if (going) { vel.xy = way / off * min(HA_WALK, off * 0.25 + 1.0); wantYaw = atan2(way.y, way.x); }
		else { vel.xy = (0, 0); if (leader != null) wantYaw = AngleTo(leader); }
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = LookNow();
		wantGesture = going ? 1 : 0;
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (going && !walkingNow) SetStateLabel("See");
		else if (!going && walkingNow) SetStateLabel("Spawn");
		stalls = 0; bump = 0; farTics = 0; badTics = 0;
		return true;
	}
}
