// RSQ Monsters -- FLAT-COLOUR EFFECTS WITHOUT THE WHITE BOXES (owner 2026-12-23).
//
// A solid Stencil sprite leaves QuestZDoom 17.3's flat fill switched on (hw_sprites.cpp: only a translucent sprite puts it back), so every solid sprite and model
// drawn after it comes out as a plain white or gray block. The same style drawn as see-through does not, so each Stencil effect of ours is made TranslucentStencil
// as it enters the map ("TranslucentStencil" cannot be written in a Default block on 17.3).
//
// Stencil never showed an effect's alpha: it was always solid, and its fades only counted down to its removal. So the look and the timing are both kept: the real
// alpha is carried inside 0.98 to 0.99, which the eye sees as solid, and FadeOut / FadeIn here count with it.
class RS_Solid play
{
	const LOW = 0.98; const SPAN = 0.01;
	static void Make(Actor mo)
	{
		double a = mo.Alpha;
		if (a < LOW || a >= 1) a = LOW + SPAN * clamp(a, 0.0, 1.0);       // (else it was handed down by another of these)
		mo.A_SetRenderStyle(a, STYLE_TranslucentStencil);
	}
	static bool Ours(Actor mo) { return mo.GetRenderStyle() == STYLE_TranslucentStencil && mo.Alpha >= LOW; }
	static void FadeOut(Actor mo, double by)
	{
		if (!mo) return;
		if (!Ours(mo)) { mo.A_FadeOut(by); return; }
		double a = (mo.Alpha - LOW) / SPAN - by;
		if (a <= 0.00001) mo.A_FadeOut(2.0);
		else mo.Alpha = LOW + SPAN * a;
	}
	static void FadeIn(Actor mo, double by)
	{
		if (!mo) return;
		if (!Ours(mo)) { mo.A_FadeIn(by); return; }
		mo.Alpha = LOW + SPAN * clamp((mo.Alpha - LOW) / SPAN + by, 0.0, 1.0);
	}
}
class RS_SolidHandler : EventHandler
{
	override void WorldThingSpawned(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo) return;
		int st = mo.GetRenderStyle();
		if (st != STYLE_Stencil && !(st == STYLE_TranslucentStencil && mo.Alpha >= 1)) return;
		String n = mo.GetClassName();
		if (n.Left(3) ~== "RS_") RS_Solid.Make(mo);
	}
}
