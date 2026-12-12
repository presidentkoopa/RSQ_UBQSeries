# Map-change proofs (level.maptime stamps on things that travel)

Rig only (QuestZDoom 17.3 Linux rig), not headset. One batched launch per build, same script:
Doom 2 + brutal22test6 + RSQ_Melee, RSQ_Saber, RSQ_Miniboss, RSQ_Monsters (old/ or new/) + a test-only probe
(`mcp_probe.pk3`, never ships). MAP01: `kill monsters`, wait 2000 tics, then at MAP01 t2065 a Force Push (main-hand saber, `+altattack`),
t2132 `netevent rsqmb_comeback` (the REVIVE/REVENGE boost's own test event), t2136 the Yellow burn on the player
(`RS_BDFx.Ignite`, the real Ignite path), t2141 a jab that lands (real `qz_rhand` steps, 3.54 m/s), then the exit at once
(`level.ChangeLevel("MAP02", 0, CHANGELEVEL_NOINTERMISSION)` = the player and inventory travel, as at an exit switch) at t2143.
MAP02 (clock restarts at 0): jab at the same target at t13-16, Force Push at t80, status to t215.

| bug | scenario | OLD (main) | NEW (bugfix/code-read) | verdict |
|---|---|---|---|---|
| Melee: a fist dead on the next map (static handler `lastHit`) | jab lands at MAP01 t2141, exit 2 tics later; same jab on MAP02 t13-16 | MAP02: hand never re-arms (`armed 0`, lastHit 2141 vs maptime 0-215), **0 punches land**, target untouched | MAP02 load resets lastHit to -1000; hand arms, **jab lands t16, 27 damage** | PROVEN (real hand driven) |
| Saber: Force Push/Pull dead on the next map (`UBQS_Force.pushReady`) | push at MAP01 t2065 (works in both: `ubqs/push`); push again on MAP02 t80 at a zombie 120 ahead | MAP02: pushReady 2117 vs maptime 80: **only the "off" click** (`ubqs/off` vol 0.25), 0 pushes, 0 damage | MAP02: pushReady reset to 0; **`ubqs/push`, zombie takes 12 Saber damage**; new cooldown 133 (=81+52) | PROVEN (real alt-fire press) |
| Miniboss: comeback x1.5 carried into the next map (`RSQMB_Power.comebackUntil`) | REVENGE/REVIVE boost (10 s = 350 tics) at MAP01 t2132, exit 11 tics later | MAP02 load: **comebackLeft 2482**, Mult 1.50; still 2267 left / x1.50 at MAP02 t215 (would last ~71 s on MAP02) | MAP02 load: **comebackLeft 338** (350 - 12 spent on MAP01), counting down, 124 at t215 (ends at ~t338 = the 10 s total) | PROVEN (state via probe: the same `RSQMB_Power.ComebackLeft` / `MultOf` that `ModifyDamage` uses) |
| Monsters: Yellow burn on the player burns on across the map (`RS_BDBurn.endTic`) | burn set at MAP01 t2136 (70 tics), exit 7 tics later | MAP02: burn item present all run; **22 Fire hits on MAP02 (2 each), hp 98 -> 54 by t210**, would run to ~t2206 | MAP02: **7 Fire hits, last at t60**, burn gone by t79; hp stops at 84 (total burn = 70 tics, as designed) | PROVEN (real Ignite path; damage measured by WorldThingDamaged) |

Controls that hold in both builds: the MAP01 push works (`ubqs/push`, pushReady set to 2117), the MAP01 jab lands (27 damage), the
comeback starts at 350 tics x1.50, the burn deals 2 every 10 tics. No `Script error` / VM abort in either log.

Smoke run (`runs/smoke_old.log`, OLD, 300-tic wait) showed the same three state bugs; its MAP02 punch DID land because the hand had re-armed
on MAP01 before the exit: the Melee bug needs the exit within ~6 tics of a landed punch (the "punch the exit switch" case the fix names),
which the full script does.

## Re-run

```sh
cd /home/claude/proof/mapchange
(cd probe && rm -f ../mcp_probe.pk3 && zip -q -r ../mcp_probe.pk3 .)
flock -x /home/claude/rig.lock python3 run.py old mc_old     # ~70 s of engine
flock -x /home/claude/rig.lock python3 run.py new mc_new
# MC_WAIT=<tics on MAP01 before the late actions> (default 2000)
grep -E "^MARK|^MCP (ask|loaded|exit|ignited)|punch lands|by ubqs_force|ubqs/(push|off)|Fire" runs/mc_old.log
```

Logs: `runs/mc_old.log`, `runs/mc_new.log` (+ `.out`), `runs/smoke_old.log`.

## Anything wrong in NEW

Nothing found. Note for the release notes: in NEW a comeback taken just before an exit still finishes its own remaining
time on the next map (338 tics here); that is the countdown design, not a carry-over. Same for the burn (its remaining
~62 tics). Not covered here: Saber Pull/Grip/lock-on and Melee Parry/combo stamps (same reset code paths as above, not
driven separately).
