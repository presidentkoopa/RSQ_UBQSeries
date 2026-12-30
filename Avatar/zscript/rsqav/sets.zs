// WHATEVER GUN SET IS LOADED. A set made by RS Forge (Vanilla Doom VR, Weapons of Saturn VR and those after them) answers this body's questions about its hands by a service of its own, found by a part of its name
// ("RSQAV_BodyService"; Forge 2's kit, body.zs). So no set is named in here, no class of a set is needed when this is read, and there is no third file to join the two (the owner, 2026-12-29).
// Load the set first and RSQ Avatar after it. A set that still carries its own RSQAV_WristSource (one with the avatar baked in) goes on as before.
class RSQAV_Sets play
{
	Array<Service> all; bool looked;
	void Look() { if (looked) return; looked = true; let it = ServiceIterator.Find("RSQAV_BodyService"); Service s; while (s = it.Next()) all.Push(s); }
	// the first answer that is not `none`
	int Ask(String what, PlayerInfo p, int role = 0, int none = 0)
	{
		Look();
		for (int i = 0; i < all.Size(); i++) if (all[i]) { int n = all[i].GetInt(what, "", role, 0, p.mo); if (n != none) return n; }
		return none;
	}
	String Say(String what, PlayerInfo p, int role = 0, String word = "")
	{
		Look();
		for (int i = 0; i < all.Size(); i++) if (all[i]) { String s = all[i].GetString(what, word, role, 0, p.mo); if (s != "") return s; }
		return "";
	}
	// do its off hand's weapons hand the arms' layers on (own.zs ArmPieces)?
	static bool Arms(PlayerInfo p)
	{
		let it = ServiceIterator.Find("RSQAV_BodyService"); Service s;
		while (s = it.Next()) if (s.GetInt("arms", "", 0, 0, p.mo)) return true;
		return false;
	}
}

class RSQAV_SetHands : RSQAV_WristSource
{
	private RSQAV_Sets sets;
	private RSQAV_Sets S() { if (!sets) sets = new("RSQAV_Sets"); return sets; }
	override int, Vector3 Wrist(PlayerInfo p, int role)
	{
		String a = S().Say("wrist", p, role);
		if (a == "") return 0, (0, 0, 0);
		Array<String> n; a.Split(n, " ");
		if (n.Size() < 4) return 0, (0, 0, 0);
		return n[0].ToInt(), (n[1].ToDouble(), n[2].ToDouble(), n[3].ToDouble());
	}
	override bool OwnHands(PlayerInfo p) { return S().Ask("own", p) != 0; }
	// the pictures are MODELDEF.rsqavsets': the free hand every set has, and the first body's hand in Doomguy's colors
	override Name, int KeptHand(PlayerInfo p) { int f = S().Ask("kept", p, 0, -1); if (f < 0) return 'None', 0; return 'RQZG', f; }
	override Name, int HeldHand(PlayerInfo p) { int f = S().Ask("held", p, 0, -1); if (f < 0) return 'None', 0; return 'RQZH', f; }
	override int SignHand(PlayerInfo p) { return S().Ask("sign", p, 0, -1); }
	override bool Bare(PlayerInfo p, int role) { return S().Ask("bare", p, role) != 0; }
	override bool Shut(PlayerInfo p, int role) { return S().Ask("shut", p, role) != 0; }
	override int Punches(PlayerInfo p, int role) { return S().Ask("punches", p, role); }
	override void Borrow(PlayerInfo p, int role) { S().Ask("borrow", p, role); }
	override void Spread(PlayerInfo p, int role) { S().Ask("spread", p, role); }
	override void Clench(PlayerInfo p, int role) { S().Ask("clench", p, role); }
	override void Landed(PlayerInfo p, int role, Actor who)
	{
		let q = S(); q.Look();
		for (int i = 0; i < q.all.Size(); i++) if (q.all[i]) q.all[i].GetInt("landed", "", role, p.mo.PlayerNumber(), who);
	}
	override String HandSkin(PlayerInfo p) { return S().Say("skin", p); }
	override void Dress(PlayerInfo p, String path, String pic) { S().Say("dress", p, 0, path .. "|" .. pic); }
}

// a set's off hand asks here where the arm's layers go this frame (armlayer.zs Place3D): "solve" with the layer and the fraction of the tic, then its six numbers
class RSQAV_ArmsService : Service
{
	private ui Vector3 t, r;
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let w = Weapon(objectArg);
		if (request != "solve" || !w || intArg < RSQAV_ArmNow.FIRST || intArg > RSQAV_ArmNow.LAST) return 0;
		[t, r] = RSQAV_ArmNow.Place3D(w, intArg, doubleArg);
		return 1;
	}
	override double GetDoubleUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		Vector3 v = request == "r" ? r : t;
		return intArg == 0 ? v.x : intArg == 1 ? v.y : v.z;
	}
}

// (the two pictures' frames, named so that the engine knows them before it reads MODELDEF; never spawned)
class RSQAV_SetPictures : Actor { States { Spawn: TNT1 A -1; Stop; Names: RQZG ABCDEFGHIJKLMNOP 0; RQZH ABCDEFGHIJKLMNOPQRST 0; Stop; } }
