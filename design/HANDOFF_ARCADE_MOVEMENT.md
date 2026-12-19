# Handoff: a new lane, the arcade movement system (2026-12-19)

**Owner, 01:03:** "im unwilling to proceed further on GBOVR without first scoping an arcade movement system. so, handoff
for new lane. arcadey movement system. i do not know what this means. i have my engine survey online repo, and i'm not
sure else how to phrase this."

**The lane's job is to SCOPE, not to build.** It turns "arcadey movement" into a short, owner-approved definition: what
the player does, how it feels, what it pays into, and the smallest prototype that proves it. No code until the owner
approves the scope. GBOVR's player abilities (design/GBOVR_GAMEPLAY.md 7.2) wait on this lane.

**Read before anything:** RSQ_EngineSurvey's `CLAUDE.md`: never start subagents or background workers without the owner's
plain yes (on 2026-12-08, 45 agents took his plan from 33% to 97% in an hour). Do the work yourself, one step at a time.

---

## 1. What "arcade movement" could mean: put these to the owner first

He does not have the words yet, so give him short, concrete choices (a line each, a game he may know), and let him pick or
mix. Each is a different system:

| | What it is | Feels like |
|---|---|---|
| **A. A moveset** | New verbs: dash, air dash, slide, wall run, double jump, ledge grab, backstep | Doom Eternal, Ultrakill, Titanfall 2; ZMovement (Ivory Duke) on GZDoom |
| **B. Flow that pays** | Movement feeds the score: air time, kills while airborne or sliding, never touching the ground, a style meter that drains when you stand still | Tony Hawk, Ultrakill's style rank, Bulletstorm |
| **C. Movement as a resource** | Limited charges (2 dashes) refilled by kills, glory-kill-style; slow-mo to hang in the air and aim | Doom Eternal's dash charges, Max Payne |
| **D. Traversal and set pieces** | Time attack on known maps, launch pads, routes, checkpoints; rooms built to stay airborne | Speedrun maps, Sonic, the Big Fourth's time attack |
| **E. Body moves (VR)** | The body is the input: duck to slide, arm-swing to sprint, a hop gesture | Sprint Vector, Gorn |

Owner's own earlier words that point the way (design/ARCADE_MECHANICS_DECK.md, the DDR entry): "movement = style. We design
expanded movesets to keep us in the air: dashes, wall runs; the hookshot and whip help here too. Certain events / set
pieces need constant slowmo so we can stay in the air while targeting what we need." And design/BIG_FOURTH_ARCADE.md:
"time attack ... we may need movement mechanics to get the most from it, maybe movement mechanics that support the whole
system." Read both: that is A + B + C, with D later.

## 2. What the series already moves (inventory it before proposing anything)

| Mod | Movement it already has | Where |
|---|---|---|
| Grapple | Hook a wall: thrown to it, snapped up a ledge. Hook a monster: fly in, kick, thrown up, hook the next. **Double jump** (a jump press in the air). Keeps momentum (`player.keepmomentum`) | Grapple/zscript/rsqgr/core.zs (double jump ~1145-1161, keepmomentum ~268) |
| SlowMo | World at a fraction of speed; **Crisis Dive**: a leap with the world at 1/10, hang time x1.5 | SlowMo/README.md |
| QuestSaber | Force Push / Pull; a high jump while the saber is equipped (owner 12-18: equipped only) | QuestSaber/README.md |
| Whip | The crack throws nearby monsters up; a swing hits a 120-degree arc | Whip/README.md |
| Melee | Kicks, shoves, headlock throws | Melee/README.md |
| DistanceGrab | A carried barrel slows the stick hard (mass) | DistanceGrab/README.md |
| Brutal Doom 22 | Sprint on its own stamina (the `UsedStamina` item, not the pawn's `stamina`) | brutal22test6 |
| Comfort | "Double Jump Always" and "Force Jump" are taught in the Training Room | design/COMFORT_DEFAULTS.md |
| RSQ Score | Families already named for this: **Style** and **Daring** | Score/README.md |

## 3. What the engine allows (RSQ_EngineSurvey, QZD_17.3; every claim there is cited to file:line)

- **`surveys/09_MOVEMENT.md` is this lane's main source.** Verdict: the whole player movement loop (PlayerThink,
  MovePlayer, CheckJump, CheckCrouch, ApplyAirControl) is ZScript, virtual, overridable: every mechanic is script work.
  It already designs ground dash, air dash, slide, backstep, wall run (with a real wall normal from LineTrace) and double
  jump (§4.1-4.7), the smallest prototype (§6), and ten open questions (§7).
- **Two traps that kill prototypes silently** (09 §0): VR wipes ground velocity every tic unless
  `player.keepmomentum = true` is re-asserted each tic; `A_ChangeVelocity` on the player does nothing by default (write
  `Vel` directly).
- **The one hard wall:** script cannot change view pitch, roll or yaw in VR (the headset overwrites them). No dash roll,
  no wall-run bank. Feedback is haptics (`A_QuakeEx` drives each controller separately, camera shake off by default:
  `surveys/99_OVERLOOKED.md` §1a), screen blends, sound, the gun.
- **Physics:** `surveys/26_PHYSICS.md` (friction, gravity per actor, speed caps, the player's per-tic order).
- **Input:** `surveys/21_INPUT.md` (three controller keys are free in every default state) and design/CONTROLS_MAP.md (what the series already binds).
- **Who owns the player class** (09 §7 Q5): Brutal Doom 22's player is `Doomer`, a DECORATE PlayerPawn replacing
  DoomPlayer; BD22 VR Reloaded 3.0.6.1 defines no player class (checked 2026-12-19). So a movement mod can subclass
  `Doomer` in ZScript and own MovePlayer (cleanest, one owner only), or work through an Inventory's DoEffect beside it
  (weaker: it can push after MovePlayer, not change it). Decide this in the scope.
- **Which engine:** the series targets stock QuestZDoom 17.3 (the survey's engine). The owner also has UZDXREMA, his own
  engine, where engine work is authorized (view, physics, anything). Ask which this system lives on; the answer changes
  the ceiling.

## 4. What it must plug into (so it is arcade, not just movement)

- **RSQ Score:** Style / Daring rows for air kills, dash kills, wall-run kills, time off the ground, chains of moves.
- **SlowMo:** hang time; set pieces in constant slow-mo (the owner's DDR note).
- **Grapple and Whip:** already movement; the new verbs must chain with them (hook -> kick -> air dash -> hook).
- **Big Fourth time attack** (design/BIG_FOURTH_ARCADE.md) and the Training Room (teach each verb).
- **GBOVR:** movement player upgrades (more dash charges, longer wall run, air-kill XP) wait for this scope.
- **RSQ Monsters' colour tiers:** lethal; movement is the defence (dodge windows, i-frames on a dash?).
- **Comfort:** design/COMFORT_DEFAULTS.md (every verb needs a comfort setting; blink or fade variants per 09 §1).

## 5. What the lane hands back to the owner (the deliverable)

One page, design/ARCADE_MOVEMENT_SCOPE.md:
1. The definition he picked (from section 1), in his words.
2. Three to five core verbs, each: the physical input (body or button), what it does, its limit (charges, cooldown, meter).
3. The input map (free keys from 21_INPUT; no clash with CONTROLS_MAP).
4. How each verb pays (Score rows, GBOVR, SlowMo) and how it chains with Grapple / Whip.
5. Comfort plan per verb.
6. Engine and ownership: QZD 17.3 or UZDXREMA; Doomer subclass or Inventory; netplay stance.
7. The smallest prototype (09 §6) and how it is proven on the rig (tools/rig, a probe like TestRig/gbovr) and in the
   headset.
8. A cost estimate for building it, and a cheaper first step.

## 6. Questions to ask the owner in the first message (short, one screen)

1. Which of A-E (section 1), or which mix?
2. Buttons or body? (Duck to slide needs `vr_crouch_use_button 0`: 09 §7 Q7.)
3. Charges and cooldowns, or free movement paid for by the score?
4. QuestZDoom 17.3 for the series, or UZDXREMA?
5. Single player only, or must it work in netplay?
6. Is it one mod (RSQ Movement) or does it live in Grapple / SlowMo?

## 7. State of the repos at handoff

- RSQ_UBQSeries main at `9945b1eef` plus this file. GBOVR (Gun Bonsai VR) current: map clear bonus, one kill per monster,
  respec, starting player levels, Max Health; rig-tested in the owner's load order (TestRig/gbovr/README.md).
- Owner decision 12-19 00:55: **legendaries split by hand** (design/GBOVR_GAMEPLAY.md §6): the buying hand gets it; a
  third replaces that hand's. Work is in BD22 VR Reloaded (RSLD records) and RSQ Miniboss's kiosk; not started.
- The rig: tools/rig/bin (QuestZDoom 17.3, Linux). Gun Bonsai for the rig: TestRig/gbovr/build_gunbonsai.sh. The owner's
  real load order is his D: rotation folder; the BD22 VR Reloaded copy in that repo's pk3/ folder (42 MB) is older than his
  (45 MB) and still needs the voxel pack. Compile-check every pk3 before sending it.
