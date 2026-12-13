# RSQ Grenade: defaults audit (brand-new player, zero setup)

Sources: Grenade/CVARINFO.txt, MENUDEF.txt, README.md, zscript/rsqgn/{thrown,explosions,blast,hand}.zs.
Menu: Options > Radiant Silvergun Options > RSQ Grenade. **No preset rows** (no PRESETS block; no entry in presets.py).

**Identity feature (must stay on):** the hand grenade you arm and throw with your body: pull the ring (or bite it), swing,
let go (`rsqgn_on` On, `rsqgn_replace_bd` On).

## A. On screen / in the world all the time
- Nothing on the HUD. "No grenades" appears on an empty quick throw.
- **Barrels blink** lit and unlit for 10 tics before they blow, with one of five new explosions
  (`rsqgn_barrel_on` On, `rsqgn_barrel_kind` 0 Random; "Barrels"). The art is **x2 size** (`rsqgn_barrel_size` 2.0). Lands as:
  big, readable, arcade. The blink is a fair warning. **KEEP.**
- **Grenades scattered** in every map: up to 4 singles and 2 packs (`rsqgn_scatter` On). **KEEP.**

## B. Happens to you by itself
- **Quick Grenade slow motion:** every quick throw asks SlowMo for **1.5 s** at the world depth (hand.zs QUICK_SLOW_MS 1500;
  SlowMo's `rsqsm_trig_quicknade` On). This applies only with the key bound; RSQoopaControls binds it to modifier + right stick up.
  **KEEP** (it sets up the skeet).
- **Explosion lights Full** (`rsqgn_fx_lights` 2): a stepped light (white-yellow punch, then fire, then glow) on every blast,
  up to 8 at once. Lands as: the room flashes. In a dark Doom map in VR that is a real brightness swing. **KEEP**, but watch in
  chains. If testers squint, SOFTEN to 1 Simple.
- **Chain screen kick** (`rsqgn_chain_kick` On, "Screen Kick on Chains", Test page): from the third barrel in a chain, a real
  **camera quake** (A_QuakeEx intensity 1-2, 3-7 tics, explosions.zs:688). **OFF BY DEFAULT**: camera shake is the one
  thing VR should never do unasked. The blast and the sound sell it already.
- Chain escalation, mega and mushroom blasts (`rsqgn_chain_escalate` On, mega every 3, mushroom every 5, outdoors only).
  These are spectacle and are already scaled down (`rsqgn_mega_size` 0.6). **KEEP.**

## C. Fires from a gesture you might do by accident
- **A slow release cooks the grenade in your hand.** With the pin out, letting go of fire with the hand under 2.2 m/s
  does not drop or lob it: the spoon flies and the 3 s fuse burns **in your hand**. Hold on and it goes off at your body
  (85 + 75 damage). That can kill a 100-health player. Warnings: a tick each second, and the flash runs amber then red.
  Lands as: the classic beginner self-kill from a gentle toss. **TEACH** (the Training Room must show cook, then throw).
  SOFTEN `rsqgn_fuse` 3.0 to 4.0 for more time to react.
- **Shooting your own grenade** (`rsqgn_shoot` On, `rsqgn_shot_r` 0.35, a 6-tic grace): from 6 tics out (about 0.75 m on
  a slow throw) any of your own bullets passing within 0.35 m sets it off: 85 damage over a 200-unit (~6 m) radius.
  A player who throws and keeps firing at the same target can blow it up at arm's length. **SOFTEN**: Only in Slow
  Motion On (`rsqgn_shoot_slowmo` true). The skeet still works off the Quick Grenade's own 1.5 s slow-mo, so the
  trick stays and the trap goes.
- **Pin with your teeth** (`rsqgn_face` On): fire held on the grenade hand within 15 cm of the mouth for 12 tics. That is
  rarely by accident, and fun. **KEEP + TEACH.**
- **Alt fire cycles the type** (`rsqgn_kind_alt` On, `rsqgn_kinds_free` 1 All Types): nine types, Frag to Infight. With
  Gun Bonsai VR, All Types means learned types only, so it is gated already. Without it, all nine are there from the start.
  **TEACH.** (If Gun Bonsai VR is not in the standard load, SOFTEN to Frag Only.)

## D. VR comfort risks
- Chain screen kick (camera shake): see B. **OFF BY DEFAULT.**
- Full explosion lights: big brightness swings in dark rooms (see B).
- The Original grenade blast (`rsqgn_blast_style` 0, not default) carries a 30-tic quake (blast.zs:383). The default New
  blast has none. Keep New.

## E. Difficulty / numbers
- Start with 3 grenades, carry 8 (16 with a backpack), plus scatter. Generous. **KEEP.**
- **Barrel Blast Radius x1.5** (`rsqgn_barrel_radius` 1.5): 128 damage reaching 192 units, and up to 336 in a chain.
  A zombie shooting a barrel beside you now reaches you from further. Lands as: more "what killed me". The blink
  helps. **SOFTEN** to 1.25, or KEEP if the owner wants the big-boom feel (it is his 11-12 call).
- Frag 85/200 then 75/255, and it hurts you (stock rule). Incendiary burns you only with Brutal Doom (`rsqgn_fire_self` 0 Auto).
  **KEEP.**
