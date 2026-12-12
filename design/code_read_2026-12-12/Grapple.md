# RSQ Grapple: code-read findings

Scope: Grapple/zscript/rsqgr/core.zs, claw.zs, input.zs, util.zs, service.zs. I skipped the generated templates (handsync, cvkeep, lookup, rsmenu) and jp_original/.
Focus: how the hook moves the player (walls and ceilings, fall damage, lifts, velocity left on after a release), plus performance.
Engine checked against /home/claude/ext/qe (QZD source). The order inside a tic is P_PlayerThink, then WorldTick, then RunThinkers (p_tick.cpp:165-172). `player.keepmomentum` only clears itself once |vel.x| and |vel.y| fall under vr_momentum_threshold (player.zs:1374-1388). Player velocity is not clamped outside water or a crouch (p_mobj.cpp:2083).

Checked and fine: hang SetZ against ceilings and crushers (P_ZMovement clamps it), the ledge snap (it moves you through engine collision, NoRoom and the ceilingz checks), the kick-off and double-jump ceiling cut, death cleanup, the spike victim's NOGRAVITY being given back, maptime stamps (RSQGR_Core is a per-map EventHandler), and the shockwave's friendly check.

---

## G1. A pull that ends without a kick leaves you flying at full pull speed (up to dist/12 a tic). HIGH
core.zs:873-878 (victim died) and 905-910 (blocked / timed out):
```
if (!v || v.health <= 0)
{
    Log(pn, "pull: it is gone before you arrived, you fall");
    victim[pn] = null; SetMode(pn, M_NONE); if (claw[pn]) claw[pn].Back();
```
```
pmo.vel = d / l * pSpeed[pn];      // 912: set every pull tic, keepmomentum = true
```
`pSpeed = max(20, dist/12)` (845). At the default range of 780 that is up to 65 units a tic, and at Range 2048 up to 170. No branch that ends the pull without a kick touches `pmo.vel`. Doom applies no air friction to players. `keepmomentum` also stays on, so the slide after landing is not wiped (player.zs:1374).
**Scenario:** You hook an Imp 700 units away and shoot it with the gun in your main hand while you fly (the obvious thing to do). It dies, and you carry on at about 58 u/t straight through where it stood. After landing you skid hundreds of units on normal friction. If the target was a Cacodemon above you, the leftover vel.z throws you well above it. If it was a monster below, you hit the floor at a large -vel.z, which is fatal with falling damage on (G5). The same happens on "pull.blocked", for example a ledge lip in the way: the upward part keeps going. README says "ends short, and you fall".
**Fix:** in both branches cap the leftover velocity, e.g. `if (pmo.vel.Length() > KICK_OUT) pmo.vel = pmo.vel.Unit() * KICK_OUT; if (pmo.vel.z > 0) pmo.vel.z = min(pmo.vel.z, 4);`, or zero xy and keep only gravity. A small shared `EndPull(pn, pmo)` covers both.

## G2. A wall or floor bite fired while standing loses its full-speed flag on the same tic, so in slow motion the fling is cut short. MEDIUM
core.zs:1326-1330, AirTick:
```
if (ground && mode[pn] == M_NONE && !rising[pn] && !airWait[pn])
{
    EndChain(pn, "LANDED");
    flung[pn] = false;
}
```
ArriveWorld runs from StepFlight at the top of the same WorldTick. It calls Fling() and sets `flung = true` (512-513), but the pawn has not moved yet, so `OnGround` is still true, `rising` is false (Fling never sets it), and AirTick clears `flung` straight away. Fling's own `FullSpeed` lasts only 2 tics. After that, 1274 (`flung && !ground -> FullSpeed`) never fires, and RSQ SlowMo's Slow Me Too rescales the flying velocity by k/was (clock.zs:1170-1196).
**Scenario:** You kick a monster (1.5 s of slow motion), land, and hook a wall from the floor. The first 2 tics of the throw are full speed, then the throw is cut to slow-motion speed mid-air. That breaks "Whenever the hook moves you, you move at full speed" (README) and the lip snap's reach, because the throw falls short. Fired from the air it works, because `ground` is false.
**Fix:** do not treat the bite tic as a landing. For example, in ArriveWorld set `rising[pn] = pmo.vel.z > 0;`. Or in AirTick skip the reset while `lipWatch[pn] && level.maptime <= lipFrom[pn] + 1`.

## G3. Each claw draws up to 460 chain-link actors and moves every one of them every tic. MEDIUM (performance)
claw.zs `CHAIN_STEP = 5.0/3.0`, `CHAIN_CAP = 480`, LayChain:
```
int want = avail > 0 ? int(avail / step) + 1 : 0;
...
else l.SetOrigin(q, true);
```
At the default reach of 780 a full chain is (780-15)/1.667 = 460 RSQGR_Link actors. Each gets a SetOrigin (sector relink) every tic while the claw flies, holds (16 tics on a wall, the whole pull on a monster, up to 70 tics) and comes back. They are sprites, drawn once per eye. Claws can stack: README says "Press Fire Hook again while a claw is still flying: another claw flies as well". Three quick presses put about 1,400 link actors on screen.
**Scenario:** Spamming the hook, or a long pull in a busy fight, is where a "laggy" report would come from on PCVR.
**Fix:** go back to jp's spacing (5 units, about 152 links) or cap at about 160. Alternatively, update only every other link per tic, or use one stretched model piece per N links (as the Whip's thong does).

## G4. The fired claw starts up to a tic's travel behind the hand (input.zs uses the UI-time offset without HandSync). MEDIUM-LOW
input.zs, NetworkProcess:
```
org = pmo.Pos + Unpack(e.Args[2]);
dir = RSQGR_Util.MapDir(...);
if (e.Player == consoleplayer && RSQGR_Util.PoseGood(pmo)) dir = RSQGR_Util.FireDir(pmo);   // dir is refreshed, org is not
```
The packed offset is `HookRaw - pmo.Pos` read in ui (SendPress). OffhandPos is anchored to the frame's interpolated eye (BRIEF), so the offset already lags by (1-frac)·vel. It is then added to a pawn that has moved on. The bare path (`netevent rsqgr_fire`) and the Aim Dot both use `RSQGR_Util.HandPos`, which is HandSync-corrected, so the dot and the claw disagree at speed.
**Scenario:** You press in the air during a fast fling (40-65 u/t) just after passing a door frame or pillar. The claw's trace starts up to about 60 units behind you, on the far side of the frame, bites it, and throws you backward. The dot showed a clear line ahead.
**Fix:** for `e.Player == consoleplayer && PoseGood(pmo)`, set `org = RSQGR_Util.HandPos(pmo)`, as `dir` already does. Keep the packed offset only for other players.

## G5. The hook never softens a landing, so with falling damage on, a downward throw can kill. LOW (only with falling damage set)
core.zs:723 (jp's fling) `pmo.vel.z += -((zh / 4) / 4.0);` and G1's leftover pull velocity.
P_FallingDamage (p_user.cpp:1086) hurts above 19 (ZDoom) or 23 (Hexen) and kills at 84 or 63. Hooking the floor 600 units below adds about -37 on top of gravity. A pull lost toward a monster below keeps up to -pSpeed. None of this matters with falling damage off (Doom's default), but some maps or presets turn it on.
**Scenario:** On a map with falling damage, you hook the courtyard floor from a balcony and take 40-80 damage on landing.
**Fix:** if the owner wants the hook to be fall-safe, clamp vel.z to no lower than about -18 in Fling, and in G1's end-of-pull. Alternatively, while `flung` is set, cancel any damage of type 'Falling' (WorldThingDamaged cannot undo damage; a small PowerProtection-style item or ModifyDamage on an inventory token can).

---
Summary: The serious movement bug is G1. A pull that ends without a kick (the target dies, or a wall blocks you) leaves you with the full pull velocity, up to 65 units a tic at default range, and keepmomentum on, so you sail on and then skid. G2 makes a fling from the floor lose its full-speed status on the bite tic, so in slow motion the throw is cut mid-air. G3 is the likely lag source: 460 link actors per claw, moved every tic, and stackable. G4 starts the claw from an unsynced hand offset, so at speed it can bite walls behind you. G5 (falling damage) only matters with that setting on. No ceiling or wall sticking was found: every move of the player goes through engine collision or is clamped by P_ZMovement.
