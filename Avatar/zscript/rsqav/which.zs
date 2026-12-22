// WHICH BODY IS WORN (2026-12-22, the owner: RSQ Avatar has both marines). A pack can carry more than one body: each has measurements of its own (a
// consts.zs), a folder of pieces and sprite names of its own (tools/bake.py, tools/armlayer.py), and everything else here is the same code for all of them.
// The handler keeps the number (Your Body, Marine: rsqav_body); whatever differs is asked for here, with that number.
//
//   0  the pack's own body: RSQAV_C and own.zs, as ever
//   1  Doomguy, lillwasa's classic marine, in Forge2's gloves (tools/doomguy.py)
//
// A pack with one body is written this file without the lines marked "body 1" (tools/port.py), and has no rsqav_body setting: it is always 0 there.
class RSQAV_B
{
	const COUNT = 2;
	static clearscope double EyeHeight(int b) { if (b == 1) return RSQAV_C_Doomguy.EYEHEIGHT;	// body 1
		return RSQAV_C.EYEHEIGHT; }
	static clearscope Vector3 Eye(int b) { if (b == 1) return RSQAV_C_Doomguy.Eye();	// body 1
		return RSQAV_C.Eye(); }
	static clearscope Vector3 Shoulder(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.Shoulder(side);	// body 1
		return RSQAV_C.Shoulder(side); }
	static clearscope Vector3 Hip(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.Hip(side);	// body 1
		return RSQAV_C.Hip(side); }
	static clearscope Vector3 FootRest(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.FootRest(side);	// body 1
		return RSQAV_C.FootRest(side); }
	static clearscope Vector3 Wrist(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.Wrist(side);	// body 1
		return RSQAV_C.Wrist(side); }
	static clearscope Vector3 HandHinge(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.HandHinge(side);	// body 1
		return RSQAV_C.HandHinge(side); }
	static clearscope double ArmL1(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.ArmL1(side);	// body 1
		return RSQAV_C.ArmL1(side); }
	static clearscope double ArmL2(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.ArmL2(side);	// body 1
		return RSQAV_C.ArmL2(side); }
	static clearscope double LegL1(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.LegL1(side);	// body 1
		return RSQAV_C.LegL1(side); }
	static clearscope double LegL2(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.LegL2(side);	// body 1
		return RSQAV_C.LegL2(side); }
	static clearscope double Ankle(int b, int side) { if (b == 1) return RSQAV_C_Doomguy.Ankle(side);	// body 1
		return RSQAV_C.Ankle(side); }

	// the cull spheres, into the handler's own lists (they are walked for every piece, every tic)
	static play void Spheres(int b, out Array<double> sph, out Array<int> at)
	{
		sph.Clear(); at.Clear();
		if (b == 1) { for (int i = 0; i < RSQAV_C_Doomguy.SPH.Size(); i++) sph.Push(RSQAV_C_Doomguy.SPH[i]); for (int i = 0; i < RSQAV_C_Doomguy.SPH_AT.Size(); i++) at.Push(RSQAV_C_Doomguy.SPH_AT[i]); return; }	// body 1
		for (int i = 0; i < RSQAV_C.SPH.Size(); i++) sph.Push(RSQAV_C.SPH[i]);
		for (int i = 0; i < RSQAV_C.SPH_AT.Size(); i++) at.Push(RSQAV_C.SPH_AT[i]);
	}

	// the sprite a piece wears, and the pictures (own.zs has the first body's)
	static play int Sprite(int b, int piece, bool lit, bool armored)
	{
		if (b == 1) return armored ? (lit ? Actor.GetSpriteIndex('RQEP') : Actor.GetSpriteIndex('RQEV')) : lit ? Actor.GetSpriteIndex('RQDP') : Actor.GetSpriteIndex('RQDV');	// body 1
		return RSQAV_Own.Sprite(piece, lit, armored);
	}
	static play String SkinPath(int b) { if (b == 1) return "models/rsqavdg/";	// body 1
		return RSQAV_Own.SkinPath(); }
	static play String Skin(int b, bool armored) { if (b == 1) return armored ? "doomguy_blue" : "doomguy";	// body 1
		return RSQAV_Own.Skin(armored); }

	// the arm carried by the body's own pieces (armlayer.zs ByPieces): part 0 upper, 1 fore, 2 the hand; `off` the other hand's
	static Name Layer(int b, int part, bool off)
	{
		if (b == 1) return part == 2 ? 'RQEH' : off ? (part ? 'RQEF' : 'RQEU') : part ? 'RQDF' : 'RQDU';	// body 1
		return part == 2 ? 'RQBH' : off ? (part ? 'RQBF' : 'RQBU') : part ? 'RQAF' : 'RQAU';
	}

	// does it wear a weapon set's gloves, where the set has them (RSQAVHND: mainglove, offglove)? A set that draws the first body's own hand asks the setting
	static clearscope bool Gloves(int b) { if (b == 1) return true;	// body 1
		return false; }
}
