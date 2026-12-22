> **Newer: [HANDOFF_2026-12-22_1230.md](HANDOFF_2026-12-22_1230.md). Start there.**

# Handoff to a new session, 2026-12-22 09:20 EST

The last session ran in the cloud and could not reach his PC, although he was typing on it. Everything it had is on GitHub.
**First: put the 10 packs in `Desktop\RSQTEST`. Then the real job, which is mostly NOT done: rewriting the mods (section 2).**

Repo: `presidentkoopa/RSQ_UBQSeries`. `main` and `rebuild-lane` hold the same work.

## 1. The packs

Branch **`delivery-2026-12-22`**: eleven finished pk3s and a README, nothing else. Copy them over the ones in `Desktop\RSQTEST`:

    RSQ_Avatar, RSQ_Ballistics, RSQ_Environment_FIELD_EXPERIMENTAL, RSQ_GlowInTheDark_FIELD_EXPERIMENTAL, RSQ_GunBonsaiVR,
    RSQ_Melee, RSQ_Monsters, RSQ_Optimization, RSQ_Score, RSQ_SlowMo, RSQ_TierLights_FIELD_EXPERIMENTAL (new 11:25, goes with GlowInTheDark)

- Move the replaced ones aside, delete nothing. **Never write into `__CurrentRotationDONOTDELETE`.**
- Close the game first. Read each file back and compare its size or hash with `SHA256.txt` in that branch.
- Before copying Avatar and Optimization, check whether another session has put newer ones there; keep the newer.
- **Ballistics there is HIS version plus only the new bullet holes.** The one in `pk3/` on main also has newer work (Shoot Out
  Lamps and more) that he said to leave alone (12-21 19:00). Do not swap them.
- Load Avatar without `RSQ_TacticalRig.pk3`.
- The old steps rb023 and rb024 (bridge) are not needed when the whole packs are copied.

What he should know: LiveReverb, MTOLiquids and OpenWindows can come out of the load order, or stay (no harm). Games saved
with LiveReverb load only while its pk3 is still in: finish those first. Echo needs Sound Engine Reverb on and a restart, and
SlowMo's Reverb When Down keeps it for when he is DOWN.

## 2. THE JOB IS NOT DONE: the mods were to be REWRITTEN, and they were not

His order (`design/REBUILD_HANDOFF.md`): rewrite each mod from its code read report (`design/codereads/`), every feature,
setting and look kept. His words, 12-22 09:26: "your prompt was to rewrite the mods." What was done instead was a clean-up, small trims, and the
lighting. Script and shader lines changed since the job began (12-21 14:42), out of the mod's total. Other sessions' work is in the
Avatar, Optimization and Controls numbers:

| Mod | Lines | Added / removed | What it was |
|---|---|---|---|
| Lighting (TextureLights + Glow In The Dark) | 22,497 | see the log, 09:30 to 11:25 | **DONE 12-22 11:25**: rebuilt after its blueprint; two calls of his open |
| Tactical Rig | 14,267 | 28 / 1,089 | dead code out; the rewrite of section 4.3 not started |
| Melee | 11,925 | 194 / 798 | dead moves out; one-hands-record rewrite (4.6) not started |
| Environment | 4,821 | 321 / 0 | three mods taken in |
| Ballistics | 3,627 | 264 / 141 | bullet holes |
| SlowMo | 11,150 | 36 / 118 | trims |
| Gun Bonsai VR | 12,824 | 84 / 17 | trims |
| Distance Grab | 12,203 | 45 / 17 | trims |
| Miniboss | 26,590 | 44 / 10 | trims; section 4.5 not done |
| Score | 17,130 | 18 / 34 | trims |
| Monsters | 94,066 | 19 / 9 | trims |
| FnF | 6,426 | 13 / 14 | trims |
| ShieldSaw | 7,367 | 1 / 14 | trims |
| Grapple | 3,817 | 1 / 1 | nothing to speak of |
| **Droplets, Graveyard, Grenade, Gun Cards, Laser Sight, PlayLog, Saber, VisualRewards, Wheel, Whip** | 110,352 | **0 / 0** | **not one line of code** |
| Avatar | 14,794 | new | built here and by another session, not a rewrite |

Only ten packs are in the delivery because only ten changed since the last one; Distance Grab, Miniboss and the earlier clean-up are in RSQTEST already.

Measured on his PC: the corner table took about 1.8 ms off a frozen fight. Everything after it is not measured there.
What the packs hold ran on the Linux rig as a set (fight, save, load, next map) and was **never seen in a headset**.

## 3. What is next

**The rewrite, mod by mod, from the reports.** Order in `design/REBUILD_HANDOFF.md` section 4: Miniboss; Melee and Distance Grab together;
Score, Monsters and VisualRewards, SlowMo, Gun Cards, Laser Sight; then the rest. A mod counts as done when its report's
proposed shape is built, old and new are proven the same side by side, and he has the pack. If a report says a mod is in good
shape, or a rewrite would give nothing, **tell him that in one line and let him decide**: do not quietly do a trim instead.

Also waiting, his order of 06:56: last leftovers (Saber's unused picture sets S, L, M, N; README lines); explosions whiting out
the screen (the blast's own sprites; **show him before and after first**). Ask him which comes first if he has not said.
Waiting on him: gray voxels (he will look when he plays); which parked Wheel readers to bring back, if any.
Found, not changed: `RSQ_Environment_FIELD_EXPERIMENTAL.pk3` does not start without the lighting pack; the plain one does.

## 4. His rules

- QuestZDoom is not changed. PCVR only. No new mods. No mod requires another.
- **Art he chose, and other people's art, goes in untouched and credited. Never redraw, recolor or replace it.** (I drew my own
  splash rings in place of MTO's this morning. He was right to be furious.)
- A complaint is not an instruction. Never widen a change. A change he could see is shown first.
- No leftovers switched off. A class or script a save may hold keeps an empty stub; try a save from before.
- Settings, services, class names other mods look for and network events keep their names.
- No helper agents without asking him. Generated files are never edited by hand. Never load `RSQ_Controls.pk3` on a test rig.
- Tests silent, hidden, in batches, not while he plays. Stop only what you started.
- Commit and push after every finished piece: tested to main, untested to a branch marked so. Other sessions push to main too:
  fetch and merge first. End by saying what was pushed and where.
- Plain words, short, what it means for his game first. One question at a time, with suggested answers.

## 5. Where things are

- `design/REBUILD_LOG.md`: every step, check and mistake, newest last. `design/REBUILD_STATE.md`: how to run the rig and the
  bridge (its sections 2 to 4 are from 12-21; this file is newer). `design/REBUILD_HANDOFF.md`: the job itself.
- `tools/costrig/session_1222/`: this session's rig scripts, probes and load orders (paths are this cloud machine's).
- `design/decals_2026-12-22/`: the bullet hole pictures.
