// RSQ SlowMo: THE ROOM'S ECHO ONLY WHILE YOU ARE DOWN (owner 2026-11-11 23:56: "let's work it so that LiveReverb affects
// sounds only when we are DOWN"). LiveReverb is RSQ Environment's Room Echo since 2026-12-22 (Environment/zscript/rsenv/
// reverb.zs), which asks here, by name, what to do: RSQSM_Service GetInt("echo.hold", "", player number).
//   0  as always (DOWN off, or Reverb When Down off)
//   1  held off: you are standing
//   2  you are DOWN: the room's echo, and never the low health muffle (owner 11-17: "Room reverb": DOWN holds you at 1 HP)
// The hundred lines that wrote over LiveReverb's own thing every tic, after its script, are gone with it.
class RSQSM_Reverb : EventHandler
{
	static int EchoHold(int player)
	{
		if (!RSQSM_CvKeep.Find('rsqsm_down').GetBool() || !rsqsm_down_reverb) return 0;      // (by name: RSQSM_Down is a class)
		let d = RSQSM_Down.Get();
		return (d && d.IsDown(player)) ? 2 : 1;
	}
}

// Kept by name: a game saved before 2026-12-22 holds one, and will not load without the class.
class RSQSM_ReverbLate : Thinker
{
	override void Tick() { Destroy(); }
}
