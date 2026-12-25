// ALTERED for RSQ Glow In The Dark -- this is NOT the original DarkDoomZ. What changed (2026-11-09):
//   - the handler class renamed DarkDoomZ_Handler -> RSQGD_DDZ_Handler (and its option menu class), so nothing clashes;
//   - its FLASHLIGHT REMOVED: the flashlight and spotlight classes, the item given at spawn, its settings, its key,
//     its click sound and its logo (RSQ FnF is the series' one flashlight, and draws DarkDoomZ's beam types itself);
//   - GLOW IN THE DARK AND DARKDOOMZ ARE ONE (owner 2026-11-09 22:01): with GITD off (rsqgd_enabled) the darkness is off
//     too and every sector has its map light back (ChangeLighting below);
//   - the Version line removed (GITD's zscript.txt carries the version; this file is included from rsqgd.zs).
// The darkness itself (the modes, the gains, the fog, the minimum light) is as shipped.
// Original: DarkDoomZ (C) 2018 Sterling Parker (Caligari87), zlib licence (DarkDoomZ/license.md in this pk3).
// Source: darkdoomz.pk3 / https://github.com/caligari87/darkdoomz (commit bcaaab8, 2022 release, ZScript 4.5).

//Courtesy FishyClockwork, with modifications by Caligari87
class RSQGD_DDZ_Handler : EventHandler {
	Array<int> BaseLightLevels;
	int Mode, Preset, PreGain, PostGain, FogDensity, MinLight;
	int OldMode, OldPreset, OldPreGain, OldPostGain, OldFogDensity, OldMinLight;
	double SkyMode, OldSkyMode;
	int BaseAdjustment, FinalAdjustment;
	bool IsSky;
	bool WasOn;       // RSQ: GITD was on at the last pass (a change re-lights every sector)
	// RSQ (2026-12-17, owner 01:10: "weather do outdoor sectors and gitd do indoor sectors when it comes to light level"):
	// DAYLIGHT FROM THE WEATHER. RSQ Environment says how bright the open sky is ("sky.light", permille: night, dusk, a
	// storm); the sky rooms' darkness is multiplied by it here, so DarkDoomZ stays the ONLY writer of light levels and
	// the rooms indoors are never touched by the weather. Only the sky rooms are rewritten when the daylight moves.
	double Day, OldDay;
	// RSQ (2026-12-17, owner 02:16, the Arcade Look): NIGHT INDOORS. rsqgd_nightin 0..1: how much of the night (and a storm's
	// dark) reaches the rooms indoors too. 0 keeps indoor rooms as your darkness made them; 1 darkens them as much as the
	// open sky. Still only DarkDoomZ writes the levels.
	double NightIn, OldNightIn;
	transient Service envSvc;
	transient bool envAsked;
	ui transient Service uiEnv;
	ui transient bool uiEnvAsked;

	double Daylight() {
		if (!envAsked) {
			envAsked = true;
			let it = ServiceIterator.Find("RSEnv_Service");
			Service sv;
			while (sv = it.Next()) if (sv.GetClassName() == 'RSEnv_Service') envSvc = sv;
		}
		if (!envSvc || (!rsqgd_daylight)) return 1.0;
		int v = envSvc.GetInt("sky.light");
		return v > 0 ? clamp(v / 1000.0, 0.2, 1.0) : 1.0;
	}

	override void WorldLoaded(WorldEvent e) {
		if(!ddz_lighting) {
			ThinkerIterator it = ThinkerIterator.Create ("Lighting");
			Lighting effect;
			while (effect = Lighting (it.Next ())) { effect.Destroy (); }
		}

		BaseLightLevels.Clear();
		for(int i = 0; i < Level.Sectors.Size(); i++) {
			BaseLightlevels.Push(Level.Sectors[i].LightLevel);
		}

		ChangeLighting();
	}

	// RSQ (GD16, 2026-11-16): the network event only when a setting it reads has moved (the shipped DarkDoomZ sent one
	// every tic), and once a second besides, so nothing can be missed
	ui int uiI[8]; ui double uiD[2];      // the ten settings as last seen (rebuild 2026-12-22: until then written into one text and compared, every tic)
	ui int uiAt;
	override void UiTick() {
		// RSQ: the weather's daylight is a setting it reads too (RSQ Environment, "sky.light")
		if (!uiEnvAsked) {
			uiEnvAsked = true;
			let it = ServiceIterator.Find("RSEnv_Service");
			Service sv;
			while (sv = it.Next()) if (sv.GetClassName() == 'RSEnv_Service') uiEnv = sv;
		}
		int day = (uiEnv && (rsqgd_daylight)) ? uiEnv.GetIntUI("sky.light") : 1000;
		int on = rsqgd_enabled ? 1 : 0;
		if (gametic < uiAt && uiI[0] == ddz_mode && uiI[1] == ddz_preset && uiI[2] == ddz_pregain && uiI[3] == ddz_postgain && uiD[0] == ddz_skymode
			&& uiI[4] == ddz_fog && uiI[5] == ddz_minlight && uiI[6] == on && uiI[7] == day && uiD[1] == rsqgd_nightin) return;
		uiI[0] = ddz_mode; uiI[1] = ddz_preset; uiI[2] = ddz_pregain; uiI[3] = ddz_postgain; uiD[0] = ddz_skymode;
		uiI[4] = ddz_fog; uiI[5] = ddz_minlight; uiI[6] = on; uiI[7] = day; uiD[1] = rsqgd_nightin;
		uiAt = gametic + 35;
		EventHandler.SendNetworkEvent("UpdateLights");
	}

	override void NetworkProcess(ConsoleEvent e) {
		if(e.Name == "UpdateLights") ChangeLighting();
	}

	void ChangeLighting() {
		// RSQ: GITD off -> DarkDoomZ off: the map's own light, no gains, no fog
		bool gitdOn = rsqgd_enabled;
		Mode = gitdOn ? ddz_mode : 0;
		Preset = ddz_preset;
		PreGain = gitdOn ? ddz_pregain : 0;
		PostGain = gitdOn ? ddz_postgain : 0;
		SkyMode = ddz_skymode;
		FogDensity = gitdOn ? ddz_fog : 0;
		MinLight = gitdOn ? ddz_minlight : 0;
		Day = Daylight();
		let ni = RSQGD_CvKeep.Find("rsqgd_nightin");
		NightIn = (ni && Day < 1.0) ? clamp(ni.GetFloat(), 0.0, 1.0) : 0.0;

		bool changed = (
			OldMode != Mode ||
			OldPreset != Preset ||
			OldPreGain != PreGain ||
			OldPostGain != PostGain ||
			OldSkyMode != Skymode ||
			OldFogDensity != FogDensity ||
			OldMinLight != MinLight ||
			WasOn != gitdOn);
		bool dayOnly = !changed && (Day != OldDay || NightIn != OldNightIn);   // RSQ: only the daylight moved: only the sky rooms
		bool allRooms = NightIn > 0 || OldNightIn > 0;                         //   (every room while Night Indoors is on or just went off)

		if (changed || dayOnly) {
			BaseAdjustment = 32 * Preset;
			let Sunk = RSQGD_Handler(EventHandler.Find("RSQGD_Handler"));   // RSQ
			for(int i = 0; i < BaseLightLevels.Size(); i++) {
				int BaseLightLevel = BaseLightLevels[i];
				BaseLightLevel += PreGain;

				IsSky = (level.Sectors[i].GetTexture(0) == skyflatnum ||
						 level.Sectors[i].GetTexture(1) == skyflatnum);
				if (dayOnly && !IsSky && !allRooms) continue;

				FinalAdjustment = BaseAdjustment;
				if(IsSky) { FinalAdjustment = int(FinalAdjustment * SkyMode); }

				// Link to graphing calculator depiction of different modes
				// https://www.desmos.com/calculator/v1ni4wftcg
				switch(Mode) {
					case 1: //subtract raw light level (simple fade)
						Level.Sectors[i].Lightlevel = BaseLightLevel - FinalAdjustment;
						break;
					case 2: //linear compression
						Level.Sectors[i].Lightlevel = int(BaseLightLevel * (1.0 - FinalAdjustment / 256.0));
						break;
					case 3: //clamp max brightness level
						Level.Sectors[i].Lightlevel = clamp(BaseLightLevel, 0, 256 - FinalAdjustment);
						break;
					case 4: //apply exponential gamma curve
						Level.Sectors[i].Lightlevel = int((256 - (FinalAdjustment ** (FinalAdjustment / 256))) * (BaseLightLevel / 256.0) ** (1 + (FinalAdjustment / (33 - (FinalAdjustment / 8)))));
						break;
					case 10: //DarkDoom Lite (fixed subtract mode)
						Level.Sectors[i].Lightlevel = BaseLightLevel - 96;
						break;
					case 11: //DarkDoom Classic (fixed subtract mode)
						Level.Sectors[i].Lightlevel = BaseLightLevel - 128;
						break;
					case 12: //DarkDoom Black (fixed subtract mode)
						Level.Sectors[i].Lightlevel = BaseLightLevel - 256;
						break;
					default: //disable
						Level.Sectors[i].Lightlevel = BaseLightLevel; //reset lightlevels
						break;
				}

				Level.Sectors[i].Lightlevel += PostGain;
				Level.Sectors[i].Lightlevel = max(Level.Sectors[i].Lightlevel, MinLight);
				// RSQ: the weather's daylight on the sky rooms (night, dusk, a storm), never below a faint 16
				if (IsSky && Day < 1.0) Level.Sectors[i].Lightlevel = max(16, int(Level.Sectors[i].Lightlevel * Day));
				// RSQ: Night Indoors: the rooms indoors take NightIn of the same darkening (never below MinLight)
				else if (!IsSky && NightIn > 0) Level.Sectors[i].Lightlevel = max(MinLight, int(Level.Sectors[i].Lightlevel * (1.0 - NightIn * (1.0 - Day))));

				double FinalFogDensity = FogDensity;
				if(IsSky) { FinalFogDensity *= SkyMode; }
				level.Sectors[i].SetFogDensity(max(int(FinalFogDensity), Sunk ? Sunk.DeepFog(i) : 0));   // RSQ: a hall's end keeps its own (deep.zs)
			}
		}
		OldMode = Mode;
		OldPreset = Preset;
		OldPreGain = PreGain;
		OldPostGain = PostGain;
		OldSkyMode = SkyMode;
		OldFogDensity = FogDensity;
		OldMinLight = MinLight;
		OldDay = Day;
		OldNightIn = NightIn;
		WasOn = gitdOn;
	}
}

class RSQGD_DDZ_OptionMenu : OptionMenu {
	override void Init(Menu parent, OptionMenuDescriptor desc) {
		super.Init(parent, desc);
		DontDim = true;
		DontBlur = true;
	}
}
