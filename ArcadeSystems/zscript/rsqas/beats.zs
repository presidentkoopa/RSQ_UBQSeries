// Written by tools/arcade/beats.py out of the songs themselves: do not change it by hand. dance.zs reads it.
class RSQAS_Beats
{
	const SONGS = 2;
	static int Find(String song) { static const String N[] = { "music/RSQASMNU.ogg", "music/RSQASRM.ogg" }; for (int i = 0; i < SONGS; i++) if (N[i] ~== song) return i; return -1; }
	static double Rate(int i) { static const double T[] = { 150.0000, 124.9910 }; return T[i]; }                // beats a minute
	static double First(int i) { static const double T[] = { 0.8029, 0.0394 }; return T[i]; }                // seconds to the first beat of a bar
	static double From(int i) { static const double T[] = { 0.0000, 12.4667 }; return T[i]; }                 // it goes back to here
	static double Till(int i) { static const double T[] = { 175.7800, 58.5500 }; return T[i]; }                 // from here
	static String Parts(int i) { static const String P[] = { "0112222211211110122222221122212111222120000000000122222111222221011111110111111111211111112111110000000000000", "111000011112222211100011222211" }; return P[i]; }                // a bar each: 0 quiet, 1, 2 at its fullest
}
