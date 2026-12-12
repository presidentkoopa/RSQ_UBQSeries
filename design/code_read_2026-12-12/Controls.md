# Controls: code-read review

Scope: Controls/ (MENUDEF, CVARINFO, MAPINFO, RSQoopaControls.cfg, and zscript/rsqct/howto.zs). howto.zs carries a GENERATED header, but it is generated from tools/howtoplay/howto_template.zs into this mod only, so it is reviewed here and the fixes belong in the template. rsmenu.zs (the shared template) was skipped. howto_data.zs is generated table data and was only skimmed.

I read the code only. Nothing was run.

---

## 1. A layout update makes the player's own controls get overwritten with the old RSQoopaControls (data loss). Confidence: high

`Controls/zscript/rsqct/howto.zs:1342-1349` (template: tools/howtoplay/howto_template.zs)
```
static void UseOurs()
{
    if (!IsOurs()) SaveOwn();
    ApplyAll();
```
`howto.zs:1246-1253`: `IsOurs()` is true only when every line of the *current* generated BINDS/DOUBLEBINDS/CVARS is in force.
`howto.zs:1387-1397`: the first-launch screen opens again whenever `LAYOUT_ID` changes.

**Scenario:**
1. The player says Yes to layout v1. His real buttons are saved to `rsqct_own_controls`.
2. The ini later changes, for example one bind is added or moved. The pk3 is rebuilt and gets a new `LAYOUT_ID`.
3. On the next launch the screen asks again. His binds are v1 RSQoopaControls, which no longer match v2, so `IsOurs()` is false. Yes then runs `SaveOwn()`, and the v1 layout replaces his real saved buttons.

The Options row does the same. It reads "My Own" while he is really on v1, and pressing it saves v1 as his own. After that, "My Own" brings back the old RSQoopaControls, and his original binds are gone for good.

**Fix:** record which set was last applied.
- Add a `nosave bool rsqct_on_ours`. Set it true in `UseOurs()` and false in `UseOwn()`.
- In `UseOurs()`, call `SaveOwn()` only when `!IsOurs() && !rsqct_on_ours`.
- Optionally, have the row show "RSQoopaControls (old)" while the flag is true and `IsOurs()` is false.

## 2. Controls row: about 10k key-name lookups every 10 tics while Radiant Silvergun Options is open (menu hitch in VR). Confidence: medium

`howto.zs:1131-1134`, `1171-1175`, `1247-1253`
```
override void Ticker() { if (mTics++ % REFRESH == 0) mOurs = IsOurs(); }
static int KeyCode(String name) { for (int k = 1; k < NUM_KEYS; k++) if (KeyBindings.NameKeys(k, 0) ~== name) return k; ... }
```
`IsOurs()` calls `KeyCode()` once for each of the 33 ini lines. Each `KeyCode()` scans up to 452 key codes, and every step makes a native `NameKeys` string plus a case-insensitive compare. The pad, axis and trigger keys the layout uses sit near the top of that range (0x1A0 and up), so most lookups run close to the full 452.

**Scenario:** while RSQoopaControls is on, no line mismatches early, so all 33 lines are checked. That is roughly 8-10k native string calls every 10 tics, about 3.5 times a second, for as long as the player stays in Radiant Silvergun Options. In the headset this shows as a periodic menu stutter. `Activate`, `UseOurs` and `RestoreOwn` repeat the same scans, but only once per press.

**Fix:** resolve every ini key name to its code once. Either use a static `Array<int>` filled on first use, or walk 1..NUM_KEYS once into a `Map<String,int>` of lower-cased names. Then `BoundAs`, `Write` and `SaveKeys` index into that.

---

Checked and found sound:
- The first-launch handler is gated by a CVar, not a maptime stamp.
- `RSQCT_HowToStart` re-arms only on a new game and ignores save loads.
- The escape and unescape of the saved string round-trip correctly.
- `SetBind` and `CVar.Set*` are only reached from menu events, so `InMenu` is raised.
- The HowToLink row moving itself back to the top after rsmenu's `Arrange` does not pile up or eat spacer rows.
- `Act()` closing up to 16 menus is fine.
