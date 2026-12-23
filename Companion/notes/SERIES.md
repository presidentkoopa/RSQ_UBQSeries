# He and the series (2026-12-23)

Owner, 12:39: "look at Grapple, Melee, Shieldsaw, Grenade, Saber, laser sight, optimization, FXLab, Environment, and
ArcadeSysteems. I want our boy informed of these and capable of itneracting with them. ideally the entire series, honewstly,
he's the co-op player we never had". 12:41: "we can develop a custom inventory for thewm with certain weapons so they can
upgrade them as well they way we do with our systesm".

Nothing in here is an instruction. No file of another mod was touched. Where a thing is marked READ, the file and line
are given; where it is marked NOT READ, it is a guess and says so.

## What was built today (in `Companion/` only)

| What | Where | Checked |
|---|---|---|
| He knows which series mods are loaded: one setting of each mod's is looked for, once a map. 30 mods | `zscript/rsqco/series.zs` `RSQCO_Series.Read` | see HANDOFF |
| He answers other mods by name, the series' way: `RSQCO_Service` ("here", "down", "staying", "fighting", "health", "outfit", "is", "at", "foe") | `series.zs`, foot | see HANDOFF |
| RSQ Grenade: he gets clear of a live grenade of yours. Inside 140 units he dives and rolls away; inside 280 he runs from it until it has gone off | `marine.zs` `GetClear`; the handler keeps `RSQGN_Thrown` and `RSQGN_Bomblet` as they spawn | see HANDOFF |
| Two helpers nothing uses yet: the world's speed (SlowMo's "scale"), and tics since your hook last bit (Grapple's "g2.event.tic") | `series.zs` `WorldSpeed`, `Hooked` | compiled only |

## What is already true without writing anything

- **Nothing of yours can hurt him.** His `DamageMobj` takes damage only from a hostile monster (`marine.zs` 239-248). Your
  grenade, saw, saber, fists, hook and whip all pass. Your missiles fly through him (`CanCollideWith`, 133-141).
- **What you hit, he fights first, and he leaves you the kill.** Any hit whose source is you marks the monster yours
  (`handler.zs` `WorldThingDamaged`). That covers a Melee punch, a Grapple kick (30 damage, Grapple README), a saw, a saber,
  a grenade. NOT CHECKED on the rig with those mods loaded; it follows from the code.
- **In your slow motion he is at full speed.** RSQ SlowMo leaves every class whose name begins RSQ, UBQS or SSQ in real
  time (READ: `SlowMo/zscript/rsqsm/clock.zs` 1579). His class is `RSQCO_Marine`. So the bullet time you asked about for
  him at 05:19 is already there: the world slows and he does not. NOT SEEN on the rig.
- **DOWN, score, the wheel, Avatar's two bodies**: done earlier (HANDOFF).

## The ten you named: what each is, what he does today, what is next

**RSQ Grapple** (READ: README; `zscript/rsqgr/service.zs` 1-53). One press throws you at a wall or onto a ledge, or flies
you to a monster for a kick. It reports what it did by name: `g2.mode` (5 flying to a monster, 6 snapping onto a ledge),
`g2.event` / `g2.event.tic`, and for a monster `g2.kicked`.
- Today: he follows a hook the slow way. Your flight is in your trail as jumps he cannot make, so he waits out his ladder
  and then catches up unseen.
- Next: he hooks after you. When your hook has bitten in the last second and he cannot walk to you, he fires a claw of
  his own at the place you landed and flies that line. And the tandem: a monster you have kicked into the air is the one
  he shoots.
- Needs from the Grapple lane: nothing. Its service already says all of it.

**RSQ Melee** (READ: `zscript/rsqml/service.zs` 1-76). Fists, guard, headlock, barrel throws, launches. Its service names
a punch's kind and power, a monster in a headlock (`headlock.holding`), a monster you launched (`launch.age`).
- Today: your punch marks the monster yours, as any hit does.
- Next: he never shoots the monster in your headlock (it is your shield). A monster you uppercut into the air he shoots
  while it is up: your launch, his shot, RSQ Score's Air Combo. A fist bump: your glove on his raised fist is the
  series' first handshake, and the natural place to start trust. His own melee: a rifle butt when a monster is on him.
- Needs from the Melee lane: for the fist bump, a way to be told a glove met something that is not a monster. NOT READ:
  whether a punch on a friendly actor is reported at all.

**RSQ ShieldSaw** (READ: class list only: `ssq/disc.zs` `SSQ_Disc`, `ssq/guard.zs`, `ssq/shield.zs`; NOT READ further).
A shield that blocks and a saw you throw.
- Today: the saw passes through him and cannot hurt him.
- Next: he stands behind your raised shield when something big is firing (the shield is a place to be, like cover). He
  ducks a saw coming back to your hand if its line crosses him, for the look of it.
- Needs: a way to ask "is this player's shield up, and which way does it face". NOT READ: whether its services say so.

**RSQ Grenade** (READ: `zscript/rsqgn/thrown.zs` 1-60, 352-353; `upg.zs` 60-110, 270). Nine kinds, cooked, shot out of the
air. Blast 85 over 200 units then 75 over 255.
- Today: he gets clear (built, above).
- Next: he carries his own and throws on your word ("frag out" as a wheel order), with your blast rules: never where
  you stand. He shoots your grenade out of the air over a crowd when you ask (the mod already lets "another player's
  shot" set one off, `thrown.zs` 43-51, but that test is for a player's shot: NOT READ whether his would count).
- Needs: his thrown grenade to count as a player's for score. That is the Grenade lane's call.

**RSQ Saber** (READ: class list only: `ubqs_thrown.zs` `UBQS_Thrown`, `ubqs_force.zs`; NOT READ further).
- Today: the blade and the thrown saber pass through him.
- Next: Force push on a monster is your hit, so he follows it up. Whether the Force can move HIM (throw him across a gap
  as a trick) depends on what `ubqs_force.zs` scans for; he is not flagged a monster, so probably not today.

**RSQ LaserSight** (READ: `zscript/rsqls/sight.zs` 1166-1235). It answers where each hand's beam is: `laser.beam`,
`laser.line` (muzzle and direction), and `muzzle.at`.
- Today: nothing.
- Next: the beam is how you point for him. GO THERE and "that one" (attack my target) read the beam's line when a beam is
  on, so what the dot is on is what he is told. His own gun gets a beam of a second colour, so you see what he aims at:
  the single most useful thing a partner can show you.
- Needs: nothing for reading the beam. For his own beam, either the LaserSight lane draws a beam for an actor that asks,
  or he draws a plain one himself.

**RSQ Optimization** (`Gore/`; READ: series README section only). It takes Brutal Doom's throwaway effects over by name
and makes monster bullets cheap rounds you can dodge.
- Today: nothing of his is taken over (his pieces and pellets are his own classes).
- UNPROVEN AND IT MATTERS: "monster hitscans become rounds you can dodge". If those rounds are tested against the player
  only, a zombieman can no longer hurt him with Optimization loaded. NOT READ. One rig run with Brutal Doom would settle it.
- Next: his own effects stay inside its budget: he makes no actor for a pellet, and his body is 15 actors (18 with the gun).

**RSQ FX Lab: Guns / Hits** (READ: series README section only). Looks for guns (legendary colours, glint, elemental
coats) and for hits.
- Today: nothing.
- Next: when he has his own guns, their looks come from here, and an outfit could take an FX Lab look as its material
  (the glint over Solid Gold). NOT READ how a look is bound to an actor.

**RSQ Environment** (READ: `zscript/rsenv/doors.zs` 85-92; README not read). Weather, world sound, door sounds by
material, floor types (`TERRAIN.mto`). Its service gives a door's sound.
- Today: nothing. His footsteps are three sounds of his own, the same on every floor.
- Next: his boots sound like the floor he is on, asked of Environment. He reacts to weather (shakes off rain coming
  indoors: an idle, not a system).
- Needs: a "what is this floor" answer in its service, as it has for doors.

**RSQ Arcade Systems**: its own page, `ARCADE_GAMES.md`.

## The rest of the series, in one line each

He detects all of these (the table in `series.zs`). What he would do with each:
Avatar (his body, done) · Tactical Rig (his own rig drawn on his chest; he hands you a magazine) · Distance Grab (you
can pull a thing out of his hand; he tosses you what you point at) · Wheel (his orders, done) · Score (his kills are
yours, done; a row for tandem kills) · SlowMo (full speed in yours, above; he may start one for both of you when he
dives from a rocket: its service takes "start") · Gadgets (he carries one: the sentry's friend) · Gun Bonsai VR (his
guns level and take upgrades: below) · Gun Cards (a card for his gun on your HUD) · Monsters / Miniboss (he already
leaves bosses to you) · Whip, Ballistics, Droplets, FnF, Glow In The Dark, Texture Lights, PlayLog, Controls (nothing
needed beyond not breaking them; PlayLog could log him).

## His own inventory and upgrades (planned, not built)

Your 12:41 ask. The shape that fits the series:
1. He holds real inventory items, as a player does, so the series' own code can see them.
2. His guns are Forge2 guns. This is the part that is PARKED: the message for the Forge2 lane
   (`notes/FORGE2_BRIEF.md`) was never sent, and nothing is built on it until its answer is in front of me.
3. Upgrades the way you get them: Gun Bonsai VR levels a gun by the damage it does. His gun would earn the same way.
   NOT READ whether Gun Bonsai counts damage from an actor that is not a player.
4. You outfit him at the break room's gun bench: the bench already shows any gun you carry and its attachments.

Decision for you, when you want the inventory started: send the Forge2 message, or tell me to build it on Doom's own
guns first.
