// RSQ Companion: HIS HEALTH BAR (the owner 2026-12-24 02:55: "we have RSQ Visual Rewards, so maybe he can have a HP bar";
// 03:40, on changing RSQ Visual Rewards for it: "Yes but invent no new art").
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// With RSQ Visual Rewards loaded he has the health bar its monsters have: the same bar, by your own bar settings (it
// shows when he is hurt or you aim at him; a friend's has the heart, and is blue with Ally Colour on). Nothing is drawn
// here and nothing new was drawn there.
// READ (VisualRewards/pk3/zscript/rsqthp/handler.zs 437 to 445): its bars took a monster or a player's own body, and he
// is neither (FRIENDLY, no ISMONSTER). THIS LANE ADDED ONE REQUEST THERE, with the owner's leave: RSQVR_Service "bar"
// (objectArg the actor, intArg 1 or 0), which hands the actor a marker its bars look for.
// Asked once, when he is made: the switch (His Health Bar, rsqco_bar) is read then, so a change shows on the next map.
// His health is the engine's own (100; 1 while he is down), so the bar is his real health.

extend class RSQCO_Marine
{
	transient CVar cvBar;
	bool barHas;

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		BarAsk();
	}

	void BarAsk()
	{
		Service vr = RSQCO_Series.Ask("RSQVR_Service");
		if (vr == null) return;
		if (cvBar == null) cvBar = CVar.FindCVar("rsqco_bar");
		bool want = cvBar == null || cvBar.GetBool();
		barHas = vr.GetInt("bar", "", want ? 1 : 0, 0, self) == 1 && want;
	}
}
