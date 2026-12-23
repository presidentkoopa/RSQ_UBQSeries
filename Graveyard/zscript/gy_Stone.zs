/* Copyright Alexander 'm8f' Kromm (mmaulwurff@gmail.com) 2020
 *
 * This file is a part of Graveyards.
 *
 * Graveyards is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later
 * version.
 *
 * Graveyards is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR
 * A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * Graveyards.  If not, see <https://www.gnu.org/licenses/>.
 *
 * --- Modified by presidentkoopa for the RSQ Edition, 2026 (GPLv3 too): pop-in, idle bounce, a culled grave light,
 * gold stones, Living Stones, RSQ Miniboss's heartbeat, the look read the same on every machine (netplay), the obituary
 * as words over the stone and a brighter gold candle (2026-11-11). ---
 */

class gy_Stone : Actor
{

  Default
  {
    Radius 16;
    Height 1;
    Gravity 1000;
  }

  void setObituary(String obituary)
  {
    _obituary = obituary;
  }

  // RSQ Edition (2026-11-16, check GY2 / GY11): the key it was spawned under (gy_EventHandler.sendKey), so a reload keeps
  // the stones already standing and the store's cap can take the oldest one off the map.
  void setKey(String key) { _key = key; }
  String getKey() const { return _key; }

  // the stones standing for these keys go (the store's cap took their records); returns how many
  static
  int removeKeyed(Array<String> keys)
  {
    if (keys.Size() == 0) { return 0; }
    int n = 0;
    let it = ThinkerIterator.Create("gy_Stone");
    gy_Stone s;
    while (s = gy_Stone(it.Next()))
    {
      if (s._key != "" && keys.Find(s._key) != keys.Size()) { s.Destroy(); n++; }
    }
    return n;
  }

  // RSQ Edition (2026-11-06, owner 19:59): kind 2 = an RSQ Score life spent: the same stone tinted gold (TRNSLATE
  // gy_gold), its light gold, steadier (a third of the flicker) and slightly larger (x1.25). Kind 1 is the stone as it was.
  void setKind(int kind)
  {
    _kind = kind;
    _tintNow = -1;
    _lastRadius = -1;
  }

  override
  void PostBeginPlay()
  {
    Super.PostBeginPlay();

    _spawnTime  = level.time;
    _lastRadius = -1;

    // Per-stone phase, derived from position instead of random(): every client
    // spawns these from the same net event, so a positional seed keeps them
    // identical everywhere without touching the play RNG.
    int seed     = abs(int(pos.x * 3 + pos.y * 7 + pos.z * 11));
    _phaseOffset = seed % 360;

    // A whole graveyard restores on one tic at map load, so scatter the pops
    // over ~1s. A grave from a live death (well past load) pops instantly.
    _popinDelay = (level.time < 35) ? (seed % 35) : 0;

    readConfig();

    // 2026-12-12 code read: the candle lights are chosen again next tic, so a new stone near you lights at once
    let h = gy_EventHandler(EventHandler.Find("gy_EventHandler"));
    if (h != NULL) { h.rankSoon(); } else { _lightPick = true; }

    if (_cfgAnim && _cfgPopin)
    {
      _base   = MIN_SCALE;
      scale.x = MIN_SCALE;
      scale.y = MIN_SCALE;
    }
    else
    {
      _base = 1.0;
    }
  }

  override
  void Tick()
  {
    Super.Tick();

    // Cvars are re-read on a stagger rather than every tic: 50 graves x 11
    // lookups x 35Hz is a lot of hashing for settings that change by hand.
    if (--_cfgTimer <= 0) { readConfig(); }

    if (_cfgAnim)
    {
      animate();
    }
    else if (scale.x != 1.0 || scale.y != 1.0)
    {
      _base   = 1.0;
      scale.x = 1.0;
      scale.y = 1.0;
    }

    updateLight();
    updateTint();
    // RSQ Edition: the stone itself lights on RSQ Miniboss's beat (seen past the light's cull)
    bBright = pulseEnv() > 0.35;
    if (_cfgDebugPop && _cfgPopin && level.time - _spawnTime - _popinDelay < POPIN_TICS + 2 && level.time - _spawnTime >= _popinDelay)
    {
      Console.Printf("RSQ Graveyard: pop t%d stone %s age %d scale %.4f", level.time, _key, level.time - _spawnTime - _popinDelay, _base);
    }
  }

  // RSQ Edition (owner 2026-11-11, "Words over the stone"): Use shows the obituary as billboard words over the stone for about
  // 4 s, in RSQ VisualRewards' words (RSQVR_Service "word.hold" / its fade when the anchor goes, asked by name). A second
  // Use refreshes them. Without VisualRewards, or with its Monster Words row off on this machine, the console line as before.
  override
  bool Used(Actor user)
  {
    // the console line only on the user's own machine (check 11-16 GY10: it printed on every machine in a netgame)
    if (!showWords() && user != NULL && user.player != NULL && user.player == players[consolePlayer]) { Console.Printf("%s", _obituary); }
    return Super.Used(user);
  }

  // asks the words; false when this machine's player will not see them (no VisualRewards, or its Monster Words off)
  private
  bool showWords()
  {
    let svc = ServiceIterator.Find("RSQVR_Service").Next();
    if (svc == NULL || svc.GetInt("loaded") != 1) { return false; }

    if (_words == NULL || _words.bDestroyed)
    {
      _words = gy_StoneWords(Spawn("gy_StoneWords", pos, NO_REPLACE));
      if (_words == NULL) { return false; }
    }
    _words.life = gy_StoneWords.WORD_TICS;

    // top to bottom: who, the killer, the date, the map time. The words stack upward in the order asked, so ask bottom first.
    Array<String> txt;
    Array<int>    col;
    Array<double> size;
    obituaryLines(txt, col, size);
    for (int i = txt.Size() - 1; i >= 0; i--) { svc.GetInt("word.hold", txt[i], col[i], size[i], _words); }

    let c = CVar.GetCVar("rsqvr_words", players[consolePlayer]);
    return c == NULL || c.GetBool();
  }

  // m8f's obituary ("Here lies <name>, killed by <killer>.\n<date time>\n<map time>"; a gold stone's "Here <name> lost a
  // life, killed by <killer>.\n<map time>") as short upper-case lines, wrapped at WRAP characters
  private
  void obituaryLines(out Array<String> txt, out Array<int> col, out Array<double> size)
  {
    Array<String> parts;
    _obituary.Split(parts, "\n");
    if (parts.Size() == 0) { return; }
    String head = parts[0];
    if (head.Length() > 0 && head.Mid(head.Length() - 1) == ".") { head = head.Left(head.Length() - 1); }
    String who = head, killer = "";
    int k = head.IndexOf(", killed by ");
    if (k >= 0) { who = head.Left(k); killer = head.Mid(k + 12); }
    int top = (_kind == 2) ? COL_GOLD : COL_NAME;
    wrapInto(who, top, BIG_W, txt, col, size);
    if (killer != "") { wrapInto("KILLED BY " .. killer, COL_KILLER, BIG_W, txt, col, size); }
    for (int i = 1; i < parts.Size(); i++)
    {
      String l = parts[i];
      if (l == "") { continue; }
      if (l.IndexOf("-") < 0) { l = "MAP TIME " .. l; }   // the date has dashes; the map time does not
      wrapInto(l, COL_SMALL, SMALL, txt, col, size);
    }
  }

  private static
  void wrapInto(String s, int rgb, double sz, out Array<String> txt, out Array<int> col, out Array<double> size)
  {
    s = s.MakeUpper();
    while (s.Length() > WRAP)
    {
      int cut = -1;
      for (int i = WRAP; i > 0; i--) { if (s.Mid(i, 1) == " ") { cut = i; break; } }
      String line = (cut > 0) ? s.Left(cut) : s.Left(WRAP);
      s = (cut > 0) ? s.Mid(cut + 1) : s.Mid(WRAP);
      txt.Push(line); col.Push(rgb); size.Push(sz);   // every line, a repeated one too (check 11-16 GY12)
    }
    if (s != "") { txt.Push(s); col.Push(rgb); size.Push(sz); }
  }

  const WRAP       = 20;    // characters a line (the date and time, 19, stay one line)
  const BIG_W      = 0.45;  // VisualRewards word sizes (1 = its monster words, 6 map units tall): you read these from Use
  const SMALL      = 0.3;   // range (about 50 map units), not across a room
  const COL_NAME   = 0xE8E0C8;   // bone white
  const COL_GOLD   = 0xFFC840;   // a gold stone's first line
  const COL_KILLER = 0xE04838;   // blood red
  const COL_SMALL  = 0xB4B4B4;   // grey
  private gy_StoneWords _words;

// private: ////////////////////////////////////////////////////////////////////////////////////////

  // ---- pop-in, then a slow idle squash & stretch ----
  private
  void animate()
  {
    int age = level.time - _spawnTime;

    if (_cfgPopin)
    {
      if (age < _popinDelay)
      {
        // waiting its turn - stay tiny so the pop reads cleanly when it fires
        _base   = MIN_SCALE;
        scale.x = MIN_SCALE;
        scale.y = MIN_SCALE;
        return;
      }

      int popAge = age - _popinDelay; // time since THIS stone's pop began
      if (popAge < POPIN_TICS)
      {
        _base = popScale(popAge / POPIN_TICS);
      }
      else
      {
        _base = 1.0;
      }
    }
    else
    {
      _base = 1.0;
    }

    // gy_bounce_speed is degrees per tic, so the default 1.5 is a ~7 second
    // breath - slow enough to read as "alive", not as a wobble.
    double squash = _cfgAmount * sin((level.time + _phaseOffset) * _cfgSpeed);

    scale.x = _base * (1.0 - squash);
    scale.y = _base * (1.0 + squash);
  }

  // THE POP (check 11-16 GY1: the old curve multiplied the 35% overshoot by an ease-out still below 1 while the sine was
  // large, and peaked at 1.0009; the README promises "a bounce of up to 35% past full"; owner 11-16: bring it back). From
  // MIN_SCALE (never 0: NEW-GY1, the first tic drew at scale 0) it eases out up to POP_PEAK at POP_UP of the way, then
  // settles to full size in a damped swing: a dip just under full (about 6%) and back to exactly 1 at the end, no jump.
  const POP_PEAK = 1.35;
  const POP_UP   = 0.35;
  static
  double popScale(double t)
  {
    t = clamp(t, 0.0, 1.0);
    if (t < POP_UP)
    {
      double u = t / POP_UP;
      return MIN_SCALE + (POP_PEAK - MIN_SCALE) * (1.0 - (1.0 - u) * (1.0 - u));
    }
    double u = (t - POP_UP) / (1.0 - POP_UP);
    return 1.0 + (POP_PEAK - 1.0) * (1.0 - u) * (1.0 - u) * cos(u * 270.0);
  }

  // ---- Heavily culled grave light, with a smooth fade in/out ----
  // The light only exists inside the cull distance, but instead of snapping on
  // at the boundary it ramps a 0..1 level up (in range) or down (out), and the
  // attached radius tracks it. The light actor is only removed once the fade
  // hits 0, so crossing the cull edge reads as a candle brightening or dimming.
  private
  void updateLight()
  {
    // 2026-12-12 code read: and only while it is one of the nearest LIT_MAX stones (rankLights); one past them fades out
    // as it does at the cull edge
    bool inRange = _cfgLight && _lightPick && (nearestPlayerDist(true) <= _cfgCull);

    double target = inRange ? 1.0 : 0.0;
    if      (_lightFade < target) { _lightFade = min(target, _lightFade + FADE_STEP); }
    else if (_lightFade > target) { _lightFade = max(target, _lightFade - FADE_STEP); }

    if (_lightFade <= 0.0)
    {
      if (_hasLight)
      {
        RSQGY_FakeLights.Remove(self, 'gy_grave_light');
        RSQGY_FakeLights.Remove(self, 'gy_gold_core');
        _hasLight   = false;
        _lastRadius = -1;
      }
      return;
    }

    double env = pulseEnv();
    double grow = PULSE_GROW * env;
    int radius = int(_cfgRadius * (_kind == 2 ? GOLD_RADIUS : 1.0) * _lightFade * flicker() * (1.0 + grow));
    if (radius < 1) { radius = 1; }

    Color lc = lightColor();
    if (env > 0)
    {
      // the beat leans the candle to the heartbeat's colour, at full brightness on the beat
      double w = PULSE_MIX * env;
      lc = Color(255, int(lc.r + (_pulseCol.r - lc.r) * w), int(lc.g + (_pulseCol.g - lc.g) * w), int(lc.b + (_pulseCol.b - lc.b) * w));
    }
    // Re-attaching the same light id overwrites it, which is how the fade
    // animates - but skip the call on tics where nothing actually moved.
    if (_hasLight && radius == _lastRadius && lc == _lastColor) { return; }
    _lastColor = lc;

    RSQGY_FakeLights.Attach(self, 'gy_grave_light'
                 , DynamicLight.PointLight
                 , lc
                 , radius
                 , 0
                 , DynamicLight.LF_ATTENUATE
                 , (0, 0, 24)
                 );

    // RSQ Edition (2026-11-11, owner: "brighter / warmer glow"): a gold stone's candle has a second, smaller light on the
    // same spot, so the glow round the stone is twice as strong (one light is capped at full colour)
    if (_kind == 2)
    {
      RSQGY_FakeLights.Attach(self, 'gy_gold_core', DynamicLight.PointLight, lc, max(1, int(radius * GOLD_CORE)), 0, DynamicLight.LF_ATTENUATE, (0, 0, 24));
    }

    _hasLight   = true;
    _lastRadius = radius;
  }

  // ---- 2026-12-12 code read: AT MOST LIT_MAX CANDLE LIGHTS ----------------------------------------------------------------
  // Every stone within the cull (640) re-attached its light nearly every tic (the flicker and Living Stones move the radius
  // and colour each tic), and deaths cluster, so one room could hold dozens of moving dynamic lights, each drawn twice in
  // VR (a gold stone two). Now gy_EventHandler calls this once a second (and the tic after a stone appears): the nearest
  // LIT_MAX stones in their cull get the light, the rest fade theirs out as at the cull edge. The lit ones look exactly as
  // before (every tic). A lit stone counts LIT_KEEP units nearer, so two stones at about the same distance do not trade the
  // light back and forth. Play data only (the nearest player in the game), so every machine picks the same stones.
  const LIT_MAX  = 12;
  const LIT_KEEP = 48.0;
  static
  void rankLights()
  {
    Array<gy_Stone> best;
    Array<double>   bd;
    let it = ThinkerIterator.Create("gy_Stone");
    gy_Stone s;
    while (s = gy_Stone(it.Next()))
    {
      s._lightPick = false;
      if (!s._cfgLight) { continue; }
      double d = s.nearestPlayerDist(true);
      if (d > s._cfgCull) { continue; }
      if (s._hasLight) { d -= LIT_KEEP; }
      if (best.Size() >= LIT_MAX && d >= bd[best.Size() - 1]) { continue; }
      if (best.Size() >= LIT_MAX) { best.Pop(); bd.Pop(); }
      int k = best.Size();
      best.Push(s); bd.Push(d);
      while (k > 0 && bd[k - 1] > d) { best[k] = best[k - 1]; bd[k] = bd[k - 1]; k--; }
      best[k] = s; bd[k] = d;
    }
    for (int i = 0; i < best.Size(); i++) { best[i]._lightPick = true; }
  }
  private bool _lightPick;   // one of the nearest LIT_MAX (rankLights)

  // ---- RSQ Edition (owner 2026-11-06): RSQ MINIBOSS'S HEARTBEAT --------------------------------------------------------
  // While a miniboss fight waits to be called in, RSQ Miniboss beats RSQ Glow In The Dark's map glow red (lub-dub, every 45 tics)
  // and asks gy_RSQService "stones.pulse" on each beat with the same colour and length: every stone's candle swells (radius up
  // to x1.6) and leans to that colour (85% at the beat), fading over the beat's length, as the map's glow does.
  static int PulseAll(int rgb, double secs)
  {
    int n = 0;
    let it = ThinkerIterator.Create("gy_Stone");
    gy_Stone s;
    while (s = gy_Stone(it.Next())) { s.pulse(rgb, secs); n++; }
    if (gy_bones_debug != 0) { Console.Printf("RSQ Graveyard t%d: miniboss heartbeat %06x %.2f s: %d stone%s pulse", level.maptime, rgb & 0xFFFFFF, secs, n, n == 1 ? "" : "s"); }
    return n;
  }

  void pulse(int rgb, double secs)
  {
    _pulseCol = Color(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255);
    _pulseAt  = level.time;
    _pulseLen = max(1, int((secs > 0 ? secs : 0.25) * 35));
  }

  private
  double pulseEnv() const
  {
    if (_pulseLen <= 0) { return 0.0; }
    int age = level.time - _pulseAt;
    if (age < 0 || age >= _pulseLen) { return 0.0; }
    double t = 1.0 - double(age) / _pulseLen;
    return t * t;
  }

  // Two out-of-step sines instead of random(): a candle wobble rather than
  // white noise, and no RNG draws on any tic.
  private
  double flicker() const
  {
    if (!_cfgFlicker) { return 1.0; }

    double t = level.time + _phaseOffset;
    double amp = (_kind == 2) ? 0.08 * GOLD_FLICKER : 0.08;
    return 1.0 + amp * (0.6 * sin(t * 13.0) + 0.4 * sin(t * 29.0 + 47.0));
  }

  private
  Color lightColor() const
  {
    int b = clamp(_cfgBright, 0, 255);
    if (_cfgLiving)
    {
      Vector3 c = livingRgb();
      return Color(255, int(c.x * b / 255.0), int(c.y * b / 255.0), int(c.z * b / 255.0));
    }
    // RSQ Edition: gold. 2026-11-11 (owner: "brighter / warmer glow"): a quarter brighter than the grey candle (red full at
    // the default 210) and a deeper amber, almost no blue (was b, 0.80 b, 0.15 b: the grey candle's brightness)
    if (_kind == 2) { return Color(255, min(255, int(b * 1.25)), min(255, int(b * 0.80)), int(b * 0.08)); }
    return Color(255, b, int(b * 0.72), int(b * 0.42)); // warm candle tone
  }

  // ---- RSQ Edition (owner 2026-11-06 20:06): LIVING STONES (gy_living, ON since 2026-11-16, owner) ---------------------
  // Each stone's light colour and its tint breathe like RSQ Score's "Score:" label (its hud.zs LabelColor, copied here so
  // nothing depends on Score being loaded): pulse = 0.5 + 0.5 * sin(ms * 0.18 deg), one breath every 2 s, from calm blue
  // (110,170,230) to warm (250,240,140). A gold stone (an RSQ Score life spent) breathes inside its own gold range, deep
  // (200,135,25) to bright (255,230,110), so the two kinds stay apart. "Living Stones Mode" (gy_living_mode): Uniform,
  // every stone together; Wave, a sequence across the stones by their distance from you (a breath per 512 map units);
  // Chaos, each stone its own pace (0.55x to 1.6x) and starting point (Score's per-letter hash, seeded by the stone's
  // place). The light stays the one candle light (only its colour changes); the tint is one of 8 steps per kind (trnslate.txt
  // gy_lb0..7 / gy_lg0..7), set only when the step changes.
  private
  double livingPulse() const
  {
    double ms    = level.time * (1000.0 / 35.0);
    double phase = 0.0;
    double rate  = 1.0;
    if (_cfgLivingMode == 1)
    {
      double d = nearestPlayerDist(false);
      if (d < BIG) { phase = -d * (360.0 / 512.0); }
    }
    else if (_cfgLivingMode == 2)
    {
      int idx = abs(int(pos.x * 3 + pos.y * 7 + pos.z * 11)) % 1000;
      double v1 = sin(idx * 78.233 + 12.9898) * 43758.5453, v2 = sin(idx * 39.346 + 11.135) * 24634.6345;
      rate  = 0.55 + 1.05 * (v1 - floor(v1));
      phase = 360.0 * (v2 - floor(v2));
    }
    return 0.5 + 0.5 * sin(ms * 0.18 * rate + phase);
  }

  private
  Vector3 livingRgb() const
  {
    double p = livingPulse();
    if (_kind == 2) { return (200 + 55 * p, 135 + 95 * p, 25 + 85 * p); }
    return (110 + 140 * p, 170 + 70 * p, 230 - 90 * p);
  }

  private
  void updateTint()
  {
    int want = 0;                                        // 0 none, 1 gold, 10..17 living blue, 20..27 living gold
    if (_cfgLiving)
    {
      // UNIFORM: ONE PULSE WORKED OUT, GIVEN TO ALL (owner's pick 2026-12-23; codereads/Graveyard.md step 5). In Uniform
      // (mode 0) the pulse hangs on the map's clock alone, so the first stone of the tic works it out and the others
      // take it from the handler. The other modes hang on the stone's own place: worked out by each, as before.
      double lp2;
      if (_cfgLivingMode == 0 && _eh)
      {
        if (_eh.uniAt != level.time + 1) { _eh.uniAt = level.time + 1; _eh.uniPulse = livingPulse(); }
        lp2 = _eh.uniPulse;
      }
      else { lp2 = livingPulse(); }
      want = (_kind == 2 ? 20 : 10) + clamp(int(lp2 * 8), 0, 7);
    }
    else if (_kind == 2) { want = 1; }
    // (2026-12-22: the kept copy, read with the other settings every 17 to 29 tics, in place of a lookup by name in
    // every stone every tic for a test switch that is never on)
    if (_cfgLiving && _cfgDebugPop && (level.time % 10) == 0)
    {
      Color lc = lightColor();
      Console.Printf("RSQ Graveyard: living stone kind %d mode %d t%d pulse %.2f tint step %d light %d %d %d",
        _kind == 2 ? 2 : 1, _cfgLivingMode, level.time, livingPulse(), want % 10, lc.r, lc.g, lc.b);
    }
    if (want == _tintNow) { return; }
    _tintNow = want;
    if (want == 0)      { Translation = Default.Translation; }
    else if (want == 1) { A_SetTranslation('gy_gold'); }
    else                { A_SetTranslation(String.Format("gy_l%s%d", want >= 20 ? "g" : "b", want % 10)); }
  }

  // SETTINGS READ ONCE A SECOND FOR ALL STONES (owner's pick 2026-12-23, written without a run; work order item 17,
  // codereads/Graveyard.md step 2). Every stone looked its twelve settings up by name every 17 to 29 tics. The first
  // stone to ask in a second reads them and leaves them with the map's gy_EventHandler; every other stone asking in
  // that second copies them from there (the same player's settings: lookPlayer). A changed setting reaches every stone
  // within about two seconds; it was under one.
  private transient gy_EventHandler _eh;
  private
  void readConfig()
  {
    if (!_eh) { _eh = gy_EventHandler(EventHandler.Find("gy_EventHandler")); }
    int lp  = lookPlayer();
    int now = level.time + 1;
    if (_eh && _eh.cfgAt > 0 && now >= _eh.cfgAt && now - _eh.cfgAt < 35 && _eh.cfgLook == lp)
    {
      _cfgAnim = _eh.cfgAnim; _cfgPopin = _eh.cfgPopin; _cfgAmount = _eh.cfgAmount; _cfgSpeed = _eh.cfgSpeed;
      _cfgLight = _eh.cfgLight; _cfgFlicker = _eh.cfgFlicker; _cfgRadius = _eh.cfgRadius; _cfgBright = _eh.cfgBright;
      _cfgCull = _eh.cfgCull; _cfgLiving = _eh.cfgLiving; _cfgLivingMode = _eh.cfgLivingMode; _cfgDebugPop = _eh.cfgDebugPop;
      _cfgTimer = 17 + (_phaseOffset % 13);
      return;
    }
    _cfgAnim    = boolCvar ("gy_anim_enabled" , true);
    _cfgPopin   = boolCvar ("gy_popin_enabled", true);
    _cfgAmount  = floatCvar("gy_bounce_amount", 0.05);
    _cfgSpeed   = floatCvar("gy_bounce_speed" , 1.5);
    _cfgLight   = boolCvar ("gy_light_enabled", true);
    _cfgFlicker = boolCvar ("gy_light_flicker", true);
    _cfgRadius  = intCvar  ("gy_light_radius" , 72);
    _cfgBright  = intCvar  ("gy_light_bright" , 210);
    _cfgCull    = intCvar  ("gy_light_cull"   , 640);
    _cfgLiving     = boolCvar("gy_living", true);
    _cfgLivingMode = intCvar ("gy_living_mode", 0);
    _cfgDebugPop   = intCvar ("gy_living_debug", 0) != 0;
    if (_eh)
    {
      _eh.cfgAt = now; _eh.cfgLook = lp;
      _eh.cfgAnim = _cfgAnim; _eh.cfgPopin = _cfgPopin; _eh.cfgAmount = _cfgAmount; _eh.cfgSpeed = _cfgSpeed;
      _eh.cfgLight = _cfgLight; _eh.cfgFlicker = _cfgFlicker; _eh.cfgRadius = _cfgRadius; _eh.cfgBright = _cfgBright;
      _eh.cfgCull = _cfgCull; _eh.cfgLiving = _cfgLiving; _eh.cfgLivingMode = _cfgLivingMode; _eh.cfgDebugPop = _cfgDebugPop;
    }

    // stagger the next refresh so the graves don't all re-read on one tic
    _cfgTimer = 17 + (_phaseOffset % 13);
  }

  // RSQ Edition (2026-11-10), NETPLAY: the scale, tint, brightness and light set here are play state, saved with the
  // game, so they must come out the same on every machine. They used to follow each machine's own player (his settings,
  // his distance), which differs from machine to machine. Now every machine reads one player's settings, the
  // arbitrator's (user cvars travel in his userinfo, so every machine sees the same values), and the candle and Wave
  // mode go by the nearest player in the game. Alone, that is you, as before; in a netgame the host's look applies to all.
  static
  int lookPlayer()
  {
    if (Net_Arbitrator >= 0 && Net_Arbitrator < MAXPLAYERS && playeringame[Net_Arbitrator]) { return Net_Arbitrator; }
    for (int i = 0; i < MAXPLAYERS; i++) { if (playeringame[i]) { return i; } }
    return 0;
  }

  // the distance to the nearest player in the game (3D or across the map), BIG when there is none
  private
  double nearestPlayerDist(bool in3D) const
  {
    double best = BIG;
    for (int i = 0; i < MAXPLAYERS; i++)
    {
      if (!playeringame[i] || players[i].mo == NULL) { continue; }
      double d = in3D ? Distance3D(players[i].mo) : Distance2D(players[i].mo);
      if (d < best) { best = d; }
    }
    return best;
  }

  // Every cvar read goes through these: GetCVar returns NULL for a cvar that
  // isn't registered (older install, cvarinfo overridden by another pk3), and
  // calling GetFloat() on that NULL is a VM abort.
  private
  bool boolCvar(Name name, bool defaultValue) const
  {
    let c = CVar.GetCVar(name, players[lookPlayer()]);
    return (c != NULL) ? c.GetBool() : defaultValue;
  }

  private
  double floatCvar(Name name, double defaultValue) const
  {
    let c = CVar.GetCVar(name, players[lookPlayer()]);
    return (c != NULL) ? c.GetFloat() : defaultValue;
  }

  private
  int intCvar(Name name, int defaultValue) const
  {
    let c = CVar.GetCVar(name, players[lookPlayer()]);
    return (c != NULL) ? c.GetInt() : defaultValue;
  }

  const POPIN_TICS = 24.0;
  const MIN_SCALE  = 0.05;
  const BIG        = 1e9;
  const FADE_STEP  = 0.05; // 20 tics (0.57 s) from dark to full

  const PULSE_GROW = 0.6;
  const PULSE_MIX  = 0.85;
  private Color  _pulseCol;
  private int    _pulseAt;
  private int    _pulseLen;

  private String _obituary;
  private String _key;       // RSQ Edition (2026-11-16): the key it was spawned under
  private bool   _cfgDebugPop;
  private int    _kind;      // RSQ Edition: 0/1 a death, 2 a Score life spent (gold)
  private int    _tintNow;   // the tint set (updateTint); -1 none chosen yet
  private Color  _lastColor;
  private bool   _cfgLiving;
  private int    _cfgLivingMode;
  const GOLD_RADIUS  = 2.2;    // 2026-11-11: was 1.25 (owner: a gold candle that reads at a glance)
  const GOLD_FLICKER = 0.33;
  const GOLD_CORE    = 0.5;    // the gold candle's second light, its radius against the first

  private int    _spawnTime;
  private int    _phaseOffset;
  private int    _popinDelay;
  private double _base;

  private bool   _hasLight;
  private double _lightFade;  // 0..1, smooth in/out so the cull edge never pops
  private int    _lastRadius; // last radius actually attached, -1 for none

  private int    _cfgTimer;
  private bool   _cfgAnim;
  private bool   _cfgPopin;
  private double _cfgAmount;
  private double _cfgSpeed;
  private bool   _cfgLight;
  private bool   _cfgFlicker;
  private int    _cfgRadius;
  private int    _cfgBright;
  private int    _cfgCull;

} // class gy_Stone

// RSQ Edition (2026-11-11): the obituary words' anchor, a stone's height over its foot (RSQ VisualRewards draws held words
// above an actor's top). It goes after WORD_TICS, and the words fade with it (VisualRewards fades a held word whose actor
// is gone). Nothing else: no sprite, no collision.
class gy_StoneWords : Actor
{
  const WORD_TICS = 140;   // 4 s
  // VisualRewards puts held words at 1.1 x the actor's height + 10: 18 sets the bottom line just over the tall stones' tops
  int life;
  Default { Radius 1; Height 18; +NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; RenderStyle "None"; }
  override void Tick() { if (--life <= 0) { Destroy(); } }
  States { Spawn: TNT1 A -1; Stop; }
}

class gy_Stone0 : gy_Stone { States { Spawn: gy_t a -1; Stop; } }
class gy_Stone1 : gy_Stone { States { Spawn: gy_t b -1; Stop; } }
class gy_Stone2 : gy_Stone { States { Spawn: gy_t c -1; Stop; } }
class gy_Stone3 : gy_Stone { States { Spawn: gy_t d -1; Stop; } }
