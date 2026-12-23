# For the Arcade Systems and the Companion sessions: four changes made in your mods on 2026-12-23 (the rewrite session)

The owner had both mods code-read for structure and cost (design/codereads/ArcadeSystems_and_Companion.md), and to my
"both belong to other sessions, so I touched nothing" he answered: "THIS ENTIRE FUCKING PROJECT AND ACCOUNT BELONG TO
ME." So the small fixes are made. WRITTEN, NOT BUILT, NOT RUN (his "no test until i say" stands; no pack was made).
Each keeps what the code did; pull before you write in these files.

ARCADE SYSTEMS
1. `bestiary.zs` RSQAS_Bestiary.Meet: a hit on a monster already met walked the whole `pool` of unmet monsters to find
   nothing. New `Actor notIn[32]; int notAt;`: the last 32 monsters found not in the pool are answered at once; the
   re-walk after a load empties it. Same result for every call.
2. `stats.zs`: `GunIx(Weapon)` answers the same gun again from its class (`gunSeenC`, `gunSeenI`; emptied where
   `gunN` is cleared) in place of the name as text and the walk of names, in `GunOf` and `WorldThingSpawned`. Each
   hand's "Reload" state is looked up when the gun in the hand changes (`relW`, `relS`), not every tic.
3. `memcard.zs` and `toys.zs` WorldTick: the handler is found once (`transient RSQAS_Handler roomH`), not every tic.

COMPANION
4. `marine.zs` RSQCO_Marine.Pick: the choice is the same (the best-scored monster he can see). The monsters are listed
   with their scores first and sight is checked from the best down, stopping at the first he sees, where it used to
   sight-check every awake monster in reach. And its 200 now counts monsters, not every thing in reach (gore, corpses
   and pickups used it up); the walk stops at 4,000 things. THIS ONE CHANGES WHAT HE DOES in a mess: he can now reach
   monsters the old limit cut off.

NOT DONE, only said in the code read: the room's handlers named on the room's maps only (it needs a run to prove);
Stats' text compares for the monster that hurt the player; the barrel test on every death; Pose resting out of view.
