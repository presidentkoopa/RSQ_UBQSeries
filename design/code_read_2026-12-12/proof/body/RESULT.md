# proof/body: RSQ Tactical Rig height, RSQ FnF flashlight lag (rig only, not headset-confirmed)

The scenario is the same for OLD (/home/claude/proof/old) and NEW (/home/claude/proof/new). It ran on the real QuestZDoom 17.3
rig, on a wide flat UDMF map (wide.wad: tools/mkflat.py, the stairs kit's flat map widened to 2400 units), with
RSQ_TacticalRig.pk3 + RSQ_FnF.pk3 + a TEST-ONLY probe (bp_probe.pk3, source in probe/, never ships). The rig started
from a fresh config (rig.py copies the test ini, which has no rsqtr_/rsqff_ entries), vr_crouch_use_button on and
vr_height_adjust 0. Heights are metres above the room floor (viewz - the pawn's ViewHeight, as the mods compute it). Places
are read through RSQTR_RigService ("region.x/y/z", "torch.z", "rig.region"). The cigarette pocket is read from RSQTR_Cig.Pocket.
Logs are in runs/old.log and runs/new.log. The full tables are in runs/analysis_full.txt.

| bug | scenario | OLD | NEW | verdict |
|---|---|---|---|---|
| TR: rig hangs from the pawn's fixed 1.447 m eye | default config, unmeasured (k 1), headset eye 1.62 / 1.75 / 1.85 m: left/right shoulder holster height | 1.347 / 1.347 / 1.347 m: eye -0.273 / -0.403 / -0.503, i.e. (eye - 1.447) + 0.10 under the eyes | 1.520 / 1.650 / 1.750 m: eye -0.100 at every height (README: 10 cm) | PROVEN |
| same | chest / hips / cig pocket, same three heights | chest 0.987, hips 0.747, pocket 1.147 at every eye height: eye -0.633 / -0.873 / -0.473 at 1.62 (README -0.46 / -0.70 / -0.30), -0.863 / -1.103 / -0.703 at 1.85 | chest eye -0.460, hips eye -0.700, pocket eye -0.300, flashlight clip eye -0.880 at all three heights | PROVEN |
| same + Measure Height worsens it | rsqtr_eye_m = eye (k 1.08 at 1.75 m, 1.142 at 1.85 m) | hips 0.691 m (eye -1.059) at 1.75 and 0.648 m (eye -1.202) at 1.85: measuring moves them DOWN | hips eye -0.756 (1.75) and eye -0.799 (1.85) = -0.70 x k; shoulders eye -0.108 / -0.114 | PROVEN |
| hands at the README shoulder spot | qz_rhand / qz_lhand at (±0.18, eye - 0.10, 0.08 back), k 1 | hand 0.173 / 0.303 / 0.403 m from the shoulder holster's centre (radius 0.14); rig.region main/off = -1/-1 (not in any holster) at all three heights | 0.000 m; rig.region = 5/4 (right / left shoulder) at all three heights | PROVEN |
| Rig Height (rsqtr_rig_u) | eye 1.75, rig_u +0.30 / -0.30 / 0 | no effect (cvar unknown to OLD): shoulders 1.347 each time | shoulders 2.047 / 1.444 / 1.741, hips 1.447 / 0.844 / 1.141: every place moves +0.30 / -0.30 together (*) | PROVEN (feature) |
| Rig Length (rsqtr_rig_stretch) | eye 1.75, stretch 1.2 / 0.8 / 1.0 | no effect | hips at anchor -0.760 / -0.640 / -0.700 (= -0.40 + -0.30 x stretch); shoulders stay at anchor -0.100; chest -0.472 / -0.448 / -0.460 (*) | PROVEN (feature) |
| migration (cfgver 12) | rsqtr_cfgver 11 + defaults, then a map load | n/a | rsqtr_anchor stays 1, shoulders 1.520 | PROVEN |
| migration, hand-placed | rsqtr_cfgver 11 + rsqtr_r4_u -0.15 (left shoulder Up moved), then a map load | n/a | rsqtr_anchor -> 0, with the console note "kept your hand-placed holster layout ... (Rig Anchor: Game View)". Every place is exactly at its OLD height (L shoulder 1.297, R shoulder 1.347, hips 0.747, pocket 1.147) | PROVEN |
| FnF: stowed flashlight on its clip a tic behind | flashlight on its clip, walk forward 70 tics (4.75 u/tic), 72 Hz and 30 Hz | trails 4.72 units on average (max 4.75 = a whole tic of walking), at both rates | 0.00 / 0.00 | PROVEN |
| FnF: held beam loses its lead when moving fast | flashlight in the off hand and on, hand still, a 30 u/tic pull (25 tics, set before the mods' WorldTick) | cone trails 15.0 units on average (half a tic; up to 30 in a frame) at 72 Hz; at 30 Hz 20.0 on average, worst tic 45, up to 60 in a frame (two tics) | 0.00 at both rates | PROVEN |
| FnF: overshoot when stopping | the first still tic after walking | the cone overshoots 2.37 on average over the tic (4.75 at the tic's end) at 72 and 30 Hz | 0.00 | PROVEN |
| FnF: held beam trails while walking/strafing | walk 70 + strafe 35 tics at 4.75 u/tic, hand still | 72 Hz: 0.04 on average (max 2.38 for a tic, only on the first tic of a walk). 30 Hz: 0.71 on average, dist 1.38, worst tic 7.13 (9.5 in a frame) on the tics with no frame before them | 0.00 at both rates | PROVEN at 30 Hz; at 72 Hz walking the OLD trail is ~0, NOT "most of a tic" (see note 1) |
| FnF: light (spot) | same runs | same as the cone (the light sits at lens + half the lead): 15.0 fast at 72 Hz, 20.0 at 30 Hz, overshoot 2.37 | 0.00 | PROVEN |

(*) In the Rig Height and Rig Length rows the head had just come down from 1.85 to 1.75 m. With Your Eyes, the kept
standing eye only eases down 2 cm a second (SEAT_EASE) for a drop under SEAT_DROP 0.20 m. So the anchor was still at
1.847 to 1.832 m while those rows were taken, and the rows are measured against it. rig_u +0.30 and -0.30 move every
place by exactly +0.30 and -0.30 against the anchor. Stretch changes only the places below 0.40 m.

Measured frame rates: 72.1 / 72.0 fps (qz_hz 72) and 29.9 / 30.0 fps (qz_hz 30). "Trail" is the drawn position minus
the true position, along the move. It is averaged over the tic at frame fractions 0, .25, .5, .75 and 1, for an actor
drawn from Prev to Pos. A light is not interpolated, so it is compared with the hand at mid-tic. The true position is
the body (pawn x/y, viewz) plus the actor's offset from the body at rest plus f times the body's real move that tic.
With the hand held still that is where the engine draws the hand. All numbers are map units, on flat ground, with no turning.

## Re-run
```
cd /home/claude/proof/body
python3 tools/mkflat.py wide.wad flat                     # the map (already built)
(cd probe && rm -f ../bp_probe.pk3 && zip -q ../bp_probe.pk3 zscript.txt MAPINFO.txt)
flock -x /home/claude/rig.lock python3 run.py old old     # about 4 min of engine time each
flock -x /home/claude/rig.lock python3 run.py new new
python3 analyze.py old new
```
run.py sets WS_IWAD (doom2.wad), WS_RUNS=runs/, WS_RIGBIN=/tmp/rigbin_body, QZ_RES=80, qz_hz 72 (then qz_hz 30 in-script).
Three launches were used (the first failed to compile the probe).

## Notes / anything that looked wrong in NEW
1. **FnF, OLD at 72 Hz while walking:** the held cone did NOT trail by "most of a tic". With a frame every tic, the raw
   OffhandPos x/y is the pawn's current x/y, so OLD's lens is right and its last-tic lead matches a steady walk (0.04
   units on average). The OLD walking lag shows only when a tic has no frame before it (30 Hz: 0.71 on average and up to
   1.5 tics in a frame), on fast moves (the lead is dropped at 24 u/tic), and as the overshoot when you stop. The
   claim should be worded that way, not as a constant trail. The stowed clip did trail a full tic (4.72 of 4.75) at both rates.
2. **NEW, the Your Eyes anchor eases down slowly:** after the headset came down 10 cm (1.85 -> 1.75 m, below the
   0.20 m SEAT_DROP), the whole rig stayed high and eased down 2 cm a second, about 5 s to settle. This is by design (a
   reach to the hip must not drag the rig down), and it rises at once. A player who stoops less than 20 cm for several
   seconds (peeking under something) will see the holsters stay at standing height for a while. It is not a
   regression from OLD (OLD never followed the head at all), but it is worth one line in the notes.
3. NEW's 0.00 lag figures are exact on flat ground with the hand still, because the probe's truth model (the body now,
   plus the move it makes this tic) is the one the fix uses. Wall bumps, slopes and a moving hand were not tested.
   The raw hand field in NEW still lags at 30 Hz (0.67 on average, up to 4.75), as in OLD. That field is the engine's,
   and the fix stops reading it raw.
4. No script errors or VM aborts in either run. The migration note was printed once, only for the hand-placed config.
5. The flashlight clip rose with the rig in NEW (0.567 -> 0.740 m at a 1.62 m eye; eye -0.88 as the code says). It is
   expected, and it is a visible change for players who reach for it by habit.
