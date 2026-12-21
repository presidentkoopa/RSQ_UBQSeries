// RSQ_ArcadeSystems -- THE RUN, kept in one place.
//
// A run is a route of 15 maps in five rows (1, 2, 3, 4 and 5 maps): after each map the player picks the left or the
// right map of the next row. Row r, column c is maps[r * (r + 1) / 2 + c]; left keeps the column, right is column + 1.
//
// THE CARD. The whole run is one string in rsqas_card (a nosave cvar: it lives in the engine's ini, never in a save,
// so a run survives closing the game; the handoff's memory card is this string):
//     "1|<seed>|<row>|<col>|<state>|<map>,<map>,... (15)"
// state  0: in the room, choosing the map of <row> (the last map played was column <col> of the row before)
//        1: playing the map at <row>, <col>
//        2: that map was left by an exit; the room has not counted it yet
//        3: the route is finished
//
// NOTHING ELSE READS OR WRITES THE CVAR. Every other part of the mod goes through Load and Save, so that the store can
// change (a server cvar or a net event for netplay: reading a nosave cvar in play code desyncs a net game,
// rsq_enginesurvey 22_NETPLAY_SYNC) without touching the rest.
class RSQAS_Run
{
	const CARD = "rsqas_card";
	const CARDVER = 1;
	const ROWS = 5;
	const COUNT = 15;
	enum EState { CHOOSING = 0, PLAYING = 1, CLEARED = 2, FINISHED = 3 };

	bool valid;
	int seed, row, col, state;
	Array<String> maps;

	static clearscope int Index(int r, int c) { return r * (r + 1) / 2 + c; }

	static clearscope RSQAS_Run Load()
	{
		let r = new("RSQAS_Run");
		let cv = CVar.FindCVar(CARD);
		if (!cv) return r;
		Array<String> f;
		cv.GetString().Split(f, "|");
		if (f.Size() != 6 || f[0].ToInt(10) != CARDVER) return r;
		r.seed = f[1].ToInt(10); r.row = f[2].ToInt(10); r.col = f[3].ToInt(10); r.state = f[4].ToInt(10);
		f[5].Split(r.maps, ",");
		r.valid = r.maps.Size() == COUNT && r.row >= 0 && r.row < ROWS && r.col >= 0 && r.col <= r.row
			&& r.state >= CHOOSING && r.state <= FINISHED;
		return r;
	}

	void Save()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		String m = "";
		for (int i = 0; i < maps.Size(); i++) m = m .. (i ? "," : "") .. maps[i];
		cv.SetString(String.Format("%d|%d|%d|%d|%d|%s", CARDVER, seed, row, col, state, m));
	}

	static void Clear()
	{
		let cv = CVar.FindCVar(CARD);
		if (cv) cv.SetString("");
	}

	// the map being played, or just played
	clearscope String Current() const { return valid ? maps[Index(row, col)] : ""; }
	// the two maps the room offers for <row> when the last map was column <prev> of the row before
	clearscope String Offer(int prev, bool right) const
	{
		if (!valid) return "";
		if (row == 0) return maps[0];
		return maps[Index(row, prev + (right ? 1 : 0))];
	}
}
