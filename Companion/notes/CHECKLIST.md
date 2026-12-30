# Rip: the big checklist

Drafted 28 December 2026. **Test** is ticked when the hidden test has shown it in a real game. **You** is ticked when you have seen it in the headset and it felt right. Nothing here is ticked because it was written or because it compiles.

To get all three marines: Squad Size 3 in his menu. How Sharp He Is stands beside His Character on the first page; Reads The Level is in Test and Debug.

## 0. Is he better than the one you play now?

| Test | You | What | Present | New |
|---|---|---|---|---|
| [x] | [ ] | Eight fights of one minute, MAP11, all awake: his kills | 57 | 70 |
| [x] | [ ] | ...times down, and seconds on the ground | 9, 224 s | 3, 65 s |
| [x] | [ ] | ...damage he took | 813 | 676 |
| [x] | [ ] | ...how much you were hurt | 10,099 | 9,312 |
| [ ] | [ ] | ...in cover: hardly at all, both. Still to be made better | 22 s of 256 | 26 s of 415 |

In kills he led in four fights and trailed in four. One map, one gun, he alone. RULE: nothing new goes in that does not hold or better the present one here (`tools/testfight`, `tools/testrange`).

## 0b. The right guns (branch companion-right-guns)

| Test | You | You should see | Try it here |
|---|---|---|---|
| [x] | [ ] | In plain Doom he holds the gun that fits the monster, of all you carry, and it looks like that gun | carry a chaingun and a super shotgun |
| [ ] | [ ] | With a mod that never heard of him he uses its guns, shown as the nearest of Doom's | any weapon mod |
| [x] | [ ] | Hideous Destructor: its pistol and Hunter from the start, any other of nine once you carry it, and its own bullets | the start by hand, with the Companion |
| [x] | [ ] | None of those bullets hurts you, straight or off a wall | 148 fired straight at you: 0 damage |

Three fights of a minute with a chaingun and both shotguns in your pockets, before / now: kills 14 / 20, down 1 / 0, damage he took 244 / 52, you 3,963 / 4,209.

## 0c. The five open points of 29 December (branch companion-five-points). RUN TWICE

| Test | You | You should see | Test scene (`tools/testhall`, room 31) |
|---|---|---|---|
| [ ] | [ ] | He fights from cover far more, and ducks behind it between two shots of a slow gun | 1, 2 |
| [ ] | [ ] | It goes behind a wall: he goes and looks | 3, 4 |
| [ ] | [ ] | It is after you and nothing is after him: he stands still and shoots | 5 |
| [ ] | [ ] | Hideous Destructor: his guns look like the game's own | 6, with a picture of each |
| [x] | [ ] | ...he uses the rocket launcher, Thunder Buster and BFG once you carry them, by himself | 6, 7 |
| [ ] | [ ] | ...and none of that hurts you | 8 |
| [ ] | [ ] | Speed with one, two and three of them | 10 |

First start, 29 December 03:18 (c416d0e12), stopped in the seventh scene by a fault of his (a marine who had left the squad was still asked about; mended). One man, cover on / off: out of sight 44 / 7 of 100, shots 38 / 88. Three men: 28 / 24, shots 152 / 180. Corner: one side yes in 3.1 s, the other no. Three men against eight: all dead in 7 s, nobody down. NOT REACHED: his guns, the big three, what bursts, the speed. Mended since, NOT RUN: cover only when something is after him, no running from spot to spot, he always checks the corner.

Second start, 03:25 (634fcc614 and the test of that hour), to the end, no script error: 38 passed, 7 failed. All 12 guns fire and hit, the ten with a look of their own show it by class (no picture was written); he picks rocket launcher and BFG by himself; rocket and BFG bursting beside you and straight at you: 0 to you, 0 to the squad. Cover on / off: one man out of sight 23 / 19 of 100, damage 21,930 / 14,401; three men 12 / 39, damage 48,979 / 31,380: NOT SHOWN TO HELP HIM HIDE. Speed on a busy PC, rough: his own part 1.5 / 2.0 / 3.5 ms with one / two / three. Mended since, NOT RUN: after the BFG he takes another gun at once; a dodge does not cost him his cover.

Why he hardly used cover: a spot had to hide him from all eight nearest monsters, pinkies too. Now: from the worst for him, and all but one or two of the others that shoot.

## 0d. The rest of the list, and the engine's squad brain (branch companion-engine-brain). COMPILED, NOT RUN

| Test | You | You should see |
|---|---|---|
| [ ] | [ ] | He takes cover beside you when you stop |
| [ ] | [ ] | Falling back, they go from cover to cover, he alone too |
| [ ] | [ ] | 1 v 1: he goes behind something to load, and comes out again |
| [ ] | [ ] | 1 v 1 and Hunt Me: now and then he leaps to a side |
| [ ] | [ ] | Hunt Me: he searches a room by its doors |
| [ ] | [ ] | Against Me with two or three of them: a team fight. His menu, Against Me Teams: Rip Alone, All Of Them, One With You, Two With You |
| [ ] | [ ] | A modded gun's second way to fire, where its table has one; the launcher under the ZM66 and the Liberator in Hideous Destructor |
| [ ] | [ ] | He throws Hideous Destructor's own grenade; no grenade into a low ceiling |
| [ ] | [ ] | Training room, SQUAD TACTICS: they choose their places; the last step is a real fight |
| [ ] | [ ] | Hideous Destructor: in a 1 v 1 your bullets hit him |
| [ ] | [ ] | Save and load in the middle of a fight |
| [ ] | [ ] | The new RS Engine: the squad fights as before or better, with the engine working out the level. The log says "the level is worked out by the engine" (his Debug on) |
| [ ] | [ ] | The same map with Level Map By The Engine off: which is better, which is faster |
| [ ] | [ ] | QuestZDoom 17.3, the same pack: the log says "script" |

Scenes for it: `tools/testmore`, how to start the rest: PLAN.md there.

## 1. Bugs found on the way

| Test | You | What | State |
|---|---|---|---|
| [x] | [ ] | The squad no longer takes monster-only lines for walls | mended, shown on MAP01 and MAP11; a small build of your present Companion with only this is ready |
| [ ] | [ ] | He learns small closed rooms too | mended |

## 2. The squad reads the level (branch companion-tactics-script)

| Test | You | You should see | Try it here |
|---|---|---|---|
| [ ] | [ ] | He goes where you point, round corners and through doors, also where nobody has been | MAP01, point across the courtyard |
| [x] | [ ] | Each man fights from his own cover, steps out to shoot, goes back to load | MAP07, MAP15 |
| [x] | [ ] | He leaves his cover when they come round it or get on him | MAP07 |
| [x] once, thin: 1 shot on the way, 1 from there | [ ] | One or two go in by another door and hold their fire; a nod; all open up | MAP11 |
| [ ] | [ ] | With three men, one goes to a second way in while you stack on a door | MAP15 |
| [x] in one start; in the next one man watched another door | [ ] | A monster disappears: their guns go to the ways out of that room | MAP11 |
| [x] once | [ ] | In Hunt Me he comes at you from a door you did not expect | MAP15 |
| [ ] | [ ] | They keep away from ground where one of you was just hit | any |
| not in the test | [ ] | Falling back, they go from cover to cover | lose a fight on purpose |
| not in the test | [ ] | Save, load, and he is himself again within seconds | any |

## 3. How he fights (branch companion-sharper)

| Test | You | You should see | Try it here |
|---|---|---|---|
| [x] | [ ] | Shoots the part that shows, not the sill in front of it | an imp on a ledge or behind a window |
| [ ] | [ ] | Turns on the pinky biting him before the far one | |
| [x] | [ ] | Leads runners with rockets and plasma | give him a launcher |
| [x] | [ ] | Another gun at once when it is too near or too far | |
| [x] | [ ] | Whips round when something unseen hits him, and the others look too | |
| [x] | [ ] | Gun stays on the body a moment after the last kill | |
| [ ] | [ ] | Plants his feet when the monster is after you and nothing is after him | |
|  |  | ^ FAILED in the test: he moves more, not less |  |
| [x] | [ ] | Bolder after kills, careful after a beating, and it wears off | a whole map |
| [x] | [ ] | Hears something near that nobody sees, and looks about there, not exactly there | |
| [x] | [ ] | Looks into openings as he walks past | |
| [ ] | [ ] | Grenades land where they will be; none off a low ceiling | with RSQ Grenade |
| [x] | [ ] | Shoots a barrel with a crowd at it, never with you or a mate near it or the next one | |

## 4. The second batch (same branch)

Written, reviewed, seven faults mended. Compiled on both engines, not run yet.

| Test | You | You should see |
|---|---|---|
| [x] | [ ] | Gives ground and gets out of the line while he loads |
| [x] | [ ] | A gun he puts away half empty is still half empty when he takes it back |
| [x] | [ ] | Long bursts near, short ones far off |
| [x] | [ ] | With berserk he goes in with his fists; badly hurt he does not |
| [x] | [ ] | Uses guns from mods that have no table for him |
| [ ] | [ ] | Aims where a lost monster will come out, then checks the corner and comes back |
| [x] | [ ] | Told to stay, he watches the ways in, turn by turn |
| out | out | Is slower to notice what is far: taken out, it made his first shot late |
| [x] | [ ] | Spectres spoil his aim |
| [ ] | [ ] | Steps to the side a monster is not facing; weaves toward far ones |
| part | [ ] | His gun is never perfectly still. (Its weight in a fight is taken out: it made him slower) |
| [x] | [ ] | Nods at a good kill of yours, a beat late, seldom |
| [x] | [ ] | Only one marine signals at a time |
| [x] | [ ] | Creeps when you creep |
| [ ] | [ ] | Takes cover beside you when you stop somewhere bad; a knee for a long shot |
| [x] | [ ] | With little warning he is sometimes hit instead of always diving clear |

## 5. Against you: 1 v 1 and Hunt Me only

| Test | You | You should see | State |
|---|---|---|---|
| [x] | [ ] | Rushes you when he hears you load or click empty | written |
| [x] | [ ] | Misses more when you cross his view fast or show little of yourself | written |
| [ ] | [ ] | Takes cover to load, and comes out again | written |
| [ ] | [ ] | Searches a room by its doors | written |
| [x] | [ ] | Changes his step when you have him in your sights | written |
| [ ] | [ ] | Leaps to a side, or slantwise in, when you have him in your sights or a missile comes | written |

## 6. He stays your partner

| Test | You | Must hold with everything on |
|---|---|---|
| [x] | [ ] | Nothing of his ever hurts you |
| [x] | [ ] | He never shoots through you |
| [x] | [ ] | He leaves you your kills, and the boss |
| [ ] | [ ] | He does not get under your feet or fill your view |
| [ ] | [ ] | How Sharp He Is at 0: the marine he was before |

## 7. What it costs

| Test | Must hold |
|---|---|
| [ ] | MAP15, every monster awake: a small part of a tic, no hitch |
| [ ] | Abandon MAP10, every monster awake: the same |
| [ ] | Hideous Destructor's MAP15, 160 monsters |
| [ ] | No script error in any of them |

## 8. Works with

| Test | You | What |
|---|---|---|
| [ ] | [ ] | Hideous Destructor and its bridge, played with the new Companion |
| [ ] | [ ] | QuestZDoom 17.3, played |
| [ ] | [ ] | Two players |
| [ ] | [ ] | Your whole series loaded together |

## 8b. Same gun as you (the order Boom Brothers, 29 December). Run in a hidden game on RS Engine; not played in a headset

| Test | You | What |
|---|---|---|
| [ ] | [ ] | Take it with a shotgun up: he has a shotgun. Change to the chaingun: he changes too, within a second |
| [ ] | [ ] | Fists, a saber, a hand grenade: he stays with the last one and does not shake his head |
| [ ] | [ ] | A gun in the off hand only: he takes that one |
| [ ] | [ ] | The rocket launcher with a monster beside you: he holds it and does not fire |
| [ ] | [ ] | He has no rounds for it: one of his own, and back when he has some |
| [ ] | [ ] | Take it again: he has what he had before; a gun you gave him by hand is his again |
| [ ] | [ ] | The next map, and a saved game: still on |
| [ ] | [ ] | 1 v 1 and Against Me with it on: his own guns there, yours again after |

## 8c. His guns with Vanilla Doom Guns and Weapons of Saturn (`RSQCOSET.txt`, `tools/take_sets.py`). Saturn seen in one hidden game on 17.3, 29 December (`tools/testsets`): 11 of 11 guns taken, seen in his hands, 10 of 10 hit; not Vanilla, not RS Engine, no headset

| Test | You | What |
|---|---|---|
| [x] | [ ] | Saturn: every gun in his hands is Saturn's own, the right way round, his right hand on its grip and his left under it |
| [ ] | [ ] | Saturn: the flash is at the end of the barrel, and shows only as he fires |
| [x] | [ ] | Saturn: Rotary ammo you pick up gives him some |
| [ ] | [ ] | Saturn on RS Engine: the guns are whole (that build has no holster copies, so they are the full models) |
| [ ] | [ ] | Vanilla: he reloads by hand, magazines out and in |
| [ ] | [ ] | Boom Brothers with both sets: he takes the gun you take |
| [ ] | [ ] | A Quest: three marines with Saturn's guns |

## 9. Left for later

- **His voice.** Needs sounds from you.
- Alternate fire of modded guns: needs a word in each gun's table.
- (The jump in the middle of a gunfight against you is written: section 5.)
