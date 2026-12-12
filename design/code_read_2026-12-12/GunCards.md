# GunCards code read

Scope: GunCards/zscript/rsqgc (card.zs, cnd.zs, side.zs, worldcard.zs, bb.zs, spots.zs, items.zs, bonsai.zs, look.zs, modelcard.zs, glow.zs, menurows.zs).
Skipped: the generated *_states*.zs, pallum.zs, gestcopy.zs, handsync.zs, cvkeep.zs, lookup.zs, rsmenu.zs.
Checked and clean: pattern (1). RSQGC_GunCard, RSQGC_BB and RSQGC_CndHandler are level EventHandlers (MAPINFO AddEventHandlers), so their maptime stamps (mInspectTill, mReloadTill, mPlusTill, mLvHide, hurtTic, trigTic) start fresh on every map. The inventory items (RSQGC_CardItem, RSQGC_CndBook) hold no tic stamps. Pattern (4): the only ThinkerIterator is ScanMap, which runs once per map, and the Bonsai cache uses its own stat list. Patterns (5) and (6) do not apply: the backfire hurts only the player, and the mod never respawns map actors.

---

## 1. After a save is loaded, a watch card shown at save time stays frozen on the wrist (medium-high)

card.zs:1289 and side.zs:161-167
```
transient RSQGC_SideCard mSide[2];
...
void Remove(PlayerInfo p)
{
    if (laid <= 0 && sig == "") return;
```
The watch card's pieces are player PSprites whose states never end (side_states.zs: every frame is `-1`). PSprites are saved with the player. mSide is transient, so after a load Side(hand) makes a new RSQGC_SideCard with laid = 0 and sig = "". Its Remove() then returns early, and Sync() clears only from `n` up to `laid` (0).
Scenario: the player quicksaves while a watch card shows. This is easy with Watch Card: Always, or in the 70 tics it stays after a check. On load, every voxel of that card stays on the wrist at its saved alpha. It does not fade, it does not follow the counts, and it stays when the hand turns away. It goes only after the next watch check with that hand builds a card and later removes it. If the new card has fewer pieces than the old one, the extra old pieces stay through that check too.
Fix: in RSQGC_GunCard.Side(), after `new("RSQGC_SideCard")`, set `mSide[hand].laid = RSQGC_SideCard.MAXL;`. The first Remove or Sync then clears every id in the hand's range.

## 2. KILLS line: kills are lost or go to the wrong gun when both hands use one ammo pile, and after a weapon switch (medium)

card.zs:148-168 (Track) and 200-213 (WorldThingDamaged)
```
if (ld >= 0 && ld < mTrackLoaded[hand]) mFiredTic[hand] = level.maptime;
...
bool m = now - mFiredTic[0] <= KILL_WINDOW && mFiredTic[0] > 0, o = ...
if (m && (!o || mFiredTic[0] > mFiredTic[1])) hand = 0;
...
Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
```
(a) For a gun with no magazine, Loaded() is Ammo1.Amount. When the two hands hold guns that use one pile (pistol and chaingun on Clip, shotgun and SSG on Shell, plasma and BFG on Cell, the weapon sets' copies), one hand's shot lowers both hands' Loaded. Track then stamps both hands on the same tic, and the "both fired the same tic" rule gives the kill to neither hand.
- Projectiles: the kill lands after Track has stamped both hands, so plasma and BFG kills are never counted.
- Sustained hitscan fire: E_WorldTick runs before the thinkers, so at tic T Track stamps both hands for the shot at T-1. The prefire stamp at T makes them equal, so chaingun kills during sustained fire are also lost.
(b) The kill goes to whatever weapon is in the hand at kill time. Scenario: fire a rocket, switch that hand to the shotgun, and the rocket kills within 35 tics. The shotgun gets the kill.
Fix:
- In Track, stamp only when that hand's fire button was down this tic or the last (BT_ATTACK|BT_ALTATTACK for main, BT_OFFHANDATTACK|BT_OFFHANDALTATTACK for off, as cnd.zs:598-599 does).
- Or skip the stamp when `w.Ammo1 == otherHandWeapon.Ammo1` and the other hand's trigger is down.
- Store the Weapon with the stamp (mFiredW[hand]) and credit that weapon, not the one held now.

## 3. World cards (Draw in World) get the wrong colours or none after a save is loaded in a new session (medium)

bb.zs:147-166
```
Array<int>           mTransKey;
Array<TranslationID> mTransId;
TranslationID TransFor(color c) { ... for (...) if (mTransKey[i] == key) return mTransId[i]; ... t.AddTranslation(); ...
```
RSQGC_BB is a level handler, so these arrays are saved. Translations made by Translation.AddTranslation live in the session's user translation table, and that table is not saved. card.zs keeps its own table `transient` for exactly this reason (card.zs:101-103, side.zs:141-144). After the player restarts the game and loads a save, the saved IDs point past the table, so the quads draw untranslated. Or the IDs point at translations that card.zs or another mod made first in the new session, so plates and text show in the wrong colours. Only with rsqgc_world 1 (default off).
Fix: mark both arrays `transient`.

## 4. Weapon Condition: the missile records can grow large and pin other things to a gun (low-medium; only with rsqgc_cnd on)

cnd.zs:377-388 and 400-404
```
for (int i = 0; i < shotA.Size(); i++) { ... bool burst = !s.bMissile && (s.pos - c.pos).Length() < 64; ... Record(c, shotGun[i]);
...
if (!shotA[i] || level.maptime - shotTic[i] > 35 * 20) { ...Delete
```
A record lives as long as its actor, up to 20 s. Fragments born from a recorded rocket are recorded too. A_SpawnItemEx gives a +MISSILE debris actor the player as its target, and such an actor that lands and lingers is no longer a missile. It then stays in shotA as a "bursting" anchor for 20 s.
- Every later player missile not fired from a hand (a thrown grenade, a weapon's effect actor) is scanned against all records.
- If that missile is born within 64 units of such debris, it is recorded as the rocket launcher's shot, and ModifyDamage scales its damage by the launcher's condition. Under 30 condition that is up to x1.8.
- shotA.Find runs on every hit the player deals.
In a long rocket or plasma fight the list grows by hundreds, and each of those checks walks the whole list.
Fix:
- Only count a burst within a few tics of the recorded actor leaving MISSILE. Record that tic, or require `level.maptime - shotTic[i] <= 35*2`.
- Prune records that are no longer missiles after about 2 s.
- Cap the array.

## 5. Weapon Condition: string work on every tic (low, perf; only with rsqgc_cnd on)

cnd.zs:75-86, 89-110, 610-623
```
static clearscope bool IsGun(Weapon w) { ... NameWords(w.GetClassName(), words); for (...) if (HasWord(words, NOTGUN[i])) ...
static clearscope bool HasWord(...) { ... if (w == t || w == t .. "s" || w == t .. "es") ...
```
Each tic:
- RateTick calls HandGun, and so IsGun, for both hands.
- RateTick then calls Profile.
- While a watch card shows, ExtraSig calls RSQGC_Cnd.CardValue, and so Of() and IsGun.
Each IsGun splits the class name and builds roughly 100-150 temporary strings (22 words x the name's words x 2 concatenations). Profile lower-cases the name and runs about 30 IndexOf. The answer depends only on the class, which never changes. card.zs already caches by class for this kind of work (MagClasses, KeyLikeClass).
Fix: keep a per-class cache (class -> isGun, profile) in RSQGC_CndHandler, as card.zs MagClasses does.

## 6. The card's own hand tests read the raw frame hand, not RSQGC_HandSync (low)

card.zs:846-879 (GazeOff, FaceDot), 319-328 (AtEye), 942-953 (Glance), worldcard.zs:194 and glow.zs:66 (handPos)
```
Vector3 to = ((hand == 1) ? pmo.OffhandPos : pmo.AttackPos) - (pmo.pos.xy, pmo.player.viewz);
```
The mod loads RSQGC_HandSync, but only gestcopy.zs uses it. The rest of the mod measures the hand against this tic's pos and viewz, while AttackPos was written at the last rendered frame's interpolated eye.
Scenario: Watch Card: Always, or a card lingering after a check, while walking, on stairs or on a lift through a hitch. The face and gaze cull (FACE_MIN, GAZE_MAX) flickers the card off and on, and the Show Cards: On Look and Hide at Eye tests chatter at their edges. A hand being checked (wchk) is never culled, so the main watch check is not affected.
Fix: read the hand through `RSQGC_HandSync.Fix(pmo, raw, hand)` and measure against `RSQGC_HandSync.Body(pmo)` in handPos, GazeOff, FaceDot, AtEye and Glance.

---

Summary: GunCards is in decent shape. It has no cross-map tic stamps, no wide per-tic iterators, and the costly per-tic paths are mostly cached already. The most visible bug for a player is #1: transient watch-card bookkeeping meets saved, never-ending PSprites, so a watch card that is up when the player saves stays frozen on the wrist after loading. A one-line fix resets `laid` to MAXL on a new RSQGC_SideCard. Second is #2: the KILLS count drops kills when both hands' guns share an ammo pile, both for projectiles and for sustained hitscan fire, and credits the weapon held at kill time rather than the one that fired. #3 is a save/load colour bug in the optional world cards: translation IDs are saved but the translations are not. #4 and #5 only matter with Weapon Condition on: missile records that last too long can wrongly scale a grenade's damage and add list walks in long fights, and IsGun/Profile do per-tic string work that a per-class cache would remove. #6 is a low-impact jitter in the culling and look tests from not using the HandSync the mod already loads.
