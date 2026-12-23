// moves.zs: his captured moves. Motion capture of a real man, turned by tools/mocap/bvh2moves.py into a table
// (the lump RQCMOVES): for every tic of a move, where the hips are, how the chest is turned, where each ankle and
// wrist goes. The body (body.zs) has no bones to play a clip on: it is fifteen rigid pieces and a solver for each arm
// and leg, so THIS is what a clip is for it. All of it is in the body's own axes (x forward, y left, z up) and in
// leg lengths or arm lengths, so one table fits both marines.
//
// Motion: the Carnegie Mellon University Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), B. Hahne's BVH
// conversion. See CREDITS.txt.
class RSQCO_Moves
{
	const W = 36;               // numbers a tic (the tool's header says which is which)
	Array<double> d;
	Array<String> names;
	Array<int> at, len, loops;
	Array<double> dist;         // leg lengths he travels in the clip (a stride, for one that loops)
	double cur[36];             // what Sample() read
	bool ok;

	static RSQCO_Moves Load()
	{
		let o = new("RSQCO_Moves");
		int l = Wads.FindLump("RQCMOVES");
		if (l < 0) return o;
		String s = Wads.ReadLump(l);
		Array<String> lines;
		s.Split(lines, "\n");
		Array<String> p;
		int tics = 0;
		for (int i = 0; i < lines.Size(); i++)
		{
			String ln = lines[i];
			if (ln.Length() < 2 || ln.Left(1) == "#") continue;
			p.Clear();
			ln.Split(p, " ", TOK_SKIPEMPTY);
			if (p.Size() >= 5 && p[0] == "clip")
			{
				o.names.Push(p[1]);
				o.at.Push(tics);
				o.len.Push(p[2].ToInt());
				o.loops.Push(p[3].ToInt());
				o.dist.Push(p[4].ToDouble());
			}
			else if (p.Size() >= W && o.names.Size() > 0)
			{
				for (int k = 0; k < W; k++) o.d.Push(p[k].ToDouble());
				tics++;
			}
		}
		// every clip must be whole: a short table would be read past its end
		int want = 0;
		for (int c = 0; c < o.len.Size(); c++) { if (o.len[c] < 2) return o; want += o.len[c]; }
		o.ok = o.names.Size() > 0 && want == tics && o.d.Size() == tics * W;
		return o;
	}

	int Find(String n)
	{
		for (int c = 0; c < names.Size(); c++) if (names[c] ~== n) return c;
		return -1;
	}

	// clip c at tic t (it may fall between two): into cur[]
	void Sample(int c, double t)
	{
		int n = len[c];
		int i0, i1;
		if (loops[c] != 0)
		{
			t = t % n;
			if (t < 0) t += n;
			i0 = int(t);
			if (i0 >= n) i0 = n - 1;
			i1 = (i0 + 1) % n;
		}
		else
		{
			t = clamp(t, 0.0, n - 1.0);
			i0 = int(t);
			i1 = min(i0 + 1, n - 1);
		}
		double f = t - i0;
		int a = (at[c] + i0) * W, b = (at[c] + i1) * W;
		for (int k = 0; k < W; k++) cur[k] = d[a + k] + (d[b + k] - d[a + k]) * f;
	}
}
