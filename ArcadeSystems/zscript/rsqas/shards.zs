// WRITTEN BY tools/arcade/gen_art.py shards: where the middle of each piece of the route map's sheet (graphics/rsqas/RQSHnn.png)
// stood, across from its middle and up from its foot, in the board's own units.
class RSQAS_Shards
{
	static int Count() { return 40; }
	static double, double At(int i)
	{
		static const double x[] = { -123.0, 101.0, -12.0, 63.0, 136.0, 27.0, 3.0, -126.0, -64.0, -2.0, 50.0, 98.0, -53.0, -119.0, -67.0, 122.0, -108.0, -14.0, 134.0, -128.0, 35.0, 122.0, -75.0, 11.0, 113.0, -120.0, -13.0, 99.0, 58.0, -15.0, -82.0, 0.0, -32.0, 4.0, -49.0, 95.0, 84.0, -54.0, 32.0, -75.0 };
		static const double z[] = { 132.0, 151.0, 83.0, 146.0, 138.0, 68.0, 130.0, 27.0, 189.0, 53.0, 116.0, 127.0, 91.0, 98.0, 114.0, 196.0, 201.0, 57.0, 110.0, 67.0, 20.0, 47.0, 210.0, 163.0, 81.0, 180.0, 19.0, 30.0, 47.0, 115.0, 44.0, 194.0, 157.0, 115.0, 42.0, 106.0, 195.0, 145.0, 156.0, 154.0 };
		return x[i], z[i];
	}
}
