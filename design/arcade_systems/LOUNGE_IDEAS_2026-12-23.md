# The lounge: what he asked for on 2026-12-23, 12:06 to 13:00. NOTHING HERE IS BUILT

Pictures: `renders/lounge_plans_2026-12-23/`. He picks the plan. The highway is his to design (13:00: "doin't leave me out of the design you alread fucked uop the highway"): draw nothing of it before he has said what it is.

## His words
- 12:06: "a dirty video pocker machine by the corner of the bar with a sticker saying FOR AMUSEMENT ONLY, ashtrays here and there with some cigarettes smouldering in them (our player avatar has cigarettes) let's try and use GITD's enhanced darkness to hide the ceiling and the ends of the hallways. throw me two mockups for a revised floor plan and some new amenities ... we're more arcade and lounge vibe than we are casino. so, classy, smoky, craft cocktails, low chatter amoungst the guests, . maybe sometimes there is a chance a machine is out of order, or in use by another guest. a few ski ball lanes or four bowling lanes, could OTEX and some clever decals get us there? ... maybe a ventilation fan. check with Forge2"
- 12:27: "our poker game can have our monsters? or stock doom monsters? they could be animated like that demo cyberdemon was! we can play all these games right? boiwlin too?"
- 12:42: "this lounge is outstanding. don't be afraid to have fun with rounded corners or more detail, it is a small room packed with detail so hopefully performance stays good. no combat in there, well, just the duel"
- 12:50: "how about a kiosk that shows your currently held mainhand and offhand weapon, and you can re-roll your GBOVR stats for a price? dont just say yes, think about it ... some way to raise or lower monster tiers? like bowling or i don't know. the minigames don't have to do anything yet. maybe for REMA when there are real social features. can we slap the memopru7 card to display a 8 save slots? staying out of menu entirely and still making hard saves? is there a way we could intrpduice random events when we think we're going to a level? like, AMBUSHED! or something, and this red hallway and this warning appears? there's a fight with some high tier CH monsters mixed with BD XMVE, maybe like a wave thing where we can use Gadgets lkikw turrets and temp shields to fight off waves! like the ant lion fight from Episode 2 in half life. a center circular chamber with waist high cover some elevation and grapple ledges and broadcasted drops in of gadets, health, while countdowns of enemies happen, we scale the attack based on the danger level of the map the player had chosen, so it's always a challenge. ... Oh shit we should have a vending machine in the break room for our gadgets!!!! we can make little models of them or boxes labelled this or that for varying prices?"
- 12:52: "maybe we can have a window looking out over a neon highway (don't use that craoppy synthwave sun i've seen it a million ties) with a window and light spilling in at different iems of the day during the players run"
- 12:58: "two of these are similar to a screen we already have but i want to build out that wall more, maybe not with these but what do you think? also, these cards are cool, but we could need to geenrate them for every map ever made?"

## What the code says about each (Claude; not approved)
- **Re-roll kiosk.** Gun Bonsai VR's Respec (growth.zs) already gives a gun all its levels back, free, from the menu: nobody pays for less. What can be sold: take ONE upgrade off, keep the rest, three new ones to pick from. Gold income (ECONOMY.md): a Boss pays 200 to 560, spent on 150 to 900 guns, 10 to 150 drinks. Price 100, doubling for that gun on that route. The free Respec would have to be off during a route.
- **Monster tiers.** Rank (Miniboss rank.zs) writes the World Tier, 8 points a color: a lever that set the tier would be written over. It must move Rank. Up already pays (gold x (1 + Rank/100), +10% damage a color), so up is free and down costs gold.
- **Memory card.** A slap already writes a real save to a new file. The engine lets a script list, write over and load saves (SavegameManager GetSavegame, DoSave, LoadSavegame): eight slots on the wall are possible. A save made with other mods loaded will not load.
- **AMBUSHED.** Its own map between the break room and the map he chose, so room, cover and ledges are ours and no map can break it. It replaces GADGETS_REBUILD.md's ambush inside other people's maps, whose hard part was finding room. Size from the chosen map's own monster count (the boards already read it) and Rank. Pay gold and unused gadgets, not guns.
- **Gadget machine.** The old drinks machine's place (toys.zs VEX). RSQGA_Service "give" hands them over; the models exist. "Start With Three of Each" is on by default: nothing sells while it is.
- **Posters.** The game already reads any loaded map's lines and monsters (roomart.zs): a poster can be put together on the spot for the fifteen maps of the route. None made ahead.
- **Forge2's kit** has a wall fan (saturn1 town_fan, fan_blades, fan_hub), a burnt-down cigarette (trailblazer last_smoke, smoke_ash), neon and signs. The mockups use the fan and the Avatar's own cigarette (rtcig.md3).
- **OTEX 1.1** is needed for the lanes' wood; the mockup's wood is a stand in.

## For one day (his words, 2026-12-23 15:26). Not to be built until he says so
- "One day we will make little routines for certain monsters. Bowling smoking a 3d cigarette, drinks, chat windows, dialogue trees. Lots of fun tk be had here. Bartender interactions. Buy booze for level benefits."
- 14:27, of nine ideas for life in the lounge: "i love all your ideas, maybe not 4 right now" (4: guests who notice him, wave, raise a glass, move over on the couch).
- 15:04, the bowling wall: no characters on it: "just simple pins and a ball", "Can the neon pins breathe?"
- 15:31: "What in rsq visual reqards can you left or ride on to have, for example, a text bubble of "zzz..." for the sleeping pinky. I ask because I want you to give ideas, not to code."
  Found: RSQVR_Service answers `word.hold` (a word kept over an actor until `word.clear`), `word` (once), `worldword` with `over`, `at:x,y,z`, `id:`, `size:`, `label`, and `pop` (a ring and star burst). No bubble picture behind a word yet.
- 15:35: "Do we order a drink via menu or just a random effect for a flat cost, buy more at your risk until you get the effect you want ( just like drinking) lol"
  Today: no menu; thirteen glasses stand on the counter, each its own price and effect (bar.zs, the table over RSQAS_Buzz). Not decided.
- 16:35, asked "only random drinks, or random plus the 13 you can pick from?": "Random plus 14". Read as: the thirteen glasses stay as they are and the random one is the fourteenth (told him so; a fourteenth drink of its own would be his to name). For when he opens the bar again; not built.

## SPECIAL STAGE (2026-12-24 02:17, with a picture of Street Fighter II's car bonus stage). NOTES ONLY: nothing is to be built until his report on the existing work
- 02:17: "i'm thinking these hallways could be Special Stages, good and bad / challenging, maybe super rare events."
- 02:18: "Special Stage, and I'll find us an arcade-used font to broadcast it. Until then, make notes but build nothing until my report on existing work"
- So: the name is **Special Stage**. He brings the font. The options row "Random Hallways" (MENUDEF.txt) takes the new name when building starts again.
- Ideas offered to him, none picked yet:
  - Good (cannot die, more or less gold): wreck one of his Highway 95 voxel cars against a clock (needs the car cut into breakable pieces; suggested first); barrels rolling down the hall; a shooting gallery with some not to shoot; gold rain before the shutters close.
  - Challenging (real danger, better prize): the wave fight (built: ambush.zs, RSQAMB); one gun, one magazine; lights out, flashlight only; the hall closing in behind him.
  - Super rare: crossing the highway outside the lounge window; a golden lost soul to chase; the bar's lost soul got out, bring it home.
  - Odds suggested, not decided: a special stage about 1 in 5 (as now), a super rare one about 1 in 50.

## INSIDE THE GUN (2026-12-24 03:06 to 03:26). NOTES AND ONE PICTURE ONLY: nothing is built until his report
- 03:06: "you ever play a game series called Disgaea? .....I'm thinking we can get REAL crazy with this nexus room...."
- 03:26, offered: go inside your own gun, floor by floor, and it gets stronger: "yeah dawg, we just hit gold. mock up a level in the item world for me, any perspective you'd like but assume we play first person in vr."
- The picture: `renders/inside_the_gun/inside_your_shotgun.jpg` (a drawing in Blender with our Forge2 shotgun and the Avatar's hands; tools/arcade/mock). In it: the level is the inside of the barrel; blocks at their own heights; colored floor panels each with a rule; a glowing pellet of shot holds each color's rule and can be taken off and thrown; the far wall is the base of the shell, the primer is the way down; a boss stands before it.
- Also offered, not picked: a vote among the bar's guests on a rule for the next map, bribed with drinks; throwing guests; starting over at level 1 but stronger. No name for any of it yet.
