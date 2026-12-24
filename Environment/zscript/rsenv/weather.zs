// =====================================================================================================================
// RSQ ENVIRONMENT: WEATHER, THE PLACES (owner 2026-12-17: "have fun, this is a highly experimental mod ... keep it grounded
// in 'weather' 'mars' 'doom' 'fun' 'wild' 'unbelievable'"; "fuck quest": PCVR on QuestZDoom 17.3).
//
// A PROFILE IS A PLACE, not a kind of precipitation:
//   Phobos  an airless moon. Nothing falls: static-lofted regolith hangs at your knees, meteors cross the black, and a
//           strike is FELT, not heard (a thud through your boots and both hands; no air, no thunder).
//   Deimos  Phobos, but the moon that went to Hell: red meteors, and the sky TEARS: for a moment it is Hell's, the ash
//           rises off the ground, a heartbeat, then the rip closes.
//   Mars    iron-oxide dust blowing past in wisps and far sheets, dust devils wandering the open ground (they pass over
//           you), dry lightning in the dust (no rain), and between storms the CO2 frost settles and sublimates.
//   Earth   rain, hail at the peak, a thunderstorm (Universal Rain and Snow's sounds, PMD's rain art).
//   Hell    ash flakes tumbling, burning flakes, embers rising off the ground, fire whirls, blood rain at the peak, crimson
//           lightning, and HELLFIRE: a summoning circle burns into the ground, then a fireball comes straight down on it.
//   Auto    picks the place from the map: Doom's episodes (E1 Phobos, E2 Deimos, E3 Hell, E4 Earth), Doom II's skies
//           (SKY3 Hell, else Earth), a custom sky by its name, else the floors (lava and blood: Hell), else Mars.
//
// WEATHER FRONTS: each place runs a slow front (calm, building, peak, clearing; tens of seconds each, random), so a map
// never plays the same twice. FOLLOWS THE FIGHT (RSQ Miniboss, by its service, nothing links): the director's intensity
// and the Boss meter pull the storm up, a Bossfight is the peak, and when a hot fight ends (the director's relax) the storm
// BREAKS: the calm after the fight, four seconds of it. RSQ SlowMo's "scale": drops, dust and meteors fall at the world's
// speed, so a slow motion hangs the rain in the air round your head.
//
// INTENSITY: Mild (the storm never past half), Stormy, Unbelievable: the storm takes your side. Lightning, meteors and
// hellfire strike the monsters outside ahead of you (as your kill: RSQ Score sees it), fire whirls burn them, and a
// Bossfight turns the sky into Hell's meteor storm. The weather never hurts you.
//
// THE SKIES (Weather Skies: Off, Storms, Always): Eradrop's Animated SkyBox pack recoloured into the places
// (tools/gen_weather_skies.py). A storm's peak puts its place's storm sky up; the map's own sky comes back as it clears.
//
// THE ART (tools/gen_weather_art.py, gen_meteor_art.py; lab/fx_lab/STYLE.md): every effect is one particle carrying a
// whole drawing (a wisp, a streak, a burst) animated from its first frame, so dust and smoke erode instead of fading and
// nothing is a dot. Meteors, their smoke trail, the ground burst, the hellfire and the circles are kitbashed from the
// owner's rips (RPG Maker VX Ace's and Pokemon Mystery Dungeon's meteors), pixelized onto Doom's palette.
//
// Presentation runs on the console player's machine (QuestZDoom has no netplay): the client RNG, the camera.
// =====================================================================================================================

class RSEnv_Layer
{
	enum EMode { L_FALL, L_GUST, L_RISE, L_STREAK }

	int mode;
	TextureID t1, t2, tFar;
	double s1, sFar;            // particle sizes (map units across / 0.652)
	double rate0, rate1;        // particles a tic at storm 0 and storm 1 (amount 1)
	double sMin, sMax;          // the storm window it shows in (0.1 fade either side)
	double speed0, speed1, slant, drift, hMin, hMax, radius, lod, minD;
	Color col;
	int style, flags, life, farLife;
	bool splash, shatter, hands, sublimate, roll, tintable, tearOnly, grow;
	int kinds;                  // the kinds of day it falls in (bits of RSEnv_Day.EKind); 0 all

	static RSEnv_Layer Make(int mode, String t1, String t2 = "", String tf = "", double px = 1.5, double pxFar = 3.0)
	{
		let l = new("RSEnv_Layer");
		l.mode = mode;
		l.t1 = RSEnv_Precip.Tex(t1);
		l.t2 = t2.Length() ? RSEnv_Precip.Tex(t2) : l.t1;
		l.tFar = tf.Length() ? RSEnv_Precip.Tex(tf) : l.t1;
		l.s1 = RSEnv_Precip.ArtSize(l.t1, px);
		l.sFar = RSEnv_Precip.ArtSize(l.tFar, pxFar);
		l.sMin = 0; l.sMax = 1;
		l.radius = 768; l.lod = 288; l.minD = 48;
		l.col = Color(255, 255, 255);
		l.style = STYLE_Translucent;
		l.flags = SPF_FULLBRIGHT;
		l.hMin = 8; l.hMax = 96;
		return l;
	}

	double Rate(double s, int kind = -1)
	{
		if (kinds != 0 && kind >= 0 && !(kinds & (1 << kind))) return 0;
		double w = 1.0;
		if (s < sMin) w = clamp((s - (sMin - 0.1)) / 0.1, 0.0, 1.0);
		else if (s > sMax) w = clamp(((sMax + 0.1) - s) / 0.1, 0.0, 1.0);
		return max(0.0, rate0 + (rate1 - rate0) * s) * w;
	}
}

class RSEnv_Precip
{
	const PX     = 1.5;       // map units an art pixel, near
	const SQ     = 0.652;     // a textured particle's width per unit of size (17_PARTICLES_FX 3.2)

	static double ArtSize(TextureID t, double px)
	{
		if (!t.IsValid()) return 8;
		Vector2 sz = TexMan.GetScaledSize(t);
		return max(sz.x, sz.y) * px / SQ;
	}

	static TextureID Tex(String n) { return TexMan.CheckForTexture(n, TexMan.Type_Any); }
}

class RSEnv_Profile
{
	enum EPlace { P_OFF, P_AUTO, P_PHOBOS, P_DEIMOS, P_MARS, P_EARTH, P_HELL, P_COUNT }
	enum EStrike { K_NONE, K_LIGHTNING, K_METEOR, K_HELLFIRE }

	int id;
	String title;
	Array<RSEnv_Layer> layers;
	Sound bedLo, bedHi;          // the loop below and above storm 0.6
	double bedVol0, bedVol1;
	bool bedIsWind;              // which volume slider it follows
	int strike, strike2;         // strike2: from storm 0.8, every other strike
	double strikeFrom;
	Color flash, shade;          // the flash's colour; the bolt's shade (0: its own white-blue)
	bool vacuum, tears, skyRace;
	int whirl;                   // 0 none, 1 dust devil, 2 fire whirl
	double whirlFrom;
	Color haze;
	double hazeMax;
	double wind0, wind1;         // wind speed at storm 0 and 1 (gusts)
	String skyCalm, skyStorm;    // RSK* textures (Weather Skies)

	static RSEnv_Profile Make(int id)
	{
		let p = new("RSEnv_Profile");
		p.id = id;
		p.flash = Color(255, 255, 255);
		p.bedVol0 = 0.2; p.bedVol1 = 0.8;
		p.strikeFrom = 0.6;
		p.wind0 = 2; p.wind1 = 10;
		RSEnv_Layer l;
		switch (id)
		{
		case P_PHOBOS:
		case P_DEIMOS:
			p.title = id == P_PHOBOS ? "Phobos" : "Deimos";
			p.vacuum = true;
			p.bedLo = "rsenv/amb/drone4"; p.bedHi = id == P_DEIMOS ? "rsenv/amb/drone2" : "rsenv/amb/drone4";
			p.bedVol0 = 0.08; p.bedVol1 = 0.25; p.bedIsWind = true;
			p.strike = K_METEOR; p.strikeFrom = 0.4;
			p.tears = id == P_DEIMOS;
			p.skyStorm = id == P_PHOBOS ? "RSKMN01" : "RSKHM01";
			p.wind0 = 0.6; p.wind1 = 2.2;
			// static-lofted regolith hanging at the knees, creeping (no wind in a vacuum: the charge lifts it)
			l = RSEnv_Layer.Make(RSEnv_Layer.L_GUST, "RSEWG1", "", "RSEWG1", 0.75, 1.5);
			l.minD = 150; l.lod = 420;
			l.rate0 = 0.6; l.rate1 = 3.0; l.hMin = 2; l.hMax = 36; l.life = 28; l.farLife = 28; l.radius = 700; l.grow = true;
			p.layers.Push(l);
			// the meteor shower, all from one radiant
			l = RSEnv_Layer.Make(RSEnv_Layer.L_STREAK, "RSEMS1", "", "RSEMF1", 2.0, 3.4);
			l.rate0 = 0.05; l.rate1 = 0.9; l.speed0 = 30; l.speed1 = 40; l.style = STYLE_Add; l.radius = 1700; l.lod = 1100;
			if (id == P_DEIMOS) l.col = Color(255, 150, 120);
			p.layers.Push(l);
			if (id == P_DEIMOS)    // a tear: the ash rises off the ground
			{
				l = RSEnv_Layer.Make(RSEnv_Layer.L_RISE, "RSEAB1", "RSEAC1", "", 0.6);
				l.minD = 100;
				l.rate0 = 9; l.rate1 = 12; l.speed0 = 2.5; l.speed1 = 4; l.tearOnly = true; l.roll = true; l.life = 50;
				p.layers.Push(l);
			}
			break;

		case P_MARS:
			p.title = "Mars";
			p.bedLo = "rsenv/amb/windmed"; p.bedHi = "rsenv/amb/wind"; p.bedIsWind = true;
			p.bedVol0 = 0.15; p.bedVol1 = 0.9;
			p.strike = K_LIGHTNING; p.strikeFrom = 0.75;   // dry lightning in the dust
			p.shade = Color(235, 215, 255);
			p.flash = Color(255, 200, 160);
			p.whirl = 1; p.whirlFrom = 0.3;
			p.haze = Color(150, 70, 30); p.hazeMax = 0.20;
			p.wind0 = 2.5; p.wind1 = 13;
			p.skyCalm = "RSKMD01"; p.skyStorm = "RSKMS01";
			// near wisps, and far sheets of dust
			l = RSEnv_Layer.Make(RSEnv_Layer.L_GUST, "RSEWR1", "", "RSEWF1", 0.8, 1.7);
			l.minD = 150;
			l.rate0 = 0.5; l.rate1 = 7; l.hMin = 6; l.hMax = 120; l.life = 28; l.farLife = 36; l.radius = 1000; l.lod = 380; l.grow = true;
			p.layers.Push(l);
			// the CO2 frost between storms: PMD's flakes gone pale blue, shrinking as they sublimate
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSESN1", "RSESN2", "RSESN3", 0.9, 1.4);
			l.rate0 = 2.2; l.rate1 = 0; l.sMax = 0.3; l.speed0 = 2.5; l.speed1 = 2.5; l.drift = 0.8;
			l.col = Color(205, 225, 255); l.sublimate = true;
			p.layers.Push(l);
			// a frost day: the CO2 snow comes down properly, more with the front
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSESN1", "RSESN2", "RSESN3", 0.9, 1.4);
			l.rate0 = 2; l.rate1 = 8; l.speed0 = 2.5; l.speed1 = 4.5; l.drift = 1.5;
			l.col = Color(215, 230, 255); l.sublimate = true; l.kinds = 1 << RSEnv_Day.D_SNOW;
			p.layers.Push(l);
			break;

		case P_EARTH:
			p.title = "Earth";
			p.bedLo = "rsenv/weather/rain"; p.bedHi = "rsenv/weather/rain";
			p.bedVol0 = 0.15; p.bedVol1 = 0.75;
			p.strike = K_LIGHTNING; p.strikeFrom = 0.55;
			p.haze = Color(30, 40, 60); p.hazeMax = 0.12;
			p.skyStorm = "RSKES01";
			// rain: PMD's streaks, slanting as drawn, splashing; it takes the room's Glow In The Dark colour
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSERN1", "RSERN2", "RSERN3", 1.1, 2.2);
			l.rate0 = 1; l.rate1 = 18; l.speed0 = 32; l.speed1 = 38; l.slant = 0.2; l.splash = true; l.hands = true; l.tintable = true;
			l.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD;
			l.kinds = ~(1 << RSEnv_Day.D_SNOW);
			p.layers.Push(l);
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSEHL1", "RSEHL2", "RSEHL1", 1.0, 2.0);
			l.rate0 = 0; l.rate1 = 5; l.sMin = 0.8; l.speed0 = 30; l.speed1 = 30; l.shatter = true; l.hands = true;
			l.kinds = ~(1 << RSEnv_Day.D_SNOW);
			p.layers.Push(l);
			// snow: PMD's blizzard flakes, wandering down, a blizzard's one wind at the top of the front
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSESN1", "RSESN2", "RSESN3", 0.9, 1.4);
			l.rate0 = 1.5; l.rate1 = 10; l.speed0 = 2.5; l.speed1 = 7; l.drift = 2.2; l.minD = 40;
			l.kinds = 1 << RSEnv_Day.D_SNOW;
			p.layers.Push(l);
			break;

		case P_HELL:
			p.title = "Hell";
			p.bedLo = "rsenv/amb/hell"; p.bedHi = "rsenv/amb/hell"; p.bedIsWind = true;
			p.bedVol0 = 0.15; p.bedVol1 = 0.7;
			p.strike = K_HELLFIRE; p.strike2 = K_LIGHTNING; p.strikeFrom = 0.35;
			p.shade = Color(255, 60, 40);
			p.flash = Color(255, 40, 20);
			p.whirl = 2; p.whirlFrom = 0.45;
			p.haze = Color(120, 10, 0); p.hazeMax = 0.16;
			p.skyRace = true;
			p.skyStorm = "RSKHM01";
			// ash flakes tumbling, burning flakes among them
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSEAC1", "RSEAC2", "RSEAC1", 0.6, 1.0);
			l.minD = 96;
			l.rate0 = 1.0; l.rate1 = 3.5; l.speed0 = 2.5; l.speed1 = 5; l.drift = 1.8; l.roll = true;
			p.layers.Push(l);
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSEAB1", "", "RSEAB1", 0.6, 1.0);
			l.minD = 96;
			l.rate0 = 0.25; l.rate1 = 1.2; l.speed0 = 2.5; l.speed1 = 5; l.drift = 1.8; l.roll = true;
			p.layers.Push(l);
			// embers rising off the ground
			l = RSEnv_Layer.Make(RSEnv_Layer.L_RISE, "RSEKE1", "", "", 0.5);
			l.minD = 96;
			l.rate0 = 0.5; l.rate1 = 3.0; l.speed0 = 1.6; l.speed1 = 3.5; l.style = STYLE_Add; l.life = 60; l.radius = 640;
			p.layers.Push(l);
			// blood rain at the peak
			l = RSEnv_Layer.Make(RSEnv_Layer.L_FALL, "RSERN1", "RSERN2", "RSERN3", 1.1, 2.2);
			l.rate0 = 0; l.rate1 = 10; l.sMin = 0.75; l.speed0 = 34; l.speed1 = 38; l.slant = 0.2; l.splash = true; l.hands = true;
			l.col = Color(255, 70, 60); l.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD;
			p.layers.Push(l);
			break;

		default:
			return null;
		}
		return p;
	}
}

// The sound loops' source (the weather's bed, a dust devil's howl): no script tick, a -1 frame.
class RSEnv_SoundSource : Actor
{
	Default
	{
		Radius 0; Height 0;
		+NOBLOCKMAP +NOSECTOR +NOINTERACTION +DONTBLAST +NOTONAUTOMAP
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// A lightning bolt striking the ground: additive, fullbright, drawn from its foot up and scaled to the sky above it. Two
// drawings (the strike: white core, Doom-blue rim; the afterglow: deep blue), then gone; a place may shade it (Mars' dry
// lightning, Hell's crimson). In slow motion it holds as long as the world says. Not saved.
class RSEnv_Bolt : Actor
{
	int which;
	double t, rate;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +BRIGHT +NOTONAUTOMAP +DONTSPLASH
		RenderStyle "Add";
		Alpha 1.0;
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Cache:
		RSEB ABCDEF 0;
		Stop;
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		int was = int(t);
		t += rate > 0 ? rate : 1.0;
		int n = int(t);
		if (n == was) return;
		// 1 tic up (STYLE rule 7: flash first), the strike held 3 tics, a flicker, the afterglow 5, gone
		if (n == 1) { sprite = GetSpriteIndex('RSEB'); frame = which * 2; }
		else if (n == 4) bInvisible = true;
		else if (n == 5) bInvisible = false;
		else if (n == 6) frame = which * 2 + 1;
		else if (n >= 11) Destroy();
	}
}

// Hellfire's summoning circle (RPG Maker VX Ace's, pixelized onto Doom's fire): flat on the ground, burning in, turning,
// then gone with the strike. One actor a strike, so a flat sprite costs nothing to speak of.
class RSEnv_Sigil : Actor
{
	int life, t;
	double full;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +BRIGHT +NOTONAUTOMAP +DONTSPLASH +FLATSPRITE
		RenderStyle "Add";
		Alpha 1.0;
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		RSEG A -1;
		Stop;
	Cache:
		RSEG ABC 0;
		Stop;
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		t++;
		angle += 2.5;
		double k = t < 8 ? t / 8.0 : (t > life - 4 ? max(0.0, (life - t) / 4.0) : 1.0);
		Scale = (full * (0.6 + 0.4 * k), full * (0.6 + 0.4 * k));
		alpha = k * ((t & 4) ? 1.0 : 0.85);   // a burning pulse
		if (t >= life) Destroy();
	}
}

class RSEnv_WeatherHandler : StaticEventHandler
{
	const FRONT_SHARE = 0.75;   // share of particles put in the cone ahead of the head
	const CONE        = 60.0;   // half-angle of that cone, degrees
	const MIN_DIST    = 48.0;   // 1.4 m: nothing at arm's length
	const SPLASH_DIST = 384.0;
	const MAX_SPLASH  = 96;
	const VIEW_SLOPE  = 1.1;    // about 48 degrees up: the top of the headset's view
	const MAX_RISE    = 384.0;
	const BOLT_ART_H  = 160.0;  // the bolt sprites' height in pixels
	const MAX_DEVILS  = 2;
	// the meteor art (gen_meteor_art.py's printout): where the head and the trail's foot sit in their 64-px squares, and
	// the streak's lean (the head lower left, the tail upper right: it falls down and to the view's left)
	const HEAD_X = -0.125;      // head, from the square's centre, in squares (x right, y down)
	const HEAD_Y = 0.156;
	const FOOT_X = -0.062;
	const FOOT_Y = 0.156;
	const BURST_Y = 0.25;       // the ground burst's ground line below its centre
	const LEAN_X = 0.53;        // the fall's direction: cos and sin of 58 degrees
	const LEAN_Z = 0.85;

	RSEnv_Profile def;
	int curProf, curInten, autoProf;
	Array<int> secKind;          // 0 roof, 1 open sky, 2 open sky needing the slow floor test
	Array<double> skyBox;        // x0 y0 x1 y1 per sky sector
	int refresh;
	bool skyNear, camOut;
	double outBlend;             // 0 under a roof .. 1 outside, eased (the haze, the bed)
	// landings (splash, shatter)
	Array<double> spX, spY, spZ;
	Array<int> spT;
	Array<Color> spC;
	// the front
	int phase, phaseT;
	double storm, sEff, tension, meterF, windA, slow, gs;
	bool boss, relaxWas;
	int calmT;
	// sound
	RSEnv_SoundSource snd;
	Sound bedNow;
	int flashT, thunderIn, strikeIn, strikeN;
	double thunderVol, thunderPitch, hazeAmt;
	Color flashCol;
	// pending impacts (a meteor arriving, hellfire falling): kind 1 meteor, 2 hellfire fireball, 3 hellfire impact, 4 burn
	Array<double> imX, imY, imZ, imW;
	Array<int> imT, imK, imEnd;
	// dust devils and fire whirls
	Array<double> dvX, dvY, dvVX, dvVY;
	Array<int> dvLife, dvAge;
	Array<RSEnv_SoundSource> dvSnd;
	int devilIn;
	// the sky
	TextureID skyOrig1, skyOrig2, skyNow;
	bool skySaved;
	int tearT, tearIn;
	// THE OUTSIDE, for the series (RSEnv_Service: "sky.light", "sky.color", "sun.*", "spill.strength", "sky.key", "flash"):
	// how bright the open sky's rooms are, its colour, and the sun (or the moon) as a direction, a colour and a strength.
	// RSQ Glow In The Dark's DarkDoomZ darkens the open rooms by sky.light (it stays the only writer of light levels);
	// RSQ Texture Lights paints the sun through windows and the sky's spill onto the floors inside.
	bool oOn;
	double oLight, oSunYaw, oSunPitch, oSunStr, oSpill, sunBase;
	int oSkyCol, oSunCol, oKey;
	// the day (day.zs)
	int dayKind, dayTime, dayAnnounce;
	int cycleSeen;    // Cycle: the last map's time of day + 1 (0 none yet; this handler lives the whole session)
	double dayP, tR, tG, tB, snowAmt;
	bool dayLit;
	transient Service gitd, smSvc, mbSvc;
	transient bool svcAsked;

	// ---------------------------------------------------------------------------------------------------------- lifecycle

	override void WorldLoaded(WorldEvent e)
	{
		scTag = 0;
		BuildCaches();
		spX.Clear(); spY.Clear(); spZ.Clear(); spT.Clear(); spC.Clear();
		imX.Clear(); imY.Clear(); imZ.Clear(); imW.Clear(); imT.Clear(); imK.Clear(); imEnd.Clear();
		dvX.Clear(); dvY.Clear(); dvVX.Clear(); dvVY.Clear(); dvLife.Clear(); dvAge.Clear(); dvSnd.Clear();
		curProf = -1;                                   // read the cvars on the first tic
		flashT = thunderIn = calmT = tearT = 0;
		plSky = ""; plAt = 65;      // (the next sky loaded early: a new map starts with none)
		strikeIn = 35 * 6; devilIn = 35 * 4; tearIn = 35 * 12;
		phase = 0; phaseT = 35 * 20; storm = 0.1; sEff = 0.1; slow = 1.0;
		windA = cfrandom[RSEnv](0.0, 360.0);
		outBlend = 0;
		bedNow = "";
		// a saved game brings back the old sources (and their loops): only ours may play
		let it = ThinkerIterator.Create("RSEnv_SoundSource");
		Actor old;
		while (old = Actor(it.Next())) old.Destroy();
		snd = RSEnv_SoundSource(Actor.Spawn("RSEnv_SoundSource", (0, 0, 0)));
		// the map's own sky; a game saved while a weather sky was up gets the map's back
		skyOrig1 = TexMan.CheckForTexture(level.info.SkyPic1, TexMan.Type_Any);
		skyOrig2 = TexMan.CheckForTexture(level.info.SkyPic2, TexMan.Type_Any);
		if (!skyOrig1.IsValid()) skyOrig1 = level.skytexture1;
		if (!skyOrig2.IsValid()) skyOrig2 = level.skytexture2;
		String cur = TexMan.GetName(level.skytexture1);
		if (cur.Left(3) ~== "RSK" && level.skytexture1 != skyOrig1) level.ChangeSky(skyOrig1, skyOrig2);
		skyNow = level.skytexture1;
		skySaved = true;
		if (level.skyspeed1 != level.info.skyspeed1) level.skyspeed1 = level.info.skyspeed1;
		autoProf = AutoProfile();
		svcAsked = false;
		RollDay(false);
		sunBase = cfrandom[RSEnv](0.0, 360.0);
		oOn = false; oLight = 1; oKey = 0;
		tR = tG = tB = 255; snowAmt = 0; dayLit = false;
		let k = RSEnv_DayKeeper.Get();
		if (k && k.have && e.IsSaveGame) { tR = k.tintR; tG = k.tintG; tB = k.tintB; snowAmt = k.snow; dayLit = true; }
		if (k && k.dayKept && e.IsSaveGame) { dayKind = k.dayKind; dayP = k.dayP; dayTime = RSEnv_Day.TimeAt(dayP); cycleSeen = dayTime + 1; }
	}

	// the time of day the other mods are told ("day.time"): -1 while the map keeps its own time
	clearscope int TimeShown() const { return rsenv_weather_time > 0 ? dayTime : -1; }

	// a new day: the kind (Kind of Day, or at random, never the same twice running on the button) and the time
	private void RollDay(bool button)
	{
		int was = dayKind;
		if (rsenv_weather_kind > 0) dayKind = clamp(rsenv_weather_kind - 1, 0, RSEnv_Day.D_COUNT - 1);
		else
		{
			for (int t = 0; t < 4; t++)
			{
				double r = cfrandom[RSEnv](0.0, 1.0);   // nice days come most often; dread is rare
				dayKind = r < 0.30 ? RSEnv_Day.D_NICE : (r < 0.50 ? RSEnv_Day.D_OVERCAST : (r < 0.65 ? RSEnv_Day.D_SNOW : (r < 0.90 ? RSEnv_Day.D_STORM : RSEnv_Day.D_DREAD)));
				if (!button || dayKind != was) break;
			}
		}
		if (rsenv_weather_time == 0) dayP = RSEnv_Day.TimeCentre(RSEnv_Day.T_DAY);
		else
		{
			double r = cfrandom[RSEnv](0.0, 1.0);
			int t = r < 0.12 ? RSEnv_Day.T_DAWN : (r < 0.55 ? RSEnv_Day.T_DAY : (r < 0.75 ? RSEnv_Day.T_DUSK : RSEnv_Day.T_NIGHT));
			if (rsenv_weather_time == 3) t = r < 0.35 ? RSEnv_Day.T_DUSK : RSEnv_Day.T_NIGHT;   // After Dark (the Neon Look)
			if (rsenv_weather_time == 4) t = r < 0.2 ? RSEnv_Day.T_DAWN : RSEnv_Day.T_DAY;     // Daytime (the Daylight Look)
			// Cycle (owner 2026-12-17 03:01-03:06): the time holds all map; the next map has the next time (dawn, day,
			// dusk, night, dawn...). The first map of a session starts at random.
			if (rsenv_weather_time == 2 && !button && cycleSeen > 0) t = cycleSeen % 4;
			if (rsenv_weather_time == 2) cycleSeen = t + 1;
			dayP = RSEnv_Day.TimeCentre(t) + cfrandom[RSEnv](-0.02, 0.02);
		}
		dayTime = RSEnv_Day.TimeAt(dayP);
		phase = (dayKind == RSEnv_Day.D_STORM || dayKind == RSEnv_Day.D_DREAD) ? 1 : 0;
		phaseT = 35 * crandom[RSEnv](15, 30);
		dayAnnounce = button ? 2 : 0;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		SetSky(TexMan.CheckForTexture("", TexMan.Type_Any));
	}

	override void WorldTick()
	{
		if (level.isFrozen()) return;
		Actor cam = players[consoleplayer].camera;     // presentation only: nothing below is read back
		if (!cam) return;
		if (secKind.Size() != level.Sectors.Size()) BuildCaches();
		// THE DAY MOVES (owner 2026-12-19 05:27: "that light source needs to move with our clock, right? for time?"). Day
		// Length: the minutes a whole day and night take; 0: the time stands still for the map, as it always did. The
		// sun crosses in the first two thirds, so its patch on a floor creeps (the lighting repaints it every 6
		// degrees), the sky and the rooms' light change at dawn, day, dusk and night as they do between maps.
		if (rsenv_weather_daylen > 0 && rsenv_weather_time > 0)
		{
			dayP += 1.0 / (rsenv_weather_daylen * 60.0 * 35.0);
			if (dayP >= 1.0) dayP -= 1.0;
			dayTime = RSEnv_Day.TimeAt(dayP);
		}
		if (!svcAsked) FindServices();
		if (smSvc) { int sc = smSvc.GetInt("scale"); slow = (sc > 0 && sc <= 1000) ? max(0.15, sc / 1000.0) : 1.0; }
		gs = clamp(rsenv_weather_size, 0.3, 2.0);
		if ((level.maptime & 7) == 0) Every8(cam);
		PreloadTick(cam);      // the next sky's pictures, one every 4th tic (THE NEXT SKY LOADED EARLY)
		if (flashT > 0) flashT--;
		if (!def) return;
		Front();
		outBlend += ((camOut ? 1.0 : 0.0) - outBlend) * 0.08;
		double hz = def.hazeMax * sEff * outBlend;
		hazeAmt += (hz - hazeAmt) * 0.05;
		if (skyNear)
		{
			for (int i = 0; i < def.layers.Size(); i++)
			{
				let l = def.layers[i];
				if (l.tearOnly && tearT <= 0) continue;
				double r = l.tearOnly ? l.rate1 : l.Rate(sEff, dayKind);
				if (r <= 0) continue;
				int n = int(r * clamp(rsenv_weather_amount, 0.0, 3.0) * slow + cfrandom[RSEnv](0.0, 0.999));
				if (n <= 0) continue;
				switch (l.mode)
				{
				case RSEnv_Layer.L_FALL:   SpawnFall(cam, l, n); break;
				case RSEnv_Layer.L_GUST:   SpawnGust(cam, l, n); break;
				case RSEnv_Layer.L_RISE:   SpawnRise(cam, l, n); break;
				case RSEnv_Layer.L_STREAK: SpawnStreak(cam, l, n); break;
				}
			}
			Hands();
		}
		if (spT.Size() > 0) RunLandings();
		if (imT.Size() > 0) RunImpacts(cam);
		RunDevils(cam);
		Strikes(cam);
		Tear(cam);
		if (thunderIn > 0 && --thunderIn == 0 && snd)
			snd.A_StartSound("rsenv/weather/thunder", CHAN_7, CHANF_OVERLAP, thunderVol * clamp(rsenv_thunder_vol, 0.0, 1.0), ATTN_NONE, thunderPitch);
	}

	override void RenderUnderlay(RenderEvent e)
	{
		if (automapactive || !def) return;
		// THE AIR (owner 2026-12-18 22:32, the weather plan's 4): with RSQ Texture Lights' field on and its Haze slider up,
		// the haze is in the air by distance (its field.glsl RF_Haze reads "haze" and "haze.color" from our service): near
		// things stay clear and far walls sink into the dust. Otherwise the old veil over the whole picture.
		let hzc = RSENV_CvKeep.Find("rstl_haze");
		bool inAir = hzc && hzc.GetFloat() > 0;      // (the setting is there only with the lighting; its old way beside the field went 2026-12-22)
		if (hazeAmt > 0.005 && !inAir) Screen.Dim(def.haze, hazeAmt, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		if (flashT > 0)
		{
			double a = flashT >= 4 ? 0.12 : 0.035 * flashT;    // 1 tic up, 3 down (STYLE.md rule 7)
			Screen.Dim(flashCol, a, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		}
	}

	private void FindServices()
	{
		svcAsked = true;
		let it = ServiceIterator.Find("RSQSM_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQSM_Service') smSvc = s;
		it = ServiceIterator.Find("RSQMB_Service");
		while (s = it.Next()) if (s.GetClassName() == 'RSQMB_Service') mbSvc = s;
		it = ServiceIterator.Find("RSQGD_Service");
		while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') gitd = s;
	}

	// ---------------------------------------------------------------------------------------------------------- the place

	// Auto: the place from the map (the README's table)
	private int AutoProfile()
	{
		String mn = level.MapName.MakeUpper();
		if (mn.Length() == 4 && mn.Left(1) == "E" && mn.Mid(2, 1) == "M")
		{
			int ep = mn.ByteAt(1) - 48;
			if (ep == 1) return RSEnv_Profile.P_PHOBOS;
			if (ep == 2) return RSEnv_Profile.P_DEIMOS;
			if (ep == 3) return RSEnv_Profile.P_HELL;
			if (ep == 4) return RSEnv_Profile.P_EARTH;
		}
		String sky = TexMan.GetName(level.skytexture1).MakeUpper();
		if (sky == "SKY3") return RSEnv_Profile.P_HELL;
		if (sky == "SKY1" || sky == "SKY2") return RSEnv_Profile.P_EARTH;
		if (sky.IndexOf("MARS") >= 0) return RSEnv_Profile.P_MARS;
		if (sky.IndexOf("DEIM") >= 0) return RSEnv_Profile.P_DEIMOS;
		if (sky.IndexOf("PHOB") >= 0 || sky.IndexOf("MOON") >= 0 || sky.IndexOf("SPACE") >= 0 || sky.IndexOf("STAR") >= 0)
			return RSEnv_Profile.P_PHOBOS;
		if (sky.IndexOf("HELL") >= 0 || sky.IndexOf("FIRE") >= 0 || sky.IndexOf("BLOOD") >= 0 || sky.IndexOf("LAVA") >= 0 || sky.IndexOf("RSKY") >= 0)
			return RSEnv_Profile.P_HELL;
		if (sky.IndexOf("RAIN") >= 0 || sky.IndexOf("STORM") >= 0 || sky.IndexOf("CITY") >= 0 || sky.IndexOf("CLOUD") >= 0 || sky.IndexOf("EARTH") >= 0)
			return RSEnv_Profile.P_EARTH;
		// the floors: much lava or blood under open sky is Hell; anything else is the UAC's Mars
		int open = 0, hot = 0;
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			if (secKind[i] == 0) continue;
			open++;
			String f = TexMan.GetName(level.Sectors[i].GetTexture(Sector.floor)).MakeUpper();
			if (f.IndexOf("LAVA") >= 0 || f.IndexOf("BLOOD") >= 0 || f.IndexOf("FIRE") >= 0 || f.IndexOf("RROCK") >= 0) hot++;
		}
		if (open > 0 && hot * 5 > open) return RSEnv_Profile.P_HELL;
		return RSEnv_Profile.P_MARS;
	}

	private void Every8(Actor cam)
	{
		if (scTag && rsenv_weather == RSEnv_Profile.P_OFF) Scene("", 0, 0);
		int want = scTag ? scPlace : rsenv_weather == RSEnv_Profile.P_AUTO ? autoProf : rsenv_weather;
		if (want != curProf || rsenv_weather_intensity != curInten)
		{
			curProf = want;
			curInten = rsenv_weather_intensity;
			def = RSEnv_Profile.Make(curProf);
			strikeIn = 35 * 5;
			if (rsenv_debug) Console.Printf("RSQ Environment: weather %s%s", def ? def.title : "off", rsenv_weather == RSEnv_Profile.P_AUTO ? " (Auto)" : "");
			if (!def) { if (snd) snd.A_StopSound(CHAN_5); bedNow = ""; SetSky(skyOrig1); ClearDevils(); LightOff(); }
		}
		int n = secKind.Size();
		for (int j = 0; j < 64 && n > 0; j++)           // a sky that ACS changes is picked up within n/64 x 8 tics
		{
			refresh = (refresh + 1) % n;
			int kindNow = KindOf(level.Sectors[refresh]);
			if (kindNow != secKind[refresh])
			{
				secKind[refresh] = kindNow;
				let dk = RSEnv_DayKeeper.Get();
				if (dk) dk.openFor = -1;     // the day's light keeps a list of the open sectors (day.zs OpenList): made again
			}
		}
		camOut = n > 0 && secKind[cam.CurSector.Index()] != 0;
		if (!def) return;
		skyNear = SkyWithin(cam.pos.xy, 1700);
		windA += cfrandom[RSEnv](-1.5, 1.5);            // the wind veers

		// FOLLOWS THE FIGHT (RSQ Miniboss): the director's heat, the Boss meter, a Bossfight; the storm breaks when a hot
		// fight ends
		tension = 0; meterF = 0; boss = false;
		if (mbSvc && rsenv_weather_fight)
		{
			tension = clamp(mbSvc.GetInt("director") / 1000.0, 0.0, 1.0);
			int m = mbSvc.GetInt("meter");
			meterF = m > 0 ? clamp(m / 1000.0, 0.0, 1.0) : 0.0;
			boss = mbSvc.GetInt("bossfight") == 1;
			bool relax = mbSvc.GetInt("director.relax") == 1;
			if (relax && !relaxWas && !boss)
			{
				calmT = 35 * 4;
				phase = 3; phaseT = 35 * 8;            // the front clears after it
				if (rsenv_debug) Console.Printf("RSQ Environment: the fight is over, the storm breaks");
			}
			relaxWas = relax;
		}

		// the bed: its loop, louder with the storm, quieter under a roof
		Sound want2 = sEff > 0.6 ? def.bedHi : def.bedLo;
		if (snd && want2 != bedNow)
		{
			bedNow = want2;
			snd.A_StartSound(bedNow, CHAN_5, CHANF_LOOPING, 0.01, ATTN_NONE);
		}
		if (snd && bedNow)
		{
			double v = (def.bedVol0 + (def.bedVol1 - def.bedVol0) * sEff) * (camOut ? 1.0 : 0.35);
			if (calmT > 0) v *= 0.3;
			if (scTag) v *= 1.6 * SceneNear(cam.pos.xy);
			v *= clamp(def.bedIsWind ? rsenv_wind_vol : rsenv_rain_vol, 0.0, 1.0);
			snd.A_SoundVolume(CHAN_5, max(0.01, v));
			snd.A_SoundPitch(CHAN_5, slow < 0.99 ? 0.6 + 0.4 * slow : 1.0);
		}

		// the sky: the place's storm sky at the peak, its calm sky with Always; a Bossfight in Unbelievable is Hell's meteor
		// storm; Deimos' tear is Hell's for a moment (Tear)
		if (tearT <= 0)
		{
			// the day's own sky with a Time of Day (or Weather Skies: Always); the place's storm sky over it at a peak
			// (held down to 0.6); Hell's meteor storm for a Bossfight in Unbelievable
			int kd = RSEnv_Day.Allowed(def.id, dayKind);
			String sk = "";
			if (rsenv_weather_skies > 0 && (rsenv_weather_time > 0 || rsenv_weather_skies > 1)) sk = RSEnv_Day.Sky(def.id, kd, dayTime);
			String now = TexMan.GetName(skyNow);
			bool stormUp = def.skyStorm.Length() && (now ~== def.skyStorm) && sk != def.skyStorm;
			if (rsenv_weather_skies > 0 && def.skyStorm.Length() && (sEff >= 0.72 || (stormUp && sEff >= 0.6))) sk = def.skyStorm;
			if (boss && curInten >= 2 && rsenv_weather_skies > 0) sk = "RSKHM01";
			SetSky(sk.Length() ? TexMan.CheckForTexture(sk, TexMan.Type_Any) : skyOrig1);
			// the sky that is likely next, for PreloadTick: the place's storm sky while a storm is on its way up (it goes up
			// at 0.72), else the next hour's sky in the last 3 hundredths of a day before the hour turns
			String nx = "";
			if (rsenv_weather_skies > 0)
			{
				if (def.skyStorm.Length() && sEff >= 0.45 && sEff < 0.72 && !(now ~== def.skyStorm)) nx = def.skyStorm;
				else if (rsenv_weather_daylen > 0 && rsenv_weather_time > 0)
				{
					int tn = RSEnv_Day.TimeAt(dayP + 0.03);
					if (tn != dayTime) nx = RSEnv_Day.Sky(def.id, kd, tn);
				}
			}
			PreloadWant(nx);
		}
		DayLight();
		Outside();
		if (def.skyRace) level.skyspeed1 = level.info.skyspeed1 + 1.2 * sEff;
	}

	// THE OUTSIDE (see the fields): worked out every 8 tics from the place, the day, the time and the storm
	private void Outside()
	{
		bool was = oOn;
		oOn = def != null && (rsenv_weather_time > 0 || dayKind != RSEnv_Day.D_NICE);
		if (!oOn) { oLight = 1; oSunStr = 0; oSpill = 0; if (was) { oKey++; SkyLevels(); } return; }
		int kd = RSEnv_Day.Allowed(def.id, dayKind);
		int t = rsenv_weather_time > 0 ? dayTime : RSEnv_Day.T_DAY;
		static const double lt[] = { 0.78, 1.0, 0.74, 0.48 };
		double L = lt[t];
		double mlum = L, mlow = 0;
		Color mcol = RSEnv_Day.Light(def.id, t);
		bool moves = DayMoves();
		if (moves) { mcol = DayCol(dayP, mlum, mlow); L = mlum; }
		if (def.id == RSEnv_Profile.P_PHOBOS || def.id == RSEnv_Profile.P_DEIMOS) L = t == RSEnv_Day.T_NIGHT ? 0.6 : 1.0;   // no air: hard day, Mars-shine at night
		if (def.id == RSEnv_Profile.P_HELL) L = 0.9 + 0.1 * (t == RSEnv_Day.T_DAY ? 1 : 0);
		if (kd == RSEnv_Day.D_OVERCAST) L *= 0.86;
		if (kd == RSEnv_Day.D_STORM || kd == RSEnv_Day.D_DREAD) L *= 1.0 - 0.3 * sEff;
		if (kd == RSEnv_Day.D_DREAD) L *= 0.8;
		if (calmT > 0) L = max(L, moves ? mlum : lt[t]);
		oLight = int(clamp(L, 0.3, 1.0) * 32) / 32.0;    // steps of 1/32: the rooms are rewritten only when it moves
		oSkyCol = (int(clamp(tR, 0, 255)) << 16) | (int(clamp(tG, 0, 255)) << 8) | int(clamp(tB, 0, 255));
		// the sun: up on one side of the map's compass at dawn, highest at noon, down on the other at dusk; the moon at
		// night, high and pale
		double p = dayP - floor(dayP);
		double sunStr, yaw, pitch;
		Color sc;
		if (t != RSEnv_Day.T_NIGHT)
		{
			double k = clamp(p / 0.65, 0.0, 1.0);
			yaw = sunBase + k * 170 - 85;
			pitch = 6 + 62 * sin(180.0 * k);
			sunStr = t == RSEnv_Day.T_DAY ? 1.0 : 0.75;
			sc = RSEnv_Day.Light(def.id, t);
			// the day moving: the sun takes the day's own running color and weakens as it nears the horizon, so it
			// hands over to the moon without a jump
			if (moves) { sc = mcol; sunStr = (1.0 - 0.25 * mlow) * clamp((pitch - 6.0) / 12.0, 0.2, 1.0); }
		}
		else
		{
			yaw = sunBase + 180; pitch = 48; sunStr = 0.3;
			sc = def.id == RSEnv_Profile.P_MARS ? Color(255, 150, 140, 190) : Color(255, 150, 170, 230);
		}
		static const double ks[] = { 1.0, 0.0, 0.2, 0.6, 0.45 };
		sunStr *= ks[kd];
		if (kd == RSEnv_Day.D_STORM || kd == RSEnv_Day.D_DREAD) sunStr *= 1.0 - sEff;
		if (kd == RSEnv_Day.D_DREAD) sc = Color(255, 255, 90, 60);
		if (def.id == RSEnv_Profile.P_HELL) { sc = Color(255, 255, 110, 60); yaw = sunBase; pitch = 30; }
		oSunYaw = yaw; oSunPitch = pitch;
		oSunStr = int(clamp(sunStr, 0.0, 1.0) * 8) / 8.0;
		oSunCol = (sc.r << 16) | (sc.g << 8) | sc.b;
		oSpill = int(clamp(0.6 * L * (kd == RSEnv_Day.D_OVERCAST ? 1.15 : 1.0), 0.0, 1.0) * 8) / 8.0;
		// the key the painted window light repaints on: the time, the kind, the sun's place in 10-degree steps, the
		// strengths in eighths, the sky's colour in coarse steps
		int yk = int((yaw - floor(yaw / 360.0) * 360.0) / 6);      // (6 degrees: with the day moving, 10 made the patch jump)
		oKey = t | (kd << 2) | ((yk & 63) << 5) | ((int(pitch / 10) & 7) << 11) | (int(oSunStr * 8) << 14) | (int(oSpill * 8) << 18)
			| (((oSkyCol >> 21) & 7) << 22) | (((oSkyCol >> 13) & 7) << 25) | (((oSkyCol >> 5) & 7) << 28);
		SkyLevels();
	}

	// Without RSQ Glow In The Dark loaded, the open rooms' light LEVEL is ours to darken (its DarkDoomZ does it otherwise:
	// one writer per room).
	private void SkyLevels()
	{
		if (gitd || scTag) return;
		let k = RSEnv_DayKeeper.Get();
		if (k) k.Levels(secKind, oOn ? oLight : 1.0);
	}

	// a weather sky up (or the map's own back): only when it changes
	// THE NEXT SKY LOADED EARLY (owner's pick 2026-12-23, written without a run; work order item 17, codereads/
	// Environment.md step 2: "the next sky ahead, one picture every few tics"). A sky is 64 pictures, and the engine loads
	// each the first time it is drawn: one small stop every 6 tics for 11 seconds after a sky changes. The sky that is
	// likely next (Every8 says which) has its pictures drawn once each ahead of time, one every 4th tic, as a speck in
	// front of the eye too small and too faint to see (a twentieth of a unit, 2% there, for 2 tics): the engine loads the
	// picture for the speck, so the sky's own change finds them loaded. Presentation only; a speck behind a wall is not
	// drawn and that picture loads when the sky shows it, as before. Only this mod's own skies (RSK..01 to ..64).
	transient String plSky;       // the sky being loaded ahead ("": none)
	transient int plAt;           // its next picture, 1 to 64; 65: all drawn once
	private void PreloadWant(String sk)
	{
		if (sk == plSky) return;
		if (sk.Length() != 7 || !(sk.Left(3) ~== "RSK") || !(sk.Mid(5, 2) == "01")) { plSky = ""; plAt = 65; return; }
		plSky = sk;
		plAt = (sk ~== TexMan.GetName(skyNow)) ? 65 : 1;      // up already: nothing to load
	}
	private void PreloadTick(Actor cam)
	{
		if (plAt > 64 || plSky.Length() == 0 || (level.maptime & 3) != 2 || !cam) return;
		TextureID t = TexMan.CheckForTexture(String.Format("%s%02d", plSky.Left(5), plAt), TexMan.Type_Any);
		plAt++;
		if (!t.IsValid()) return;
		FSpawnParticleParams pp;
		pp.texture = t;
		pp.color1 = 0xFFFFFF;
		pp.style = STYLE_Translucent;
		pp.flags = 0;
		pp.lifetime = 2;
		pp.size = 0.05;
		pp.sizestep = 0;
		pp.startalpha = 0.02;
		pp.fadestep = 0;
		pp.startroll = 0;
		pp.rollvel = 0;
		pp.rollacc = 0;
		Vector3 fw = (cos(cam.angle) * cos(cam.pitch), sin(cam.angle) * cos(cam.pitch), -sin(cam.pitch));
		double eye = cam.player ? cam.player.viewz - cam.pos.z : cam.height * 0.5;
		pp.pos = cam.pos + (0, 0, eye) + fw * 48;
		pp.vel = (0, 0, 0);
		pp.accel = (0, 0, 0);
		level.SpawnParticle(pp);
	}

	private void SetSky(TextureID t)
	{
		if (!skySaved) return;
		if (!t.IsValid()) t = skyOrig1;
		if (t == skyNow) return;
		skyNow = t;
		if (t == skyOrig1) level.ChangeSky(skyOrig1, skyOrig2);
		else level.ChangeSky(t, t);
	}

	// LONG COLORED DAWNS AND DUSKS (the weather plan's 3; owner's worklist 2026-12-19 07:33, "Weather: the leftovers").
	// With the day moving (Day Length) the light's color and strength no longer step from one time of day to the next:
	// they run along the day. Each time stands whole only for a while (day from .16 to .45, night from .72 to .94) and
	// the turns between are long: dusk comes on over the last quarter of the afternoon, and its afterglow lasts as long
	// again. Halfway through a turn the color is at its deepest (a low sun's light is most colored then): on Earth gold
	// going down and rose toward night; the other places deepen their own colors. `lum`: how bright the open rooms are.
	// `low`: 0 to 1, how deep in a turn the day is. With the day standing still the four times are as they were.
	bool DayMoves() const { return rsenv_weather_daylen > 0 && rsenv_weather_time > 0; }
	Color DayCol(double p, out double lum, out double low)
	{
		static const double sp[] = { 0.04, 0.16, 0.45, 0.60, 0.72, 0.94, 1.04 };
		static const int st[] = { 0, 1, 1, 2, 3, 3, 0 };
		static const double lt[] = { 0.78, 1.0, 0.74, 0.48 };
		p -= floor(p);
		if (p < sp[0]) p += 1.0;
		int i = 0;
		while (i < 5 && p >= sp[i + 1]) i++;
		double f = clamp((p - sp[i]) / (sp[i + 1] - sp[i]), 0.0, 1.0);
		f = f * f * (3.0 - 2.0 * f);
		int ta = st[i], tb = st[i + 1];
		Color a = RSEnv_Day.Light(def.id, ta), b = RSEnv_Day.Light(def.id, tb);
		lum = lt[ta] + (lt[tb] - lt[ta]) * f;
		double r = a.r + (b.r - a.r) * f, g = a.g + (b.g - a.g) * f, bl = a.b + (b.b - a.b) * f;
		low = ta != tb ? sin(180.0 * f) : 0.0;
		if (low > 0)
		{
			double m = (r + g + bl) / 3.0, sat = 1.0 + 0.9 * low;
			r = m + (r - m) * sat; g = m + (g - m) * sat; bl = m + (bl - m) * sat;
			if (def.id == RSEnv_Profile.P_EARTH)
			{
				bool night = ta == RSEnv_Day.T_NIGHT || tb == RSEnv_Day.T_NIGHT;
				if (night) { r += 22 * low; g -= 24 * low; bl += 14 * low; }     // rose and violet: the afterglow, first light
				else { r += 8 * low; g -= 4 * low; bl -= 34 * low; }             // gold: the hour before sunset, after sunrise
			}
		}
		return Color(255, int(clamp(r, 0, 255)), int(clamp(g, 0, 255)), int(clamp(bl, 0, 255)));
	}

	// THE DAY'S LIGHT: every open-sky room's light colour (the time and the kind), snow settling on open floors (day.zs).
	// Held still while anyone is DOWN in RSQ SlowMo (its grey world writes the same colour).
	private void DayLight()
	{
		if (scTag) return;
		if (dayAnnounce > 0 && --dayAnnounce == 0)
			Console.Printf("\cdWeather:\c- %s, %s, %s", def.title, RSEnv_Day.KindName(def.id, RSEnv_Day.Allowed(def.id, dayKind)), RSEnv_Day.TimeName(dayTime));
		if (!rsenv_weather_light) { LightOff(); return; }
		if (smSvc && smSvc.GetInt("down.any") == 1) return;
		int kd = RSEnv_Day.Allowed(def.id, dayKind);
		// the time's colour, blended into the next one as the day turns
		Color a = rsenv_weather_time > 0 ? RSEnv_Day.Light(def.id, dayTime) : Color(255, 255, 255);
		double dlum, dlow;
		if (DayMoves()) a = DayCol(dayP, dlum, dlow);      // (long colored dawns and dusks)
		double r = a.r, g = a.g, b = a.b;
		if (kd == RSEnv_Day.D_OVERCAST || kd == RSEnv_Day.D_SNOW) { r = r * 0.65 + 200 * 0.35 * r / 255; g = g * 0.65 + 205 * 0.35 * g / 255; b = b * 0.65 + 220 * 0.35 * b / 255; }
		double dark = 1.0 - 0.28 * sEff * (kd == RSEnv_Day.D_NICE ? 0.0 : 1.0);
		if (kd == RSEnv_Day.D_DREAD) { g *= 0.62; b *= 0.58; dark *= 0.85; }
		if (def.id == RSEnv_Profile.P_MARS && kd >= RSEnv_Day.D_STORM) { g *= 0.86; b *= 0.70; }   // the dust's own light
		if (calmT > 0) dark = 1.0;
		r *= dark; g *= dark; b *= dark;
		tR += (r - tR) * 0.12; tG += (g - tG) * 0.12; tB += (b - tB) * 0.12;   // every 8 tics: about 2 s to turn
		// snow settles on a snow day (Earth, Mars' frost), and Mars' night frost a little; otherwise it melts
		double want = 0;
		if (kd == RSEnv_Day.D_SNOW && (def.id == RSEnv_Profile.P_EARTH || def.id == RSEnv_Profile.P_MARS)) want = 0.35 + 0.65 * sEff;
		else if (def.id == RSEnv_Profile.P_MARS && dayTime == RSEnv_Day.T_NIGHT) want = 0.25;
		if (!rsenv_weather_snow) want = 0;
		snowAmt += clamp(want - snowAmt, -0.004, 0.0025);
		let k = RSEnv_DayKeeper.Get();
		if (!k) return;
		k.dayKind = dayKind; k.dayP = dayP; k.dayKept = true;
		bool white = abs(tR - 255) < 1 && abs(tG - 255) < 1 && abs(tB - 255) < 1 && snowAmt < 0.01;
		if (white && !dayLit) return;
		k.Apply(secKind, Color(255, int(clamp(tR, 0, 255)), int(clamp(tG, 0, 255)), int(clamp(tB, 0, 255))), snowAmt);
		k.tintR = tR; k.tintG = tG; k.tintB = tB; k.snow = snowAmt;
		dayLit = !white;
	}

	private void LightOff()
	{
		if (!dayLit) return;
		let k = RSEnv_DayKeeper.Get();
		if (k) k.Release();
		tR = tG = tB = 255; snowAmt = 0;
		dayLit = false;
	}

	// THE FRONT: calm, building, peak, clearing, each a random length; the fight pulls it up, a Bossfight is the peak
	private void Front()
	{
		static const double tgt[] = { 0.12, 0.55, 1.0, 0.0 };
		static const int lo[] = { 35, 25, 18, 8 };
		static const int hi[] = { 75, 50, 35, 16 };
		if (--phaseT <= 0)
		{
			phase = (phase + 1) % 4;
			phaseT = 35 * crandom[RSEnv](lo[phase], hi[phase]);
			if (rsenv_debug) Console.Printf("RSQ Environment: front %s", phase == 0 ? "calm" : (phase == 1 ? "building" : (phase == 2 ? "PEAK" : "clearing")));
		}
		int kd = def ? RSEnv_Day.Allowed(def.id, dayKind) : dayKind;
		double t2 = RSEnv_Day.Lo(kd) + (RSEnv_Day.Hi(kd) - RSEnv_Day.Lo(kd)) * tgt[phase];
		storm += (t2 - storm) * 0.0045;                 // about 6 s to move most of the way
		double b = storm;
		if (rsenv_weather_fight) b = max(b, max(tension * 0.85, meterF * 0.7));
		if (boss) b = 1.0;
		static const double cap[] = { 0.55, 1.0, 1.0 };
		b = min(b, cap[clamp(curInten, 0, 2)]);
		if (rsenv_weather_hold > 0) b = rsenv_weather_hold;
		if (scTag) b = scStorm;
		if (calmT > 0) { calmT--; b *= 0.08; }
		sEff += (b - sEff) * (b > sEff ? 0.03 : 0.05);
	}

	// netevents: a strike now, the next front, a dust devil, a tear (testing without waiting)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player != consoleplayer) return;
		if (e.Name ~== "RSEnvState")
		{
			Actor cam = players[consoleplayer].camera; if (!cam) return;
			String kn = def ? RSEnv_Day.KindName(def.id, RSEnv_Day.Allowed(def.id, dayKind)) : "-";
			Console.Printf("RSQ Environment: weather %s (cvar %d, auto %s), %s at %s (%.2f)", def ? def.title : "off", rsenv_weather, RSEnv_Profile.Name(autoProf), kn, RSEnv_Day.TimeName(dayTime), dayP);
			Console.Printf("RSQ Environment: front %d (%d tics), storm %.2f, effective %.2f, sky near %d, outside %d, slow %.2f, devils %d", phase, phaseT, storm, sEff, skyNear, camOut, slow, dvX.Size());
			Console.Printf("RSQ Environment: sky %s, light %.0f %.0f %.0f, snow %.2f; here: light level %d (sky.light %.2f), sun %.0f/%.0f strength %.2f, spill %.2f", TexMan.GetName(level.skytexture1), tR, tG, tB, snowAmt, cam.CurSector.lightlevel, oLight, oSunYaw, oSunPitch, oSunStr, oSpill);
			return;
		}
		if (e.Name ~== "RSEnvGoOut") { GoOut(e.Args[0]); return; }
		if (!def) return;
		Actor cam = players[consoleplayer].camera;
		if (!cam) return;
		if (e.Name ~== "RSEnvStrike") Strike(cam, e.Args[0] > 0 ? e.Args[0] : def.strike);
		else if (e.Name ~== "RSEnvPhase") phaseT = 1;
		else if (e.Name ~== "RSEnvDevil") { if (def.whirl > 0) SpawnDevil(cam, true); }
		else if (e.Name ~== "RSEnvTear") { StartTear(cam); if (e.Args[0] > 0) tearT = e.Args[0]; }      // (testing: an argument holds it open that many tics)
		else if (e.Name ~== "RSEnvDayP") { dayP = clamp(e.Args[0], 0, 99) / 100.0; dayTime = RSEnv_Day.TimeAt(dayP); }      // testing: the day's place, hundredths
		else if (e.Name ~== "RSEnvSnow") snowAmt = clamp(e.Args[0], 0, 100) / 100.0;      // testing: the snow that lies, hundredths
		else if (e.Name ~== "RSEnvSun") sunBase = e.Args[0];    // testing: the sun's compass (its noon direction)
		else if (e.Name ~== "RSEnvTime") { dayP = RSEnv_Day.TimeCentre(clamp(e.Args[0], 0, 3)); dayTime = RSEnv_Day.TimeAt(dayP); }
		else if (e.Name ~== "RSEnvRandomDay") { RollDay(true); if (rsenv_weather_time == 0) dayP = RSEnv_Day.TimeCentre(RSEnv_Day.T_DAY); }
	}

	// netevent RSEnvGoOut [n]: testing: stand in the middle of the map's biggest open-sky area (the n-th biggest)
	private void GoOut(int nth)
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		Array<double> area; Array<int> idx;
		int j = 0;
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			if (secKind[i] != 1) continue;
			Sector s = level.Sectors[i];
			double a = (skyBox[j + 2] - skyBox[j]) * (skyBox[j + 3] - skyBox[j + 1]);
			Vector2 c = ((skyBox[j] + skyBox[j + 2]) / 2, (skyBox[j + 1] + skyBox[j + 3]) / 2);
			j += 4;
			if (level.PointInSector(c) != s || s.ceilingplane.ZatPoint(c) - s.floorplane.ZatPoint(c) < 128) continue;
			area.Push(a); idx.Push(i);
		}
		if (idx.Size() == 0) { Console.Printf("RSQ Environment: no open sky to stand in"); return; }
		// the nth biggest
		for (int k = 0; k <= min(nth, idx.Size() - 1); k++)
		{
			int best = k;
			for (int m = k + 1; m < idx.Size(); m++) if (area[m] > area[best]) best = m;
			double ta = area[k]; area[k] = area[best]; area[best] = ta;
			int ti = idx[k]; idx[k] = idx[best]; idx[best] = ti;
		}
		int pick = idx[min(nth, idx.Size() - 1)];
		Sector s = level.Sectors[pick];
		Vector2 c = s.centerspot;
		mo.SetOrigin((c, s.floorplane.ZatPoint(c)), false);
		mo.vel = (0, 0, 0);
		Console.Printf("RSQ Environment: out in sector %d (%.0f %.0f)", pick, c.x, c.y);
	}

	// ---------------------------------------------------------------------------------------------------------- caches

	// A ROOM ASKS FOR WEATHER OUTSIDE ITS OWN WINDOW (owner 2026-12-24 08:37, of RSQ Arcade Systems' lounge: "do not generate weather get it from RSQ Environment"). By RSEnv_Service:
	//   GetInt("scene", "earth" | "hell" | "", sector tag, storm 0..1)  ->  1 it is on, 0 it is not (Weather is Off, or no such place)
	// The sectors of that tag count as open sky and no others; the storm stands at that strength. What falls, rises, strikes and sounds is all ours, as anywhere; the fight, the day's light, the
	// skies, the whirls and hellfire stay out of it. It lasts until it is asked off or the map ends.
	int scTag, scPlace; double scStorm;
	int Scene(String place, int tag, double strength)
	{
		int p = place ~== "earth" ? RSEnv_Profile.P_EARTH : place ~== "hell" ? RSEnv_Profile.P_HELL : 0;
		bool on = p && tag > 0 && rsenv_weather != RSEnv_Profile.P_OFF;
		if (!on && !scTag) return 0;
		scTag = on ? tag : 0; scPlace = p; scStorm = clamp(strength, 0.0, 1.0);
		if (on) { dayKind = RSEnv_Day.D_STORM; sEff = scStorm; }
		BuildCaches();
		let dk = RSEnv_DayKeeper.Get();
		if (dk) dk.openFor = -1;
		return on;
	}
	// how much of the storm's sound comes in, by how far he is from it
	private double SceneNear(Vector2 c)
	{
		double d = 99999;
		for (int i = 0; i < skyBox.Size(); i += 4)
			d = min(d, (max(max(skyBox[i] - c.x, c.x - skyBox[i + 2]), 0.0), max(max(skyBox[i + 1] - c.y, c.y - skyBox[i + 3]), 0.0)).Length());
		return clamp(1.15 - d / 900.0, 0.0, 1.0);
	}

	private int KindOf(Sector s)
	{
		if (scTag) { for (int i = s.CountTags() - 1; i >= 0; i--) if (s.GetTag(i) == scTag) return 1; return 0; }
		if (s.GetTexture(Sector.ceiling) != skyflatnum) return 0;
		if (s.MoreFlags & Sector.SECMF_UNDERWATER) return 0;
		if (s.Get3DFloorCount() > 0 || s.GetHeightSec() != null || !s.PortalBlocksMovement(Sector.ceiling)) return 2;
		return 1;
	}

	private void BuildCaches()                          // once per map: one pass over sectors and their lines
	{
		int n = level.Sectors.Size();
		secKind.Resize(n);
		skyBox.Clear();
		for (int i = 0; i < n; i++)
		{
			Sector s = level.Sectors[i];
			int k = KindOf(s);
			secKind[i] = k;
			if (k == 0) continue;
			double x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
			for (int j = 0; j < s.lines.Size(); j++)
			{
				Vector2 a = s.lines[j].v1.p, b = s.lines[j].v2.p;
				x0 = min(x0, min(a.x, b.x)); x1 = max(x1, max(a.x, b.x));
				y0 = min(y0, min(a.y, b.y)); y1 = max(y1, max(a.y, b.y));
			}
			skyBox.Push(x0); skyBox.Push(y0); skyBox.Push(x1); skyBox.Push(y1);
		}
	}

	private bool SkyWithin(Vector2 c, double r)
	{
		for (int i = 0; i < skyBox.Size(); i += 4)
			if (c.x + r > skyBox[i] && c.x - r < skyBox[i + 2] && c.y + r > skyBox[i + 1] && c.y - r < skyBox[i + 3])
				return true;
		return false;
	}

	private bool Open(Vector2 xy) { return secKind[level.PointInSector(xy).Index()] != 0; }

	private double FloorAt(Sector s, Vector2 xy, int k)
	{
		double cz = s.ceilingplane.ZatPoint(xy);
		return (k == 2) ? s.NextLowestFloorAt(xy.x, xy.y, cz - 1) : s.floorplane.ZatPoint(xy);
	}

	// the colour: the art's own (times the layer's tint), half way to the room's RSQ Glow In The Dark glow where the layer
	// takes it, with the sector's light baked in (fullbright skips per-eye light gathering; never quite black)
	// A STYLE'S OWN WEATHER (owner 2026-12-19 02:18: "hell, we can recolor the weather i don't care"): Weather Color, a
	// hue (rsenv_weather_hue; -1: as it falls). What falls keeps its own light and dark and takes the hue.
	private Color Styled(Color c)
	{
		int h = rsenv_weather_hue;
		if (h < 0) return c;
		double l = (c.r * 0.3 + c.g * 0.5 + c.b * 0.2) / 255.0 * 1.25;
		double sat = h >= 360 ? 0.0 : 0.8, hp = (h % 360) / 60.0, x = sat * (1.0 - abs(hp % 2.0 - 1.0)), m = 1.0 - sat;
		double r = 0, g = 0, b = 0;
		switch (int(hp))
		{
		case 0: r = sat; g = x; break;
		case 1: r = x; g = sat; break;
		case 2: g = sat; b = x; break;
		case 3: g = x; b = sat; break;
		case 4: r = x; b = sat; break;
		default: r = sat; b = x; break;
		}
		return Color(c.a, int(clamp((r + m) * l, 0.0, 1.0) * 255), int(clamp((g + m) * l, 0.0, 1.0) * 255), int(clamp((b + m) * l, 0.0, 1.0) * 255));
	}

	private Color Lit(Color c, Sector s, bool tint)
	{
		c = Styled(c);
		int r = c.r, g = c.g, b = c.b;
		if (tint)
		{
			int gl = int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF;
			if (gl == 0) gl = int(s.GetGlowColor(Sector.ceiling)) & 0xFFFFFF;
			if (gl != 0) { r = (r + ((gl >> 16) & 255)) / 2; g = (g + ((gl >> 8) & 255)) / 2; b = (b + (gl & 255)) / 2; }
		}
		double f = clamp(s.lightlevel / 255.0, 0.3, 1.0);
		return Color(int(r * f), int(g * f), int(b * f));
	}

	private void Emit(TextureID t, double size, Vector3 pos, Vector3 vel, int life, Color c, int style, int flags,
		Vector3 acc = (0, 0, 0), double sizestep = 0, double roll = 0, double rollvel = 0, double alpha = 1.0)
	{
		if (life <= 0 || !t.IsValid()) return;
		FSpawnParticleParams p;
		p.texture = t;
		p.size = size;
		p.sizestep = sizestep;
		p.pos = pos;
		p.vel = vel;
		p.accel = acc;
		p.lifetime = life;
		p.color1 = c;
		p.style = style;
		p.flags = flags | SPF_LOCAL_ANIM | (rollvel != 0 || roll != 0 ? SPF_ROLL | SPF_ROLLCENTER : 0);
		p.startalpha = alpha;
		p.fadestep = 0;                                 // no fades: the drawings erode (STYLE.md rule 6)
		p.startroll = roll; p.rollvel = rollvel; p.rollacc = 0;
		level.SpawnParticle(p);                         // no SPF_REPLACE: at a full pool weather yields to everything
	}

	// a random point round the camera: most of them in the cone ahead
	private Vector2, double Around(Actor cam, double minD, double maxD, bool front)
	{
		double a = front ? cam.Angle + cfrandom[RSEnv](-CONE, CONE) : cfrandom[RSEnv](0.0, 360.0);
		double d = cfrandom[RSEnv](minD, maxD);
		return cam.pos.xy + Actor.AngleToVector(a, d), d;
	}

	private double EyeZ(Actor cam) { return cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.5; }

	// ---------------------------------------------------------------------------------------------------------- the layers

	// FALL: rain, hail, ash, frost. The whole fall is worked out at the spawn: no traces, no actors.
	private void SpawnFall(Actor cam, RSEnv_Layer l, int n)
	{
		double eyeZ = EyeZ(cam);
		Vector2 right = Actor.AngleToVector(cam.Angle - 90.0, 1.0);
		double speed = (l.speed0 + (l.speed1 - l.speed0) * sEff) * slow;
		for (int i = 0; i < n; i++)
		{
			bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
			Vector2 xy; double d;
			[xy, d] = Around(cam, l.minD, l.radius, front);
			Sector s = level.PointInSector(xy);
			int k = secKind[s.Index()];
			if (k == 0) continue;
			double ceilZ = s.ceilingplane.ZatPoint(xy);
			double floorZ = FloorAt(s, xy, k);
			double top = min(ceilZ - 2, eyeZ + min(MAX_RISE, 32 + d * VIEW_SLOPE));
			double fall = top - floorZ;
			if (fall < 16) continue;
			int life = int(fall / max(0.5, speed)) + 1;
			Vector3 v = (0, 0, -speed);
			if (l.slant > 0) v.xy = right * speed * l.slant;                         // rain drifts as its streak leans
			else if (l.drift > 0)
				v.xy = Actor.AngleToVector(sEff > 0.7 ? windA : windA + cfrandom[RSEnv](-70.0, 70.0), l.drift * (0.5 + sEff) * slow);
			if (v.xy.Length() > 0 && !Open(xy + v.xy * life))
			{
				life /= 2;
				if (life < 4 || !Open(xy + v.xy * life)) continue;
			}
			bool far = d > l.lod;
			TextureID t = far ? l.tFar : (cfrandom[RSEnv](0.0, 1.0) < 0.5 ? l.t2 : l.t1);
			double size = (far ? l.sFar : l.s1) * gs;
			Color c = Lit(l.col, s, l.tintable);
			double roll = l.roll ? cfrandom[RSEnv](0.0, 360.0) : 0;
			double rv = l.roll ? cfrandom[RSEnv](-9.0, 9.0) * slow : 0;
			double ss = l.sublimate ? -size * 0.7 / life : 0;
			Emit(t, size, (xy, top), v, life, c, l.style, l.flags, (0, 0, 0), ss, roll, rv);
			if ((l.splash || l.shatter) && front && d < SPLASH_DIST && spT.Size() < MAX_SPLASH)
			{
				Vector2 land = xy + v.xy * life;
				spX.Push(land.x); spY.Push(land.y); spZ.Push(floorZ); spT.Push(level.maptime + life);
				spC.Push(l.splash ? c : Color(0, 1, 1, 1));   // alpha 0 marks a shatter
			}
		}
	}

	// GUST: dust blown sideways past you at eye height and below, near wisps and far sheets, each billowing as it goes
	private void SpawnGust(Actor cam, RSEnv_Layer l, int n)
	{
		Vector2 wd = Actor.AngleToVector(windA, 1.0);
		double wind = (def.wind0 + (def.wind1 - def.wind0) * sEff) * slow;
		for (int i = 0; i < n; i++)
		{
			bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
			Vector2 xy; double d;
			[xy, d] = Around(cam, l.minD, l.radius, front);
			Sector s = level.PointInSector(xy);
			int k = secKind[s.Index()];
			if (k == 0) continue;
			bool far = d > l.lod;
			int life = far ? l.farLife : l.life;
			double sp = wind * cfrandom[RSEnv](0.7, 1.3);
			Vector3 v = (wd * sp, cfrandom[RSEnv](-0.15, 0.45) * slow);
			if (!Open(xy + v.xy * life * 0.5) || !Open(xy + v.xy * life)) continue;
			double floorZ = FloorAt(s, xy, k);
			double ceilZ = s.ceilingplane.ZatPoint(xy);
			double z = floorZ + cfrandom[RSEnv](l.hMin, far ? l.hMax * 1.8 : l.hMax);
			if (z > ceilZ - 24) z = ceilZ - 24;
			double size = (far ? l.sFar : l.s1 * cfrandom[RSEnv](0.8, 1.2)) * gs;
			double ss = l.grow ? size * 0.5 / life : 0;  // billows as it goes
			Emit(far ? l.tFar : l.t1, size * (l.grow ? 0.75 : 1.0), (xy, z), v, life, Lit(l.col, s, false), l.style, l.flags, (0, 0, 0), ss, 0, 0, far ? 0.5 : 0.85);
		}
	}

	// RISE: embers off the ground, ash in a tear
	private void SpawnRise(Actor cam, RSEnv_Layer l, int n)
	{
		Vector2 wd = Actor.AngleToVector(windA, 1.0);
		for (int i = 0; i < n; i++)
		{
			bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
			Vector2 xy; double d;
			[xy, d] = Around(cam, l.minD, l.radius, front);
			Sector s = level.PointInSector(xy);
			int k = secKind[s.Index()];
			if (k == 0) continue;
			double floorZ = FloorAt(s, xy, k);
			double ceilZ = s.ceilingplane.ZatPoint(xy);
			double vz = cfrandom[RSEnv](l.speed0, l.speed1) * slow;
			int life = min(int(l.life / max(0.3, slow)), int((ceilZ - floorZ - 16) / max(0.2, vz)));
			if (life < 8) continue;
			Vector3 v = (wd * cfrandom[RSEnv](0.3, 1.2) * slow, vz);
			double roll = l.roll ? cfrandom[RSEnv](0.0, 360.0) : 0;
			double rv = l.roll ? cfrandom[RSEnv](-8.0, 8.0) * slow : 0;
			TextureID t = cfrandom[RSEnv](0.0, 1.0) < 0.5 ? l.t2 : l.t1;
			Color c = l.style == STYLE_Add ? Styled(l.col) : Lit(l.col, s, false);
			Emit(t, l.s1 * cfrandom[RSEnv](0.8, 1.2) * gs, (xy, floorZ + cfrandom[RSEnv](2.0, 24.0)), v, life, c, l.style, l.flags, (0, 0, 0), 0, roll, rv);
		}
	}

	// STREAK: the meteor shower: far, high, all from one radiant, falling down and to the view's left as drawn
	private void SpawnStreak(Actor cam, RSEnv_Layer l, int n)
	{
		double eyeZ = EyeZ(cam);
		Vector2 right = Actor.AngleToVector(cam.Angle - 90.0, 1.0);
		for (int i = 0; i < n; i++)
		{
			double a = cam.Angle + cfrandom[RSEnv](-75.0, 75.0);
			double d = cfrandom[RSEnv](500.0, l.radius);
			Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
			Sector s = level.PointInSector(xy);
			if (secKind[s.Index()] != 1) continue;
			double ceilZ = s.ceilingplane.ZatPoint(xy);
			double floorZ = s.floorplane.ZatPoint(xy);
			double z = min(ceilZ - 40, eyeZ + cfrandom[RSEnv](220.0, 640.0));
			double sp = cfrandom[RSEnv](l.speed0, l.speed1) * slow;
			int life = int(cfrandom[RSEnv](10.0, 22.0) / max(0.3, slow));
			Vector3 v = (-right * LEAN_X * sp, -LEAN_Z * sp);
			if (z + v.z * life < floorZ + 96) life = int((z - floorZ - 96) / (LEAN_Z * sp));
			if (life < 5) continue;
			bool far = d > l.lod;
			Emit(far ? l.tFar : l.t1, (far ? l.sFar : l.s1) * gs, (xy, z), v, life, Styled(l.col), STYLE_Add, SPF_FULLBRIGHT);
		}
	}

	// where a drop lands near you: rain plays PMD's splash from its first drawing; hail breaks into its sparkle
	private void RunLandings()
	{
		int now = level.maptime;
		TextureID sp = RSEnv_Precip.Tex("RSESPA"), sh = RSEnv_Precip.Tex("RSEHLS");
		double sSp = RSEnv_Precip.ArtSize(sp, RSEnv_Precip.PX * 0.5), sSh = RSEnv_Precip.ArtSize(sh, RSEnv_Precip.PX * 0.6);
		for (int i = spT.Size() - 1; i >= 0; i--)
		{
			if (spT[i] > now) continue;
			bool shatter = spC[i].a == 0;
			double size = shatter ? sSh : sSp;
			double half = size * RSEnv_Precip.SQ * 0.5;  // the art stands on the floor
			Emit(shatter ? sh : sp, size, (spX[i], spY[i], spZ[i] + half - 1), (0, 0, 0), shatter ? 6 : 10,
				shatter ? Color(255, 255, 255) : spC[i], STYLE_Translucent, SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD, (0, 0, 0), 0, 0, 0, 0.6);
			int last = spT.Size() - 1;                  // swap-remove; entries above i were already looked at
			spX[i] = spX[last]; spY[i] = spY[last]; spZ[i] = spZ[last]; spT[i] = spT[last]; spC[i] = spC[last];
			spX.Pop(); spY.Pop(); spZ.Pop(); spT.Pop(); spC.Pop();
		}
	}

	// CATCH THE RAIN: hold a hand out under open sky and it splashes on it (rain, blood rain), or hail breaks on it
	private void Hands()
	{
		let mo = players[consoleplayer].mo;
		if (!mo || !mo.OverrideAttackPosDir) return;
		for (int i = 0; i < def.layers.Size(); i++)
		{
			let l = def.layers[i];
			if (!l.hands) continue;
			double r = l.Rate(sEff, dayKind) * 0.02 * slow;
			if (r <= 0) continue;
			for (int h = 0; h < 2; h++)
			{
				if (cfrandom[RSEnv](0.0, 1.0) > r) continue;
				Vector3 hp = h == 0 ? mo.AttackPos : mo.OffhandPos;
				Sector s = level.PointInSector(hp.xy);
				if (secKind[s.Index()] == 0 || hp.z > s.ceilingplane.ZatPoint(hp.xy) - 4) continue;
				hp.xy += (cfrandom[RSEnv](-3.0, 3.0), cfrandom[RSEnv](-3.0, 3.0));
				if (l.splash)
					Emit(RSEnv_Precip.Tex("RSESPA"), RSEnv_Precip.ArtSize(RSEnv_Precip.Tex("RSESPA"), 0.16), hp + (0, 0, 2), (0, 0, 0), 10,
						Lit(l.col, s, l.tintable), STYLE_Translucent, SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD, (0, 0, 0), 0, 0, 0, 0.7);
				else
					Emit(RSEnv_Precip.Tex("RSEHLS"), RSEnv_Precip.ArtSize(RSEnv_Precip.Tex("RSEHLS"), 0.18), hp + (0, 0, 2), (0, 0, 0), 6,
						Color(255, 255, 255), STYLE_Translucent, SPF_FULLBRIGHT);
			}
		}
	}

	// ---------------------------------------------------------------------------------------------------------- strikes

	private void Strikes(Actor cam)
	{
		if (def.strike == RSEnv_Profile.K_NONE || sEff < def.strikeFrom) return;
		if (scTag && def.strike != RSEnv_Profile.K_LIGHTNING) return;
		if (--strikeIn > 0) return;
		// 22 s apart just over the threshold, 5 s at the top
		double k = clamp((sEff - def.strikeFrom) / max(0.05, 1.0 - def.strikeFrom), 0.0, 1.0);
		strikeIn = int(35 * (22.0 - 17.0 * k) * cfrandom[RSEnv](0.7, 1.3) * (dayKind == RSEnv_Day.D_DREAD ? 0.6 : 1.0));
		int kind = def.strike;
		strikeN++;
		if (def.strike2 != 0 && sEff >= 0.8 && (strikeN & 1)) kind = def.strike2;
		Strike(cam, kind);
	}

	// open ground ahead for a strike: a monster outside (Unbelievable), else open sky, near tries first
	private Vector2, Sector, double, Actor StrikePoint(Actor cam, double minD, double maxD, double cone, double minH)
	{
		if (curInten >= 2)
		{
			Actor m = PickMonster(cam, minD, maxD, cone);
			if (m) return m.pos.xy, m.CurSector, m.Distance2D(cam), m;
		}
		for (int i = 0; i < 14; i++)
		{
			double a = cam.Angle + (i < 8 ? cfrandom[RSEnv](-cone, cone) : cfrandom[RSEnv](-120.0, 120.0));
			double t = (i % 8) / 7.0;
			double d = cfrandom[RSEnv](minD + (maxD - minD) * t * 0.6, minD + (maxD - minD) * (0.4 + 0.6 * t));
			Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
			Sector s = level.PointInSector(xy);
			if (secKind[s.Index()] == 1 && s.ceilingplane.ZatPoint(xy) - s.floorplane.ZatPoint(xy) > minH) return xy, s, d, null;
		}
		return (0, 0), null, 1200, null;
	}

	// UNBELIEVABLE: the storm takes your side. A living monster outside under open sky, ahead, at range
	private Actor PickMonster(Actor cam, double minD, double maxD, double cone)
	{
		Array<Actor> c;
		let it = BlockThingsIterator.CreateFromPos(cam.pos.x, cam.pos.y, cam.pos.z, 4096, maxD, false);
		while (it.Next())
		{
			Actor m = it.thing;
			if (!m || !m.bIsMonster || m.health <= 0 || m.bFriendly || m.player || m.bDormant) continue;
			double d = m.Distance2D(cam);
			if (d < minD || d > maxD) continue;
			if (abs(Actor.DeltaAngle(cam.Angle, cam.AngleTo(m))) > cone) continue;
			if (!m.CurSector || secKind[m.CurSector.Index()] != 1) continue;
			c.Push(m);
			if (c.Size() >= 24) break;
		}
		if (c.Size() == 0) return null;
		return c[crandom[RSEnv](0, c.Size() - 1)];
	}

	// what the storm does to the monsters round a strike: Fire damage, falling off; yours, so RSQ Score sees the kill
	private void Hurt(Vector2 xy, double z, double radius, int dmg, Actor direct)
	{
		if (curInten < 2) return;
		let mo = players[consoleplayer].mo;
		let it = BlockThingsIterator.CreateFromPos(xy.x, xy.y, z, 256, radius, false);
		while (it.Next())
		{
			Actor m = it.thing;
			if (!m || !m.bShootable || m.health <= 0 || m.player || m.bFriendly) continue;
			if (!m.bIsMonster && !(m is "ExplosiveBarrel") && m != direct) continue;
			double d = (m.pos.xy - xy).Length();
			if (d > radius + m.radius) continue;
			int hp = m == direct ? dmg : int(dmg * clamp(1.0 - d / radius, 0.25, 1.0));
			m.DamageMobj(null, mo, hp, 'Fire');
		}
	}

	private void Strike(Actor cam, int kind)
	{
		switch (kind)
		{
		case RSEnv_Profile.K_LIGHTNING: Lightning(cam); break;
		case RSEnv_Profile.K_METEOR:    Meteor(cam); break;
		case RSEnv_Profile.K_HELLFIRE:  Hellfire(cam); break;
		}
	}

	// LIGHTNING: QuestZDoom's own (Level.ForceLightning: the sky sectors flash), a bolt where it hits, thunder after it by
	// its distance (343 m/s, 34 units a metre: about 1 tic per 330 units), both hands rumble (99_OVERLOOKED 1a: damrad 0,
	// thrust 0), RSQ Glow In The Dark's flare and wave
	private void Lightning(Actor cam)
	{
		Vector2 hit; Sector hs; double dist; Actor m;
		[hit, hs, dist, m] = StrikePoint(cam, scTag ? 1100 : 240, scTag ? 2600 : 1700, 50, 96);
		if (rsenv_debug) Console.Printf("RSQ Environment: lightning %s%s", hs ? String.Format("%.0f out", dist) : "(flash only)", m ? " on " .. m.GetClassName() : "");
		if (rsenv_lightning)
		{
			level.ForceLightning(1);
			if (camOut) { flashT = 4; flashCol = def.flash; }
		}
		if (hs && rsenv_lightning)
		{
			double fz = hs.floorplane.ZatPoint(hit), cz = hs.ceilingplane.ZatPoint(hit);
			let b = RSEnv_Bolt(Actor.Spawn("RSEnv_Bolt", (hit, fz)));
			if (b)
			{
				b.which = crandom[RSEnv](0, 2);
				b.rate = slow;
				double sc = (cz - fz) / BOLT_ART_H;
				b.Scale = (sc * (crandom[RSEnv](0, 1) ? 1 : -1), sc);
				b.angle = cam.Angle + 180;
				if (def.shade != 0) { b.A_SetRenderStyle(1.0, STYLE_AddShaded); b.SetShade(def.shade); }
				Glow(hs, hit, def.kindColor(), b);
			}
			Hurt(hit, fz, 96, 140, m);
		}
		thunderIn = int((4 + int(dist / 330.0)) / max(0.3, slow));
		thunderVol = camOut ? clamp(1.4 - dist / 2400.0, 0.5, 1.0) : 0.5;
		thunderPitch = def.id == RSEnv_Profile.P_HELL ? 0.75 : (slow < 0.99 ? 0.5 + 0.5 * slow : 1.0);
		Rumble(dist, 1.0);
	}

	// both hands, nearer is harder; needs QuestZDoom's haptics on (vr_quake_haptic_level above 0)
	private void Rumble(double dist, double k0)
	{
		let mo = players[consoleplayer].mo;
		if (!mo || !camOut) return;
		double k = clamp((2.0 - dist / 1200.0) * k0, 0.4, 1.8);
		mo.A_QuakeEx(k, k, 0, 8 + int(k * 6), 0, 64, "", 0, 1, 1, 1, 0, 0, 0, 0, 1, 0);
	}

	// RSQ Glow In The Dark, by name (nothing links): the struck room flares, a wave rolls out from the strike
	private void Glow(Sector s, Vector2 at, int fc, Actor from)
	{
		if (!gitd || gitd.GetInt("enabled") != 1) return;
		gitd.GetInt("event.flare", "", s.Index(), fc);
		if (from) gitd.GetInt("event.wave", "", fc, 0, from);
	}

	// THE METEOR (Phobos, Deimos): RPG Maker's meteor comes down out of the sky on the point, then the ground burst, PMD's
	// dust shockwave, plumes, embers flying, and its smoke trail left hanging along the path. In a vacuum it is felt, not
	// heard: a low thud through the ground and both hands, no thunder.
	private void Meteor(Actor cam)
	{
		Vector2 hit; Sector hs; double dist; Actor m;
		[hit, hs, dist, m] = StrikePoint(cam, 380, 1600, 55, 160);
		if (!hs) { if (rsenv_debug) Console.Printf("RSQ Environment: meteor: no open ground ahead"); return; }
		if (rsenv_debug) Console.Printf("RSQ Environment: meteor %.0f out%s", dist, m ? " on " .. m.GetClassName() : "");
		double fz = hs.floorplane.ZatPoint(hit), cz = hs.ceilingplane.ZatPoint(hit);
		Vector2 right = Actor.AngleToVector(cam.Angle - 90.0, 1.0);
		double W = 64 * 3.0;                               // the streak: 64 px at 3 units a pixel
		double sp = 26 * slow;
		int T = int(18 / max(0.3, slow));
		double room = cz - fz - W * 0.6;
		if (LEAN_Z * sp * T > room) T = max(6, int(room / (LEAN_Z * sp)));
		Vector3 v = (-right * LEAN_X * sp, -LEAN_Z * sp);
		Vector3 cEnd = (hit - right * (HEAD_X * W), fz + HEAD_Y * W);   // the head ends on the point
		Color col = def.id == RSEnv_Profile.P_DEIMOS ? Color(255, 170, 150) : Color(255, 255, 255);
		Emit(RSEnv_Precip.Tex("RSEMB1"), W / RSEnv_Precip.SQ, cEnd - v * T, v, T, col, STYLE_Add, SPF_FULLBRIGHT);
		PushImpact(1, hit, fz, sp * T, level.maptime + T, 0);
	}

	// HELLFIRE (Hell): a summoning circle burns into the ground, then PMD's fireball comes straight down on it
	private void Hellfire(Actor cam)
	{
		Vector2 hit; Sector hs; double dist; Actor m;
		[hit, hs, dist, m] = StrikePoint(cam, 260, 1300, 55, 140);
		if (!hs) { if (rsenv_debug) Console.Printf("RSQ Environment: hellfire: no open ground ahead"); return; }
		if (rsenv_debug) Console.Printf("RSQ Environment: hellfire %.0f out%s", dist, m ? " on " .. m.GetClassName() : "");
		double fz = hs.floorplane.ZatPoint(hit);
		int lead = int(24 / max(0.3, slow));
		let sg = RSEnv_Sigil(Actor.Spawn("RSEnv_Sigil", (hit, fz + 1)));
		if (sg)
		{
			sg.frame = crandom[RSEnv](0, 2);
			sg.full = 1.25;
			sg.life = lead + 14;
			sg.angle = cfrandom[RSEnv](0.0, 360.0);
		}
		PushImpact(2, hit, fz, 0, level.maptime + lead - int(16 / max(0.3, slow)), 0);   // the fireball starts falling
		PushImpact(3, hit, fz, 0, level.maptime + lead, 0);                                // and lands
		if (snd) snd.A_StartSound("rsenv/amb/firesmall", CHAN_6, CHANF_OVERLAP, 0.7, ATTN_NONE, 0.6);
	}

	private void PushImpact(int k, Vector2 xy, double z, double w, int t, int endT)
	{
		imK.Push(k); imX.Push(xy.x); imY.Push(xy.y); imZ.Push(z); imW.Push(w); imT.Push(t); imEnd.Push(endT);
	}

	private void RunImpacts(Actor cam)
	{
		int now = level.maptime;
		for (int i = imT.Size() - 1; i >= 0; i--)
		{
			if (imT[i] > now) continue;
			Vector2 xy = (imX[i], imY[i]);
			double z = imZ[i];
			int k = imK[i];
			bool keep = false;
			if (k == 1) MeteorLands(cam, xy, z, imW[i]);
			else if (k == 2) FireballFalls(xy, z);
			else if (k == 3) { HellfireLands(cam, xy, z); PushImpact(4, xy, z, 0, now + 1, now + int(70 / max(0.3, slow))); }
			else if (k == 4)   // the ground burns: flame tongues licking up off the strike for two seconds
			{
				if (now < imEnd[i]) { keep = true; imT[i] = now + 3; Burn(xy, z); }
			}
			if (keep) continue;
			int last = imT.Size() - 1;
			imK[i] = imK[last]; imX[i] = imX[last]; imY[i] = imY[last]; imZ[i] = imZ[last]; imW[i] = imW[last]; imT[i] = imT[last]; imEnd[i] = imEnd[last];
			imK.Pop(); imX.Pop(); imY.Pop(); imZ.Pop(); imW.Pop(); imT.Pop(); imEnd.Pop();
		}
	}

	private void MeteorLands(Actor cam, Vector2 xy, double z, double path)
	{
		Sector s = level.PointInSector(xy);
		Vector2 right = Actor.AngleToVector(cam.Angle - 90.0, 1.0);
		double dist = (xy - cam.pos.xy).Length();
		bool deimos = def.id == RSEnv_Profile.P_DEIMOS;
		int life = int(1 / max(0.3, slow));
		// the ground burst, standing on the ground
		double Wb = 150;
		Emit(RSEnv_Precip.Tex("RSEIC1"), Wb / RSEnv_Precip.SQ, (xy, z + BURST_Y * Wb), (0, 0, 0), 23, deimos ? Color(255, 190, 170) : Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT);
		// the dust shockwave, standing on the ground
		double Ws = 190;
		Emit(RSEnv_Precip.Tex(deimos ? "RSEDR1" : "RSEDG1"), Ws / RSEnv_Precip.SQ, (xy, z + Ws * 0.5 - 4), (0, 0, 0), 19, Lit(Color(255, 255, 255), s, false), STYLE_Translucent, SPF_FULLBRIGHT);
		// the smoke trail hanging along the path, its foot on the strike
		double Wt = max(200.0, path / 0.74);
		Emit(RSEnv_Precip.Tex("RSETS1"), Wt / RSEnv_Precip.SQ, (xy - right * (FOOT_X * Wt), z + FOOT_Y * Wt), (0, 0, 0.15), 80, Lit(Color(255, 255, 255), s, false), STYLE_Translucent, SPF_FULLBRIGHT);
		// plumes, and embers thrown out
		for (int i = 0; i < 3; i++)
		{
			double w = cfrandom[RSEnv](45.0, 75.0);
			Vector2 o = xy + Actor.AngleToVector(cfrandom[RSEnv](0.0, 360.0), cfrandom[RSEnv](10.0, 50.0));
			Emit(RSEnv_Precip.Tex(deimos ? "RSEUR1" : "RSEUG1"), w / RSEnv_Precip.SQ, (o, z + w * 0.5), (0, 0, 0.5), 30, Lit(Color(255, 255, 255), s, false), STYLE_Translucent, SPF_FULLBRIGHT);
		}
		Sparks(xy, z + 16, 10, 6.0);
		if (dist < 1400 && camOut) { flashT = 3; flashCol = Color(255, 150, 60); }
		Glow(s, xy, 0xFF9030, null);
		// felt, not heard: a low thud at once through the ground (no air to carry it), quiet; both hands, harder
		if (snd) snd.A_StartSound("rsenv/weather/thunder", CHAN_7, CHANF_OVERLAP, clamp(0.55 - dist / 4000.0, 0.15, 0.5) * clamp(rsenv_thunder_vol, 0.0, 1.0), ATTN_NONE, 0.42);
		Rumble(dist, 1.3);
		Hurt(xy, z, 200, 160, null);
	}

	private void Sparks(Vector2 xy, double z, int n, double sp)
	{
		TextureID t = RSEnv_Precip.Tex("RSEKE1");
		double sz = RSEnv_Precip.ArtSize(t, 0.9);
		for (int i = 0; i < n; i++)
		{
			Vector2 d = Actor.AngleToVector(cfrandom[RSEnv](0.0, 360.0), cfrandom[RSEnv](0.4, 1.0) * sp * slow);
			Emit(t, sz, (xy, z), (d, cfrandom[RSEnv](3.0, 8.0) * slow), int(cfrandom[RSEnv](18.0, 30.0) / max(0.3, slow)),
				Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT, (0, 0, -0.45 * slow * slow));
		}
	}

	private void FireballFalls(Vector2 xy, double z)
	{
		Sector s = level.PointInSector(xy);
		double cz = s.ceilingplane.ZatPoint(xy);
		double W = 90;
		int T = int(16 / max(0.3, slow));
		double h = min(520.0, cz - z - W);
		if (h < 64) return;
		double v = h / T;
		Emit(RSEnv_Precip.Tex("RSEHF1"), W / RSEnv_Precip.SQ, (xy, z + h + W * 0.4), (0, 0, -v), T, Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT);
	}

	private void HellfireLands(Actor cam, Vector2 xy, double z)
	{
		Sector s = level.PointInSector(xy);
		double dist = (xy - cam.pos.xy).Length();
		double Wb = 140;
		Emit(RSEnv_Precip.Tex("RSEIC1"), Wb / RSEnv_Precip.SQ, (xy, z + BURST_Y * Wb), (0, 0, 0), 23, Color(255, 200, 170), STYLE_Add, SPF_FULLBRIGHT);
		for (int i = 0; i < 2; i++)
		{
			double w = cfrandom[RSEnv](45.0, 70.0);
			Vector2 o = xy + Actor.AngleToVector(cfrandom[RSEnv](0.0, 360.0), cfrandom[RSEnv](10.0, 40.0));
			Emit(RSEnv_Precip.Tex("RSEUG1"), w / RSEnv_Precip.SQ, (o, z + w * 0.5), (0, 0, 0.6), 30, Lit(Color(140, 120, 110), s, false), STYLE_Translucent, SPF_FULLBRIGHT);
		}
		Sparks(xy, z + 16, 14, 7.0);
		if (dist < 1200 && camOut) { flashT = 3; flashCol = Color(255, 80, 20); }
		Glow(s, xy, 0xFF3010, null);
		thunderIn = 1 + int(dist / 330.0);
		thunderVol = clamp(1.2 - dist / 2400.0, 0.4, 1.0);
		thunderPitch = 0.6;
		Rumble(dist, 1.2);
		Hurt(xy, z, 160, 150, null);
	}

	private void Burn(Vector2 xy, double z)
	{
		TextureID t = RSEnv_Precip.Tex("RSEFL1");
		for (int i = 0; i < 2; i++)
		{
			Vector2 o = xy + Actor.AngleToVector(cfrandom[RSEnv](0.0, 360.0), cfrandom[RSEnv](0.0, 56.0));
			double sz = RSEnv_Precip.ArtSize(t, cfrandom[RSEnv](1.4, 2.2));
			Emit(t, sz, (o, z + sz * RSEnv_Precip.SQ * 0.45), (0, 0, 1.2 * slow), 15, Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT);
		}
		if (cfrandom[RSEnv](0.0, 1.0) < 0.5) Sparks(xy, z + 8, 1, 1.5);
		if ((level.maptime % 12) == 0) Hurt(xy, z, 64, 6, null);
	}

	// ---------------------------------------------------------------------------------------------------------- whirls

	private void ClearDevils()
	{
		for (int i = 0; i < dvSnd.Size(); i++) if (dvSnd[i]) dvSnd[i].Destroy();
		dvX.Clear(); dvY.Clear(); dvVX.Clear(); dvVY.Clear(); dvLife.Clear(); dvAge.Clear(); dvSnd.Clear();
	}

	// DUST DEVILS (Mars) and FIRE WHIRLS (Hell): a column wandering the open ground, sometimes right over you. Its howl is
	// a real sound in the world, so you hear where it is.
	private void SpawnDevil(Actor cam, bool force = false)
	{
		if (dvX.Size() >= MAX_DEVILS) return;
		for (int tr = 0; tr < 16; tr++)
		{
			Vector2 xy; double d;
			[xy, d] = Around(cam, tr < 8 ? 350 : 160, tr < 8 ? 1000 : 700, tr < 8);
			Sector s = level.PointInSector(xy);
			if (secKind[s.Index()] != 1 || s.ceilingplane.ZatPoint(xy) - s.floorplane.ZatPoint(xy) < 160) continue;
			// it heads roughly your way
			double a = atan2(cam.pos.y - xy.y, cam.pos.x - xy.x) + cfrandom[RSEnv](-35.0, 35.0);
			Vector2 v = Actor.AngleToVector(a, cfrandom[RSEnv](2.2, 3.4));
			dvX.Push(xy.x); dvY.Push(xy.y); dvVX.Push(v.x); dvVY.Push(v.y);
			dvLife.Push(35 * crandom[RSEnv](14, 26)); dvAge.Push(0);
			let so = RSEnv_SoundSource(Actor.Spawn("RSEnv_SoundSource", (xy, s.floorplane.ZatPoint(xy) + 32)));
			if (so)
			{
				so.A_StartSound(def.whirl == 2 ? "rsenv/amb/firesmall" : "rsenv/amb/wind", CHAN_5, CHANF_LOOPING, 0.9 * clamp(rsenv_wind_vol, 0.0, 1.0), 0.8);
				if (def.whirl == 2) so.A_StartSound("rsenv/amb/windmed", CHAN_6, CHANF_LOOPING, 0.6 * clamp(rsenv_wind_vol, 0.0, 1.0), 0.8);
			}
			dvSnd.Push(so);
			if (rsenv_debug) Console.Printf("RSQ Environment: %s %.0f out", def.whirl == 2 ? "fire whirl" : "dust devil", d);
			return;
		}
		if (rsenv_debug) Console.Printf("RSQ Environment: no open ground for a whirl");
	}

	private void RunDevils(Actor cam)
	{
		if (scTag) return;
		if (def.whirl > 0 && sEff >= def.whirlFrom && --devilIn <= 0)
		{
			devilIn = 35 * crandom[RSEnv](8, 16);
			if (dvX.Size() < (sEff > 0.7 ? 2 : 1)) SpawnDevil(cam);
		}
		let mo = players[consoleplayer].mo;
		for (int i = dvX.Size() - 1; i >= 0; i--)
		{
			Vector2 c = (dvX[i], dvY[i]);
			Vector2 v = (dvVX[i], dvVY[i]) * slow;
			Vector2 nx = c + v;
			if (!Open(nx) || !Open(nx + v.Unit() * 48))      // it will not cross under a roof: it turns away
			{
				Vector2 nv = Actor.AngleToVector(atan2(-dvVY[i], -dvVX[i]) + cfrandom[RSEnv](-60.0, 60.0), (dvVX[i], dvVY[i]).Length());
				dvVX[i] = nv.x; dvVY[i] = nv.y;
				nx = c;
			}
			dvX[i] = nx.x; dvY[i] = nx.y;
			dvAge[i]++;
			bool dead = dvAge[i] >= dvLife[i] || !def || def.whirl == 0;
			if (!dead) DrawDevil(nx, dvAge[i], dvLife[i]);
			if (dvSnd[i])
			{
				Sector s = level.PointInSector(nx);
				dvSnd[i].SetOrigin((nx, s.floorplane.ZatPoint(nx) + 32), true);
				double fade = clamp(min(dvAge[i], dvLife[i] - dvAge[i]) / 70.0, 0.0, 1.0);
				dvSnd[i].A_SoundVolume(CHAN_5, max(0.01, 0.9 * fade * clamp(rsenv_wind_vol, 0.0, 1.0)));
			}
			// over you: both hands shake with it
			double dd = (nx - cam.pos.xy).Length();
			if (mo && dd < 120 && (level.maptime % 6) == 0) mo.A_QuakeEx(0.6, 0.6, 0, 6, 0, 64, "", 0, 1, 1, 1, 0, 0, 0, 0, 1, 0);
			if (def && def.whirl == 2 && (level.maptime % 8) == 0) Hurt(nx, level.PointInSector(nx).floorplane.ZatPoint(nx), 56, 5, null);
			if (dead)
			{
				if (dvSnd[i]) dvSnd[i].Destroy();
				int last = dvX.Size() - 1;
				dvX[i] = dvX[last]; dvY[i] = dvY[last]; dvVX[i] = dvVX[last]; dvVY[i] = dvVY[last];
				dvLife[i] = dvLife[last]; dvAge[i] = dvAge[last]; dvSnd[i] = dvSnd[last];
				dvX.Pop(); dvY.Pop(); dvVX.Pop(); dvVY.Pop(); dvLife.Pop(); dvAge.Pop(); dvSnd.Pop();
			}
		}
	}

	// the column: wisps (or flame tongues) spiralling up a funnel that widens with height, a plume at its foot
	private void DrawDevil(Vector2 c, int age, int life)
	{
		Sector s = level.PointInSector(c);
		double fz = s.floorplane.ZatPoint(c);
		double H = min(260.0, s.ceilingplane.ZatPoint(c) - fz - 24);
		double grow = clamp(min(age, life - age) / 50.0, 0.15, 1.0);   // it spins up and dies down
		bool fire = def.whirl == 2;
		Color lit = Lit(Color(255, 255, 255), s, false);
		TextureID tw = RSEnv_Precip.Tex(fire ? "RSEFL1" : "RSEWR1");
		TextureID te = RSEnv_Precip.Tex("RSEKE1");
		int n = int((fire ? 3 : 4) * grow * slow + cfrandom[RSEnv](0.0, 0.99));
		for (int i = 0; i < n; i++)
		{
			double h = H * grow * cfrandom[RSEnv](0.0, 1.0) ** 1.3;
			double a = age * 16.0 + cfrandom[RSEnv](0.0, 360.0);
			double r = 10 + h * 0.30;
			Vector2 p = c + Actor.AngleToVector(a, r);
			Vector2 tang = Actor.AngleToVector(a + 90, 2.6 + h * 0.012);
			Vector3 v = (tang * slow, (fire ? 3.5 : 2.2) * slow);
			if (fire)
				Emit(tw, RSEnv_Precip.ArtSize(tw, 1.6 + h * 0.005) * gs, (p, fz + h + 8), v, 15, Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT);
			else
				Emit(tw, RSEnv_Precip.ArtSize(tw, 0.9 + h * 0.005) * gs, (p, fz + h + 6), v, 28, lit, STYLE_Translucent, SPF_FULLBRIGHT, (0, 0, 0), 0, cfrandom[RSEnv](-40.0, 40.0), 5 * slow);
		}
		if (fire && cfrandom[RSEnv](0.0, 1.0) < 0.8 * grow)
		{
			double a = age * 16.0 + cfrandom[RSEnv](0.0, 360.0);
			Emit(te, RSEnv_Precip.ArtSize(te, 1.0) * gs, (c + Actor.AngleToVector(a, 18), fz + 10), (Actor.AngleToVector(a + 90, 3.0) * slow, 4.5 * slow), 40, Color(255, 255, 255), STYLE_Add, SPF_FULLBRIGHT);
		}
		if ((age % 7) == 0)    // the foot
		{
			double w = (45 * grow + 20) * gs;
			Emit(RSEnv_Precip.Tex(fire ? "RSEUG1" : "RSEUR1"), w / RSEnv_Precip.SQ, (c, fz + w * 0.45), (0, 0, 0.3 * slow), 30, fire ? Lit(Color(110, 90, 80), s, false) : lit, STYLE_Translucent, SPF_FULLBRIGHT);
		}
	}

	// ---------------------------------------------------------------------------------------------------------- tears

	// DEIMOS: the sky tears. For half a second it is Hell's meteor storm, the light flashes red, the ash rises off the
	// ground, a heartbeat thuds under a low roll, then it closes.
	private void Tear(Actor cam)
	{
		if (tearT > 0)
		{
			if (--tearT == 0) { SetSky(skyOrig1); skyNow = TexMan.CheckForTexture("", TexMan.Type_Any); Every8(cam); }
			return;
		}
		if (!def.tears || sEff < 0.4 || curInten < 1) return;
		if (--tearIn > 0) return;
		tearIn = int(35 * cfrandom[RSEnv](18.0, 34.0) * (1.4 - 0.6 * sEff));
		StartTear(cam);
	}

	private void StartTear(Actor cam)
	{
		tearT = int(cfrandom[RSEnv](16.0, 26.0) / max(0.3, slow));
		TextureID t = TexMan.CheckForTexture("RSKHM01", TexMan.Type_Any);
		if (t.IsValid() && rsenv_weather_skies > 0) { skyNow = TexMan.CheckForTexture("", TexMan.Type_Any); level.ChangeSky(t, t); skyNow = t; }
		level.ForceLightning(1);
		if (camOut) { flashT = 4; flashCol = Color(255, 20, 10); }
		if (snd)
		{
			snd.A_StartSound("rsenv/amb/heart", CHAN_6, CHANF_OVERLAP, 0.9, ATTN_NONE, 0.8);
			snd.A_StartSound("rsenv/weather/thunder", CHAN_7, CHANF_OVERLAP, 0.5 * clamp(rsenv_thunder_vol, 0.0, 1.0), ATTN_NONE, 0.5);
		}
		Rumble(600, 0.8);
		if (rsenv_debug) Console.Printf("RSQ Environment: the sky tears (%d tics)", tearT);
	}
}

// RSQ Environment's profile colours for RSQ Glow In The Dark's flare
extend class RSEnv_Profile
{
	static String Name(int id)
	{
		static const String n[] = { "Off", "Auto", "Phobos", "Deimos", "Mars", "Earth", "Hell" };
		return (id >= 0 && id < P_COUNT) ? n[id] : "?";
	}

	int kindColor()
	{
		if (id == P_HELL) return 0xFF3030;
		if (id == P_MARS) return 0xE0C8FF;
		return 0xB0C8FF;
	}
}
