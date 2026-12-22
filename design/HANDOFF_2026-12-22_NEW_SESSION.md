# Handoff to a new session, 2026-12-22 09:20 EST

The last session ran in the cloud and could not reach his PC, although he was typing on it. Everything it had is on GitHub.
**First job: put the 10 packs in `Desktop\RSQTEST`.** Then carry on with "What is next".

Repo: `presidentkoopa/RSQ_UBQSeries`. `main` and `rebuild-lane` hold the same work.

## 1. The packs

Branch **`delivery-2026-12-22`**: ten finished pk3s and a README, nothing else. Copy them over the ones in `Desktop\RSQTEST`:

    RSQ_Avatar, RSQ_Ballistics, RSQ_Environment_FIELD_EXPERIMENTAL, RSQ_GlowInTheDark_FIELD_EXPERIMENTAL, RSQ_GunBonsaiVR,
    RSQ_Melee, RSQ_Monsters, RSQ_Optimization, RSQ_Score, RSQ_SlowMo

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

## 2. State

Done, run on the Linux rig as a set (fight, save, load, next map), **never seen in a headset**, not timed on his PC:
- Clean-up of the mods; scripts trimmed (Monsters, Avatar, Gun Bonsai VR, SlowMo, Score); eight dead Melee moves and Score's
  Star Punch, Meteor, Choke and Cut out, with empty classes so old saves load.
- Lighting: painting new ground costs less than half; floors read a fifth to a third less; light comes back after loading a save.
- Smooth bullet holes (his choice "Smooth"), in Glow In The Dark and in Ballistics.
- RSQ Environment holds MTO Liquids (whole, MObreck's files untouched), OpenWindows and LiveReverb (both rewritten).

## 3. What is next, in his order

1. Last leftovers cleaned out: Saber's unused picture sets S, L, M, N (`design/REBUILD_HANDOFF.md`, the Saber row); old README lines.
2. Explosions whiting out the screen: a rocket at 200 units fills the view white for several frames; it is the blast's own
   sprites. **Show him before and after first.**

Waiting on him: gray voxels (he will look when he plays); which parked Wheel readers to bring back, if any.
Found, not changed: `RSQ_Environment_FIELD_EXPERIMENTAL.pk3` does not start without the lighting pack; the plain `RSQ_Environment.pk3` does.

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
