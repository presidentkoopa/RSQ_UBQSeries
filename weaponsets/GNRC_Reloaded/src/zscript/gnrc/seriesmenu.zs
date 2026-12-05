// Owner 2026-12-05 06:53: "why are there rsq options there when it is just a standalone weapon pack. if rsq is loaded then we
// see more options but otherwise not." This set's option pages (MENUDEF: Class "GNRCB_SeriesMenu") drop, when they open,
// every row that only does something with an RSQ series mod loaded. Today: the grenade's slow-motion rows (Slow Motion
// Only, Slow Motion Boost, Slow Motion Speed), which need RSQ SlowMo (its RSQSM_Service).
class GNRCB_SeriesMenu : OptionMenu
{
	override void Init(Menu parent, OptionMenuDescriptor desc)
	{
		bool slowmo = Object.FindClass("RSQSM_Service") != null;
		for (int i = desc.mItems.Size() - 1; i >= 0; i--)
		{
			Name an; int unused;
			[an, unused] = desc.mItems[i].GetAction();
			String a = an;
			if (!slowmo && a.IndexOf("slowmo") >= 0)
				desc.mItems.Delete(i);
		}
		Super.Init(parent, desc);
	}
}
