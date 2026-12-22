# BD22 VR Reloaded in the Avatar's hands: what it would take

Scoped 2026-12-21 from RSQ_BD_VR_Reloaded 3.0.6.16 (commit 099dbff) and RS_Avatar.

**Built the same day: the cheap way below, as an add-on. See [../bd22/README.md](../bd22/README.md).** It did not need
RS_Avatar's tables: all 138 frames, the 25 uncovered ones too, were solved from BD22's own models. The rest of this
page is the scope as it was written before the build.

## What BD22 VR Reloaded has today

- Its hands are the FBX hand, baked as models: **36 hand models, 110 hand frames in use**, drawn by **72 weapon
  classes** through 155 model blocks in 14 MODELDEF lumps.
- Every one of those blocks uses **one fit** (`Scale -1 1 1`, `Offset 0 -24 -10`) and **one skin** (`fbx_hand.png`).
- Unlike a Forge2 set, the hand is not in one place: each gun's hand model has the hand where that gun wants it.

## What RS_Avatar already knows about them

`VRHANDS.rsq` and `VRHANDPOSE.rsq` (made from BD Reloaded 2.0.4e) say, for a hand frame, where its palm is and the
fifteen finger turns. They cover **85 of the 110** frames in use today. The 25 they do not cover are all left-hand
models: the 19 frames of `fbx_s192_L` (the shotgun's reloading hand), and six frames of support hands (`fbx_b1_L`
twice, the minigun's bar, the flame cannon, the chainsaw, `fbx_melee_DSweap_sup_L`).

## The cheap way: swap the files, change nothing in BD22

Because there is one fit and one skin, the suit's gauntlet can take the FBX hand's place **without touching BD22's
MODELDEF or code**: an add-on pk3, loaded after BD22 VR Reloaded, that carries a gauntlet model under each of the 36
hand models' own names (same frames, the gauntlet in that frame's pose, where that frame's palm is) and the suit's
skin under `fbx_hand.png`'s name, plus the `RSQAVHND` lines that bring the forearm to each gun's hand. Take the add-on
out and BD22 is exactly as it was.

- It lives in this repository (the Avatar's), not in BD22's.
- It inherits BD22's poses as they are. **The poses the owner called bad on some guns stay bad**, and the suit's
  fingers are half as long again as the FBX hand's, so the fit to each gun has to be closed up (the same fitting the
  Avatar does for a Forge2 grip).
- The 25 uncovered left-hand frames need their pose worked out from the BD22 models themselves (every hand model is
  the same 1,937-point mesh, so it can be solved), or they keep the FBX hand until then.
- Size of the job: about what Simon Belmont's body took for the 85 covered frames; the 25 others are extra.

## The other way: after Forge2 remakes the set

If Forge2 remakes BD22's guns, each gun comes with a grip solved for it and a hand at Forge2's one seat. Then nothing
special is needed: the set draws `held_hand.md3` as [FOR_WEAPON_SETS.md](FOR_WEAPON_SETS.md) says. The poses are then
as good as Forge2's solve, not as good as the old bakes.

## What stands in the way of testing either

- The rig here has no Brutal Doom and no doom2.wad, so nothing of BD22 can be run on it yet.
- This session can read RSQ_BD_VR_Reloaded but cannot push to it (GitHub access for that repository is not set up for
  it). The cheap way does not need to.
