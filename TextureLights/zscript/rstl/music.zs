// THE LIGHTS MOVE WITH THE MUSIC (owner 2026-12-18: "if only we could oscilate them with the music. maybe a note for my
// engine"; 2026-12-19 07:33, on the worklist: "lights that move with the music").
//
// No engine work, and a mod cannot hear: there is no call that gives a script the sound that is playing. But Doom's
// music is not sound, it is a SCORE: a list of notes with their times (MUS in the IWADs, MIDI in most map packs), and
// a script can read the lump. So this reads the song that is playing, note by note, and works out where its beat
// falls: every drum hit and bass note, weighted (a kick most), laid along the song's own clock 35 times a second,
// each one ringing off quickly. The engine says which song is playing (musplaying.name); the song started when that
// name changed, and the computer's own clock (MSTime) says how far into it we are, whatever the game's speed, in a
// menu or paused. A song loops at its own length. The beat's level then dims the neon lines and their light between
// the beats and lets them stand full on the beat (field.glsl RF_Neon; the numbers' x18 blue).
//
// WHAT IT CANNOT DO: a song that is a recording (OGG, MP3, FLAC, a tracker module) has no score to read. For those
// the beat can be worked out beforehand from the recording and shipped as a small lump (rstlbeat/<name>.rbt, made by
// tools/field/music_beats.py); without one nothing moves, and nothing else changes. And the start is taken from when this handler SEES the new name, a tic or so
// after the engine started the song; Music Pulse Offset (rstl_musicofs, milliseconds) moves it by ear.
//
// All of it is on the viewer's own machine (ui), from his own clock and his own music: nothing of it is in the
// game's state, so a saved game and a net game are untouched. A StaticEventHandler, because a song that carries on
// from one map to the next is not started again and its clock must carry on with it.
class RSTL_Music : StaticEventHandler
{
	ui String mName;            // the song the envelope below is of
	ui uint mStart;             // MSTime when it started
	ui double mLen;             // its length in seconds (0: no score, nothing moves)
	ui Array<double> mEnv;      // the beat, 35 a second, 0 to 1
	ui int mKind;               // 0 none, 1 MUS, 2 MIDI, 3 a recording's beat track (for the debug line)

	clearscope static RSTL_Music Get() { return RSTL_Music(StaticEventHandler.Find("RSTL_Music")); }

	// how strong the beat is now, 0 to 1; -1: this song has no score
	ui double Now()
	{
		if (mLen <= 0 || mEnv.Size() < 2) return -1;
		double t = (double(MSTime() - mStart) + rstl_musicofs) / 1000.0;
		if (t < 0) t = 0;
		t -= floor(t / mLen) * mLen;
		double p = t * 35.0;
		int i = int(p) % mEnv.Size(), j = (i + 1) % mEnv.Size();
		double f = p - floor(p);
		return mEnv[i] * (1 - f) + mEnv[j] * f;
	}

	override void UiTick()
	{
		String nm = musplaying.name;
		if (nm == mName) return;
		mName = nm; mStart = MSTime(); mLen = 0; mKind = 0; mEnv.Clear();
		if (nm.Length() == 0) return;
		int lump = Wads.CheckNumForFullName(nm);
		if (lump < 0) lump = Wads.CheckNumForName(nm, Wads.ns_music);
		if (lump < 0) lump = Wads.CheckNumForName(nm, Wads.ns_global);
		if (lump < 0) return;
		String d = Wads.ReadLump(lump);
		Array<double> nt, nw;       // each note's time in seconds and its weight (a drum hit's is 2 and over: Weight)
		if (d.Length() > 16 && d.ByteAt(0) == 0x4D && d.ByteAt(1) == 0x55 && d.ByteAt(2) == 0x53 && d.ByteAt(3) == 0x1A) { mLen = ReadMus(d, nt, nw); mKind = 1; }
		else if (d.Length() > 22 && d.ByteAt(0) == 0x4D && d.ByteAt(1) == 0x54 && d.ByteAt(2) == 0x68 && d.ByteAt(3) == 0x64) { mLen = ReadMidi(d, nt, nw); mKind = 2; }
		if (mLen < 1 || nt.Size() < 8)
		{
			// A RECORDING (OGG, MP3, FLAC): no score. But its beat can be worked out beforehand, from the recording itself,
			// by tools/field/music_beats.py, and shipped as a small lump beside the mod: rstlbeat/<the song's lump name>.rbt
			// ("RBT1", the count as 4 bytes, then one byte a 35th of a second: the beat's level, 0 to 255). The owner's own
			// music is a 2 GB mix of recordings (0.02-Music_SynthDoomEnchantedMix): this is the way to it.
			mLen = 0;
			String bn = nm; bn.ToLower();
			int sl = bn.RightIndexOf("/"); if (sl >= 0) bn = bn.Mid(sl + 1);
			int dp = bn.RightIndexOf("."); if (dp > 0) bn = bn.Left(dp);
			int bl = Wads.CheckNumForFullName("rstlbeat/" .. bn .. ".rbt");
			if (bl >= 0)
			{
				String bd = Wads.ReadLump(bl);
				if (bd.Length() > 8 && bd.ByteAt(0) == 0x52 && bd.ByteAt(1) == 0x42 && bd.ByteAt(2) == 0x54 && bd.ByteAt(3) == 0x31)
				{
					int cnt = min(Be32(bd, 4), bd.Length() - 8);
					if (cnt > 35)
					{
						mEnv.Resize(cnt);
						for (int i = 0; i < cnt; i++) mEnv[i] = bd.ByteAt(8 + i) / 255.0;
						mLen = cnt / 35.0; mKind = 3;
						if (rstl_debug) Console.Printf("RSTL music: '%s' is a recording with a beat track (rstlbeat/%s.rbt), %.1f s", nm, bn, mLen);
						return;
					}
				}
			}
			if (rstl_debug) Console.Printf("RSTL music: '%s' has no score to read (a recording) and no beat track (rstlbeat/%s.rbt): nothing moves", nm, bn);
			return;
		}
		// the beat, 35 a second (no longer than 30 minutes of it). A song with a drum kit: its kicks and snares ARE the
		// beat and nothing else counts. A song without one (E1M5): every note counts, the low ones most.
		int n = min(int(mLen * 35.0) + 1, 63000);
		int kit = 0;
		for (int i = 0; i < nt.Size(); i++) if (nw[i] >= 2.0) kit++;
		bool drums = kit >= 16;
		mEnv.Resize(n);
		for (int i = 0; i < n; i++) mEnv[i] = 0;
		for (int i = 0; i < nt.Size(); i++)
		{
			int b = int(nt[i] * 35.0);
			if (b < 0 || b >= n) continue;
			if (nw[i] >= 2.0) mEnv[b] += nw[i] - 2.0;
			else if (!drums) mEnv[b] += nw[i];
		}
		// a strong beat is 1: nine in ten of the moments that have anything are under it (found by counting, not sorting)
		double mx = 0; int have = 0;
		for (int i = 0; i < n; i++) if (mEnv[i] > 0) { have++; if (mEnv[i] > mx) mx = mEnv[i]; }
		double top = 1.0;
		if (have > 0 && mx > 0)
		{
			int hist[64];
			for (int k = 0; k < 64; k++) hist[k] = 0;
			for (int i = 0; i < n; i++) if (mEnv[i] > 0) hist[min(63, int(mEnv[i] / mx * 64.0))]++;
			int seen = 0, k9 = 63;
			for (int k = 0; k < 64; k++) { seen += hist[k]; if (seen >= have * 0.9) { k9 = k; break; } }
			top = max(mx * (k9 + 0.5) / 64.0, mx * 0.05);
		}
		for (int i = 0; i < n; i++) mEnv[i] = min(1.0, mEnv[i] / top);
		// each beat rings off (over a quarter gone every 35th of a second); twice round, so the song's start carries the
		// ring of its end
		double last = 0;
		for (int round = 0; round < 2; round++)
			for (int i = 0; i < n; i++) { last = max(mEnv[i], last * 0.72); mEnv[i] = last; }
		if (rstl_debug)
		{
			double sm = 0; int low = 0;
			for (int i = 0; i < n; i++) { sm += mEnv[i]; if (mEnv[i] < 0.2) low++; }
			Console.Printf("RSTL music: '%s' is %s, %.1f s, %d notes read (%d kicks and snares: %s), beat level mean %.2f, quiet %d%% of the time", nm, mKind == 1 ? "MUS" : "MIDI", mLen, nt.Size(), kit, drums ? "the kit is the beat" : "no kit, every note counts", sm / n, low * 100 / n);
		}
	}

	// how much a note counts for the beat. A kick or a snare: 2 + its strength (the 2 marks it as the drum kit's; UiTick
	// takes it off again). Any other drum: nothing. A note that is not a drum: a low one more than a high one.
	ui static double Weight(bool drum, int note, int vel)
	{
		double v = clamp(vel, 1, 127) / 127.0;
		if (drum) return (note == 35 || note == 36) ? 2.0 + v : (note == 38 || note == 40) ? 2.0 + v * 0.7 : 0.0;
		return v * (note < 48 ? 0.32 : 0.08);
	}

	// MUS (Doom's own): 140 ticks a second. Its length in seconds; 0: not read.
	ui static double ReadMus(String d, out Array<double> nt, out Array<double> nw)
	{
		int n = d.Length();
		int p = d.ByteAt(6) | (d.ByteAt(7) << 8);
		int vol[16];
		for (int c = 0; c < 16; c++) vol[c] = 100;
		int tick = 0;
		while (p < n)
		{
			int b = d.ByteAt(p++);
			int type = (b >> 4) & 7, ch = b & 15;
			if (type == 1)
			{
				if (p >= n) break;
				int k = d.ByteAt(p++);
				if (k & 0x80) { if (p >= n) break; vol[ch] = d.ByteAt(p++) & 127; }
				nt.Push(tick / 140.0); nw.Push(Weight(ch == 15, k & 127, vol[ch]));
			}
			else if (type == 4) p += 2;
			else if (type == 6) break;                  // the score's end
			else if (type != 5) p++;                    // (0 a note let go, 2 the pitch wheel, 3 a system event, 7: one byte each)
			if (b & 0x80)
			{
				int dl = 0;
				while (p < n) { int c = d.ByteAt(p++); dl = dl * 128 + (c & 127); if (!(c & 0x80)) break; }
				tick += dl;
			}
		}
		return tick / 140.0;
	}

	ui static int Be32(String d, int p) { return (d.ByteAt(p) << 24) | (d.ByteAt(p + 1) << 16) | (d.ByteAt(p + 2) << 8) | d.ByteAt(p + 3); }

	// MIDI: every track's notes, and the tempo changes that turn its ticks into seconds. Its length in seconds; 0: not read.
	ui static double ReadMidi(String d, out Array<double> nt, out Array<double> nw)
	{
		int n = d.Length();
		int div = (d.ByteAt(12) << 8) | d.ByteAt(13);
		if (div <= 0 || (div & 0x8000)) return 0;       // (time in film frames: not read)
		int ntr = (d.ByteAt(10) << 8) | d.ByteAt(11);
		Array<int> tt, tv;          // the tempo changes: the tick, microseconds a quarter note
		Array<int> kt, kc, kn, kv;  // the notes: tick, channel, note, how hard
		int p = 8 + Be32(d, 4), endTick = 0;
		for (int tr = 0; tr < ntr && p + 8 <= n; tr++)
		{
			int len = Be32(d, p + 4);
			bool trk = d.ByteAt(p) == 0x4D && d.ByteAt(p + 1) == 0x54 && d.ByteAt(p + 2) == 0x72 && d.ByteAt(p + 3) == 0x6B;
			int q = p + 8, e = min(n, q + len);
			p = e;
			if (!trk) continue;
			int tick = 0, st = 0;
			while (q < e)
			{
				int dl = 0;
				while (q < e) { int c = d.ByteAt(q++); dl = dl * 128 + (c & 127); if (!(c & 0x80)) break; }
				tick += dl;
				if (q >= e) break;
				int b = d.ByteAt(q);
				if (b & 0x80) { st = b; q++; }
				if (st == 0xFF)
				{
					if (q + 1 >= e) break;
					int mt = d.ByteAt(q++), ml = 0;
					while (q < e) { int c = d.ByteAt(q++); ml = ml * 128 + (c & 127); if (!(c & 0x80)) break; }
					if (mt == 0x51 && ml >= 3 && q + 2 < e) { tt.Push(tick); tv.Push((d.ByteAt(q) << 16) | (d.ByteAt(q + 1) << 8) | d.ByteAt(q + 2)); }
					q += ml;
					if (mt == 0x2F) break;
				}
				else if (st == 0xF0 || st == 0xF7)
				{
					int ml = 0;
					while (q < e) { int c = d.ByteAt(q++); ml = ml * 128 + (c & 127); if (!(c & 0x80)) break; }
					q += ml;
				}
				else
				{
					int hi = st & 0xF0;
					if (hi == 0x90 && q + 1 < e && d.ByteAt(q + 1) > 0) { kt.Push(tick); kc.Push(st & 15); kn.Push(d.ByteAt(q)); kv.Push(d.ByteAt(q + 1)); }
					q += (hi == 0xC0 || hi == 0xD0) ? 1 : 2;
				}
			}
			if (tick > endTick) endTick = tick;
		}
		// the tempo changes in order (a few; each track's own are in order already)
		for (int a = 1; a < tt.Size(); a++)
			for (int b = a; b > 0 && tt[b] < tt[b - 1]; b--) { int s1 = tt[b]; tt[b] = tt[b - 1]; tt[b - 1] = s1; s1 = tv[b]; tv[b] = tv[b - 1]; tv[b - 1] = s1; }
		// each tempo change's own time in seconds
		Array<double> ts;
		double sec = 0; int lastT = 0, us = 500000;
		for (int a = 0; a < tt.Size(); a++) { sec += double(tt[a] - lastT) * us / (div * 1000000.0); ts.Push(sec); lastT = tt[a]; us = tv[a]; }
		for (int i = 0; i < kt.Size(); i++)
		{
			nt.Push(TickSec(kt[i], div, tt, tv, ts)); nw.Push(Weight(kc[i] == 9, kn[i], kv[i]));
		}
		return TickSec(endTick, div, tt, tv, ts);
	}

	ui static double TickSec(int tick, int div, Array<int> tt, Array<int> tv, Array<double> ts)
	{
		int a = -1;
		for (int k = 0; k < tt.Size() && tt[k] <= tick; k++) a = k;
		if (a < 0) return double(tick) * 500000 / (div * 1000000.0);
		return ts[a] + double(tick - tt[a]) * tv[a] / (div * 1000000.0);
	}
}
