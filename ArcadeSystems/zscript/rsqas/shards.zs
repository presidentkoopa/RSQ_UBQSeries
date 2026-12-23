// WRITTEN BY tools/arcade/poster_art.py: where the middle of each piece of the route map's sheet (graphics/rsqas/RQSHnn.png)
// stood, across from its middle and up from its foot, in the board's own units; and what one of a piece's dots measures there.
class RSQAS_Shards
{
	const DOTW = 0.250000; const DOTH = 0.208232;
	static int Count() { return 40; }
	static double, double At(int i)
	{
		static const double x[] = { -78.0, 62.0, -8.8, 39.8, 86.2, 14.2, 2.8, -81.0, -40.5, -1.5, 31.5, 61.5, -30.5, -77.2, -43.0, 78.8, -63.2, -9.5, 84.0, -83.0, 22.5, 80.5, -44.5, 6.2, 72.2, -76.2, -4.8, 57.2, 35.8, -10.8, -53.5, 0.0, -20.8, 0.2, -30.2, 61.5, 49.2, -33.5, 20.0, -46.8 };
		static const double z[] = { 51.6, 57.9, 31.7, 55.6, 52.1, 26.2, 50.4, 10.8, 75.0, 21.7, 47.1, 47.9, 35.6, 37.3, 43.3, 75.2, 76.6, 19.8, 44.8, 25.2, 7.9, 17.9, 81.0, 63.1, 30.2, 68.3, 6.7, 12.7, 16.0, 45.2, 17.5, 74.1, 61.8, 44.8, 15.8, 42.3, 75.2, 56.2, 60.4, 59.3 };
		return x[i], z[i];
	}
}
