// RSQ Companion: A POSE FOR PHOTOS (work order D4). NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// IN THE HEADSET: BOTH FISTS UP over your eyes (both grips shut), held a third of a second: he strikes a pose and HOLDS IT,
// for POSE_HOLD tics or until you ask again. Ask again and he goes on to the next of three; a fourth time lets him go.
// (One fist up is still "stay": hands.zs looks for two first.) He lets go by himself for a monster or a hit, or when you
// walk more than POSE_LEASH away.
//
// THE POSES are a filmed move: the Carnegie Mellon database's "flexing" (79_94), a bodybuilder's routine with his feet
// planted, in his table as "flex" (tools/mocap/clips.txt). It is played up to the pose asked for and stopped there:
//   1 both arms up, turned to his left (the clip's tic 49)    2 turned to his right (87)    3 arms wide to the front (168)
// BOTH his arms are in it, so HIS GUN IS NOT IN HIS HANDS WHILE HE POSES: it is not drawn, as with He Fights off (he has
// no sling or holster to put it in). When he lets go it is back.
//
// NO ORDER ITEM: an item for the Wheel's ring needs a picture, and the series has none for this (searched: camera, photo,
// pose, flex). His rule is never to invent art: if he wants it on the ring he names the picture.
// POSE_HOLD, POSE_LEASH and the pace are this lane's own. Nothing here has been run.

extend class RSQCO_Marine
{
	const POSE_HOLD = 350;          // tics a pose is held (10 s)
	const POSE_LEASH = 200.0;       // you have walked this far from where you asked: he lets go
	const POSE_RATE = 1.5;          // the filmed routine is played this many times as fast up to the pose

	bool psOn;                      // he is posing, or on his way into the pose
	int psWhich;                    // 0, 1, 2: which
	int psUntil;                    // he lets go after this tic
	Vector3 psYouAt;                // where you stood when you asked
	int nPose;

	double PoseTic(int which) { return which == 0 ? 49.0 : which == 1 ? 87.0 : 168.0; }

	void PoseDrop(String why)
	{
		if (psOn && body != null && body.MoveIn("flex")) body.shotOn = false;      // his body eases out of it
		psOn = false;
		Say("POSE over: " .. why);
	}

	// (hands.zs: both your fists are up)
	void PoseAsk()
	{
		int now = level.maptime;
		ackTics = 30;
		refused = isDown || NotYours() || foe != null || !OnFloor() || body == null || leader == null;
		if (refused) { Say("POSE: no (down, in a fight, or in the air)"); return; }
		if (psOn)
		{
			if (psWhich >= 2) { PoseDrop("you let him go"); return; }
			psWhich++;
			body.shotRate = POSE_RATE;                                              // on to the next: the routine runs again
		}
		else
		{
			if (body.shotOn) { refused = true; Say("POSE: no (his arm is busy)"); return; }
			body.DoMove("flex", AngleTo(leader), POSE_RATE);
			if (!body.MoveIn("flex")) { refused = true; Say("POSE: no such move in his table"); return; }
			psOn = true;
			psWhich = 0;
		}
		psUntil = now + POSE_HOLD;
		psYouAt = leader.pos;
		nPose++;
		Say(String.Format("POSE %d asked", psWhich + 1));
	}

	// Called once a tic after Fight(). True while he poses: the caller leaves him where he stands.
	bool PoseTick()
	{
		if (!psOn) return false;
		int now = level.maptime;
		if (body == null || !body.MoveIn("flex")) { psOn = false; return false; }
		if (foe != null) { PoseDrop("a monster"); return false; }
		if (now < hurtTic + 5) { PoseDrop("he was hit"); return false; }
		if (now > psUntil) { PoseDrop("held long enough"); return false; }
		if (leader == null || (leader.pos.xy - psYouAt.xy).Length() > POSE_LEASH) { PoseDrop("you walked off"); return false; }
		vel.xy = (0, 0);
		if (body.shotRate > 0 && body.ShotAt() >= PoseTic(psWhich)) body.shotRate = 0;      // there: held
		return true;
	}
}
