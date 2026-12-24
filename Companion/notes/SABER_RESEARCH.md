# What to read before Rip gets a real lightsaber duel and more moves (2026-12-24 11:07)

The owner, 11:06: "a lightsaber duel sounds fun. we need to lookup lightsaber combat and maybe in geenral we need to expand his moveset as well so what do you
recommend we research for that". This is the list, looked up today. NOTHING HERE HAS BEEN READ THROUGH YET except where it says so.

## What he has
Saber: two filmed cuts (one switched off by the owner), a shot batted back. No guard, no parry, no footwork for it, no blade meeting yours. RSQ Saber has the block,
the clash sound and sparks for a MONSTER's attack; his blade is not one, so today your blades pass through each other.
Film: the Carnegie Mellon library has THREE sword clips (02_07, 02_08, 02_09) and he uses two. It is rich in fists and feet: karate forms Bassai, Empi, Heian Shodan
(135_01, 02, 03, 06), Front Kick, Mawashigeri, Yokogeri, Oiduki, Gedanbarai, Syutouuke (135_04 to 11), blocks left and right (144_07, 08, 26, 27), kicks and punch
runs (144_05 to 21), Punch and Kick (141_14), boxing (13_17, 18; 14_01 to 03; 15_13; 17_10), ducking (139_09, 77_09).

## In this order
1. HOW A SABER FIGHT IS BUILT: Jedi Academy's own source (github JACoders/OpenJK, GPL v2, cloned here to read, not to copy: numbers and ideas only, as Quake III's).
   `codemp/game/bg_saber.c` 148 on, `saberMoveData`: every cut has a corner it starts in and a corner it ends in (eight round the body), what it may chain into, and how open
   it leaves you. `bg_public.h` 1458: five parries by corner; 1361: seven returns. `NPC_AI_Jedi.c` (6,335 lines): Jedi_CombatDistance, Jedi_AttackDecide, Jedi_SaberBlockGo,
   Jedi_EvasionSaber, Jedi_Aggression, Jedi_ReCalcParryTime. That is a duellist's brain, written down.
2. WHAT CHANGES IN VR: "Touche: Data-Driven Interactive Sword Fighting in Virtual Reality" (Dehesa, Vidler, Lutteroth, Padget; CHI 2020; University of Bath and Ninja Theory).
   A character that answers a player's real sword arm. The paper is open; its data (researchdata.bath.ac.uk/754, CC BY 4.0) has filmed sword animation as joint tables, 77 MB.
   This machine may not open that site: the owner would have to fetch `animation_data.zip`.
3. HOW TO MAKE IT FEEL FAIR WITH NOTHING IN YOUR HAND: Schell Games on Until You Fall (GDC, two talks); Trebuchet on Broken Edge (gamedeveloper.com).
   The questions: how early a cut must be shown, how many directions, what stops his blade when yours meets it, who pays for a clash.
4. FILM FOR THE SABER: Quaternius' Universal Animation Library (CC0; 39 sword and shield moves on kinemiq.app). To check: whether they are filmed or made by hand.
   Then 2's data. Bandai Namco's set is no use: non-commercial, no derivatives.
5. HIS FISTS AND FEET NEED NO RESEARCH, only picking: the karate and block clips above.

## What it would become
A 1 v 1 with sabers when both have one out: he takes a guard, shows a cut from one of the corners, you meet it with your blade, it clashes, you answer, he parries.
(The prompt the owner runs himself: `SABER_BRIEF.md`.) Needs RSQ Saber to tell him where your blade is (it may already: `ubqs_handsync.zs`, to read) and one request so that the two blades can meet.
