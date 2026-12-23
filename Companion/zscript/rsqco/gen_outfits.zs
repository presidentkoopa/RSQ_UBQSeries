// RSQ Companion: his outfits. MADE BY tools/outfits.py: do not edit by hand.
class RSQCO_Fit
{
	const COUNT = 30;
	// an outfit's painting: a file in models/rsqco/fit is <this>_m.jpg for the first marine, _d.jpg for Doomguy, _g.jpg for
	// Doomguy's gauntlets. Empty: his own skin.
	static clearscope String Stem(int i)
	{
		static const String t[] = { "", "indigo", "brown", "red", "y1993", "d64", "night", "god", "uac", "rad", "baron", "caco", "colony", "arctic", "guard", "hunter", "trooper", "plumber", "hazard", "hivis", "santa", "bones", "jester", "bars", "neon", "cow", "gold", "toy", "gameboy", "holo" };
		return t[clamp(i, 0, COUNT - 1)];
	}
	// 0 solid, 1 a hologram
	static clearscope int Drawn(int i)
	{
		static const int t[] = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1 };
		return t[clamp(i, 0, COUNT - 1)];
	}
}
