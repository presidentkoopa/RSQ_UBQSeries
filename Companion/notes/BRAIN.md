# His brain: what is built and by whom (2026-12-24 12:13)

From `PARTNER_REPORT.md` (one) and `PARTNER_REPORT_2.md` (two), the owner's own research. The core is `zscript/rsqco/brain.zs`; three more files stand on it. All on `companion-brain`.
Switch: He Thinks For Himself (`rsqco_brain`). OFF MUST BE THE MARINE HE WAS, TO THE LETTER: every hook asks `BrainOn()`.

## What the core gives the others (all functions of RSQCO_Marine)
`BnBand()` 0 easy, 1 working, 2 hard, 3 falling apart · `bnDanger`, `bnHisDanger` 0 to 100 · `bnWho[]` the awake monsters about you, with `bnSeeYou[]`, `bnSeeHim[]`, `bnClaim[]` beside it ·
`BnClaimOf(mo)` · `BnSeesYou(mo)`, `BnSeesHim(mo)`: no new trace · `bnBehind` the share of them behind you · `bnNear` how many within 512 · `BnCover()` he is covering you ·
`YouReload()` · `bnHurtBy` what hurt you in the last 3 s · `BnMay(what, who)` may a thing begin · `BnDid(what)` · `bnPeak` the worst of this fight · `bnHardTic` since when it has been falling apart.
Traces already spent: 4 sight checks a tic. A file on top may spend 3 more a tic, no more.

## The three
1. `place.zs` WHERE HE STANDS (one 2.8, 2.9; two A2, A3, C2): spots scored, never in front of your guns, beside you in a fight and at the edge of your view, at your back when they are, doors.
2. `signals.zs` WHAT YOU SEE OF IT (one C4, E1, E3, 6; two A3, E): he looks at what he notices, the head before the gun; covers your reload; calls the retreat; one look at you after a hard fight.
3. `rival.zs` HUNTING YOU, AND AN EQUAL (one F1, F2, D3; two F): he is given a hint of where you are and never the place; pressure that rises and lets go; aim that settles; what he remembers.
## What `signals.zs` gives the others
`RetreatOn()` he is in a retreat and `SgRetreatMove` moves him: nothing else may · `SgNotice(mo, where)` turn his head to it · `SgSnap(tics, share)` look at you now, at that share of your height ·
`SgNod()` a nod to you · `SgLoading()` you are loading by hand (in `YouReload()` already). It spends: a sight check every eighth tic, one trace a tic while his laser is on the floor.

NOT NOW: personalities ("that can come much later", his word), learning your habits (one D2), making monsters fight, trust's new steps (one G3).
