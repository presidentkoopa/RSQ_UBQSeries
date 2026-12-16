// RSEnv_Table -- FancyWorld's texture lists as DATA (todo.txt item 1: "the current sea of copy-paste"). One row per kind;
// adding a texture is adding a word. Built once per map into a Map keyed by int(TextureID) (the cast GlowInTheDark already
// ships, GlowInTheDark/zscript/rsqgd/handler.zs:285), so the scan does ONE map lookup per wall part / plane instead of
// v2's 84 TexMan.CheckForTexture string lookups per part.
class RSEnv_Table play
{
	enum EKind
	{
		K_NONE,
		// walls
		K_WATERFALL, K_BLOODFALL, K_SLIMEFALL, K_LAVAFALL, K_SLIMEDRIP, K_GARGFONT, K_COMPSTA, K_FIREBLU, K_FIREWALL,
		K_TECHHUM, K_WALLLIGHT, K_STATIC, K_FACES,
		// floors
		K_NUKAGE, K_WATER, K_SLIME, K_BLOOD, K_LAVA, K_HOT, K_XWATER, K_TELE,
		// ceilings
		K_SKY, K_CEILLITE,
		K_COUNT
	}
	enum ESurf { S_WALL = 1, S_FLOOR = 2, S_CEIL = 4 }
	enum EPop { P_NONE, P_LAVA, P_HOT, P_NUKAGE, P_BLOOD, P_SLIME, P_WATER }

	// per kind: where it may be, its loop, its pop art (EPop), the texture names. Order = EKind.
	static const int SURF[] = { 0,
		S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL, S_WALL,
		S_FLOOR, S_FLOOR, S_FLOOR, S_FLOOR, S_FLOOR, S_FLOOR, S_FLOOR, S_FLOOR,
		S_CEIL, S_CEIL };
	static const String LOOP[] = { "",
		"rsenv/waterfall", "rsenv/bloodfall", "rsenv/slimefall", "rsenv/lavafall", "rsenv/slimedrip", "rsenv/slimedrip",
		"rsenv/compstation", "rsenv/fireblu", "rsenv/firewall", "rsenv/techhum", "rsenv/walllight", "rsenv/static",
		"rsenv/faces",
		"rsenv/acidloop", "rsenv/waterflow", "rsenv/gooflow", "rsenv/gooflow", "rsenv/lavaflow", "rsenv/lavaflow",
		"rsenv/xwater", "rsenv/floortele",
		"rsenv/fsky", "rsenv/ceilite" };
	static const int POP[] = { P_NONE,
		P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE, P_NONE,
		P_NUKAGE, P_WATER, P_SLIME, P_BLOOD, P_LAVA, P_HOT, P_WATER, P_NONE,
		P_NONE, P_NONE };
	static const String NAMES[] = { "",
		"WFALL1 WFALL2 WFALL3 WFALL4 PWFALL1 PWFALL2 PWFALL3 PWFALL4",
		"BFALL1 BFALL2 BFALL3 BFALL4",
		"SFALL1 SFALL2 SFALL3 SFALL4",
		"LFALL1 LFALL2 LFALL3 LFALL4 LFAL21 LFAL22 LFAL23 LFAL24 LAVFALL1 LAVFALL2 LAVFALL3 LAVFALL4",
		"SLADRIP1 SLADRIP2 SLADRIP3",
		"GSTFONT1 GSTFONT2 GSTFONT3",
		"COMPSTA1 COMPSTA2 COMPSTA3 COMPSTA4 COMPSTA5 COMPSTA6 COMPTALR",
		"FIREBLU1 FIREBLU2",
		"FIREMAG1 FIREMAG2 FIREMAG3 FIREWALL FIREWALA FIREWALB FIRELAVA FIRELAV2 FIRELAV3",
		"COMPTALL COMP2 SPACEW3 COMPUTE1 PLANET1 COMPUTE4 COMPUTE7 COMPUTE8 COMPUTE9",
		"LITE3 LITE5 LITEBLU1 LITEBLU4 BRICKLIT BSTONE3 LITE2 LITE96 LITEMET LITERED LITESTON LITE4 LITEGRN1 LITERED1 LITERED2 LITEYEL1 LITEYEL2 LITEYEL3",
		"COMPFUZ1 COMPFUZ2 COMPFUZ3 COMPFUZ4",
		"SP_FACE1",
		"NUKAGE1 NUKAGE2 NUKAGE3 NUKAGE4",
		"FWATER1 FWATER2 FWATER3 FWATER4",
		"SLIME01 SLIME02 SLIME03 SLIME04 SLIME05 SLIME06 SLIME07 SLIME08 SLUDGE01 SLUDGE02 SLUDGE03 SLUDGE04",
		"BLOOD1 BLOOD2 BLOOD3 BLOOD4",
		"LAVA1 LAVA2 LAVA3 LAVA4 QLAVA1 QLAVA2 QLAVA3 QLAVA4",
		"SLIME09 SLIME10 SLIME11 SLIME12",
		"XWATER1 XWATER2 XWATER3 XWATER4",
		"GATE1 GATE2 GATE3 GATE4 GATE3TN GATE4BL GATE4GN GATE4OR GATE4RD GATE4YL",
		"",          // K_SKY: the level's own sky flat (skyflatnum), not a name
		"CEIL1_2 CEIL1_3 CEIL3_6 FLAT2 FLAT17 GRNLITE1 TLITE6_1 TLITE6_4 TLITE6_5 TLITE6_6" };
}
