// RSQ Avatar for BD22 VR Reloaded: where BD22's hands are, tic by tic, for the body's arms.
//
// BD22 VR Reloaded draws its hands as held models: a layer shows a sprite frame, MODELDEF turns that into a frame of a
// hand model. This pk3 puts the body's own hand in every one of those frames (models/rsq/fbx), and RSQAVBDH lists, for
// each sprite frame that means a hand, where that hand's wrist is (centimetres in the controller's frame) and whether
// the model is a left hand. Each tic this looks at the layers the player has up and tells RSQ Avatar where each hand's
// wrist is, so the body hides its own hand there and runs the forearm to the one BD22 is drawing.
//
// Which hand a layer shows (hw_weapon.cpp / models.cpp: a layer is on the OFF controller only when its caller is the
// off-hand weapon, and the engine mirrors what it draws there):
//     main controller, a right-hand model   the gun hand
//     main controller, a left-hand model    the other hand, come to the gun (the support hand)
//     off controller,  a right-hand model   the other hand (free, or holding a magazine)
//     off controller,  a left-hand model    the gun hand, come to a gun held in the off hand
// Nothing of BD22's is named here but its sprite names, so this loads whatever BD22 VR Reloaded's classes are called.
class RSQAV_BD22Hands : RSQAV_WristSource
{
	Map<int, int> row;       // sprite number * 64 + frame -> row
	Array<double> at;        // x, y, z a row
	Array<bool> left;
	bool loaded;

	private void Read()
	{
		loaded = true;
		int l = -1;
		while ((l = Wads.FindLump("RSQAVBDH", l + 1, Wads.AnyNamespace)) >= 0)
		{
			Array<String> ls;
			Wads.ReadLump(l).Split(ls, "\n");
			for (int i = 0; i < ls.Size(); i++)
			{
				String t = ls[i];
				int cut = t.IndexOf("//");
				if (cut >= 0) t = t.Left(cut);
				t.Replace("\t", " ");
				t.Replace("\r", " ");
				Array<String> w;
				t.Split(w, " ", TOK_SKIPEMPTY);
				if (w.Size() < 6 || w[0].Length() != 4 || w[1].Length() != 1) continue;
				int spr = int(Actor.GetSpriteIndex(w[0]));
				if (spr <= 0) continue;
				row.Insert(spr * 64 + (w[1].ByteAt(0) - 65), left.Size());
				at.Push(w[2].ToDouble()); at.Push(w[3].ToDouble()); at.Push(w[4].ToDouble());
				left.Push(w[5] ~== "L");
			}
		}
	}

	override int, Vector3 Wrist(PlayerInfo p, int role)
	{
		if (!loaded) Read();
		int best = -1, mode = 0;
		for (PSprite s = p.psprites; s != null; s = s.Next)
		{
			if (s.CurState == null || s.alpha <= 0) continue;
			int k = int(s.Sprite) * 64 + s.Frame;
			if (!row.CheckKey(k)) continue;
			int r = row.Get(k);
			bool onOff = s.Caller != null && s.Caller == p.OffhandWeapon;
			if ((onOff != left[r] ? 1 : 0) != role) continue;
			int m = onOff == (role == 1) ? 1 : 2;
			if (best < 0 || m == 2)                      // a hand come to the gun wins over the same hand's free layer
			{
				best = r;
				mode = m;
			}
		}
		if (best < 0) return 0, (0, 0, 0);
		return mode, (at[best * 3], at[best * 3 + 1], at[best * 3 + 2]);
	}
}
