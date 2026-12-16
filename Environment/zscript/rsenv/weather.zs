// RSEnv Weather: Universal Rain and Snow v3 rebuilt for QuestZDoom 17.3 (review: Rain_and_Snow.md). Drops are engine
// particles whose whole fall is worked out when they spawn, 75% of them in a 120-degree cone ahead of the head; the sky is
// read from a per-sector table built once per map. No drop actors, no traces, no world events, nothing saved. The look and
// sound are presentation only (client RNG), so every machine can differ without a desync.

// One row of the old WTHRINFO, typed, built once per weather change. No string is read per tic.
class RSEnv_Precip
{
    TextureID texNear, texFar, texSplash;
    double perTic, speed, drift, driftAng, size, farScale, alpha, radius;
    Color  col, flash;
    int    style, flags;
    bool   splash, indoorsOnly, stormy, hasLoop;
    Sound  loop;

    static RSEnv_Precip Make(int kind, int inten)
    {
        if (kind <= 0 || kind > 4) return null;
        inten = clamp(inten, 0, 2);
        let d = new("RSEnv_Precip");
        d.radius = 768;
        d.alpha = 0.6;
        d.style = STYLE_Translucent;          // STYLE.md rule 8: water is not light
        d.flash = Color(255, 255, 255);
        if (kind == 1 || kind == 3)           // rain, blood rain
        {
            static const double wetRate[] = { 2, 7, 14 };
            d.texNear   = TexMan.CheckForTexture("RSENRN1", TexMan.Type_Any);
            d.texFar    = TexMan.CheckForTexture("RSENRN3", TexMan.Type_Any);
            d.texSplash = TexMan.CheckForTexture("RSENSPL", TexMan.Type_Any);
            d.speed = 40;                     // about 19 units a frame at 72 Hz: the streak art is that long (B6)
            d.size = 37;                      // a 24-unit square on a 1.2 pixel ratio (17_PARTICLES_FX 3.2)
            d.farScale = 2;
            d.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD;   // upright in the world; light is baked into col
            d.splash = true;
            d.perTic = wetRate[inten];
            d.stormy = inten == 2;
            if (kind == 1) d.col = Color(170, 190, 210);
            else { d.col = Color(150, 20, 20); d.flash = Color(255, 40, 40); }
            if (inten > 0) { d.loop = "rsenv/weather/rain"; d.hasLoop = true; }
        }
        else                                  // snow, ash
        {
            static const double dSpeed[] = { 4, 8, 12 };
            static const double dDrift[] = { 0.5, 2.5, 6 };
            static const double dRate[]  = { 0.5, 2, 6 };
            d.texNear = TexMan.CheckForTexture("RSENSNW", TexMan.Type_Any);
            d.texFar = d.texNear;
            d.farScale = 1;
            d.speed = dSpeed[inten];
            d.drift = dDrift[inten];
            d.driftAng = inten == 2 ? 25 : -1;          // a blizzard has one wind; lighter snow wanders
            d.perTic = dRate[inten];
            d.size = 10;
            d.flags = SPF_FULLBRIGHT;
            d.col = kind == 2 ? Color(235, 240, 250) : Color(90, 80, 75);
            d.indoorsOnly = (kind == 4 && inten == 0);   // the old MinAsh
            if (inten == 2) { d.loop = "rsenv/weather/wind"; d.hasLoop = true; }
        }
        return d;
    }
}

// The sound loops' source: no script tick, a -1 frame, not saved.
class RSEnv_SoundSource : Actor
{
    Default
    {
        Radius 0; Height 0;
        +NOBLOCKMAP +NOSECTOR +NOINTERACTION +DONTBLAST +NOTONAUTOMAP
    }
    States { Spawn: TNT1 A -1; Stop; }
}

class RSEnv_WeatherHandler : StaticEventHandler
{
    const FRONT_SHARE = 0.75;   // share of drops put in the cone ahead of the head
    const CONE        = 60.0;   // half-angle of that cone, degrees
    const MIN_DIST    = 48.0;   // 1.4 m at 34 units a metre: no streaks at arm's length (B5)
    const LOD_DIST    = 288.0;  // past this one particle carries three streaks
    const SPLASH_DIST = 320.0;
    const MAX_SPLASH  = 48;
    const VIEW_SLOPE  = 1.1;    // about 48 degrees up: the top of the headset's view
    const MAX_RISE    = 384.0;  // never start higher than the old mod did

    RSEnv_Precip def;
    int curKind, curInten;
    Array<int> secKind;          // 0 roof, 1 open sky, 2 open sky needing the slow floor test
    Array<double> skyBox;        // x0 y0 x1 y1 per sky sector
    int refresh;
    bool skyNear, camOut;
    Array<double> spX, spY, spZ;
    Array<int> spT;
    RSEnv_SoundSource snd;
    int flashIn, flashT, thunderIn;

    override void WorldLoaded(WorldEvent e)
    {
        BuildCaches();
        spX.Clear(); spY.Clear(); spZ.Clear(); spT.Clear();
        curKind = -1;                                   // read the cvars on the first tic
        flashT = thunderIn = 0;
        // a saved game brings back the old source (and its loop): only one may play
        let it = ThinkerIterator.Create("RSEnv_SoundSource");
        Actor old;
        while (old = Actor(it.Next())) old.Destroy();
        snd = RSEnv_SoundSource(Actor.Spawn("RSEnv_SoundSource", (0, 0, 0)));
    }

    override void WorldTick()
    {
        if (level.isFrozen()) return;
        Actor cam = players[consoleplayer].camera;     // presentation only: nothing below is read back
        if (!cam) return;
        if (secKind.Size() != level.Sectors.Size()) BuildCaches();
        if ((level.maptime & 7) == 0) Every8(cam);
        if (flashT > 0) flashT--;
        if (!def) return;
        if (skyNear || def.indoorsOnly) SpawnDrops(cam);
        if (spT.Size() > 0) RunSplashes();
        if (def.stormy) Storm();
    }

    override void RenderUnderlay(RenderEvent e)
    {
        if (flashT <= 0 || automapactive || !def) return;
        double a = flashT >= 4 ? 0.10 : 0.03 * flashT;    // 1 tic up, 3 down (STYLE.md rule 6)
        Screen.Dim(def.flash, a, 0, 0, Screen.GetWidth(), Screen.GetHeight());
    }

    // ---- caches ----

    private int KindOf(Sector s)
    {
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

    private bool Open(Vector2 xy)
    {
        return secKind[level.PointInSector(xy).Index()] != 0;
    }

    private Color Lit(Color c, Sector s)                // the sector light baked in: fullbright skips per-eye light gathering
    {
        double f = clamp(s.lightlevel / 255.0, 0.2, 1.0); // follows DarkDoomZ's darkening, never quite black
        return Color(int(c.r * f), int(c.g * f), int(c.b * f));
    }

    private void Every8(Actor cam)
    {
        if (rsenv_weather != curKind || rsenv_weather_intensity != curInten)
        {
            curKind = rsenv_weather;
            curInten = rsenv_weather_intensity;
            def = RSEnv_Precip.Make(curKind, curInten);
            flashIn = 35;
            if (snd)
            {
                if (def && def.hasLoop) snd.A_StartSound(def.loop, CHAN_5, CHANF_LOOPING, 0.6 * LoopVol(), ATTN_NONE);
                else snd.A_StopSound(CHAN_5);
            }
        }
        int n = secKind.Size();
        for (int j = 0; j < 64 && n > 0; j++)           // a sky that ACS changes is picked up within n/64 x 8 tics
        {
            refresh = (refresh + 1) % n;
            secKind[refresh] = KindOf(level.Sectors[refresh]);
        }
        camOut = n > 0 && secKind[cam.CurSector.Index()] != 0;
        if (def) skyNear = SkyWithin(cam.pos.xy, def.radius);
        if (snd && def && def.hasLoop) snd.A_SoundVolume(CHAN_5, (camOut ? 0.6 : 0.25) * LoopVol());   // muffled under a roof
    }

    // ---- the hot path ----

    private void SpawnDrops(Actor cam)
    {
        int n = int(def.perTic * clamp(rsenv_weather_amount, 0.0, 2.0) + cfrandom[RSEnv](0.0, 0.999));
        if (n <= 0) return;
        double yaw = cam.Angle;                         // follows the HMD yaw (27_VR_LAYER 1.7)
        double eyeZ = cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.5;

        FSpawnParticleParams p;
        p.style = def.style;
        p.flags = def.flags;
        p.accel = (0, 0, 0);
        p.sizestep = 0;
        p.startalpha = def.alpha;
        p.fadestep = 0;                                 // constant alpha, pops out on landing (STYLE.md rule 5)
        p.startroll = 0; p.rollvel = 0; p.rollacc = 0;

        for (int i = 0; i < n; i++)
        {
            bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
            double a = front ? yaw + cfrandom[RSEnv](-CONE, CONE) : cfrandom[RSEnv](0.0, 360.0);
            double d = cfrandom[RSEnv](MIN_DIST, def.radius);
            Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
            Sector s = level.PointInSector(xy);
            int k = secKind[s.Index()];
            if (def.indoorsOnly ? (k != 0) : (k == 0)) continue;

            double ceilZ = s.ceilingplane.ZatPoint(xy);
            double floorZ = (k == 2) ? s.NextLowestFloorAt(xy.x, xy.y, ceilZ - 1) : s.floorplane.ZatPoint(xy);
            double top = min(ceilZ - 2, eyeZ + min(MAX_RISE, 32 + d * VIEW_SLOPE));
            double fall = top - floorZ;
            if (fall < 16) continue;
            int life = int(fall / def.speed) + 1;

            Vector3 v = (0, 0, -def.speed);
            if (def.drift > 0)
            {
                double da = def.driftAng >= 0 ? def.driftAng : cfrandom[RSEnv](0.0, 360.0);
                Vector2 dv = Actor.AngleToVector(da, def.drift);
                if (!Open(xy + dv * life))              // would drift under a roof: shorten once, then give up
                {
                    life /= 2;
                    if (life < 4 || !Open(xy + dv * life)) continue;
                }
                v.xy = dv;
            }

            bool far = d > LOD_DIST;
            p.texture = far ? def.texFar : def.texNear;
            p.size = far ? def.size * def.farScale : def.size;
            p.color1 = Lit(def.col, s);
            p.lifetime = life;
            p.pos = (xy, top);
            p.vel = v;
            level.SpawnParticle(p);                     // no SPF_REPLACE: at a full pool rain yields to everything

            if (def.splash && front && d < SPLASH_DIST && spT.Size() < MAX_SPLASH)
            {
                spX.Push(xy.x); spY.Push(xy.y); spZ.Push(floorZ); spT.Push(level.maptime + life);
            }
        }
    }

    private void RunSplashes()
    {
        int now = level.maptime;
        FSpawnParticleParams p;
        p.texture = def.texSplash;
        p.style = def.style;
        p.flags = SPF_FULLBRIGHT;
        p.lifetime = 4;
        p.size = def.size * 0.4;
        p.sizestep = def.size * 0.1;
        p.vel = (0, 0, 0); p.accel = (0, 0, 0);
        p.startalpha = def.alpha; p.fadestep = 0;
        p.startroll = 0; p.rollvel = 0; p.rollacc = 0;
        for (int i = spT.Size() - 1; i >= 0; i--)
        {
            if (spT[i] > now) continue;
            Vector2 xy = (spX[i], spY[i]);
            p.pos = (xy, spZ[i] + 2);
            p.color1 = Lit(def.col, level.PointInSector(xy));
            level.SpawnParticle(p);
            int last = spT.Size() - 1;                  // swap-remove; entries above i were already looked at
            spX[i] = spX[last]; spY[i] = spY[last]; spZ[i] = spZ[last]; spT[i] = spT[last];
            spX.Pop(); spY.Pop(); spZ.Pop(); spT.Pop();
        }
    }

    private void Storm()                                // the clap follows its flash (B3)
    {
        if (--flashIn <= 0)
        {
            flashIn = crandom[RSEnv](15 * TICRATE, 30 * TICRATE);
            if (camOut && rsenv_lightning) flashT = 4;
            thunderIn = crandom[RSEnv](10, 90);
        }
        if (thunderIn > 0 && --thunderIn == 0 && snd)
            snd.A_StartSound("rsenv/weather/thunder", CHAN_7, CHANF_OVERLAP, (camOut ? 1.0 : 0.5) * clamp(rsenv_thunder_vol, 0.0, 1.0), ATTN_NONE);
    }

    // the loop's volume: rain or wind, as the old mod's two sliders
    private double LoopVol()
    {
        if (!def) return 1.0;
        return clamp(def.loop == "rsenv/weather/wind" ? rsenv_wind_vol : rsenv_rain_vol, 0.0, 1.0);
    }

    // the old mod's Next Weather / Next Intensity keys
    override void NetworkProcess(ConsoleEvent e)
    {
        if (e.Player != consoleplayer) return;
        if (e.Name ~== "RSEnvNextWeather") { let c = CVar.FindCVar("rsenv_weather"); if (c) c.SetInt((c.GetInt() + 1) % 5); }
        else if (e.Name ~== "RSEnvNextIntensity") { let c = CVar.FindCVar("rsenv_weather_intensity"); if (c) c.SetInt((c.GetInt() + 1) % 3); }
    }
}
