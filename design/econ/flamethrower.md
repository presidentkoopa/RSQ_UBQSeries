# Flamethrower picked up with 0 ammo in the main hand (2026-12-19)

Owner's report: "identify and repair the bug which causes the flamethrower to be picked up with 0 ammo in the mainhand,
it can only be fired after selected by the offhand via the wheel."

## Cause
1. The pickup gives no fuel. BD22's `Flamethrower2` (brutal22test6 actors/Weapons/Flamethrower.dec:1-16; our copy
   src/actors/Weapons/Flamethrower.dec) has `Weapon.AmmoType "Gas"` and no `Weapon.AmmoGive`, so the default 0 applies.
   BD22's maps place the weapon itself: BDWeaponSpawner `SpawnFLamethrower: A_SpawnItemEX("Flamethrower2")` and the
   replacement state `Flamethrower: A_SpawnItemEx("Flamethrower2", ...)` (brutal22test6 DECORATE, about lines 395796 and 396149 of the
   concatenated pk3 text). Only `FlameThrowerSpawner`'s Pickup adds `Gas 300`, and the Spawn11/12 crates scatter 6 Gas cans.
   So a placed or dropped Flamethrower arrives with Gas 0.
2. The main hand fires only from its canister. counters.zs RealTick (REAL[] = 1 for Flamethrower2) fills
   RSQ_Mag_Flamethrower2 from the Gas pouch on the first tic the gun is held (counters.zs:290-297, `top` with
   `min(CAP - M, pouch)`). With a pouch of 0 the canister stays at 0, nothing is lent into Gas, and BD22's Ready falls through
   `A_JumpIfNoAmmo("ReadyDry")` (Flamethrower.dec:114) into ReadyDry: no fire. RSQ_Empty is not given because the pouch is 0
   (counters.zs `e = magOut || (M <= 0 && pouch > 0)`), so no reload is offered either. The hand has nothing to reload from.
3. The off hand gets free fuel. Owning the gun grants its off-hand copy "loaded" (dual.zs GrantBoth -> GiveCopyLoaded ->
   GiveCopy, dual.zs:77 `mo.SetInventory(mc, RSQ_DualTable.MagMax(i))`: RSQ_GasOff = 100, dualtable.zs Mag/MagMax index 13).
   RSQ_Off_Flamethrower2 (DECORATE.rsqdualfl:24-26, 190-199) burns RSQ_GasOff. So the Wheel putting it in the off hand
   fires at once, while the main hand reads 0. SwapMags (dual.zs:197) does not move fuel between the two because the main gun
   has no Ammo2. The Wheel is not at fault: it only picks the hand, and dual.zs Hands swaps in the right version.

## Fix (uncommitted, src/actors/Weapons/Flamethrower.dec)
The Minigun has the same fix (Minigun.dec: `Weapon.AmmoGive 200`, "BD22 gave 0"): picking the Flamethrower up gives one
canister, 100 Gas (counters.zs CAP[1]). RSQ_Off_Flamethrower2 keeps `Weapon.AmmoGive1 0`, so the copy given by
GiveCopy does not take a second 100. Purist inherits it.

```diff
diff --git a/src/actors/Weapons/Flamethrower.dec b/src/actors/Weapons/Flamethrower.dec
index 8723f98..f7f11df 100644
--- a/src/actors/Weapons/Flamethrower.dec
+++ b/src/actors/Weapons/Flamethrower.dec
@@ -5,6 +5,13 @@ ACTOR Flamethrower2 : BrutalWeapon
 	Inventory.ForbiddenTo ""
 	Weapon.AmmoType "Gas"
 	Weapon.AmmoUse 1
+	// posefix (2026-12-19, owner: "the flamethrower to be picked up with 0 ammo in the mainhand, it can only be fired after
+	// selected by the offhand via the wheel"): picking the Flamethrower up gives one canister's worth of Gas (100, counters.zs
+	// CAP[]). BD22 gave 0 (no AmmoGive): its maps place the Flamethrower2 itself (BDWeaponSpawner SpawnFLamethrower, the
+	// Flamethrower replacement state) and only FlameThrowerSpawner's Pickup added Gas 300. The off-hand copy comes loaded
+	// (dual.zs GiveCopy: RSQ_GasOff 100), so the off hand could fire while the main hand's canister topped up from an
+	// empty pouch (RealTick) and sat in ReadyDry. As the Minigun (Minigun.dec: AmmoGive 200). The copy keeps AmmoGive1 0.
+	Weapon.AmmoGive 100
 	Weapon.SelectionOrder 3300
 	-WEAPON.NOALERT
 	+WEAPON.EXPLOSIVE
```

## Proof on the rig (QuestZDoom 17.3 headless, InVR 1, rsr_reload 1; owner's load order with the BD22 VR pk3 swapped)
Probe /tmp/econ/ftprobe.pk3 (`ft_give`: spawns a Flamethrower2 at the player and calls Touch (the map pickup), then raises it in the
main hand; `ft_stat`: the counters and the main hand's state; `+attack` 20 tics then `ft_fire`). Runner /tmp/econ/ftrun.sh
(VRR=<pk3>). Script: `wait 60; ft_stat; ft_give; wait 50; ft_stat; +attack; wait 20; ft_fire; -attack; wait 30; ft_stat`.

BEFORE (pk3/1.2_BD22_VR-Reloaded_3.0.6.2.pk3), /tmp/econ/ft_before.log:
```
FT ft_stat t60: main BrutalPistol (ammo1 Clip1 63) checkammo 1 state Ready | off rsq_hands | Gas 0, Mag 0, Lent 0, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 0 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
FT give t60: before Gas 0, Flamethrower2 0
FT give t60: picked up yes; Gas 0, RSQ_GasOff 0
FT ft_stat t110: main Flamethrower2 (ammo1 Gas 0) checkammo 1 state ReadyDry (dry: cannot fire) | off rsq_hands | Gas 0, Mag 0, Lent 0, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
FT ft_fire t130: main Flamethrower2 (ammo1 Gas 0) checkammo 1 state other (tics 2) | off rsq_hands | Gas 0, Mag 0, Lent 0, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
FT ft_stat t160: main Flamethrower2 (ammo1 Gas 0) checkammo 1 state ReadyDry (dry: cannot fire) | off rsq_hands | Gas 0, Mag 0, Lent 0, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
```
AFTER (BD22_VR-Reloaded_3.0.6.3-test.pk3, copy in /tmp/econ/), /tmp/econ/ft_after.log:
```
FT ft_stat t60: main BrutalPistol (ammo1 Clip1 63) checkammo 1 state Ready | off rsq_hands | Gas 0, Mag 0, Lent 0, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 0 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
FT give t60: before Gas 0, Flamethrower2 0
FT give t60: picked up yes; Gas 100, RSQ_GasOff 0
FT ft_stat t110: main Flamethrower2 (ammo1 Gas 10) checkammo 1 state Ready | off rsq_hands | Gas 10, Mag 100, Lent 10, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 0
FT ft_fire t130: main Flamethrower2 (ammo1 Gas 10) checkammo 1 state Fire/Hold | off rsq_hands | Gas 10, Mag 81, Lent 10, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 19
FT ft_stat t160: main Flamethrower2 (ammo1 Gas 10) checkammo 1 state Ready | off rsq_hands | Gas 10, Mag 76, Lent 10, Pouch 0, Empty 0, NoMag 0 | RSQ_GasOff 100 | InVR 1 rsr_reload 1 nonstd 1 | flames thrown 24
```
Before: Gas 0, canister 0, ReadyDry, 0 flames while the trigger was held. The off-hand copy sits on 100 RSQ_GasOff.
After: Gas 100 at pickup. RealTick moves it into the canister (Mag 100, 10 lent back into Gas as designed), the state is Ready, and
holding the trigger threw 24 flames (Mag 100 -> 76).
(`checkammo` is CheckAmmo with requireAmmo false, so it reads 1 both times and means nothing here. The state and flame count are the evidence.)
Compile check: `./qz <base.txt with the test pk3> -norun` exits 0, with no script errors (/tmp/econ/ft_norun.out).

## Notes for review
- On pickup the player now gets 100 Gas for the main hand plus the off-hand copy's free 100 RSQ_GasOff ("give it loaded",
  owner 11-06). That is 200 fuel in total, as the Minigun gets. If that is too generous, the alternative is to give the copy an
  empty canister for the Flamethrower only (dual.zs GiveCopy), which needs a separate decision.
- A second Flamethrower picked up while one is owned now gives 100 Gas, the engine's normal weapon-as-ammo pickup.
- Not committed, VERSION not bumped, release pk3 untouched; test pk3 removed from the repo root (copy in /tmp/econ/).
