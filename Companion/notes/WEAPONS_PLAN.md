# His guns: what VUWS teaches, and the way to a loadout (2026-12-23 08:20)

The owner, 08:15, with a link to Vortex's Universal Weapon Slot System: "what can we learn from this or check permissions
and would t be a good idea to build this into him? i think so. espically with our Forge2 repo having so many cusotmizable
weapons and attachments and our own arcade variety. We can get him into GBOVR too, in time we can integrate him with the
rest of the RSQ UBQSeries". This is the build lane's reading. Read, not run: VUWS was not loaded on the rig.

## 1. What VUWS is (github vortexdesign/vortex-universal-weapon-slot-system, v0.1.0, commit bba59d1, 5,306 lines of ZScript)
- **Licence: MIT.** Credit "appreciated, not required": "Universal Weapon Slot System by Vortex". Same author as VUOS.
- ZScript `version "4.12.0"`, so 17.3's 4.14 is new enough on paper. NOT LOADED ON THE RIG.
- It manages THE PLAYER's weapon slots: a cap on how many guns a slot holds, a swap with Use when a slot is full, moving a
  gun to another slot, a little HUD of the slot. Its editor is a mouse menu on the Q key; it routes the number keys and the
  mouse wheel. None of those inputs exist in a headset, where the series uses RSQ Wheel.
- It has nothing for an actor that is not a player. It cannot make him fire anything.

## 2. What is worth learning from it
1. **How it reads any mod's guns** (`SlotHandler.zs`): which slot a weapon class is in even through `replaces` chains
   (`LocateWeaponSlot`, retrying on the replacee), a gun and its alt-fire sister counted once (`SisterWeapon` chains), dual
   and akimbo twins matched by name, two guns with the same name told apart. That is a tested answer to "what guns does this
   mod set have, and which does the player own", which he needs before he can be handed one.
2. **One class a weapon set subclasses to state its rules** (`VUWS_SlotSetup`: virtuals with safe defaults, found at map
   load). The same shape lets a weapon set tell the companion about its guns without this mod knowing the set.
3. **A loadout as a rule, not a list:** a cap, and a deliberate swap. For him: he carries so many guns, and you hand him one.

## 3. The hard part, which VUWS does not touch
A Doom weapon fires only in a player's hands: its fire frames run on a player's screen layers, and the engine's fire calls
do nothing without a player. So he can never be handed "any gun from any mod" automatically. Every gun he uses needs a
short description HE can act on:
- what to draw (model pieces, scale), where his two wrists go, where the muzzle is;
- what a shot is (pellets, spread, damage, or a missile class), how often, the sound, the magazine and the reload time.
Today that description is written into `body.zs` and `marine.zs` for one gun, the Doom II shotgun.

## 4. Why Forge2 is the answer
Forge2 builds each gun as a 3D model with the grip found and the hands solved, and its packs already say where the hands go
(the `RSQAVHND` lump: his shotgun's wrists were read from RSQ_VanillaDoomGuns' pack). It has the muzzle, the magazine and
every attachment as parts. So Forge2's packer can write the whole description for every gun it builds, attachments included,
and he can carry any Forge2 gun. A sprite gun from a mod Forge2 has not built has no model: he cannot hold it.

## 5. The order this lane would build it in
1. **His gun becomes data.** One lump (`RSQCOGUN`), one entry a gun; the body and the fight read it. The shotgun is entry one.
   All in `Companion/`. Nothing else changes for the player.
2. **Forge2 writes that entry** for each gun it packs. That is Forge2's repository and other lanes work there: his word first.
3. **The loadout:** he carries two; you hand him a gun (drop it at him, or a Command Item); he picks by range and by what
   he is fighting. The slot reading in 2.1 is rewritten here in the series' own code, with Vortex credited.
4. **GBOVR** (`GunBonsaiOffhandVR/`, the Gun Bonsai addon: each weapon earns XP and upgrades). His gun as one more weapon that
   earns and levels. TO CHECK FIRST: with "His Kills Are Yours" on, his hits name the player as their source, so they may
   already be paying XP to the gun in the player's hand. Not looked at.
