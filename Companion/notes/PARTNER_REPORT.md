# PARTNER REPORT: Rip Van Tear

**Read this first.**

- **Tags.** `[SOURCE]` = I read it in the source. `[SECONDHAND]` = someone else reported it. `[GUESS]` = my own reasoning, including any number I converted, calculated or reused for a new purpose.
- **"excerpt"** beside a tag means I read a search-engine extract of that page, not the whole page.
- **How the sources were read.** I read Ellie pp. 432-433 and 438-441, the Dragon Age chapter, the God of War article and all program code directly. The rest of the Ellie chapter, the Guild Wars 2 and CryEngine chapters and the Left 4 Dead settings page came through a reading tool that returns detailed notes. I checked its Ellie notes against the real pages and they matched.
- **Who is who.** In rules and tables, "me", "my" and "I" mean you, the player, as in your brief. "I read", "I found" and "I could not open" are the researcher.
- **Units.** 1 Doom unit = 4 cm, 35 tics = 1 second. For Counter-Strike and Left 4 Dead I use 1 unit = 2.5 cm, which is my own conversion `[GUESS]`.
- **What is finished.** Part B is the strongest. Parts A and C are partly done: several games you named gave no developer source. Parts D to G are thin. Section 7 lists every gap.

---

# 1. The ten findings that matter most

1. **Score every action, in bands.** *Dragon Age: Inquisition* did this for three computer-controlled allies: following is worth 0, a basic attack 10, attacks 20-40, support 25-45, reactions 50-70. The highest score wins. This is the closest published match to Rip, and it replaces his fixed list without throwing his actions away. [SOURCE: pp. 373-377][dai]

2. **What I do not see did not happen.** Both Ellie and Atreus were balanced around what the player *notices*. Ellie's shots did no damage when the player would not see the hit. Atreus failed when he sensibly took his own half of the battlefield, because players thought he was doing nothing. [SOURCE: Ellie pp. 439-440][ellie] [SECONDHAND: Atreus][atreus]

3. **Do not weaken his bullets.** Naughty Dog refused to change Ellie's damage because it makes a character feel broken: if I need three shots, he needs three. They controlled *when* his hits count instead. [SOURCE: p. 439][ellie]

4. **Match what I am doing to a monster.** Atreus became good when he extended the player's own move: launched enemies he juggled, pinned enemies he kept pinned. Rip should stagger what I am shooting, not finish it. [SECONDHAND][atreus]

5. **Every kindness needs a long timer.** Ellie gave one playtester ammo every minute, and it made the gift worthless. [SOURCE: p. 438][ellie]

6. **Never warn me about something I cannot then see.** Ellie's early warnings pointed at enemies who had already ducked away, and it made *her* look stupid. This applies directly to Rip's pointing. [SOURCE: p. 441][ellie]

7. **Give him one danger number.** I found no published formula that fits. Section 2.3 has one built from Doom's own attack code: *how many seconds could my friend stand still and live?*

8. **Stop him flip-flopping in three ways.** A 25% bonus for the action he is already doing [SOURCE][curv]; do not switch target unless the new one is under 70% of the distance of the old one [SOURCE][csh]; and a minimum time in each action `[GUESS]`.

9. **He can find good places to stand with about one line trace per tic.** Throw out bad spots with free maths first, trace only the survivors. That order is CryEngine's advice. [SOURCE: pp. 352-353][tps] The budget is mine `[GUESS]`.

10. **Close beats clever.** Naughty Dog first planned independent adult partners, and it always felt like they were abandoning the player. Keep him near, visible and out of my line of fire. [SOURCE: p. 439][ellie]

---

# 2. HIS BRAIN, AS YOU WOULD BUILD IT

## 2.1 Four layers

| Layer | What it does | How often | Traces |
|---|---|---|---|
| **Reflex** | Dodge, get out of my way, do not shoot me | Every tic | None new; uses stored results |
| **Senses** | List of monsters, who aims at whom, danger number, what I have claimed | Every 9 tics (0.26 s), spread over the tics | Sight checks from a queue, see 2.8 |
| **Decision** | Scores all actions, picks one | Every 7 tics (0.2 s), and at once when something big happens | None |
| **Place** | Scores spots to stand | Every 18 tics (0.5 s) | 16 per round, 2 per tic |

All rates are `[GUESS]`, set near these real ones:

| Bot | Rate | Source |
|---|---|---|
| Counter-Strike bots | Move 30 times a second, full thinking 10 times a second | [SOURCE: bot.h][csbot] |
| ZetaBot (Doom) | Moves every tic, thinks every 4th tic (0.11 s) | [SOURCE: ZScript.zs, TickToThink][zeta] |
| F.E.A.R. | Re-picks its goal only when the plan breaks, finishes, or something asks for it | [SOURCE: AIGoalMgr.cpp, SelectRelevantGoal][fear] |
| F.E.A.R. squad activities (two files) | Every 0.5 s (18 tics) | [SOURCE: AIActivityGetToCover.cpp][fear] |

**Big events that force a decision at once** `[GUESS]`: I go down, he takes 20 or more damage, his target dies, an arch-vile starts its attack, I start a reload below 50 health, the danger number crosses a band.

## 2.2 How a score is made

**Step 1: the band.** Every action belongs to one band and can never leave it.

| Band | Points | Origin |
|---|---|---|
| Follow | 0 | [SOURCE: p. 377][dai] |
| Idle life | 1-8 | `[GUESS]`, added |
| Basic shooting | 10 | [SOURCE: Table 31.1, p. 374][dai] |
| Attack | 20-40 | [SOURCE: Table 31.1][dai] |
| Support | 25-45 | [SOURCE: Table 31.1][dai] |
| Reaction | 50-70 | [SOURCE: Table 31.1][dai] |
| Must do | 80-100 | `[GUESS]`, added for "down" and "friend down" |

**Step 2: the place inside the band.** Each action has 2 to 5 inputs. Turn each into 0 to 1, bend it with a curve, multiply them together. Any 0 kills the action, so check the cheap ones first. [SOURCE: pp. 168, 172][gw2]

**Step 3: repair the multiplying.** Multiplying many numbers unfairly punishes actions with more inputs: four good inputs of 0.8 give only 0.41. The published fix:

- Let *f* = 1 − (1 ÷ number of inputs).
- Replace each input *x* with *x* + (1 − *x*) × *f* × *x*.
- Four inputs of 0.8 then give 0.72. [SOURCE for the formula: Behavior.cs][curv]; the example is my arithmetic `[GUESS]`.

**Step 4: final score** = bottom of the band + (width of the band × the result). `[GUESS]`, my way of joining the two published systems.

**Step 5: stay with it.** Multiply the *inside-the-band* part of the current action by 1.25, capped at the top of its band. The 1.25 is [SOURCE: EditWidgetBehaviorScoring.cs][curv]. Applying it only inside the band is `[GUESS]`; it means a reaction can always interrupt an attack.

**Step 6: ties.** The sources give no tie rule. Use: the current action wins; otherwise the one used least recently. `[GUESS]`

### Curves worth copying

| Curve | Formula | Used for | Source |
|---|---|---|---|
| Danger rises fast, then flattens | y = 1 − (x − 1)⁴ | How dangerous the ground here is | [SOURCE: p. 170][gw2] |
| Fine for a long time, then stop | y = 1 − x⁶ | How long I have been doing this | [SOURCE: p. 170][gw2] |
| Not yet, not yet, now | y = x⁵ | Cooldown running out | [SOURCE: p. 170][gw2] |
| Need for help | y = (1 − health fraction)² | Handing health, covering | `[GUESS]` |

## 2.3 The danger number (0 to 100)

I found no published danger formula that fits Doom. The nearest real ones:

- **Counter-Strike bots** only count heads. They are "outnumbered" when friends seen in the last 3 seconds are fewer than enemies minus one. [SOURCE: cs_bot.cpp, cs_bot_vision.cpp][csbot]
- **ZetaBot** only uses distance ÷ monster health. [SOURCE: ZScript.zs, targetPriority][zeta]

**The idea** `[GUESS]`: work out how much damage per second is coming at me if I stand still, then how long I would last.

**Points per monster** `[GUESS]`. I calculated these from the original game's attack code, 200,000 simulated seconds each. Bullet monsters include their real chance to hit. Missile monsters are multiplied by 0.35 (0.5 for revenants, whose rockets steer) because a moving player dodges most of them.

| Monster | At 256 u (10 m) | At 512 u (20 m) | At 1024 u (41 m) |
|---|---|---|---|
| Zombieman | 1.2 | 0.3 | 0.1 |
| Shotgun guy | 4 | 1 | 0.5 |
| **Chaingunner, while firing** | **20** | **11** | **6** |
| Imp | 1.3 | 1.2 | 1.2 |
| Cacodemon | 2.3 | 2.1 | 2.0 |
| Hell knight, baron | 3.4 | 3.1 | 3.1 |
| Revenant | 7 (it punches when this close) | 7 | 7 |
| Mancubus | 7 | 4 | 4 |
| Arachnotron, while firing | 30 | 30 | 30 |
| Arch-vile | 25 | 17 | 17 |
| Cyberdemon | 34 | 24 | 24 (rocket blast not counted) |
| Demon, spectre, lost soul | 8 inside 128 u (5.1 m), else 0 | 0 | 0 |

If your mod changes monsters, measure instead: add up the damage each monster class really deals and divide by the time it was awake and in view. Start from this table and move 10% of the way toward the measured value after each fight. `[GUESS]`

**Multiply each monster's points by** `[GUESS]`:

| Condition | Factor |
|---|---|
| Aiming at me or at Rip | 1.0 |
| Awake, aiming at nobody yet | 0.5 |
| Fighting another monster | 0.1 |
| Has no clear line to either of us | 0.4 |
| Ninth-worst monster and beyond | 0.25 (they block each other) |

**Then:**

- **Incoming** = the sum.
- **Life** = my health + the damage my armour would absorb.
- **Seconds left** = Life ÷ Incoming.
- **Danger = 100 × 5 ÷ (5 + seconds left).**
- Add 10 if my gun is empty or reloading, and 10 if I have under 20% ammo for every good gun. Cap at 100.
- Let it rise at once, but fall by at most 10 points a second, so he does not relax between two volleys.

**Checked on example fights** (my arithmetic):

| Fight | Incoming | At 100 life | At 50 life | At 25 life |
|---|---|---|---|---|
| 6 imps at 20 m | 6.9 a second | 26 | 41 | 58 |
| 2 chaingunners at 20 m and 4 imps at 10 m | 27 a second | 58 | 73 | 84 |
| Arch-vile, 2 revenants, 4 imps at 20 m | 36 a second | 64 | 78 | 88 |

**Bands** `[GUESS]`:

| Danger | Name | What changes in him |
|---|---|---|
| 0-25 | Easy | Holds back, lets me play, shoots mainly what is behind me |
| 25-50 | Working | Normal fighting |
| 50-70 | Hard | Kill limits off, closer to me, no idle life, no showing off |
| 70-100 | Falling apart | Full strength, covers me, calls the retreat |

Run it a second time with *his* life to get his own danger. Same formula, no extra traces.

## 2.4 Which monster he shoots

Score each monster every 9 tics (0.26 s). All points are `[GUESS]` unless marked.

| Input | Points |
|---|---|
| Kill-first value (table below) | 0 to 40 |
| Is about to hit me: melee monster within 192 u (7.7 m), or attack already started | +25 |
| Is aiming at me | +20 |
| Is aiming at him | +10 |
| Is outside my view (more than 60° off my head) | +15 |
| Close to him: full inside 256 u (10 m), zero at 1024 u (41 m) | 0 to +15 |
| He has already hurt it | +5 |
| **I have claimed it** (see 2.5) | −40 × claim |
| It is fighting another monster | −30 |
| He has no clear shot | not allowed |
| I am in, or within 12° of, his line of fire | not allowed |

| Kill-first value | Monster |
|---|---|
| 40 | Arch-vile |
| 30 | Chaingunner, arachnotron |
| 28 | Pain elemental |
| 25 | Revenant |
| 20 | Mancubus, shotgun guy within 384 u (15 m) |
| 15 | Cyberdemon, spider mastermind (they take too long; hurt them only when the small ones are gone) |
| 10 | Hell knight, baron, cacodemon |
| 5 | Imp, demon, zombieman, lost soul |

The order follows the player sources in C5; the points are mine.

**Switching.** Keep the current target unless a new one is closer than 70% of the current one's distance [SOURCE: cs_bot.h, IsSignificantlyCloser][csh], **or** scores at least 1.25 times as much `[GUESS]`, **or** an arch-vile appears. Minimum 0.5 s (18 tics) on a target `[GUESS]`.

**Losing sight.** Counter-Strike bots chase an unseen enemy after 2 to 4 seconds, sooner if aggressive. [SOURCE: cs_bot_attack.cpp][csatk] Rip's 5-second memory is fine. He should *aim at the last place he saw it* for the first 2 seconds instead of dropping it. `[GUESS]`

## 2.5 How he knows which monsters are mine

Every monster carries a **claim** from 0 to 1. Update every 9 tics. No traces needed. `[GUESS]` throughout.

| What I do | Claim changes by |
|---|---|
| My gun points within 6° of it | +0.25 |
| My head points within 12° of it | +0.10 |
| I damaged it | set to 1.0 |
| I threw it in the air, or staggered it | set to 1.0 |
| I am moving toward it (within 25° of my movement) | +0.10 |
| None of the above | × 0.85 (halves in about 1 s, 38 tics) |

- **0.6 or more: mine.** He leaves it, or helps me with it (2.7).
- **0.3 to 0.6: shared.** He may shoot it only if it is aiming at me.
- **Below 0.3: his.**

**Tie-break by side.** Draw a line from me through the middle of all awake monsters. He takes the side he is standing on. Recompute every 35 tics (1 s) and change sides only if he has clearly crossed over (more than 64 u, 2.6 m). `[GUESS]`

**Why this is not just "split the field":** real people do divide it, but Atreus became invisible to players when he did. [SECONDHAND][atreus] So he takes his half *from a place I can see*, and once every 10 to 20 seconds he helps with a monster of mine.

## 2.6 His actions

25 actions. "Least" is the shortest time he stays in it. "Wait" is the cooldown after it. **Every time here is `[GUESS]`** unless marked. "Danger" is mine, "his danger" is his own.

### Must do (80-100)

| # | Action | Inputs | Least | Wait |
|---|---|---|---|---|
| 1 | Down (his own fall) | His health is 0 | Until picked up | none |
| 2 | Pick my friend up | I am down × way is walkable × (1 − enemies within 192 u (7.7 m) of me ÷ 6) | Until done | none |
| 3 | Clear the ground round my fallen friend | I am down × 3 or more enemies within 192 u (7.7 m) | 1 s (35 tics) | none |

### Reaction (50-70)

| # | Action | Inputs | Least | Wait |
|---|---|---|---|---|
| 4 | Dodge | Time until the missile hits him, under 0.7 s (24 tics) | 0.3 s (10 tics) | 0.3-1 s (10-35 tics), as Counter-Strike bots do [SOURCE][csatk] |
| 5 | Break sight of an arch-vile | It is casting at him × nearest corner reachable in time | Until out of sight | none |
| 6 | Shield block | Hit coming, no room to dodge | 0.5 s (18 tics) | 6 s (210 tics) |
| 7 | Knock a monster off me | Melee monster within 96 u (3.8 m) of me × outside my view or my health under 50% | 0.4 s (14 tics) | 8 s (280 tics) |
| 8 | Cover my reload | I am reloading × danger over 25 | My whole reload | none |
| 9 | Fall back together | See C4 | 3 s (105 tics) | 45 s (1575 tics) |
| 10 | Move out of my line of fire | He is within 12° of my gun line and nearer than what I aim at | 0.4 s (14 tics) | none |

### Support (25-45)

| # | Action | Inputs | Least | Wait |
|---|---|---|---|---|
| 11 | Hand me health | (1 − my health)² × danger under 50 × within 256 u (10.2 m) | Until done | **90 s (3150 tics)** |
| 12 | Hand me ammo | My best gun under 25% × danger under 50 | Until done | **90 s (3150 tics)** |
| 13 | Point at what is behind me | Enemy outside my view × coming at me × *still visible if I turn* | 1.2 s (42 tics) | 12 s (420 tics), and 30 s (1050 tics) for the same monster type |
| 14 | Watch my back | More than 25% of awake monsters are behind me, or I am in a doorway | 2 s (70 tics) | none |
| 15 | Hold a doorway | Danger over 50 × a doorway within 256 u (10.2 m) × most enemies on one side | 4 s (140 tics) | 10 s (350 tics) |
| 16 | Keep a monster staggered for me | My claim is 0.6 or more × it is tough (300 health or more) | 1 s (35 tics) | 10 s (350 tics) |

### Attack (20-40)

| # | Action | Inputs | Least | Wait |
|---|---|---|---|---|
| 17 | Focus on a kill-first monster | Kill-first value of 25 or more × clear shot | 1 s (35 tics) | none |
| 18 | Grenade | 5 or more enemies in a 128 u (5 m) circle × none claimed by me × I am 256 u (10.2 m) or more away | 0.8 s (28 tics) | 20 s (700 tics) |
| 19 | Kick or punch | His target within 80 u (3.2 m) × it has under 150 health | 0.5 s (18 tics) | 5 s (175 tics) |
| 20 | Make monsters fight each other | Two different kinds in a line × danger under 50 | 2 s (70 tics) | 15 s (525 tics) |
| 21 | Reload | Counter-Strike rule: no enemy seen for 3 s (105 tics) and 60% or less left [SOURCE][csw]; or empty | His whole reload | none |

### Basic, idle and follow

| # | Action | Score | Least | Wait |
|---|---|---|---|---|
| 22 | Shoot his target | 10 | 0.5 s (18 tics) | none |
| 23 | Fist bump | 8, after a fight that peaked over 50 danger, me within 96 u (3.8 m) and looking at him | 1.5 s (53 tics) | 180 s (6300 tics) |
| 24 | Idle life (check gun, look round, stretch) | 1 to 6 | 2 s (70 tics) | see E4 |
| 25 | Follow | 0 [SOURCE: p. 377][dai] | none | none |

**Shared limit on kindness** `[GUESS]`: at most one of actions 11, 12, 16 and 23 every 30 seconds. Ellie's gifts, throws and rescues all sat on "really long" timers, but no length was published. [SOURCE: pp. 438, 442][ellie]

## 2.7 How much he is allowed to kill

- **Target share** `[GUESS]`: 25 to 35% of the last 20 kills while danger is under 50.
- **Over 35%:** he stops finishing. He shoots to stagger, takes tough monsters rather than weak ones, and prefers those I cannot see.
- **Under 20%:** he takes the next kill, *in my view*.
- **Danger over 50:** limit off. **Over 70:** full strength.
- **At least one kill I can see every 20 seconds** of real fighting. Ellie's shots were allowed to land when the player had not seen her hit anyone recently. [SOURCE: p. 440; the 20 s (700 tics) is GUESS][ellie]
- **Keep his current last-point-of-health rule**, but only for monsters with a claim of 0.6 or more, and drop it as soon as that monster starts an attack on me. `[GUESS]`

**Should his unseen bullets do nothing, as Ellie's did?** I would not. In VR I can turn my head in a fraction of a second and see a monster take a full burst unharmed. Make him *choose* harmless targets instead. `[GUESS]`

## 2.8 Where he stands

**When to look for a new spot** `[GUESS]`: every 18 tics (0.5 s) in a fight, every 35 tics (1 s) otherwise, and at once if a monster gets a clear line to him while his health is under 50%.

**1. Make 21 candidates.** `[GUESS]`
- 8 around me at 160 u (6.4 m), 8 around me at 288 u (11.5 m).
- 4 from the trail I walked, 64, 128, 192 and 256 u back (2.6, 5.1, 7.7 and 10.2 m). These are always reachable, which matters because he cannot find his own way.
- The spot he is on now.

**2. Throw out the bad ones with free checks (no traces).**

| Reject if | Origin |
|---|---|
| Floor there is more than 24 u (1 m) higher or lower than a step can manage, or the ceiling is under 56 u (2.2 m) | `[GUESS]` |
| Closer than 64 u (2.6 m) to me | `[GUESS]`, see E3 |
| In front of my gun: within 12° of my aim | CryEngine also forbids the player's line of fire [SOURCE: pp. 350-351][tps]; 12° is `[GUESS]` |
| Between me and the only way out | `[GUESS]` |
| Closer to the nearest enemy than to him | CryEngine's "can I get there first" test [SOURCE: p. 348][tps] |

**3. Score the rest with free maths**, keep the best 8. `[GUESS]`

| Input | Weight |
|---|---|
| Distance to me: best at 160-256 u (6.4-10 m) | 3 |
| Crossfire: angle between me and him, seen from the target. Best at 45-90° | 3 |
| Inside my view, 25 to 55° off to one side | 2 |
| Covers my blind side: he can face what is behind me | 2 × share of enemies behind me |
| His gun's best distance to the target | 2 |
| Same side of me as now | 1 |
| Height: 24 to 128 u (1-5.1 m) above the enemies | 1 |
| On my trail (known safe to walk) | 1, rising to 4 when danger is over 70 |
| He is already there | × 1.25 on the total |

**4. Trace only the best 8, two traces each.**
- From me to the spot, at chest height. Blocked means he would be in another room: reject. Naughty Dog used rays the same way to keep Ellie on the player's side of doors and fences. [SOURCE: pp. 433-434][ellie]
- From the spot to his main target. Clear is +3 when he wants to shoot. Blocked is +3 when he is reloading or under 40% health.

**The cost:** 16 traces per half second, about one per tic. `[GUESS]`

**The sight queue** `[GUESS]`: keep one list of awake monsters within 1024 u. Check 3 per tic: his target and mine first, then round the list. With 100 monsters every one is refreshed about once a second. Use the stored answer everywhere; never trace the same pair twice in a tic.

**Worst case, everything together** `[GUESS]`: 3 for the sight queue, 2 for spots, 2 for the ray fan = 7 traces in a tic, whether there are 10 monsters or 100. If that is too many, cut the sight queue to 2 first.

### Finding doorways and corners with no markers

`[GUESS]`, but it borrows Naughty Dog's method of sending a fan of rays out from the player, joining neighbouring hits into edges and **keeping the result** as the player moves. [SOURCE: pp. 435-436][ellie]

- Cast a fan of 16 rays from me at chest height, 512 u (20 m) long, 2 per tic.
- Recast only when I have moved 64 u (2.6 m). Counter-Strike bots recompute their entry points after 50 of their own units. [SOURCE: cs_bot_update.cpp][csupd]
- **Doorway:** one or two neighbouring rays run far, and the rays on both sides stop short, with a gap of 64 to 192 u (2.6 to 7.7 m).
- **Corner:** two neighbouring rays differ in length by more than 128 u (5 m). The corner is at the end of the short one.
- **Open ground:** 12 or more rays run past 384 u (15 m).
- Remember every doorway found on this map. The next visit is free.

## 2.9 Moving

- Speeds: walk when near, run at middle distance, sprint only when far. Let the animation speed stretch by up to 25% so he does not twitch between walking and running. [SOURCE: p. 434][ellie]
- Use a gap between "start" and "stop". ZetaBot starts following past 300 u (12 m) and stops under 60 u (2.4 m). [SOURCE][zeta] For Rip: start at 160 u (6.4 m), stop at 112 u (4.5 m). `[GUESS]`
- Do not run past me unless his spot is bad. [SOURCE: p. 434][ellie]
- **Doom's speed changes what "far" means.** Counter-Strike players run 250 units a second [SOURCE: cs_bot_follow.cpp][csfol], about 6 m/s. A Doom marine at 8 to 16 u a tic does 11 to 22 m/s. A distance copied from another shooter is two to three times "shorter" in time here. That is why I use wider spacing than the sources. `[GUESS]`

---

# 3. THE 15 CHANGES, RANKED

Difficulty: **S** = a day or less, **M** = several days, **L** = weeks. All `[GUESS]`.

| # | Change | What you would see | What it needs | Hard? |
|---|---|---|---|---|
| 1 | **Danger number** (2.3) | He relaxes in easy fights and turns serious in bad ones | Points table, target of each monster, my health and armour | S |
| 2 | **Banded scores instead of the fixed list** (2.2, 2.6) | He stops doing silly things at bad moments, such as handing over ammo mid-swarm | Rewriting the top of his decision code; the actions stay | M |
| 3 | **Claims** (2.5) | He leaves your monster and takes the one you ignored | Your head and gun angles, monster list. No traces | S |
| 4 | **Cover my reload and low health** (C4) | You reload; he steps up beside you and fires faster | Knowing your reload; one action | S |
| 5 | **Kill share tied to danger** (2.7) | You get the kills until it goes wrong, then he saves you | Two counters | S |
| 6 | **Choosing where to stand** (2.8) | Crossfire, never in your sights, visible at the edge of view | Candidates, 1 trace per tic, trail | M |
| 7 | **Head, then body, then gun** (E1) | You can read him before he acts | A 9 to 18 tic delay before actions, separate head turn | M |
| 8 | **Watch my back on purpose** (action 14) | He turns round when you walk into a room, and stays turned | Share of enemies behind you, your facing | S |
| 9 | **Fall back together** (C4) | He signals, covers, you run, then you cover him | Your trail, danger, a hand sign, a buzz | M |
| 10 | **Honest pointing** (action 13) | He only points at something you can then find | One extra trace, held until you look | S |
| 11 | **Doorways and corners** (2.8) | He holds a door while you clear the room | The 16-ray fan and a memory of the map | L |
| 12 | **Making monsters fight** (C5) | He steps aside so the revenant hits the baron | Lines between monsters; the rules in C5 | M |
| 13 | **Remembering** (D3) | He goes first where you died last time | A few saved numbers per map | M |
| 14 | **Learning your habits** (D2) | He slowly stands where you leave gaps | Eight counters | M |
| 15 | **A fairer rival** (F2) | Losing to him feels like losing to a person | Aim that settles, reaction by situation, mistakes | M |

**Build 1, 3, 5 and 4 first.** They need no traces and no new animation, and change 2 needs the danger number anyway.

---

# 4. EVERY NUMBER FOUND

Metres for games other than Doom are my conversion. "u" means that game's own units.

## Partners

| Number | What it is | Game | Source |
|---|---|---|---|
| 15-30 s (525-1050 tics) | Ellie cannot be grabbed again after a grab | The Last of Us | [SOURCE: p. 438][ellie] |
| About 1 minute | Gift interval that was far *too short* | The Last of Us | [SOURCE: p. 438][ellie] |
| 90-95% | How often buddy stealth worked before they gave up and made buddies invisible | The Last of Us | [SOURCE: p. 440][ellie] |
| 25% | Most the animation speed is stretched | The Last of Us | [SOURCE: p. 434][ellie] |
| 5 months, 1 core programmer | Time to build the final buddy AI | The Last of Us | [SOURCE: pp. 441-442][ellie] |
| 0 / 10 / 20-40 / 25-45 / 50-70 | Action scores | Dragon Age: Inquisition | [SOURCE: pp. 374, 377][dai] |
| 10-20 usual, over 50 most | Possible actions per character | Dragon Age: Inquisition | [SOURCE: p. 373][dai] |
| 15 m (375 Doom u) | Search circle round the player for companion spots | CryEngine | [SOURCE: p. 350][tps] |
| 0.5-2 s (18-70 tics) | Time to notice a pinned friend, by difficulty | Left 4 Dead | [SOURCE][l4dbot] |
| 200 u (5 m) | Wanted spacing between survivors | Left 4 Dead | [SOURCE][l4dbot] |
| 200 u / 600 u (5 / 15 m) | Friend is straying / must regroup | Left 4 Dead | [SOURCE][l4dbot] |
| 300 u (7.6 m) | Friend this near makes a bot feel safe | Left 4 Dead | [SOURCE][l4dbot] |
| 750 u, gives up at 1500 u (19 / 38 m) | Furthest fighting spot from the human | Left 4 Dead | [SOURCE][l4dbot] |
| 4 s (140 tics) | Human must hold still before bots pick new fighting spots | Left 4 Dead | [SOURCE][l4dbot] |
| 150 / 300 / 600 / 1500 u | Threat close / medium / far / ignorable | Left 4 Dead | [SOURCE][l4dbot] |
| 0.5 s (18 tics) | How long you must look at a bot before it notices | Left 4 Dead | [SOURCE][l4dbot] |
| 110 u, backs off under 65 u | Follow distance and "too close" | Jedi Academy | [SOURCE: NPC_behavior.cpp][jka] |
| 3-10 s (105-350 tics) | Keeps an enemy before looking for another | Jedi Academy | [SOURCE: NPC_behavior.cpp][jka] |
| 300 u start, 60 u stop | Follow gap | ZetaBot (Doom) | [SOURCE][zeta] |
| Under 1/7 health and enemy within 1024 u | Runs away | ZetaBot (Doom) | [SOURCE][zeta] |

## Fan-made Left 4 Dead 2 partner mod (tuned by players over years)

All [SOURCE: left4bots_settings.nut][l4b].

| Number | What it is |
|---|---|
| 100 u stop, 220 u resume | Follow order: a deliberate gap |
| 2.0 s (70 tics) | Shortest pause once it stops to fight |
| 10 enemies within 450 u | What counts as a crowd worth a grenade |
| 10 s (350 tics) | Between grenades, whole team |
| 270 u (7 m) | Furthest to hand something over |
| 5 s (175 tics) | Between two signals about the same kind of item |
| 650 u (16.5 m) | Orders a retreat from a tank |
| 80-600 u | Shortest and longest dodge from a charging enemy; the bot waits 0.0006 s for each unit of distance before it moves |
| 5 s (175 tics) | Gives up on an urgent move |

## Decisions, aim and nerves

| Number | What it is | Game | Source |
|---|---|---|---|
| × 1.25 | Bonus for the current action | Curvature, from Guild Wars 2 work | [SOURCE][curv] |
| Closer than 70% | Needed to switch target | Counter-Strike bot code (this rule was added by the open project, not in the 1.6 original) | [SOURCE][csh] |
| 0.2-0.5 s (7-18 tics) | Reaction time, best to worst bot | Counter-Strike | [SOURCE: BotProfile.db][csprof] |
| 0-1.5 s (0-53 tics) | Extra delay before first shot, best to worst | Counter-Strike | [SOURCE: BotProfile.db][csprof] |
| About 0.2 s (7 tics) | Human reaction when expecting it | Research summary | [SOURCE: pp. 31-33][react] |
| 0.38 s (13 tics) | Human reaction when choosing friend or foe | Research summary | [SOURCE: p. 33][react] |
| 2-5 s (70-175 tics), to at most 75% accuracy | Aim settles while the view is still | Counter-Strike | [SOURCE: cs_bot_weapon.cpp][csw] |
| 0.25-1 s (9-35 tics) | Between new aim errors | Counter-Strike | [SOURCE: cs_bot_weapon.cpp][csw] |
| 7-10 s (245-350 tics) | Same fight this long means "pinned down" | Counter-Strike | [SOURCE][csatk] |
| 3-15 s (105-525 tics) | Before considering retreat again | Counter-Strike | [SOURCE][csatk] |
| 3 s (105 tics), 60% | Reload when nothing seen this long and this much left | Counter-Strike | [SOURCE][csw] |
| 33% | Chance to hide and ambush after losing sight | Counter-Strike | [SOURCE][csatk] |
| 0.3-1 s (10-35 tics) | Between dodge direction changes | Counter-Strike | [SOURCE][csatk] |
| 80% × skill, 100% if outnumbered | Chance to dodge at all | Counter-Strike | [SOURCE][csatk] |
| −3 to +3 | Morale steps | Counter-Strike | [SOURCE: cs_bot.h][csh] |
| 2.5 s (88 tics) | Longest suppressing fire | F.E.A.R. | [SOURCE: AIActivityGetToCover.h][fear] |

## People and distance

| Number | What it is | Source |
|---|---|---|
| 1.04 m (26 u) average | Comfortable distance to a virtual person | [SOURCE, excerpt][space] |
| 3-5 s (105-175 tics) | Eye contact before it feels uncomfortable | [SECONDHAND: robotics paper citing a study][gaze] |
| 10 m (250 u) | Normal spacing between soldiers in a fire team | [SOURCE, excerpt: FM 3-21.8][fm] |
| 3-5 m (75-125 u) | Spacing in one cadet handbook | [SOURCE, excerpt][rotc] |
| 3-5 s (105-175 tics) | One rush while a friend covers | [SOURCE, excerpt: FM 3-21.8][fm] |

## Doom itself

From the original game's code. [SOURCE: info.c][dinfo] [SOURCE: p_enemy.c][denemy] QuestZDoom may differ; test it.

| Monster | Health | Chance to flinch per hit | Speed of its shot |
|---|---|---|---|
| Zombieman / shotgun guy | 20 / 30 | 200 / 170 in 256 | Instant |
| Chaingunner | 70 | 170 in 256 | Instant |
| Imp | 60 | 200 in 256 | 10 u a tic |
| Demon, spectre | 150 | 180 in 256 | Melee |
| Lost soul | 100 | 256 in 256 | Charges at 20 u a tic |
| Revenant | 300 | 100 in 256 | 10 u a tic, steers |
| Cacodemon / pain elemental | 400 / 400 | 128 in 256 | 10 u a tic / lost souls |
| Hell knight / baron | 500 / 1000 | 50 in 256 | 15 u a tic |
| Arachnotron | 500 | 128 in 256 | 25 u a tic |
| Mancubus | 600 | 80 in 256 | 20 u a tic |
| Arch-vile | 700 | 10 in 256 | None: needs sight |
| Spider mastermind | 3000 | 40 in 256 | Instant |
| Cyberdemon | 4000 | 20 in 256 | 20 u a tic |

---

# 5. PARTS A TO G

## PART A. THE BEST PARTNERS

### Ellie, The Last of Us

Everything here is [SOURCE][ellie]; page in brackets.

| Question | Answer |
|---|---|
| **What she shoots** | She starts from *not* wanting to shoot. She may fire when the player is firing or in a noisy fist fight, or when an enemy is about to hurt the player. She must stop if the player has slipped back into hiding (439). |
| **How deadly** | At first she did the player's damage, was quite accurate, and was "a killing machine" (439). |
| **The fix** | Damage unchanged. Tiny changes to accuracy and fire rate. Hits the player will not see do nothing. Hits land when she has not been seen hitting anyone lately, or the player is charged, grabbed or low on health. Her fire rate still ended below realistic, so a nervous idle fills the gaps (439-440). **No numbers are given.** |
| **Where she stands** | A ring round the player. One ray per direction to prove the way is clear, a second to reject facing a wall, a third to check she stays in the same room. Rated every frame on distance, same side, exposure, not in front of the player, distance to other buddies (433-434). |
| **Staying clear** | She does not step aside early. At the last moment she plays a dodge and complains (434-435). |
| **What she does for me** | Bricks, gifts, rescues, warnings. All on very long timers (437-441). |
| **Cheats** | Invisible to enemies while the player hides (440). Teleports only to save a grabbed player, whose camera the game controls (438). |
| **What players noticed** | They rarely noticed the harmless shots (440). They do sometimes see her run past a guard unseen. The team accepted that, because one betrayal of the player would break the bond (440). |
| **The rule** | Treat her as a real person and avoid cheating wherever possible (432). |
| **Tried and failed** | Scripting her to "stay back" (432). Having to rescue her every time she was grabbed: it became an escort mission (438). Independent adult partners (439). Warnings about hidden enemies (441). |

**For Rip:** the ring, the three-ray test, the warning rule and the long timers all fit your limits. The harmless-shots trick does not suit VR (2.7).

### Atreus, God of War (2018)

A journalist's report of Hayato Yoshidome's GDC 2019 talk. I could not open the talk. All [SECONDHAND][atreus].

| Question | Answer |
|---|---|
| **What he shoots** | Whatever the player is working on. Launched: juggle it. Pinned: keep it pinned. Attacked: grab it for a finishing blow. He avoids the enemy Kratos is aiming his axe at. |
| **How deadly** | Kept low through *stun* instead of damage. Weak enemies were given more health so he had something to help with. No numbers. |
| **Where he stands** | Close, just outside the edge of view, holding his ground. |
| **What he does** | Warns, blocks some attacks from off screen, revives, pulls enemies away. The last is set off by a hidden meter filled by Kratos' low health and by how much the player blocks and dodges. |
| **Cheats** | He teleports near the player, out of view. The aim was a *reliable* teammate, not a realistic one. |
| **The rules** | Support the player, do not hinder, always be useful, never need babysitting. |
| **Tried and failed** | High ground and safety first: he looked erratic and was forgotten. Splitting the field: invisible. More damage: players stopped looking at him. Ice arrows: copied Kratos' job. Arrows that blew enemies away: ruined the player's melee. |

**Where the two disagree.** Ellie's team would not teleport her to keep up. Atreus' team did it freely. Rip already has your trail to walk, so follow Ellie.

**For Rip:** the hidden "player is on the defensive" meter is worth stealing. Mine `[GUESS]`: +15 per shield or dodge of mine, +1 per health point I lose, −10 a second. At 60 he draws fire: he steps out, shoots the nearest three monsters once each, and moves away from me.

### Elizabeth, BioShock Infinite

I read excerpts of two reports of the Abercrombie GDC 2014 talk, not the talk itself.

- **First plan failed:** they tried to keep her on screen in combat as in calm scenes. Wherever she stood she blocked the line of fire, and it became a source of stress. [SECONDHAND, excerpt][elizjp]
- **Throwing items failed honestly:** with real geometry, objects got in the way. So they used the fact that she was off screen and faked where the throw came from. [SECONDHAND, excerpt][elizjp]
- **Her voice** then told the player about enemies from out of sight. [SECONDHAND, excerpt][elizjp] Rip's version is the buzz and the laser.
- **"Goal side":** she stays between the player and where the player is heading, so she seems to lead without a script. [SECONDHAND, excerpt][elizesc]
- **Look rules:** not too far away, only at things the player can see too, never at one thing for too long. [SECONDHAND, excerpt][elizjp]
- She hands over health, ammo for the current gun, or mana when each runs low, and cannot be hurt. [SECONDHAND][blog]

### Trico, The Last Guardian

- Fumito Ueda made him unpredictable on purpose. [SECONDHAND, excerpt][tricogr] He said this is not a cute pet or a really useful ally, and that this is one of the game's themes. [SECONDHAND, excerpt][tricogp]
- Sometimes he answers at once, sometimes he takes his time. [SOURCE, excerpt: the interviewer's description][tricovice]
- One commentator says he answers faster as the game goes on, so slowly that players cannot say when it changed. [SECONDHAND, excerpt][tricosub] I found no developer number for this.
- **The price:** many players took it for a fault. [SECONDHAND, excerpt][tricogr]

**For Rip:** never delay anything in a fight. Out of a fight, let trust change how quickly he looks up when I call or wave (G3).

### Pawns, Dragon's Dogma 1 and 2

- They keep knowledge of quests, places and enemy weaknesses and bring it to other players' games. [SECONDHAND, excerpt][pawntv]
- Players argue over whether "teaching" a pawn does anything beyond its set temperament and enemy knowledge. [SECONDHAND, excerpt][pawnsteam] **Lesson:** if he learns something, it must be plain to see.
- The famous fault is repetition. Itsuno said the team worked hard to stop repeated lines in the second game. [SECONDHAND, excerpt][pawnbolt]
- Players call one temperament bad because the pawn runs to your side all the time, dropping whatever it was doing. [SECONDHAND, excerpt][pawnguide] **Lesson:** protecting must not cancel everything else.

### The famous bad ones

| Partner | Exactly why | Source |
|---|---|---|
| **Sheva, Resident Evil 5** | Wastes ammo. Uses healing for a scratch. Sticks to a poor gun. Stands in your line of fire. Gets herself killed and ends your game. | [SECONDHAND: players, excerpts][sheva1], [here][sheva2] and [here][sheva3] |
| **The cure in Resident Evil 6** | Partners do not use your ammo and do not die to ordinary enemies. Players liked it, though some called it cheap and the partners useless. | [SECONDHAND: players, excerpt][re6] |
| **Natalya, GoldenEye** | Wandered into gunfire and got stuck on door frames. | [SECONDHAND][ringer] |
| **Navi, Ocarina of Time** | Interrupted constantly with a tiny set of sounds. | [SECONDHAND][ringer] |
| **Space Marine 2 bots** | Do almost no damage; good only for reviving. Players say the developers did not want bots to outshine people. | [SECONDHAND: players, excerpt][sm2] |
| **Halo Reach marines** | Hardly fight and shoot the player. Players rate Halo 3 and ODST best. | [SECONDHAND: players, excerpt][haloreach] |

The last two rows show the opposite failure to Ellie's: a partner held back so hard that players find him useless.

### Partners I could not cover

Alyx, D-Dog, Quiet, the Final Fantasy XV party, Republic Commando, BT, the Arbiter, Daikatana, Ragnarök, and the partners of The Last of Us Part II. I found no developer's own words with details in the room I had. Two free chapters are the best next step: Final Fantasy XV's decision system ([link][ff15]) and squad work in Days Gone ([link][daysgone]). I have not read them.

---

## PART B. HOW HE SHOULD DECIDE

### B1. The four ways compared

| Way | Shipped in | Good | Bad for Rip |
|---|---|---|---|
| **Scoring every action** | Dragon Age: Inquisition [SOURCE][dai], Guild Wars 2 [SOURCE][gw2] | Weighs choices. New actions slot in. Easy to print all scores and see why | Numbers need tuning. Can flip-flop |
| **Behaviour tree** | Alien: Isolation, over 100 nodes [SECONDHAND, excerpt][alienscribd] | Clear order | A fixed list with branches: today's problem again |
| **Planning** | F.E.A.R. [SOURCE][fear] | Builds chains of steps by itself | Its code has 72 goal files and 123 action files. Too much for 25 mostly one-step actions |
| **Director above** | Left 4 Dead (you have read it), Alien: Isolation [SECONDHAND, excerpt][alienrev] | Controls pace over minutes | Does not choose actions |

**Use scoring, with the danger number as a small director.** `[GUESS]` One partner with 25 actions sits comfortably inside what Dragon Age ran: usually 10 to 20 possible actions per character, over 50 at the most. [SOURCE: p. 373][dai] Dragon Age itself is a mix: scores choose, then a small tree carries the action out. [SOURCE: pp. 373, 376][dai] Rip's present moves are already those small trees.

**Two more ideas from Dragon Age:**
- Work out the best target *inside* each action. A grenade and a rifle want different monsters. [SOURCE: pp. 374-375][dai]
- Keep scoring while he acts, but not in the middle of a move he cannot break off. [SOURCE: p. 377][dai]

### B2. Scores, curves, ties, flip-flopping

The method and numbers are in 2.2. Extra facts from Guild Wars 2: Heart of Thorns:

- "Get out of danger" uses six inputs: two yes/no switches, the danger of the ground, how long he has been doing it, the cooldown, and his health. [SOURCE: p. 169][gw2]
- A charging attack prefers a *middle* distance and checks that two others are not already on the target. [SOURCE: pp. 171-172][gw2] That is a ready-made rule for Rip against crowding you.
- Flip-flopping is cured by a small bonus for the last choice, cooldowns, run-time limits, another input, or a changed curve. [SOURCE: p. 176][gw2]
- The chapter gives no tie rule and no decision rate.

### B3. Danger

See 2.3.

### B4. How often

See 2.1 and 2.8. Order of cost: distance and angle are nearly free, then lists of monsters, then traces. Guild Wars 2 and CryEngine both put the line trace last. [SOURCE: pp. 172-173][gw2] [SOURCE: pp. 352-353][tps]

### B5. Choosing where to stand

See 2.8. From CryEngine's chapter:

- Make points, filter, score, take the best; put expensive checks last. [SOURCE: pp. 338, 352-353][tps]
- Once he has chosen, stick to it. Only re-test the *critical* conditions with a cheaper check; do the full search again when one fails or something drastic happens, such as a grenade. [SOURCE: pp. 348-349][tps]
- Companions: search round the player, stay on screen, near the middle of view but never across the line of fire. [SOURCE: pp. 350-351][tps]
- To move forward without zigzag: accept a point only if it gains at least 1 m for every 2 m walked. [SOURCE: pp. 347-348][tps]
- The chapter gives **no** counts for points or traces. Those in 2.8 are mine.

**Counter-Strike's retreat spots:** hiding places within 1000 u, dropped if reaching them crosses a line of fire or an enemy is within 150 u of them. Then it picks one *at random*, which keeps it from being predictable. [SOURCE: nav_area.cpp, FindNearbyRetreatSpot][csnav] For Rip: choose at random among spots within 10% of the best. `[GUESS]`

---

## PART C. FIGHTING AS TWO

### C1. What good pairs do

I found military manuals, not studies of co-op players. Left column is the manual; right column is my translation.

| Manual | Rule for Rip `[GUESS]` |
|---|---|
| About 10 m between soldiers, always able to see the leader. [SOURCE, excerpt][fm] One cadet handbook says 3-5 m. [SOURCE, excerpt][rotc] | 160-256 u (6.4-10 m) in a fight, never out of my sight for more than 3 s (105 tics) |
| One moves for 3-5 s (105-175 tics) while the other covers. [SOURCE, excerpt][fm] | When I run, he stands and shoots. When I stop, he moves. One bound: 1.5 s (53 tics), since Doom marines cover the ground 2 to 3 times as fast |
| Do not go beyond what the covering person can protect. [SOURCE, excerpt][atp] | He never bounds past 512 u (20 m) from me |

**Doors** `[GUESS]`:
- I always go first. He enters 0.5 to 0.8 s (18-28 tics) later and takes the side I did *not* turn to.
- If my health is under 30%, or he is hunting glory (G2), he stops at the door, lifts a hand, and goes first.
- He never stops *in* a doorway unless holding it on purpose. Stand 96 u (3.8 m) past it, to one side.

**Behind** `[GUESS]`: in a corridor he turns to look back every 8 to 12 s (280-420 tics) for 1 s (35 tics), if he is last.

### C2. Splitting a crowd

Claims and sides are in 2.5. The evidence:

- People do divide the field, but a partner who did so became invisible. [SECONDHAND][atreus]
- Jedi Academy's followers take the leader's enemy when they have none. [SOURCE: NPC_behavior.cpp][jka] That is the opposite: focus together.
- **Combine them** `[GUESS]`: split the small ones, join on the big ones. Under 300 health, his own side only. At 300 or more, he joins mine and staggers it.

**A bug not to copy.** ZetaBot's comments say the smallest value of distance ÷ health is the best target, but its code sorts the largest first. Read plainly, it prefers far, weak monsters. [SOURCE: ZScript.zs, targetPriority and PickEnemy][zeta]

### C3. Help me or leave me alone

| Published limit | Source |
|---|---|
| Unseen hits do no damage | [SOURCE: pp. 439-440][ellie] |
| Stun instead of damage | [SECONDHAND][atreus] |
| Avoid the enemy the player is aiming at | [SECONDHAND][atreus] |
| Long timers on every special act | [SOURCE: pp. 438, 442][ellie] |
| Overhelping partners reduce the player's sense of achievement; weak ones must be babysat (Cerny, 2015) | [SECONDHAND][ringer] |

**No source gave a kill share or a damage percentage.** My numbers are in 2.7.

**Leave me alone when** `[GUESS]`: danger is under 25; or I am fighting one monster with fists or a blade; or I killed three in the last 4 s (140 tics); or I raise a flat hand at him. **Step in when**: danger passes 50; a monster is about to hit me from outside my view; I have been hurt by the same monster three times; or I look at him twice within 2 s (70 tics) during a fight.

### C4. Reload, low health, retreat

**My reload** `[GUESS]`

| Time | What he does |
|---|---|
| 0-0.2 s (0-7 tics) | Head turns to my gun, then away |
| 0.2-0.5 s (7-18 tics) | Side step to 64-96 u (2.6-3.8 m) beside me, never in front |
| Until I finish | Fires at what aims at me; the kill limit is off |
| After | Holds 0.5 s (18 tics), then goes back to his place |

He should also never reload while I do. If both guns are low, he waits or draws his second gun. Skilled Counter-Strike bots draw a pistol when they run dry in a fight. [SOURCE: cs_bot_weapon.cpp, ReloadCheck][csw]

**My low health** `[GUESS]`: under 40%, his spot weights change. "Between me and the most dangerous monster" gets +3, but always 25° or more off my aim. Under 25% and danger over 50, he starts to call the retreat.

**When he calls it.** Counter-Strike bots retreat when the same fight has lasted 7 to 10 s (245-350 tics), when outnumbered by two or more (unless fully aggressive), or when outnumbered and of a cowardly mood. They then do not reconsider for 3 to 15 s (105-525 tics). [SOURCE: cs_bot_attack.cpp][csatk]

For Rip `[GUESS]`, all three must be true:
1. Danger has been over 70 for 1.5 s (53 tics).
2. My health or his is under 40%, **or** we have killed nothing for 6 s (210 tics).
3. My trail leads somewhere safer: at least 384 u (15 m) back with no awake monster near it.

At most once every 45 s (1575 tics). If I ignore him, he stays and fights. **He never leaves me.**

**How he shows it without words** `[GUESS]`

| Step | Time | Sign |
|---|---|---|
| 1 | 0 s (0 tics) | Head snaps to me. Two short buzzes in my left controller |
| 2 | 0.3 s (10 tics) | Free hand up, palm toward me, then a wide sweep back along the trail. Laser on the floor, pointing at the way out |
| 3 | 1 s (35 tics) | He stays facing the enemy and shoots faster. He does **not** run |
| 4 | I start back | He walks backward, 96-160 u (4-6 m) behind me, between me and them |
| 5 | I turn and shoot | His turn: he runs past to the next corner and turns round |
| 6 | Danger under 50 for 2 s (70 tics) | One nod. He looks me over for 1 s (35 tics) |

### C5. Doom itself

**Which first?** Three player sources, not championship experts:

| Source | Order |
|---|---|
| Modern-map player's guide | Arch-vile, then chaingunners and arachnotrons, then your own choice, with pain elementals named as a problem. [SOURCE, excerpt][pekoe] |
| Doomworld player A | Arch-vile and cyberdemon, then bullet monsters, then revenant, mancubus and arachnotron, then the small ones. Position and infighting change it. [SOURCE, excerpt][doomworld] |
| Doomworld player B | Cyberdemon, revenant, arch-vile, mancubus, chaingunner, arachnotron, knights and barons, shotgunners. [SOURCE, excerpt][doomworld] |

They agree that the arch-vile is near the top. They disagree on revenants and on whether a cyberdemon comes first. I found **no** source on how expert co-op pairs divide the work.

**Rules from the game's code.** The facts are [SOURCE: p_enemy.c][denemy] unless marked; "so" is `[GUESS]`.

| Fact | So he should |
|---|---|
| The arch-vile's fire lands 66 tics (1.9 s) after it starts, and only if it still sees you | From the first tic: 1.9 s (66 tics) to break its sight. Go for the nearest corner within 450 u (18 m), which is what he can cover at 8 u a tic after reacting |
| It starts only within about 1088 u (43 m), measured the game's rough way | Beyond that it only raises the dead |
| It does 20 damage plus up to 70 from the blast | Stay 128 u (5 m) from me when I am the target. The blast can hit him too |
| It flinches on only 10 hits in 256 | Do not count on interrupting it. Kill it or hide |
| It raises corpses it walks over, at full health | With an arch-vile alive, fight away from the bodies |
| Chaingunners fire 2 shots every 9 tics (7.8 a second) after a 10-tic wind-up, and keep going while they see you | Kill, or step out of sight. They flinch on 170 hits in 256, so even weak fire stops them |
| A revenant will not fire missiles inside 260 u (10 m). It closes in to punch for 6-60 | Do not back slowly out of that ring. Stay right out, or kill it close |
| Its rockets steer by 17° every 4 tics. *(Not every rocket steers; I did not check the reason.)* | Put a wall or a pillar between, do not outrun |
| A dying pain elemental releases 3 lost souls; each attack releases 1 | Kill it close to a wall. A soul with no room to appear dies at once |
| Most ranged monsters attack more often the closer you are, down to a limit past about 264-392 u (11-16 m) | Past 400 u (16 m), imps and knights do not shoot any less often. You only get longer to dodge |

**Making monsters fight each other**

- Any monster hurt by another turns on it, unless it has recently changed target. [SOURCE: p_inter.c][dinter]
- It then keeps that target for at least 100 of its own steps: about 8.6 s (301 tics) for an imp or a knight, 5.7 s (200 tics) for a revenant, 11.4 s (399 tics) for a mancubus. The 100 is [SOURCE: p_local.h][dlocal]; the seconds are my arithmetic `[GUESS]`.
- Missiles do not hurt the shooter's own kind, and barons and hell knights count as one kind. [SOURCE: p_map.c][dmap] Bullets do hurt their own kind (general knowledge of the game, `[GUESS]`).
- Nothing takes revenge on an arch-vile, but an arch-vile will turn on whatever hurts it. [SOURCE: p_inter.c][dinter]

**His infighting move** `[GUESS]`: find a missile monster A aiming at him, and a *different* kind B within 25° of the line and nearer to him than A. Step so that B is on the line. Hold 2 s (70 tics). If B turns on A, neither of us shoots them for 6 s (210 tics), unless I do.

**Dodging:** his present sidestep is right for imps, cacodemons, knights and barons. For a mancubus, note that its first two volleys send one shot at you and one to the side, and the third sends one to *each* side of you. A small step is safer than a long run, and on the third volley, beyond about 256 u (10 m), he should stand still. [SOURCE for the spread: p_enemy.c; the advice is GUESS][denemy]

### Doom partner and bot mods, with licences

| Project | Licence | Worth studying |
|---|---|---|
| [ZetaBot][zeta] | MIT, with an exception for a bundled compiler | Think-every-4th-tic, map nodes dropped as it explores, blocked-path check with 3 short traces |
| [Doom Copilot][copilot] | MIT | Its written review of ZetaBot is good. **Do not take its data:** it comes from Project Brutality, a Brutal Doom descendant. Its plan also relies on an online language model. Unfinished |
| [Hexen Allies ZScript][hexen] | None stated | Not read. No licence means do not copy |
| [Curvature][curv] | BSD, 3-clause style | Scoring formulas |
| [ReGameDLL_CS][csbot] | MIT since July 2025 | The best open bot code I found. It is a rebuild of a commercial game's code, so take ideas, not lines |
| [Left 4 Bots][l4b] | None stated | Settings only as ideas |
| [Jedi Academy][jka], [Chocolate Doom][dinfo] | GPL v2 | Read only |
| [F.E.A.R. SDK mirror][fear] | None stated | Read only |

---

## PART D. LEARNING ME, AND REMEMBERING

**Not finished.** Killer Instinct's Shadows, Drivatars and Metal Gear Solid V were not researched. Pawns are in Part A. D2 and D3 are all `[GUESS]`.

### D2. What to count

After each fight: *new value = 95% of the old + 5% of this fight*. It takes about 14 fights to move halfway to a new habit, so he never lurches. Use nothing before 10 fights.

| Count | How he uses it |
|---|---|
| Distance to monsters when I shoot | He takes the range I do not |
| Favourite gun by kills | He carries a different one, and keeps that ammo for me |
| Share of fights where I move forward first | High: he follows and watches behind. Low: he holds beside me |
| Side I turn to in a new room | He takes the other |
| Health when I first look for a medkit | He offers 10 points before that |
| Ammo left when I reload | He steps up a moment before I do |
| Where hits come from that I did not see | He stands on that side |
| Monster that has hurt me most | +10 on its kill-first value |

**Limit:** no habit may move a weight in section 2 by more than 30%. **Show it:** each time a habit first changes what he does, let one clear act show it, such as stepping to my weak side, looking at me, and nodding.

### D3. What to remember, and how to show it

| Memory | How he shows it |
|---|---|
| Where I went down | Next time there he slows, looks at the spot, looks at me, goes first |
| Where he went down and I saved him | Taps his chest and nods, once per visit |
| The monster that killed me | Points at the first one of its kind, then at himself: *mine* |
| A fight that peaked over 85 danger and we both lived | Fist bump, whatever the timer says |
| A secret I showed him | On a later visit he stops and looks at that wall |
| I shot him | Flinch and a stare. The third time in 60 s (2100 tics): he keeps 64 u (2.6 m) further away for the rest of the map |

Limits: one memory shown per 5 minutes, and never the same one twice on a map. Repetition is the main complaint about pawns. [SECONDHAND, excerpt][pawnbolt]

---

## PART E. BODY LANGUAGE

**Partly done.** I found no published timings for Trico, Ico, Alyx, Journey, droids or D-Dog, and did not reach the studies of hand signs.

### E1. Showing what he is about to do `[GUESS]`

| Order | Starts at | In calm | In a fight |
|---|---|---|---|
| Head | 0 | Turns over 0.3 s (10 tics) | 0.1 s (4 tics) |
| Shoulders | | At 0.25 s (9 tics) | At 0.1 s (4 tics) |
| Gun or hand | | At 0.5 s (18 tics) | At 0.15 s (5 tics) |
| The act | | At 0.8 s (28 tics) | At 0.26 s (9 tics) |

The fight column equals his present 9-tic reaction, so **he loses no speed**: the wait he already has becomes something you can see. Dodges skip this.

One paper on social robots lets the length of a look decide how far the head turns; a very short glance uses the eyes only. [SOURCE, excerpt][gaze] Rip's eyes are small in VR beyond 2 m, so past 50 u (2 m) use the head for everything. `[GUESS]`

### E2. Hand signs

Not researched. Until then use only pointing, an open palm for stop, a beckoning sweep, a nod, a thumbs up and a fist bump. `[GUESS]` Test them on three people who have not been told: if two misread a sign, drop it.

### E3. Looking at me

**Found:**
- Comfortable distance to a virtual person averages 1.04 m (26 u) all round. [SOURCE, excerpt][space]
- People keep further from virtual humans who hold constant eye contact, [SOURCE, excerpt][bailenson] and one early study found this for women but not men. [SOURCE, excerpt][equil]
- People move away most from a computer-controlled figure that enters their space. [SOURCE, excerpt][bailenson]
- Eye contact beyond 3-5 s (105-175 tics) becomes uncomfortable. [SECONDHAND][gaze]

**Rules for Rip** `[GUESS]`

| Situation | Looks at me for | Then away for |
|---|---|---|
| Calm, I am looking at him | 2-3 s (70-105 tics) | 3-6 s (105-210 tics) |
| Calm, I am not looking | 1 s (35 tics) | 8-15 s (280-525 tics) |
| Fight | 0.3 s (10 tics) glance | 4-8 s (140-280 tics) |
| Just after a fight | 1.5-2 s (53-70 tics), head to feet: *are you all right?* | Once |
| I look at him 0.5 s (18 tics) or more | He looks back within 0.4 s (14 tics) | |

- **Watched:** staring over 3 s (105 tics), or looking every time I look.
- **Ignored:** not looking up within 1 s (35 tics) when I stand in front of him.
- **Cared for:** looking when something *happened* to me: a hit, a kill, a near miss.
- **Distance:** never step closer than 64 u (2.6 m) by himself. For a hand-over or fist bump he comes to 40 u (1.6 m), arm out, and lets *me* close the gap. If I step into him, he steps back at once.
- What to look at when idle: not far off, only things I can see too, never one thing for long. [SECONDHAND, excerpt][elizjp]

### E4. When nothing is happening

Ellie cleaned her knife, tied her shoe and fixed her hair. Designers also marked places of interest, a system that took about a day. [SOURCE: p. 441][ellie] Counter-Strike bots move after 2 to 5 s (70-175 tics) of standing still. [SOURCE: cs_bot_follow.cpp][csfol]

For Rip `[GUESS]`: 12 idle actions. The first after 6-10 s (210-350 tics), then every 12-25 s (420-875 tics). Never one of the last 5. Three rare ones, at most once an hour. All stop at the first tic of danger.

---

## PART F. THE RIVAL

**Partly done.** Mr. X, Nemesis, Jack Baker, BotPrize and games with friend-and-rival characters were not reached.

### F1. Hunting

**Alien: Isolation** [SECONDHAND, excerpts][alienrev] and [here][alienscribd]:
- Two minds. The *director* always knows where you and the alien are. The *alien* does not; it is only sent toward your general area and must find you itself.
- A "menace gauge" fills while the alien is near. When full, the director sends it away to give you a rest.
- I did not get the gauge's numbers.

**Counter-Strike's bots** [SOURCE][csbot]:

| Rule | Number | File |
|---|---|---|
| Give up a hunt after | 30 s (1050 tics) | cs_bot_hunt.cpp |
| Forget a noise after | 20 s (700 tics) | cs_bot_update.cpp |
| Chance to go and look at a noise | Falls with distance, to none at 2000 u (51 m) | cs_bot_listen.cpp |
| Lose sight: chance to hide and ambush | 33%, for 3 to 15 s (105-525 tics) | cs_bot_attack.cpp |
| See a still, crouching player far away | About 3 s (105 tics) for an even chance (code comment; also added by the open project) | cs_bot_vision.cpp |

**For Rip's hunt** `[GUESS]`

- **Gauge:** +8 a second when he sees me, +4 within 384 u (15 m) unseen, +1 otherwise. Down 5 a second while he is away.
- **At 100** he leaves: at least 768 u (31 m) for 20-40 s (700-1400 tics).
- **At 0** he gets a hint: a point on *my trail* 5 to 10 s (175-350 tics) old, with an error of up to 256 u (10 m). Never my real position.
- **Pretend not to know:** he must look into a room before he enters it, even if the hint said I am there.
- **Fair warning:** one sound or buzz 2 s (70 tics) before he can first shoot.

### F2. A believable equal

- **Reaction:** 0.2 s when he expects me, about 0.4 s when he must tell friend from foe, more if I am far off or he must turn. [SOURCE: pp. 31-33][react] His fixed 0.26 s should become 0.2 s (7 tics) when watching a door and 0.4-0.5 s (14-18 tics) when surprised. `[GUESS]`
- **Aim:** Counter-Strike bots miss by an amount that grows with distance. The error is re-rolled every 0.25-1 s (9-35 tics), and shrinks over 2-5 s (70-175 tics) while the view is steady. Turning quickly resets it. [SOURCE: cs_bot_weapon.cpp][csw] This is why *keep moving* works against them, and it would work against Rip.
- **Mood:** morale runs from −3 to +3 and moves one step per round won or lost. Low morale makes them hide. [SOURCE: cs_bot_event.cpp, cs_bot_update.cpp][csbot]
- **Tilt for Rip** `[GUESS]`: two losses running: +20% aggression and +20% aim error. Three wins running: he shows off, his first shot comes 0.2 s (7 tics) late.
- **Revenge** `[GUESS]`: he starts the next duel with whatever I beat him with.

### F3. Friend and rival

Not researched. My rule `[GUESS]`: **he keeps the same body language in both roles**, so I know it is him. He never uses a rival's trick (ambush, silence) while he is a friend, and changing sides always takes a visible act of at least 3 s (105 tics), such as lowering the gun or turning his back.

---

## PART G. PERSONALITY AND ATTACHMENT

**Partly done.** The Sims, Crusader Kings and Shadow of Mordor were not reached.

### G1. What makes people care

- Rescues, *right-time* gifts and good warnings strengthened the bond with Ellie. [SOURCE: pp. 438, 441][ellie]
- One betrayal in stealth would have fractured it. [SOURCE: p. 440][ellie]
- Players cared more about a partner's believability and personality than about usefulness (Emmerich, 2018). [SECONDHAND][ringer]
- Players prefer predictable, human-like behaviour (Schrum). [SECONDHAND][ringer] Trico is the counter-example: loved *for* being unpredictable, and disliked by many for the same reason. [SECONDHAND, excerpt][tricogr]

### G2. Personality from a few numbers

Counter-Strike gives each bot three from 0 to 100 (**skill, aggression, teamwork**) plus reaction time, first-shot delay and favourite guns. [SOURCE: BotProfile.db][csprof] What they do:
- *Aggression:* fear of a losing fight, and how soon he chases (2 to 4 s, 70-140 tics).
- *Teamwork:* chance to follow a human, and how soon he gets bored of it. Under 85 he leaves after 15 s (525 tics) plus 40 s (1400 tics) × teamwork.
- *Skill:* aim, dodging, hiding to reload. [SOURCE: cs_bot_attack.cpp, cs_bot_update.cpp, cs_bot_weapon.cpp][csbot]

I found no study of how many a player can tell apart.

**For Rip, three** `[GUESS]`: **Bold** (how far forward, how often first through a door), **Loyal** (how close, how fast he helps), **Proud** (kill share, showing off, tilt). Each from 0 to 100, starting at 60, 70 and 50. Each must be visible within one fight, or remove it.

### G3. Trust

No published system with numbers was found. All `[GUESS]`.

| Event | Trust |
|---|---|
| I pick him up | +6 |
| He picks me up | +3 |
| We survive a fight that peaked over 85 | +4 |
| I follow his retreat | +3 |
| I take what he hands me | +1 |
| I shoot him | −4, and −10 the third time in a map |
| I leave him down for 20 s (700 tics) with no enemy near | −8 |
| A quiet map finished together | +1 |

Limits: +12 at most per map, −25 at most. Drift toward 50 by 1 per map. **Losing it is about twice as fast as winning it.**

| Trust | What I can see |
|---|---|
| 0-20 | Stands 256 u (10 m) off, gun ready, looks at me often and briefly. No gifts |
| 20-40 | 192 u (7.7 m). Hands things over by putting them on the floor |
| 40-60 | Today's Rip |
| 60-80 | 128-160 u (5.1-6.4 m). Turns his back to me when he covers. Answers a wave within 0.4 s (14 tics) |
| 80-100 | Goes first when I am hurt. Will not retreat without me. Lowers his gun beside me |

**How I find out:** cross a level and he *does* the new thing once, plainly, in the next calm moment. Never a number, never a sound effect. **Breaking up and making up** should need an act from each side: I lower my gun within 128 u (5 m) for 3 s (105 tics), and he lowers his 1 s (35 tics) later.

---

# 6. MISTAKES THAT MAKE PLAYERS HATE A PARTNER

| Mistake | Seen in | Does Rip make it today? |
|---|---|---|
| Steals kills | Ellie's first version [SOURCE: p. 439][ellie] | **Partly.** He spares what I hurt in the last 5 s (175 tics), but has no overall limit |
| Looks useless | Atreus' early version [SECONDHAND][atreus] | **Risk.** Leaving monsters at their last point of health can look like bad shooting |
| Stands in my line of fire | Elizabeth's first version, Sheva | **Likely.** He never shoots *through* me, but nothing you describe keeps him out of *my* aim |
| Wastes supplies | Sheva | No, as far as you describe |
| Helps too often | Ellie's gifts [SOURCE: p. 438][ellie] | **Unknown.** You gave no timers. Check gifts, pointing and fist bumps |
| Warns about nothing | Ellie's warnings [SOURCE: p. 441][ellie] | **Possibly.** Does he check that I could see it if I turned? |
| Abandons me | Naughty Dog's adult partners [SOURCE: p. 439][ellie] | No. He stays within 320 u (12.8 m) |
| Follows like a dog on a string | | **Yes.** Same trail, 80-128 u, every time |
| Does the wrong thing at a bad moment | | **Yes.** A fixed list cannot weigh one need against another |
| Acts without warning | | **Yes.** He shows nothing before he moves |
| Repeats himself | Pawns [SECONDHAND, excerpt][pawnbolt] | **Unknown.** Count his idle actions |
| Never changes | | **Yes.** Trust moves only two distances |
| Must be babysat | Sheva, early Ellie | **Depends** on how often he goes down. If I pick him up more than once per 10 minutes, make him tougher `[GUESS]` |

---

# 7. WHAT I COULD NOT FIND OR DID NOT GET TO

**By part**

| Part | State |
|---|---|
| A | Ellie and Atreus done. Elizabeth, Trico, pawns and Sheva from short extracts. The rest not done (list at the end of Part A) |
| B | Done, except that no published danger formula was found |
| C | C2, C4 and the Doom rules done. C1 has military rules only: no studies of co-op players and no coaching guides. C5 has no expert co-op source |
| D | D1 not done. D2 and D3 are my design |
| E | E3 partly sourced. E1 and E2 have no published timings or studies |
| F | F1 half done, F2 from Counter-Strike only, F3 not done |
| G | G1 and G2 partly done. G3 is my design |

**Could not open or did not see**
- The GDC talks of Dyckhoff, Yoshidome and Abercrombie. No video times are given because I watched none.
- Final Fantasy XV's and Days Gone's chapters: found, not read.
- The full article on Alien: Isolation's numbers: found, not read. It is the best next step for the hunt. ([link][alienrev])

**Numbers you asked for that the developers did not publish** in what I read: Ellie's fire rate and accuracy, her gift timer, the size of her follow ring; Atreus' damage and cooldowns; how many points or traces CryEngine uses.

**Trust these least**
1. The danger table. It is calculated from the original game, not measured in QuestZDoom 17.3.
2. Every cooldown in 2.6. They are starting points for playtesting.
3. Player complaints from forums. They show what annoys people, not how the code works.

**How to test cheaply** `[GUESS]`: print the danger number, his top three scores and his kill share on a debug screen. Play the same three maps ten times. Change one number at a time. Dragon Age's team also kept a table of every score on view, and found it very revealing when fixing behaviour. [SOURCE: p. 375][dai]

---

[ellie]: http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter35_Ellie_Buddy_AI_in_The_Last_of_Us.pdf
[dai]: http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter31_Behavior_Decision_System_Dragon_Age_Inquisition%E2%80%99s_Utility_Scoring_Architecture.pdf
[gw2]: http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf
[tps]: http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter26_Tactical_Position_Selection.pdf
[react]: http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter05_Agent_Reaction_Time_How_Fast_Should_An_AI_React.pdf
[ff15]: http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter11_A_Character_Decision-Making_System_for_FINAL_FANTASY_XV_by_Combining_Behavior_Trees_and_State_Machines.pdf
[daysgone]: http://www.gameaipro.com/GameAIProOnlineEdition2021/GameAIProOnlineEdition2021_Chapter12_Squad_Coordination_in_Days_Gone.pdf
[atreus]: https://www.gamerevolution.com/originals/524861-god-of-war-atreus-came-to-be
[blog]: https://csardasxy.wixsite.com/home/post/design-of-combat-companion
[elizjp]: https://game.watch.impress.co.jp/docs/news/640538.html
[elizesc]: https://www.escapistmagazine.com/bioshock-infinites-elizabeth-uses-theater-technique-for-ai/
[tricogr]: https://www.gamesradar.com/the-last-guardians-trico-is-the-gamings-perfect-pet-and-a-truly-smart-piece-of-design/
[tricogp]: https://www.gamespresso.com/2016/05/the-last-guardian-trico-companion/
[tricovice]: https://vice.com/en_us/article/ppam8b/discussing-the-last-guardian-with-director-fumito-ueda
[tricosub]: https://travisgilly.substack.com/p/teaching-ai-to-care
[pawntv]: https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/DragonsDogma
[pawnsteam]: https://steamcommunity.com/app/367500/discussions/0/451852571443215101/
[pawnbolt]: https://gamingbolt.com/dragons-dogma-2s-pawns-explained-in-new-developer-interview
[pawnguide]: https://steamcommunity.com/app/367500/discussions/0/451850468363360936
[sheva1]: https://steamcommunity.com/app/21690/discussions/0/2579854400754303172
[sheva2]: https://gamefaqs.gamespot.com/boards/605603-resident-evil-6/64222041
[sheva3]: https://steamcommunity.com/app/21690/discussions/0/618457398970657226
[re6]: https://steamcommunity.com/app/221040/discussions/0/154641879458558176/
[ringer]: https://www.theringer.com/2020/06/30/video-games/last-of-us-part-ii-ai-sidekicks-non-player-characters
[sm2]: https://steamcommunity.com/app/2183900/discussions/0/4631483020295098036
[haloreach]: https://steamcommunity.com/app/976730/discussions/0/599638390296548621
[alienrev]: https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation
[alienscribd]: https://www.scribd.com/document/699667009/The-Perfect-Organism-The-AI-of-Alien-Isolation
[l4dbot]: https://developer.valvesoftware.com/wiki/Survivor_bot
[l4b]: https://github.com/smilz0/Left4Bots/blob/4c5d803/root/scripts/vscripts/left4bots_settings.nut
[curv]: https://github.com/apoch/curvature/tree/7def53a
[csbot]: https://github.com/rehlds/ReGameDLL_CS/tree/856e0d2/regamedll/dlls/bot
[csh]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/dlls/bot/cs_bot.h
[csatk]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/dlls/bot/states/cs_bot_attack.cpp
[csfol]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/dlls/bot/states/cs_bot_follow.cpp
[csw]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/dlls/bot/cs_bot_weapon.cpp
[csupd]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/dlls/bot/cs_bot_update.cpp
[csnav]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/game_shared/bot/nav_area.cpp
[csprof]: https://github.com/rehlds/ReGameDLL_CS/blob/856e0d2/regamedll/extra/zBot/bot_profiles.zip
[zeta]: https://github.com/zeta-group/ZetaBot/blob/015135d/ZScript.zs
[copilot]: https://github.com/danfachin/doom-copilot
[hexen]: https://github.com/Kizoky/hexen_allies_ZS
[fear]: https://github.com/xfw5/Fear-SDK-1.08/tree/2fc3557/Game/ObjectDLL
[jka]: https://github.com/JACoders/OpenJK/blob/master/code/game/NPC_behavior.cpp
[dinfo]: https://github.com/chocolate-doom/chocolate-doom/blob/master/src/doom/info.c
[denemy]: https://github.com/chocolate-doom/chocolate-doom/blob/master/src/doom/p_enemy.c
[dinter]: https://github.com/chocolate-doom/chocolate-doom/blob/master/src/doom/p_inter.c
[dlocal]: https://github.com/chocolate-doom/chocolate-doom/blob/master/src/doom/p_local.h
[dmap]: https://github.com/chocolate-doom/chocolate-doom/blob/master/src/doom/p_map.c
[pekoe]: https://pekoeblaze.wordpress.com/2025/03/09/five-basic-tactics-for-playing-modern-style-doom-ii-1994-final-doom-1996-levels/
[doomworld]: https://www.doomworld.com/forum/topic/124076-monster-tier-list-doom-2/
[space]: https://experimental.psychologie.uni-mainz.de/files/2024/06/2019hecht-viehoff-shapePS.pdf
[gaze]: https://arxiv.org/pdf/2210.02866
[bailenson]: https://vhil.stanford.edu/sites/g/files/sbiybj29011/files/media/file/bailenson-interpersonal-distance.pdf
[equil]: https://www.researchgate.net/publication/2539006_Equilibrium_Theory_Revisited_Mutual_Gaze_and_Personal_Space_in_Virtual_Environments
[fm]: https://www.marines.mil/Portals/1/Publications/FM%203-21.8%20%20The%20Infantry%20Rifle%20Platoon%20and%20Squad_3.pdf
[rotc]: https://www.rmu.edu/sites/default/files/user_files/rotc-ldac-tacsop.pdf
[atp]: https://www.benning.army.mil/Infantry/DoctrineSupplement/ATP3-21.8/chapter_04/section_09/page_0030/index.html