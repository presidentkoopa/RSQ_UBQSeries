# Handoff: INSERT COIN (the arcade layer of Doom Arcade VR)

> **START WITH `HANDOFF_ARCADE_SYSTEMS_2026-12-22.md`.** This file is the history.

> **Update, 2026-12-21 16:00 (owner's answers, newest).**
> - **The name "INSERT COIN" is rejected** (owner: "garbage ai slop"). The mod is **RSQ Arcade Systems**, its own pk3,
>   `RSQ_ArcadeSystems.pk3`. Where this file says INSERT COIN as a project name, read RSQ Arcade Systems. Player-facing
>   names (the route, the menu rows) are his to pick.
> - **One room for every exit: yes.**
> - **Between route maps: the full loadout carries, pistol start is a switch.**
> - Work is on the branch `arcade-systems`, committed and pushed.
> - The kit is in `design/arcade_systems/` (probe, map_data, song_reader, art_scripts). The renders, the PDFs and the
>   Treasure disc reference are not in the repo.
> - Stage 0 done on the rig (Freedoom 0.13.0): the five-map route probe passes again, and the scanner has
>   `RSQMB_MapScan.ScanNamed(map)`: monsters and health of any loaded map, the current set untouched (MAP08 read 104,
>   104 really there; MAP27 read 174, 175 there). `pk3/RSQ_Miniboss.pk3` is not rebuilt yet.
> - **Newest, 17:50: the three proofs passed on the rig** (title map with the series, the marine baked to MD3 with the
>   Silvergun, the disc's text): `design/arcade_systems/PROOFS_2026-12-21.md`. The title is now a real `TITLEMAP` with the
>   real marine (`c_doom_marine`), not picture frames; the backdrop comes from Glow In The Dark and Environment.
>   The order of work: route stage 1 to the headset, the wording list, the letters, the title, then the rest.
> - **Owner, 17:58 and 17:59 (newest):**
>   - Controls' first-launch screen waits until our boot intro has finished ("sure").
>   - The title map is improved over time: "liquids, corpses, blood, etc. you're free to make decisions here on how to
>     proceed". The disc is needed only for "the boss presentation, the font, the life on the numbers, the title screen".
>   - "RSQ Avatar is up on the UBQSeries": branch `rsq-avatar`, folder `Avatar/` (commit 8e01472c5). A whole body for
>     stock QZD 17.3 as 15 rigid MD3 pieces, about 20,000 triangles, one 1024 texture, no skeleton. Its notes say the
>     rig's renderer never applies an IQM's bones, so IQM is out for the title too.
>   - **Decision (Claude): the title marine is built from RSQ Avatar's pieces**, posed by a table, not from the 83,000
>     triangle bake of proof 2. It is the body players wear, it is a quarter of the triangles, and it is already in
>     this repo. `tools/arcade/bake_marine.py` stays as the proof and as the way to measure a pose from the full model.
> - **Owner, 18:03 (newest): "titlemap always shows our avatar, no matter what. eventually the tac rig will be excised".**
>   So the title scene carries its own copies of RSQ Avatar's pieces and shows them with any load order, and nothing new
>   in RSQ Arcade Systems is built on Tactical Rig.
> - **Stage 1 is built, 18:50 (newest): `ArcadeSystems/`, `pk3/RSQ_ArcadeSystems.pk3`.** New Game > Arcade Route starts in
>   the room (maps RSQAR00 to RSQAR12, `tools/arcade/mkroom.py`); the blue alcove is the left map, the red one the right;
>   the run is one string behind `RSQAS_Run` (`zscript/rsqas/run.zs`). Rig, doom2.wad: a full five-map route with RSQ
>   Miniboss's scanner (`GetStringData "scan"`, new) and without it, with five series mods loaded, Pistol Start on and
>   off, the same seed the same route, and MAP01 to MAP06 straight with every "next map" unchanged. The rig's driver is
>   `TestRig/arcade/driver`. **Not walked on the rig: the tally screen between a map and the room, a death on a route
>   map, saves.** `pk3/RSQ_Miniboss.pk3` is NOT rebuilt (the economy lane's build is the one in use): until it is, the
>   route draws maps unmeasured. Next: the owner's headset, then the wording list.
> - **Owner, 18:58 (newest): the bare room was not good enough** ("those renders i sent you promised a big game and you
>   delieved some poop with that room dawg, spice up the title map as well, more colors n shit, come on GITD can do wild
>   shit"). Rebuilt the same hour: `tools/arcade/mapkit.py` (a grid map builder), `mkroom.py` (a hall, a green nukage
>   lane and a red lava lane running to a vanishing point, rivers, torches, coloured signs over the doors in the
>   world, not on the HUD) and `mktitle.py` (the first title scene: a six-step stair in six colours to a gate, lakes
>   of blood and nukage, a lava moat, the dead, open sky). Every part has its own sector tag for Glow In The Dark.
>   **The lesson: nothing goes to him looking like a test.** Rig: the full route and the straight mapset pass again.
>   **Open: RSQ Avatar is baked from `pechenko_doomslayer`, and he named `c_doom_marine` for the title. Ask which.**
> - **Owner, 19:11 (newest): "look at mod RSQ Control and it's training room, use that as an inspriation"** (with OTEX 1.1
>   attached). The route room is now built the Tutorial's way and in its look: `tools/arcade/rectmap.py` is
>   `gen_classroom.py`'s rectangle-to-line code as a class (UDMF), `mkroom.py` keeps its six rules (the clean OTEX tile
>   over the dark hex floor, a colour line round the walls, words in that colour, hazard stripes round the stand, the
>   lanes' mouths and the pads only, the floor shows what a lane is, light panels and ribs), and the signs are the
>   series' Score Small letters on black boards with a white frame (`gen_art.py`; the letters are actors, because the
>   words change every stage). The title map is still the first pass in Doom II's own textures: it gets the same
>   treatment next.
> - **Owner, 19:21 and 19:25 (newest):** "great, thank you, good work so far", then, with an mp3 of Phantasy Star IV's
>   "Machine Center": "spice up the room more, some life. a lamp maybe? ... muysic from phantasy star 4, like in the rest
>   of the series". Done: the room's music is that track (`ArcadeSystems/music/RSQASRM.ogg`, credited as Visual Rewards
>   credits its two); tech lamps flank the boards, the lanes' mouths and the stand; fire burns down each lane in its
>   colour; liquids and pads move; the floor's colour lines and the pads swell and fall; the boards' words type
>   themselves in. The title map is rebuilt in the same look (`mktitle.py`: plaza, a six-colour stair, four liquids,
>   light pylons, a gate, the plinth). **The rig has no sound: the music has not been heard.**
> - **19:45 (newest), after the owner's "continue":** the boards' figures race and lock one digit at a time, a solid block
>   rides the typing (it leaves, it does not blink), the lanes' own light colour is strong enough to read without Glow
>   In The Dark, and the title's camera stands on a small tower looking out over the stair, with a nukage pool and a
>   line of the six colours near it. Rig: route and straight mapset pass. Not done: monsters of each map in its lane's
>   mouth (the scanner counts monsters, it does not say which), the wording list, the marine (his answer on the body).
> - **Owner, 19:42 and 19:43 (newest):** "the level select corridors end in a fade to darkness, once we walk in we 'end'
>   or 'teleport' to next maop or whatever, let me see mock upo of title screen", and "no torches". Done: each lane's
>   light, colour line and channels fall rib by rib to black, a row of thin black sheets in the air (`RSQAS_Dark`) keeps
>   the end black under Glow In The Dark too, and walking into the dark (`LANE_GO`, y 560) is the choice: no standing
>   and waiting, no bar. The firesticks are gone; the tech lamps stay. The title's plinth is on the stair's first slab,
>   in the camera's view. A title screen mock-up was sent (the real title map, the proof-2 marine on the plinth, the thin
>   letters): a picture, not in the pack.
> - **Owner, 19:49 (newest): "DROP THE WORD QUEST".** The title screen reads RADIANT SILVERGUN (the mock-up was redone).
>   Whether the series' own name (Radiant Silvergun Quest, the RSQ prefixes, the Options menu's heading) changes too has
>   not been asked or answered: nothing else was renamed.
> - **The wording list exists, 20:00 (newest):** a Sheet titled "Radiant Silvergun wording list", 53 rows, one per line a
>   player can read: ours now, what a real machine says in that spot, up to three candidates built only from verified
>   words, a Pick column (A, B, C, Mine, Cut it) and a column for his own wording. Sources: the Radiant Silvergun disc
>   (primary), the Sega ST-V, NAOMI, Neo Geo, Capcom, Williams and NBA Jam manuals, the Smash TV voice rip. The sheet
>   is his, not in this repo. **No on-screen text is final until he has picked it there.**
> - **Owner, 19:56 (newest): "pick a body whatever and get quest out of the player facing things."** The body is
>   **RSQ Avatar as it is** (branch `rsq-avatar`, the pieces cut from pechenko_doomslayer): it is the body the series
>   ships, its pieces are rigid and already pose on this engine, and the title then shows what the player wears. The
>   body question is closed. QUEST: no menu, language string, map name or screen in any mod says "Quest" as part of our
>   name (checked by search; "Quest" in Gore and Visual Rewards is the headset setting, which stays). The name with
>   QUEST survives only in CREDITS.txt and README files and in code comments, which were not changed here. The title
>   menu's rows as he listed them: NEW GAME, LOAD GAME, OPTIONS, CREDITS, QUIT, and a row for the training room
>   (Controls' RSQCLASS, already an episode in New Game).
> - **Owner, 19:59 (newest): "i wanted those why did you fuckin move them".** MEMORY CARD, RADIO and RANKING stay on
>   the title menu. Dropping them was my mistake: his list of rows was a question about the standard ones, not an order
>   to remove the others. **The title menu's rows: NEW GAME, LOAD GAME, TRAINING ROOM, MEMORY CARD, RADIO, RANKING,
>   OPTIONS, CREDITS, QUIT.** Never remove a row, a feature or a design element he has seen without his word for it.
> - **The title screen is in the pack, 20:10 (newest).** Owner 20:02: the mock-up's rows plus Training Room ("option
>   A"); also "where the hell is anything from the Renders folder i sent you? why is nothing fucking done?". **From here
>   the renders' screens are built in the game, one at a time, each sent to him as a rig picture; no more mock-ups,
>   sheets or research before a screen exists.** Built: `zscript/rsqas/mainmenu.zs` (`RSQAS_MainMenu`, replaces the
>   game's MainMenu; thin letters as textures RQTB/RQTS from `gen_art.py thin_letters`; rows GAME START, ARCADE ROUTE,
>   TRAINING ROOM (only with RSQ Controls loaded), MEMORY CARD (the load screen), RADIO and RANKING (dim, not built),
>   OPTION; the map count is real), the menu always up on the title map (`RSQAS_Title.UiTick`), and the marine:
>   RSQ Avatar's 15 pieces posed once with the Silvergun by `tools/arcade/pose_avatar.py` into `models/rsqas`.
>   Rig: title pictures alone and with Glow In The Dark + Environment; the route (5 picks, route clear) and the straight
>   run still pass. NOT checked: pressing the rows (no input on the rig), the menu beside Controls' first-launch
>   screen, the headset's 4.0:4.5 panel (the rig's picture is square). Known: the name's line crosses the marine's
>   legs; VER 3.00 and CREDITS 00 are stand-ins; no boot intro yet.
> - **Owner, 20:24 (newest): "just do a torso up close shot of our boi facing forward, that map is disgusting" and
>   "when did i ask you to put a baron on the black side? or anywhere?"** Done: the title's camera and marine are in a
>   plain closed studio (`mktitle.py` STUDIO, one backdrop `RQATBK`, violet falling to orange as in render 53); nothing
>   of the plaza is seen (its sectors are still in the map file, unused). The marine is close, from the waist up,
>   facing the camera, the Silvergun raised beside his head (`pose_avatar.py`). The red baron I had drawn in the black
>   half from render 53 is gone: **nothing goes on a screen because a render shows it; only what he has asked for.**
>   Also built this round: the boot screen (render 54: off-white page, coin and cartridge mark, UBQ SERIES typed in,
>   2026), once a session before the title (`RSQAS_Session`), and the name's shadowed letters with SILVER in the gun's
>   light. Known: most of the gun is hidden behind his hand from this side.
> - **Owner, 20:31 (newest): "drop the gun, just make ghim look dignified" and "version 2.83".** The title marine
>   holds no gun: he stands straight, square to the camera, arms at his sides (`pose_avatar.py`, the gun model and its
>   skin are out of the pack). The title reads VER 2.83.
> - **Owner, 20:33 (newest): "get him faceing foreard and come on do other stuff ... GET SOME FUCKING AGENTS WOKRING".**
>   The marine is turned square to the camera (angle 277). On his order three background workers were started, each in
>   its own scratch copy under `/home/claude/work/agent_*`, none of them committing: the stage card, the boss warning,
>   the continue and game over screen. Their work is merged, checked on the rig and pushed by the main session.
> - **Owner, 20:47 and 20:48 (newest):** "what happend to the backfround for radiant sivlergun? the clouds or whatever",
>   "that's some uninspired synthwave shit back there do better", "big bosses oinly. stop designing shit bvecause you're
>   afraid oif me.", "stop just doing quick lazy shit to try and make me happy". Done: the violet-to-orange backdrop is
>   gone; the title's studio is a black floor open to the game's own sky (the storm with RSQ Environment loaded).
>   The stage card (worker 1) is merged and in the pack (`stagecard.zs`; route 5 picks, route clear; straight run
>   unchanged). **The boss warning is NOT in the pack.** The worker built it for any +BOSS monster; he wants it for BIG
>   BOSSES ONLY, which in this series is RSQ Miniboss's Big Boss, and that already has his own arrival card
>   (`Miniboss/zscript/rsqmb/bigcard.zs`, House of the Dead look, 3.3 s, the world slowed and dark). The worker's file
>   is kept at `design/arcade_systems/wip/bosswarn.zs`. Next: read bigcard.zs and bossfight.zs StartArrival whole, then
>   tie the warning to a Big Boss fight arriving (through RSQMB_Service by name, no hard dependency) so the two do not
>   fight for the same seconds. **How to work for him: fewer, finished things; no patch-a-minute; no hedging lists of
>   "say no to these"; decide, build it properly, show it.**
> - **The continue screen is in the pack, 21:05 (newest)** (worker 3, `zscript/rsqas/continue.zs`). Fall on a route
>   map, single player: "CONTINUE? 9" in the world ahead of where you faced, the digit counting to 0 a second at a
>   time, PRESS FIRE under it; the normal restart clears it; at 0 GAME OVER holds 4 s, the route is thrown away and
>   the game goes to the title (by way of the route room for one tic: the direct ways showed Doom II's story text or
>   did nothing). Rig, merged build: the count runs on a route map; route 5 picks and route clear; straight MAP01
>   unchanged and silent. The worker's own run saw 9 to 0, GAME OVER and the title. NOT proven: where the text sits
>   for a real head after death (the rig's fallen eye is 6 units up), fire during GAME OVER still restarts the map,
>   netplay (idle by code), saves mid-count.
> - **The Big Boss warning, 21:50 (newest).** Owner 21:36, asked where the Silvergun warning goes beside RSQ Miniboss's
>   own Big Boss arrival card: **"Replace the card"**. Built: `ArcadeSystems/zscript/rsqas/bigwarn.zs` (`RSQAS_BigWarn`,
>   and `RSQAS_BigWarnService`, whose being loaded is the sign). **RSQ Miniboss source changed on this branch**:
>   `bigcard.zs` does not draw its card while that service is loaded (`ArcadeDraws`), and `service.zs` answers
>   "bigcard.start/end/hp/tier" and GetString "bigcard.name/kind". The landing still waits the card's length, slowed and
>   dark; the warning is written in the air ahead of the player for those tics (WARNING / ENCOUNTERED AN ASSAILANT. /
>   its name / BE ATTITUDE FOR GAINS... / 1:HP n / 2:its kind / 3:WEAK POINT 3), typed to fit, figures lock, fades
>   before the landing. Rig (Miniboss built from this branch, a Big Boss called in by the test doors on MAP01): the
>   warning shows, Miniboss's card does not, the boss lands after. Route 5 picks and route clear; straight run with
>   the SHIPPED Miniboss unchanged (no warning there: it has no such requests, its own card plays).
>   **It reaches players only when RSQ_Miniboss.pk3 is rebuilt from a branch that has these two Miniboss files' changes
>   and the economy lane's work; not rebuilt or delivered from here.** Not checked: with RSQ Monsters' real EX bosses
>   and long names, with SlowMo and Glow In The Dark loaded (the dark behind the letters), netplay, the headset
>   (the page is placed along the pawn's angle).
> - **THE RENDERS ARE THE LOOK, 22:05 (newest).** Owner 21:43, on the thin white Radiant Silvergun letters put on every
>   screen: "it flies in the face of my bvisual presentation and all the renders WHAT THE FUCK ARE YOU DOING TO MY
>   PROEJCGFT". **Rule: every screen is built to its render (the chunky colour letters, hazard tape, seven-segment
>   figures, sunbursts); the thin letters only where his renders use them (50, 51, 53, 54: boot, title, the red
>   WARNING page). Look at the render before building; send the game picture beside it.** The Big Boss warning is Big
>   Bosses only (confirmed); something like it for minibosses only if he asks.
>   Done to that rule: `gen_art.py chunky()` turns the renders' own alphabet (art_scripts/kit.py) into textures: RQCG
>   big, pale yellow to red; RQCW/A/R/Y small; RQC7n seven-segment figures; RQCHAZ tape edge. **Stage card** rebuilt
>   to renders 05/09: two hazard tapes with yellow words running along them, STAGE n chunky, the name, "n ENEMY. n
>   SECRETS."; owner 21:56: the top tape carries **the map's name and author from its MAPINFO** ("NAME   BY AUTHOR",
>   `level.AuthorName`; no author: the name alone), the bottom one the lump and STAGE n OF 5; the card goes if the
>   player falls. **Continue** rebuilt to render 06: CONTINUE? chunky, two red seven-segment figures counting 09 to
>   00, a red line, PRESS FIRE amber; GAME OVER chunky. Rig: both seen (stage card with an author added by a test
>   MAPINFO), the count to GAME OVER to the title; route 5 picks and route clear; straight run unchanged.
>   NOT built from those renders: the hologram of the map (09), the map of where he fell, the route tree and the
>   credit coins (06). The Big Boss arrival is still the thin red warning (render 50); render 13's sunburst card is
>   next. The boot screen shows again after GAME OVER returns to the title.
> - **The Big Boss card, 22:25 (newest), to render 13.** `bigwarn.zs` rewritten on the stage card's pieces
>   (`RSQAS_BigWarn : RSQAS_StageCard`): a hazard tape running "WARNING   BIG BOSS", a sunburst (`RQCSUN`) with the
>   monster's own first sprite before it, BIG BOSS in the chunky letters on its top edge, its name in the big letters
>   in six hues (`RQCH..M`, font "N" in stagecard.zs Line), "HP n.  WEAK POINT 3." in white. It types in to fit the
>   arrival and goes as the boss lands. The thin red warning page of render 50 is no longer shown (the arrival is 3.3
>   s: one page). Miniboss service also answers GetString "bigcard.class" (source on this branch; pk3 not rebuilt).
>   Rig: a Big Boss called in on MAP01 (an Imp, nothing else loaded); route 5 picks and clear; straight run with the
>   shipped Miniboss unchanged. Not in it from render 13: RANK and tier top right, the row of small monsters at the
>   foot. Tape words and the tape's band no longer fight for depth (the words stand 0.8 nearer).
> - **Owner, 22:17 (newest), on the Big Boss card beside render 13: "eh, i liked our older one better. maybe we could
>   blend them."** The replacement is switched OFF: `bigwarn.zs` is out of the pack (kept at
>   `design/arcade_systems/wip/bigwarn.zs`), so RSQ Miniboss's own arrival card plays again, with any Miniboss. The
>   Miniboss service's "bigcard.*" answers and `ArcadeDraws` stay in source (harmless: nothing asks). A blend is his
>   to describe; nothing built toward it. He also asked what render 13's "RANK 72 / TIER 8 FIREBLU" and "HE TAKES FIRE
>   AT HALF. HIT THE WEAK POINTS." are: the render's own invented text, never in the game. **Text from the renders is
>   not a spec: he did not write it and calls it slop. The renders give the look only.** The rig cannot picture
>   Miniboss's card (it is drawn on the HUD, which the rig's frame dumps do not hold).
> - **Owner, 22:20 (newest): "WHY ARE YOU SHITTING OUT SO MUCH SLOP WHEN I TOLD YOU ALL THE RENDERS NEEDED WORK AND ARE
>   FIRST DRAFT".** His first message said it: the renders are early work in progress and almost everything about them
>   will change; they only come close to a visual identity. **So the renders are neither a spec to copy screen by screen
>   nor a thing to ignore: they show a direction (the colour, the chunky letters, the tape, the energy) that still
>   needs design work WITH him.** Stop building new screens from them unasked. A goal screen copied from render 18 was
>   started and thrown away, never committed. Next step is his: which screen to work on, and what he wants it to be.
>   No scheduled check-ins are running; do not start building again until he says what.
> - **Owner, 22:25 to 22:39 (newest).** "fuck you this is what you're for" and "what the fuck was the point of all the
>   fuckin arcade research": **designing these screens is this session's job; do not hand it back to him and do not
>   copy the renders. Design from: his renders' direction (colour, chunky letters, tape, energy), what real machines do
>   (the two research reports, the disc), and what the game truly knows. No invented flavour text.** "set reminders
>   to try not to drift": a drift-check reminder runs every 15 minutes while a job is open; one job at a time.
>   Then, pointing at the room's boards and renders 03, 04, 24: **"monsters items and secrets, turn this shit up to 11.
>   consider it an art project."**
>   BUILT (all pushed): (a) the end of a route: totals on the card (`run.zs` tKills/tTics/tCont/tScore, the map just
>   left held as p* until the room finds it won), `tally.zs`: the tally counting up on the room's boards, then the
>   ranking (RANK NAME SCORE ROUTE, `rsqas_rank`, best five), and the title's RANKING row opens `RSQAS_RankMenu`.
>   (b) `roomart.zs`: **each offered map is read from its own lumps without loading it** (`RSQAS_MapData`: THINGS,
>   LINEDEFS, VERTEXES, SECTORS; Doom and Hexen format, WAD or maps/NAME.wad in a pk3; skill flags honoured) and the
>   room shows, per lane: a tape with name and author, THE MAP DRAWN from its lines in the lane's colour (a 64 x 40 grid
>   of flat pieces, coming in), its name, MONSTERS / ITEMS / SECRETS racing and locking, and the map's own monster kinds
>   standing in the lane's mouth at true size; between them the stage and the route's fifteen places. About 540 actors.
>   Canvas textures do NOT draw on this engine/rig (tested: stays black), hence the flat pieces.
>   Rig: whole route (5 picks, clear, tally, 5 rooms of art), straight run with the shipped Miniboss unchanged.
>   GAPS: a UDMF map shows its name only (no drawing, no counts); items and monsters are counted by Doom's own
>   editor numbers, so a pack's new monsters or items are not counted; the tally showed zeros (the test driver kills
>   nothing); the title's ranking page not pictured; frame cost of 540 actors on a Quest not measured; headset unseen.
> - **PAUSED, 23:06 (picked up again 2026-12-22 00:10).** Owner 23:05: "lets pause here". 23:06, with his render 09 (the
>   picture is kept at `design/arcade_systems/next/`): **"im looking for this next time we pick this upo"**: THE MAP AS
>   A HOLOGRAM: the level as a glowing wireframe MODEL standing in the room in front of the player, seen at an angle
>   from above, its walls with height, small lights in it, a START marker on a stalk, the name and the counts above
>   it. That is the next job, and the only one. What is already there to build it from: `roomart.zs RSQAS_MapData`
>   reads a map's VERTEXES and LINEDEFS (and THINGS, SECTORS) from its lumps without loading it; the flat drawing on
>   the cards is made of flat pieces because canvas textures do not draw on this engine. For the hologram: the lines
>   as thin stretched pieces laid FLAT in the world (not on a wall) on a table-sized footprint, floor and ceiling
>   heights from SECTORS through SIDEDEFS (not read yet) for the walls' height, the piece count kept in hand
>   (the cards are 580 to 790 pieces a room now), +BRIGHT in the lane's colour, the things as small dots. His render's
>   words (ZONE H, HOSTILES) are not his: ours are STAGE n, the map's name, MONSTERS / ITEMS / SECRETS.
>   LAST BUILT BEFORE THE PAUSE (pushed, in the pack): the cards' drawings finer (96 x 60, runs merged along rows then
>   columns), the start, exits and keys marked on them, a small picture beside each count, the tally lifted clear of
>   the lamps. Rig: route 5 picks, clear, tally; five rooms of art; straight run with the shipped Miniboss unchanged.
>   No reminders are scheduled. HOW HE WANTS THE WORK DONE is in the notes above this one: design it yourself, one job
>   at a time, finished, no invented flavour text, the renders are a direction and their words are not his.
> - **THE MAP AS A HOLOGRAM IS BUILT, 2026-12-22 00:30.** Owner 00:24, seeing it on the way: **"i am liking what
>   i see!!!"**. `zscript/rsqas/hologram.zs` (`RSQAS_Hologram`, built and stepped by `RSQAS_RoomArt`): each offered map
>   stands in the route room's new pit as a glowing wireframe model with its walls' height and its floors at their own
>   levels; small lights for monsters (yellow) and items (blue-white), "?" over secret places, keys on stalks, START and
>   EXIT; projector light, grid, a sheet of light passing slowly up and down; it rises from the near side to the far
>   one. Left lane green, right lane orange; stage 1 (one map) alone, large, gold. The name on each card is now in the
>   big chunky letters. HOW: one additive WALLSPRITE a wall (`RQH<hue><w><h>`, gen_art.py `holo_art`), FLATSPRITE sheets
>   for the grid and light; lines snapped to a grid, doubles dropped, straight runs joined until they fit (300 walls a
>   map, 460 for the single one). Settled pieces are taken off the tick list (`Rest`).
>   THE ROOM (mkroom.py): the stand is 48 high in three steps; the PIT is 40 deep in two steps of 20, all black (Glow In
>   The Dark lit concrete there cyan and washed the hologram out), with a way round it to both lanes.
>   **UDMF maps are read now** (`RSQAS_MapData.ReadText`): two Doom II maps rewritten as UDMF gave the same lines, walls
>   and marks as the originals (TestRig/arcade/udmf/conv.py).
>   Rig: route 5 picks, clear, tally, 9 holograms; straight run unchanged; with Glow In The Dark + Environment.
>   NOT known: the headset (size, how thin lines look, the look down); cost: about 1,500 pieces in a two-map room, the
>   software rig drew it about a third slower than the room before (20 frames against 14 in the same time). If it is
>   heavy, the first thing to go is the flat drawing on the cards (about 600 pieces, the hologram now shows the same
>   map), but that is his call. Trap: a ZScript `Map` declared inside a loop keeps its contents between passes.
> - **2026-12-22, 00:30 to 01:20 (newest). Owner on the holograms: "FUCK YES THIS IS WHAT I AM TALKIN ABOUT! YEAH!"**
>   This is the bar and the way of working. Then: render 06 for the continue ("something like this i suppose? sure,
>   yeah"); render 47's fire ("i'm not going to use this mechanic but i like the visual and for a continue countdown it
>   could be useful": **no rank-fire mechanic**); "flame in a ring around the player growing higher and closing in";
>   render 03 ("work something like this into our break room, what other fun things can we do there? i gues we don't
>   realkly have items right now so there's no reason to have a store, alrigh, well we can come back to that": **he
>   calls the route room the BREAK ROOM; no store for now**).
>   BUILT. **The continue screen** (`continue.zs`, `fallmap.zs`): the page stands near (72 units at most) in front of
>   where he looks; the map of the fall is a hologram tilted 52 degrees up to face him, with the way he walked (a point
>   every 48 units, thinned past 300) drawn from START to an X, living monsters yellow, the one that got him red; the
>   route tree with the way taken (new: `run.path`, an eighth number in the card's totals; old cards still read);
>   ENEMY and TIME. **The fire**: two rings of 12 sheets, one film of 163 frames (`gen_art.py continue_art`), from 230
>   units closing to just behind the page at 0, then through it with GAME OVER in front.
>   **The route map** (`routemap.zs`): a board in the south-west corner facing the stand, fifteen tiles with their
>   maps' outlines and health (HP), gold taken, white on offer, teal still reachable, dark passed by; a map is read
>   every third tic. The cards' plans are lines now (`RSQAS_Plan`), half the pieces.
>   HOW A LINE AT ANY ANGLE IS DRAWN: `RSQAS_Page.Sheet` / `Stroke`: a unit-sheet model turned by angle, pitch, roll
>   with CORRECTPIXELSTRETCH. Traps: a model line must stand about 3 units before a sprite it is drawn over or the
>   sprite covers it; ZScript names ignore case, so a local `eye` hides a const `EYE`; `map` is a reserved word.
>   Rig: route 5 picks, clear, tally; straight run with the shipped Miniboss; death in an open and a cramped spot, and
>   the way to the title. The rig's camera only looks north: the board was pictured by moving it in front of it, never
>   in its corner from the stand. TestRig/arcade/fall is the test that walks and dies.
>   NOT known: the headset (after death the engine's eye sinks to 6 over the floor; the real head's height there is
>   unproven); cost: a two-map room is about 2,000 pieces now. Net games: the continue screen does nothing.
> - 2026-12-22 01:20 **THE RING OF FIRE, AGAIN** (`continue.zs`). The first ring (12 flat strips) "looks like shit", and flames
>   drawn by code "where are you getting that godawful art?": **fire is not drawn by script.** It is RSQ Score's own PSX revival
>   flames now (`Score/sprites/revivefire` RVF1-6 and 9, copied as `RQPF*`), up to 230 single flames placed by the golden angle,
>   44 embers, a glow on the floor. The first ring's film is gone. Kept from the first ring on his word ("the screen going
>   white right before you're engulfed was a nice touch"): the white, now a soft light that swells for about a second as the ring
>   comes through (`RSQAS_White`). GAME OVER stands inside the ring. Rig: MAP01 and MAP02 count to GAME OVER to the title, route 5
>   picks, clear, tally; straight MAP01 to MAP06. Not seen in a headset; how bright the white is there is his call.
> - Route map board: he asked "why does it say goal and easy and hard?" They were mine (GOAL from OutRun, EASY/HARD = the route's
>   sorting by monster health). Told him so and offered to take them off; still on the board until he says.
> - The plan he asked for: `design/BREAK_ROOM_TO_3.0.md`. Nothing of it is started.
> - 2026-12-22 02:20 **THE MEMORY CARD** (`zscript/rsqas/memcard.zs`, `tools/arcade/memcard.py`; owner 02:02: "mock us up a memory
>   card we can have [float]ing in the break room a player can touch to save, with some fanfare and i'll find a sound"; his render
>   26). Working, not a mock: it floats at (64, -92) on the stand, turns to him, Doom's marine in its window. Touched by either
>   hand (without a headset: by walking up to it) it saves a named game, one per run (`SavegameManager.DoSave` from
>   `InterfaceProcess`), 26 tics after the touch, with a 4 second fanfare. **Sounds are the owner's to find**: `SNDINFO.txt`
>   `rsqas/cardtouch` and `rsqas/cardsaved`, Doom's own standing in.
>   **Found on the way: any save made in the room (the entry autosave too) loaded as an empty room**, because this engine gives
>   `WorldLoaded` after a load to static handlers only. `RSQAS_Loaded` (handler.zs) lays the room out again and puts the saved run
>   back on the run card. Rig: saved, loaded in a fresh config, saved again over itself, touched by the rig's own stand-in
>   controller; route 5 picks, clear, tally; straight MAP01 to MAP06. Not tested: a headset; the walk-up touch (the rig always has
>   hands); a save made on a route map in the middle of a stage; the MEMORY CARD row on the title.
> - The rig DOES have hands: they hang 10 in front of him, 8.5 to each side, 37 up (`rsqast_at` puts them on things).
> - 02:28 of the memory card's first fanfare (letters in six colours, squares everywhere, a double spin): **"looks like a casino
>   game....."**. Reworked: thin lines run in, one hard drop, one ring along the floor, SAVED typed in in the continue screen's
>   letters. The save is still 26 tics after the touch; the whole of it is 3.3 s. Rule for anything after this: no rainbow
>   words, no confetti, no spinning, no bouncing letters. The card itself (his render 26) and its three resting rings are kept.
> - 2026-12-22 03:55 **SLAP TO SAVE** (`memcard.zs`; owner 03:28: "the player should be able to physically slap the card to spin
>   in around, saving the game in a new slot without menus. the expression can be ouch face o[r] grinning face and the background
>   behind the head can have some spin or life to it"). Replaces the touch. `Feel()` reads each hand against his feet over two tics
>   and sweeps it (and 7 units ahead of it) through the card: over 1.25 units a tic it is a `Slap` (spin from the swing's speed
>   and side, the save asked for in the same tic), under it a push that saves nothing. OUCH while it spins, the grin when it has come
>   round; each slap within 12 s of the last takes him one down the status bar's five faces, and he heals. Every save is a new
>   numbered file: `MEMORY CARD 01  STAGE 2/5  SEED 001221`; there is no limit on how many. Sounds for him to find:
>   `rsqas/cardslap`, `rsqas/cardouch`, `rsqas/cardsaved`. Pieces that turn with the card must have their own middle on its axis
>   (TEXTURES.txt, grAb): the engine moves an off-centre piece along a straight line between tics and it sinks into the card.
>   Rig: made up swings from both sides, a slow hand, still hands resting on it, 17 slaps = 17 saves, a load, route, straight run.
>   **How hard a real slap has to be is a guess** (`FAST`): nobody has done it with a real arm yet.
> - 2026-12-22 07:20 **THE ROUTE MAP ON THE WALL, AND THE LOCK ON WORDS.** His answers at 06:54 (question card): slap a map to go;
>   take GOAL, EASY and HARD off; next machine: "none of it for now"; and **"if it is proven in rig it is e[n]ough for m[e], i've got
>   30 projects going and i can't test them all"**: rig-proven work goes to `main`.
>   - `handboard.zs`: the board hangs on the hall's west wall at arm's height, on the way to the left lane (07:06: "that thing should
>     be on a wall somewhere, we can walk up to i[t]"); the five meter one in the corner is gone. A hand near a map draws it
>     forward; touched, it stands alone in the pit as the big hologram with its name and counts; slapped (into the board at 1.5 units
>     a tic), one of the two on offer, it goes there. Without a headset: look and USE (not tested, the rig always has hands).
>   - He asked **"what does that screen offer us?"** Told him: seeing past the next choice, looking at a map early; the slap is a
>     shortcut for the lanes. Offered two things that would make it worth the walk, neither built: his time and kills on each map
>     beaten, and smashing it for a new route. Waiting for his answer.
>   - **07:05: "what kind of jargon slop is TOUCH TO SEE SLAP TO GO who asked for that? how can you STOP doing that".** Those and
>     SLAP TO SAVE are gone, and `build.sh` now runs `tools/arcade/words.py`: the pack does not build with a word that is not in
>     `design/arcade_systems/WORDS.txt`, and a word goes in there only with his own message or pick beside it. 52 of Claude's older
>     words are marked there as not his.
> - 2026-12-22 08:40 **FIVE THINGS THE ROUTE MAP DOES** (07:24 "show me the ideas for this board and i can select a few"; from seven drawings,
>   07:34, he took 1 2 4 5 6: "rip a map out is fun, like a re-roll"; not taken: the worst monster on each map, a face where he
>   died). `handboard.zs`, `routemap.zs`, `run.zs`, `shards.zs`:
>   a map won shows its time and kills (kept on the run card, field 8, `/` between maps); a punch of 2.1 units a tic anywhere but on a
>   map breaks the board into forty pieces and a new random route is drawn, the current one is thrown away; Doom's face climbs from
>   won map to won map, as hurt as the player; the fastest finished route is a pink line with its times (`rsqas_best`); the grip takes
>   a map still ahead off the board, thrown or let go it is replaced by a loaded one of about its strength, as often as he likes.
>   Grips are read as Distance Grab reads them (keys 446; 443 436), and taken from other mods only with the hand on a map.
> - **Found on the way:** with the Miniboss pack the owner has, no route was ever sorted easy to hard (only this branch's own Miniboss
>   answered the "scan" question). The mod counts maps itself now, with or without Miniboss. And every new route showed a gold way up
>   its left side (path[] began as zeros).
> - 07:45 he sent Machine Center again, no words. It was already the room's music, but it faded to silence for 8 seconds in every 72. Now
>   cut at 58.55 s and looped from 12.47 s inside its own repeat (LOOP_START, LOOP_END; the waves match 0.98). Not heard by anyone yet.
> - Rig: `SLOW=6` before `work/agent_cont/shots.sh` slows the clock the game sees (LD_PRELOAD shim), so a film has about 40 pictures a
>   game second. The real grip button was not pressed on the rig (its made up hand sets the grip itself).
> - **2026-12-22, 09:05 to 09:14, the owner's next jobs, in his words.** STAT WALL (after his BOARD CHECK render): "the room
>   can track player stats, stuff per weapon, damage taken... consider this an art project... spawn the player in front of it,
>   animate it filling bars... the icons at the botom could be our babel or bdxmve monsters seeing which ones we've killed and
>   how many". A concept film and two pictures were sent 09:09; not built, no answer yet. HALLWAYS (posters of render 20, neon
>   of render 15): "remember we have GITD and the neon shader could really kickass in this tiny room if we build enough steps and
>   details in the walls", "or floor or ceiling". WEAPON BENCH: "look at mod RSQ GBOVR", "a fun interface in the break room where
>   you could better examine your weapons? we don't want to distract the player but the room can't be too boring" (offered: a
>   bench; RSQGB_Service gives level, xp, xp.next, upgrades of any gun; everything sleeps until walked up to). STAFF ROLL: "get
>   rid of the sloppy jargon at the bottom AND THE GAMES THAT RAISED US", "we can get an agent on it, yes agent" (one agent,
>   branch `arcade-staff-roll`). RADIO: "choose Synth of Yamaha or OG Map Music for next map. maybe support up to six music
>   mods? or is ther eno limit... use the tune knob to selec station or just touch it. the meter at the top can be an
>   oscilliscope, and the map can pulse in rhythim... we always hear our PSIV music unless the player goes to the radio and makes
>   a change, then their selection takes over and that music mod contoinuies on the enxt map, but when we load into our map it is
>   always ours at first". Answered: no limit (`Wads.GetLumpContainer` groups songs by file, so each pack is a station); packs that
>   replace the same lump name: only the last loaded is reachable; a script can't hear the music, so the scope and pulse need
>   `song_reader/beat_reader.py`'s table (ours: the real wave, baked).
> - **GAME OVER as a triptych (owner 2026-12-22 09:16; "thoughts?").** "when the continue runs out and the game over appears and
>   we fade to white, let's have the GAME OVER smoothly move to the top center... tryptch... the left side counts up total stats
>   like time, kills, damamge, shots, jumps, crouches, all sorts of wacky shit im sure we can track like 50 things. and we pick
>   four or five goofy ones in addition to the ones that matter. on the right side we enter a 3 character handle for our score,
>   which is tallied above it from 0 smoothly up... instead of the cyberdemon, we can have our Avatar standing looking solemn."
>   Offered: the goofy ones are the run's most extreme, not random; one tracker feeds this, the stat wall and the gun bench.
>   Order offered: hallways, tracker + GAME OVER, stat wall, radio, bench.
> - **NEON ROOM AND HALLS, built 2026-12-22 (his 09:07 order).** Surfaces: `tools/arcade/hallart.py` paints the neon into OTEX
>   textures (its README allows changes under new names) and writes `TEXTURES.halls`; geometry: `tools/arcade/mkroom.py` (BAY 96:
>   posts, beam, ledge, cornice, raised ceiling, honeycomb floor whose frames in ANIMDEFS run away from the player); light:
>   `zscript/rsqas/halls.zs` (a frame of light on the mouth and 7 ribs, a 3 second swell down the hall, and the halls' own green
>   and red written over Glow In The Dark's room color, SetOrder 30000). Don't change the halls' `lightlevel` in play: Glow In
>   The Dark samples light levels and rebuilds its look when they move. Rig: whole route, save and fresh load, with and without
>   Glow In The Dark. A save made in the older room will not load into the new one (the map changed).
> - **MENU SONG** `music/RSQASMNU.ogg` (owner 09:25: "this should be on the menu and just playu while im doing menu stuff, including
>   the staff roll"; 09:27 it needs no loop point). Long Distance, a cover by MaestroDraven, credited. The Shining Force song: "i'll
>   find a use for that other song".
> - **THE STAT NAMES, picked and written by the owner (card, 2026-12-22 09:45).** That matter, his 09:16 words: TIME, KILLS, DAMAGE,
>   SHOTS, JUMPS, CROUCHES. Goofy: HURT YOURSELF, MISSED, WALLS PUNCHED, LIQUID TENSION EXPERIMENT (time stood in slime), DISTANCE
>   COVERED, DEGREES TURNED, IDLIN' (time stood still), VERTICAL DROP (longest fall), BLOWN BARRELS, RIP'D AND TORN (kills with bare
>   hands), INFIGHTING (monsters killed by monsters), CORPSES DISRESPECTED (bodies stepped on), DOORS OPENED, WEAPONS SWITCHED,
>   TIMES QUICKER THAN DEAD (under 10 health and lived), RELOADS. No other stat name goes on a screen without him.
> - **THE COUNTER AND GAME OVER, built 2026-12-22.** `stats.zs`: 22 counts over the whole route, every try included, kept in
>   `rsqas_stats` beside the card and in savegames; `Pick()` takes the five goofy ones furthest over what is usual for the time
>   played. `gameover.zs`: GAME OVER in the white, up to the top, three panels (count; the marine with his head down,
>   `marinelow.md3`; score, three letters, ranking), stepped by `continue.zs`. Panels' art: `tools/arcade/gameover_art.py`. A run
>   that ended early goes on the ranking with its stage as a minus goal, shown as 3/5. The use button restarts a map for a fallen
>   player: held off while GAME OVER stands. PRESS FIRE did nothing before (the engine takes only use): fire now continues.
>   The marine's right arm and left leg pieces were on backward on the title too (pose_avatar.py TURN): fixed.
>   Rig: staged jump, crouch, drop, barrel, infight, body, door, two weapon switches, melee kill, self damage, close calls all
>   counted right; letters by keys. NOT proven: RELOADS (needs a gun with a reload), LIQUID TENSION EXPERIMENT, stick letters in
>   a headset, RSQ Melee's own punches as WALLS PUNCHED.
> - 2026-12-22 10:15 **THE STAFF ROLL** (branch `arcade-staff-roll`; `zscript/rsqas/staffroll.zs`, `tally.zs` RollOver, `STAFFROLL.txt`,
>   `tools/arcade/staffroll.py`; owner 09:10 "get rid of the sloppy jargon at the bottom AND THE GAMES THAT RAISED US", 09:11 "i like that
>   visual style there", 09:25 the menu's song plays under it). After the tally and the ranking a black screen comes down over the room's
>   pit and the credits rise out of its floor, two to a row, 79 bands, 113 names, about two minutes. Monsters march in (the right ones haul
>   the name in behind them), turn to face us, are shot near the top and fall with their own frames. At the end the dead lie on three
>   shelves, the white Arch-vile raises his arms, they get up, walk together, and march off. Then the title, as before. Any button ends it.
>   - **The list is `ArcadeSystems/STAFFROLL.txt` and nothing else.** `words.py` now also checks it: a name must stand in the CREDITS or README
>     file its line gives, and what the person did must stand there or in WORDS.txt. A new monster and color pair needs `staffroll.py` run.
>   - The frames are RSQ Babel Tiers' own (2.3 MB, in graphics/, so none of the sprite frame limit is used); only this pk3 and the IWAD are needed.
>   - Trap: a part transparent PNG on a Translucent actor is cut hard at half (`gl_mask_sprite_threshold`): fades are strips of thin sheets.
>   - Not in the list on purpose: game companies (he took the games off), ideas only (m8f's laser sight, runevision, End of Starchild), and
>     credits no file gives a name for: Universal Ambience, Ambient Decorations, the Z-Fighter sheet, the saber model and sounds, li-gnrcwpn.
>   - Rig: a whole route to the title, only the IWAD and this pk3, the skip. NOT tested: a real button press (the rig has none; the skip's own
>     event and the key table were), sound (the dying cries at 0.35 are a guess), a headset, a save made in the middle, net play.
> - **STAT WALL, built 2026-12-22** (`statwall.zs`; `stats.zs` Record writes `rsqas_wall` when a route map is left; the save carries
>   it too). South wall of the room, he arrives facing it (A_SetAngle 270 at tic 2, only after a map). Bars are damage, numbers
>   kills. Its board is `mkroom.py`'s. Not built: touching a gun to see only its kills; the all-time collection wall.
>   ENGINE TRAP: a sprite with RenderStyle Stencil makes the sprites drawn after it come out as stencils too (black came out
>   white): no Stencil in our pages, plain colored pictures instead (`RQSCnn`).
> - **GAME OVER's middle panel (owner 10:24):** the last enemy that killed him, tier picture and shader, far flames. `RSQAS_Look`.
> - **STAFF ROLL merged** from `arcade-staff-roll`. 20 work labels in it are Claude's plain words, marked in WORDS.txt: owner to say.
> - **2026-12-22, the look (Part 1 done):** `design/ARCADE_LOOK.md` (what real screens do, 15 yes/no rules, moves, our screens) and
>   four stat walls drawn, **all four rejected**: no
>   numbers, no color bursts, no copying one screen. Read the top of `design/ARCADE_LOOK.md` first.
> - **2026-12-22 12:56, THE THEME IS THE NEON HALL** (read the top of `design/ARCADE_LOOK.md`). The stat wall is gone; a third neon hall stands in its
>   place behind the stand (sector tag 9, `fallen.zs`, light in `halls.zs`, art `RQHV*` from `hallart.py`), and in it lies everyone he killed on the last
>   map, from cvar `rsqas_fallen`. Rig: MAP15's exit into the room with RSQ Monsters, eight tier packs and Glow In The Dark, 64 bodies in 28 looks; the real
>   build's bodies measured at y -279 to -888; saved in the room and loaded in a fresh config, 65 of 65 back. Not tried: a headset, Quest speed.
>   `MKNORTH=1` makes the room with the hall in the north wall for the rig's camera (`mkroom.py`). Saves made in the old room do not load.
> - **2026-12-22 13:16, our sprites can be cut up and animated:** `design/SPRITE_CUTUP.md`, tool `tools/arcade/cutup/`, skill `.claude/skills/sprite-cutup`. The
>   Cyberdemon breathes, stomps, roars and fires from one still sprite, in all twelve colors. A film, not in the game. Made for figures like the ones in the halls.
> - **THE RADIO (2026-12-22, `zscript/rsqas/radio.zs`, art `tools/arcade/radio_art.py`).** Built to the owner's picture 32 (he sent it again at
>   13:23 when the first look was not it). NO WORDS on it but the stations' names (13:24: "NO FUCKIN SLOP JAGON AT THE BOTTO OR TOP"). On the
>   break room's east wall. Stations are the loaded files that bring two songs or more and no maps, no limit (4 cards, 6, then they move along).
>   Rig checked with stand-in music files: touch, tune knob, volume knob, the song on the next maps (also when a mod starts its own), our song
>   first in the room, save and load, eight mods, with RSQ Monsters and Glow In The Dark. NOT checked: the real SynthDoom, Yamaha and Cosmic Horror
>   files, a headset, how it sounds. The wave and the meter follow our own song only (measured beforehand); a script cannot hear another's. The
>   halls' light goes with our song too. A net game has no radio.
> - **ON MAIN SINCE 2026-12-22 14:10** (owner 13:37 "get this mod into the rsq ubqseries repo with a readme and redners", 13:41 "merge the
>   series", 13:51 "merge to main"). `ArcadeSystems/README.md`, `ArcadeSystems/renders/`, the front page, `tools/build_all.py`, `pk3/`. Work from
>   `main` now. This branch's Miniboss changes were left out: nothing here needs them. Merged with it: optimization-plan, field-experimental
>   (notes). Left out because their own notes say not tested: miniboss-bossbar-wip, wip-body-standard. optimization-fixes: its shader
>   changes were made to lighting code that has since been rewritten. The rest were already in main.
> - Deliveries: the economy notes say `Desktop\RSQTEST` and that `Desktop\TEST` is retired. Section 5 below says TEST. Not
>   yet confirmed by him for this lane.


Written 2026-12-21, 10:40, at the end of a design session with the owner that ran from 08:00. **Section 0 was added at 13:50 the same day and is the newest.** For the next lane, or for
the same one after a long chat has been shortened. **Design is agreed in outline. Nothing is built in the game.** The
repo was read, never changed. The owner's words: "i think we're at a point to consider beginning the work", and "needs a
ton of refinement still".

Read in this order: this file, `INSERT_COIN_the_short_one.pdf` (8 picture pages), then the pictures in `RENDERS`. The
big report is background, and where it disagrees with this file, this file is newer.

---

## 0. Added 13:50: the Radiant Silvergun session

He supplied his own Radiant Silvergun disc (Japan, Saturn). His words are the brief:

- "the presentation has to be damn near 1:1 otherwise the reference goes unnoticed because we didn't follow through"
- "those are some sexy fuckin fonts" (the thin machine letters)
- "there's a lot of life to RS's numbers and digits and letters n shit, lets keep that in mind"
- "we can consider freezing the gameworld for the duration of the message, or slowing it as much as we can"
- "we want the treasure boot up screen and the main menu for us", with Doomguy, stylized, holding BD22's Silvergun, glowing
- "no dog stuff"
- The mock-ups: "needs some work but it's cool for now to use as a mock up"

### The Boss warning (render 50)

What the disc's own files show, and what ours copies in structure only:

| Beat | The original's pieces | Ours |
|---|---|---|
| 1 | Static with a bright center | Same idea, redrawn |
| 2 | A wall built from the word WARNING, over and over | Same idea, bent round the player |
| 3 | WARNING in thin, wide letters, each lit in turn, with a solid block cursor | Our own letters |
| 4 | A targeting dial made of arcs, thin lines, rows of dashes | Our own dial |
| 5 | A line that says something has come, the Boss's name, "Be attitude for gains", tips 1, 2 and 3 | Our own words except that one famous line and "No refuge" |

**Not confirmed:** nobody here has watched the original run. The order comes from the text and pictures on the disc and
from descriptions on the web. The timing is a guess. Watch a video of it before building.

The tips: line 1 is true about the fight, line 2 is about you, line 3 is odd and sometimes secretly real.

### Freezing the world

Already done in the series, so it is safe to plan on: `Level.setFrozen(true)` in Glow In The Dark's live menu
(`GlowInTheDark/zscript/rsqgd/handler.zs`, SetPreview) and in the Distance Grab ring (`hold.zs`). Event handlers keep
running, so the message can animate. Suggested: freeze at the static, thaw into the slow motion a Boss landing already has.
Remember the old frozen state and put it back, as SetPreview does. In netplay it would stop everyone: decide later.
Suggested length: full version the first time a Boss is met, about 3 seconds after that. He has not answered that yet.

### Letters and numbers are alive (a rule for every arcade screen)

- Text types itself in with a solid block cursor, and each letter lands bright, then settles.
- Numbers race, then lock one digit at a time from the left.
- The chosen menu line slides out and carries the cursor.
- Every few seconds a light runs through the title.
- Nothing blinks. This keeps Glow In The Dark's "nothing flashes" rule.

`art_scripts/thin.py` holds the whole thin alphabet as strokes, so it can be drawn at any size. Suggested use: the
Machine's voice. The chunky color letters stay for the Host. **He has not decided that split.**

### Boot screen and main menu (renders 52, 53, 54)

- Boot, in the spirit of Treasure's: calm white screen, one small flat two-color mark, a name under it. **Our mark is a coin
  rolling half way into a plate.** The name "UBQ SERIES" is a placeholder.
- Main menu, laid out like the Silvergun title: painted sky on one half, pure black on the other, a red figure on the
  black, thin white letters and one white line across both.
- The hero is an original stand-in. **The plan, in his words (13:43): "note for later, pose our RS Avatar in REMA engine
  and render to this".** So: load `RS_VR_Avatar` in REMA, pose it with the Silvergun, light it from the gun and from the
  sky behind, and render it with a clear background. Match the stand-in's framing so it drops in: about 460 x 600 of an
  800 x 600 screen, arm level, gun crossing from the sky into the black. A short loop (breathing, coat, gun glow) is better
  than a still. Render it to picture frames, so QuestZDoom can show it without REMA. Later, not now.
- The gun is a stand-in too. **Needed from him: the BD22 pack, for the Silvergun's model** (`BrutalRevolver`). The repo has
  only the hands posed for it.
- Menu rows shown: Insert Coin, Play Straight, Memory Card, Radio, Records, Operator.
- Title and menus are one flat screen in VR (section 3, trap 7), so this is drawn for a flat screen first.

### What else is on the disc

Reference only, in `RENDERS\_reference_only_not_for_release`: a numbered reel of 92 sounds and a sheet of the arcade
version's painted story stills. They belong to Treasure. **Nothing from the disc goes into a release.** Music: 17 disc
tracks. Three cutscenes.

He also put a song in `RENDERS` named as our staff roll music (Shining Force II, Wandering Warriors). Fine at home. A
release needs its own.

---

## 1. The idea in three sentences

The game is an arcade cabinet, and somebody is running the show. The map scanner reads whatever maps the player loaded
and builds the cabinet out of them: the boot check, the route, the posters, the cards, the scores. **The route is
opt-in. Playing a mapset straight through stays exactly as it is today.**

## 2. What the owner has decided (2026-12-21)

| Decided | His words, or the short of it |
|---|---|
| The look | "The Quiz Show font is iconic. Looks great in color against a black background." Our own 8x8 letters in that style |
| Menus | Build our own |
| Route | "brilliant". It needs a better name, and he will pick it. **Opt-in**: "many players just want to play a mapset straight through" |
| Routes across several packs | "the idea that we can build routes through multiple map packs is wild" |
| Credits, continue countdown | Yes, "if we nail the art style" |
| Operator menu | Yes, but "zdoom has a SHITLOAD of options so we need to be careful" |
| Memory card | Yes, floating in the world |
| Seeded routes | Yes now, "gives REMA something to base on". Full payoff needs netplay |
| Secret exits open hidden lanes | Yes, inside the route only |
| ROM check, cartridge reader, zone types, stage cards, glowing course map, attract mode, card binder | Yes to all. The course map "sounds fuckin wild" |
| Radio | SynthDoom, Yamaha Overdrive, Soundscapes of Cosmic Horror, and the WAD's own music |
| Score table, full staff roll | Yes. Everyone and every game properly credited |
| Text punctuation | One standard, always followed |

**Still open. Ask him, one at a time:**

1. **Where does it live?** The series rule is no new mods without his yes. RSQ Controls already ships its own map
   (`Controls/maps/RSQCLASS.wad`) and its own menu classes. Suggested: its own pk3, so a player can leave it out.
2. The route's name.
3. Who is the Host? (a voice, a monster with a microphone, or someone you meet at the end)
4. Do credits count in a straight mapset, or is that free play?
5. One room for every exit: suggested to him twice, and drawn. He has not said yes in so many words.
6. Warning walls, two kinds of text, and the four extras: moving light, morning to night, moving machinery, rank fire.

## 3. Proven today in the real engine

All of this ran on QuestZDoom 17.3 (the repo's own rig build, `tools/rig/bin`), headless, with Freedoom 0.13.0 as the
IWAD. **Nothing has been in a headset.** The test mods are in the kit, `probe/`.

| Test | Result |
|---|---|
| Write `Level.NextMap` and `Level.NextSecretMap` in `WorldLoaded` | Exit_Normal, Exit_Secret, `ExitLevel`, `SecretExitLevel`, the map's own exit line, and a killed BossBrain **all went to our map** |
| `Teleport_NewMap` (special 74) | Ignores it and goes where the map says, as expected |
| Five Freedoom maps from five story chapters, our room between each | Works. Ammo carries over |
| Compendium: MM103, ICA05, HTP04, SCY08, MM230 | Works. Five different megawads in one run |
| Compendium + Valiant + Unfamiliar loaded together: MM103, MAP12, E2M3, SCY08, MAP20 | Works |
| Compendium + Valiant + six series mods (Glow In The Dark, SlowMo, Score, Miniboss, Visual Rewards, Monsters) | Works, three stops |
| A 3,600-letter `nosave string` cvar, set, game closed, game opened | Still there. In play a 4,007-letter one was stored and read back |

### Traps found. Do not rediscover these

1. **Doom's story text stops a route.** When the chapter (cluster) changes, the engine shows a text screen and waits for
   a key. `CHANGELEVEL_NOINTERMISSION` does not stop it. What worked: several copies of the room, one per cluster
   number, each with `nointermission noclustertext`. On leaving a map, pick the copy whose cluster equals
   `level.cluster`, and fall back to copy 0. The probe ships 13. Do not put `noclustertext` in `gamedefaults`: that
   would also remove the story text from players who play straight through.
2. **Same map name, last file wins.** The five packs hold 1,273 maps and 1,204 different names. RAMP, Valiant and EDAY
   all have a MAP01. The Compendium's names are its own, so it never clashes with them. Loading all of everything needs a
   PC tool that renames maps and packs them together.
3. **A pack's rules leak into the whole run.** With Unfamiliar loaded, a gift of 5 bullets became 2, on every map.
   Packs with their own player class or DECORATE change the game for the full route.
4. **RSQ Controls asks a question on first launch.** With it loaded, the test run stopped on the second map. Left out,
   the same run finished. Not looked into further: check that the arcade start and that question do not collide.
5. **The scanner counts our room as a map** and gives it a miniboss. `mapscan.zs` and `bossfight.zs` already skip
   `RSQCLASS` by name. The room needs the same.
6. **Menus in VR have no pointer.** They are driven by key events, and tracked hands are off while one is up
   (`rsq_enginesurvey`, surveys 19 and 30). Anything the player should touch has to be in a real map.
7. **Title, menus and tally screens are one flat screen in VR**, about 4 m wide. Script canvases draw black. No wipes.

### Exits, measured on the five packs (1,273 maps)

- 1,139 have an ordinary exit line: about 580 by walking, 510 by switch, 45 with both.
- 635 of 1,140 measured exits sit in a sector smaller than 128 units square. **Three billboards do not fit in an exit
  room.** That is the reason for one room of our own.
- About 8 real maps jump straight to a named map: COD02, COD05, DAE18, DAE19, HFA01 to HFA04. No exit could be read on
  about 15 more with monsters in them, most of them Daedalus (DAE). Leave these out of routes.
- 70 maps have a secret exit.
- EDAY is one continuous story and its scripts jump between map parts. Treat it as a set, not as a source of single maps.

## 4. The suggested shape: one room does the work of six menus

Because hands only work in a real map, build **one small map** and let it grow. It starts as the fork. Later the same
room holds the radio, the memory card slot, the score table, the binder and the Host. INSERT COIN on the flat menu
starts the game there. Compendium and RAMP both already work this way: a lobby map you come back to.

## 5. Plan of attack

Each stage ends with a pk3 in `C:\Users\Command\Desktop\TEST` and a headset report. **Do not start the next stage on a
guess about the last one.**

| Stage | Build | He should feel | Done when |
|---|---|---|---|
| **1. Walk a route** | One bare room with two doors. The scanner picks five maps from everything loaded, easier left, harder right. A menu row starts it. Plain text on the doors: name, monsters, health | Is choosing the next map fun at all? | He finishes a five-map route in the headset, and a straight mapset still plays exactly as before |
| **2. The room** | Its real look: the doors, stage cards on them, our letters, Glow In The Dark palettes, zone types | It looks like the pictures | He would show it to someone |
| **3. The cabinet** | INSERT COIN menu, ROM check, credits and the continue countdown, operator switches (about eight, everything else behind one door) | It feels like a machine, not a mod | Works with Score's lives and SlowMo's DOWN without fighting them |
| **4. Come back tomorrow** | Memory card, score table with initials, route codes, card binder | A reason to return | A run saved, game closed, run resumed |
| **5. The show** | The Host, the radio, rooms that follow the music, warning walls | Somebody is running this | He picked the Host and the words |
| **6. The rest** | Hidden lanes, course map, attract mode, staff roll, and the extras he picks | | Ready for 3.0 |

Side jobs that can happen at any time, on the PC and not in the game: the pack merger (trap 2), and running the song
reader over SynthDoom.

**Smallest first step:** stage 1 with the Compendium only. No name clashes, 1,047 maps, one file.

### Stage 1 in detail

- `WorldLoaded`, only when a route is running: point both exits at the room copy for this cluster.
- The route: 5 columns, 15 maps, drawn from a seed. Ask `RSQMB_MapScan` for counts instead of reading maps again. It
  reads one set at a time today (`Ensure`), so it needs a way to scan a named map without changing the current set.
- Leave out: lobby maps, maps with no monsters, the maps listed in section 3, and any map already played this run.
- Keep the run in one `nosave string` cvar: seed, step, path. That is also the memory card later.
- In the room, each door calls `Level.ChangeLevel(map, 0, CHANGELEVEL_NOINTERMISSION)`.
- Decide what carries between maps. Today everything does. Ask him: full loadout, or pistol start as a switch?
- Test: the probe route again with the real mod, then one map of each exit kind, then a straight mapset from MAP01 to
  MAP03 with the arcade mod loaded, to prove nothing changed.

## 6. Things that already exist. Use them, do not rebuild them

- **The scanner:** `Miniboss/zscript/rsqmb/mapscan.zs` and `mapchain.zs`.
- **One banner service:** `RSQVR_Service "banner"` in RSQ VisualRewards. No mod draws its own announcement.
  `design/PRESENTATION_GUIDE.md` rules on fonts and colors, and the new letters need a line there, with his yes.
- **VisualRewards is the arcade brain** (`design/ARCADE_BRAIN.md`): it owns scenes and music. The Host's moments and the
  radio belong behind it, or at least must ask it.
- **Glow In The Dark:** 34 palettes in `profiles.zs`, and `event.tint`, `event.wave`, `event.reroll` by name. Its rule:
  **nothing flashes.** Music-driven light breathes once a bar. It does not blink on the beat.
- **`design/MENU_STANDARD.md`** for every settings row. The series already has roughly 1,600 menu lines.
- **`design/ARCADE_LOOP.md`, `ARCADE_MECHANICS_DECK.md`, `HANDOFF_ARCADE_2026-11-09.md`** for the older arcade thinking.
  That handoff's warning still holds: bring him one real thing at a time, in plain words.

## 7. Music

- **SynthDoom:** 350 songs, lumps Song001 to Song350, titles in `LANGUAGE`. Off switch: `nomusic`.
- **Yamaha Overdrive v1.0:** 3,245 tracks, nearly all Genesis chip files, titles and composers in `LANGUAGE`. Off
  switch: `mus_norandommusic`.
- **Soundscapes of Cosmic Horror 1.7:** 20 tracks, SOCH_1 to SOCH_20. Off switch: `SOCH_enabled`.
- Each one starts its own music on every map, so the radio has to be the only DJ. Turn the others off, then
  `S_ChangeMusic` by name.
- A script can read which song is playing (`musplaying.name`) but **not** how far in it is. So the song reader writes a
  table (tempo, first beat, loudness per bar) and the game counts from the moment the song starts, by the clock.
- The reader was tested on made-up songs from 84 to 172 bpm (one was read at double speed, which still lines up), on
  Song 100 (120.0 bpm, steady for four minutes), and on both packs. All 24 horror tracks came back as "no clear beat",
  which is right: let the room drift there. It reads ogg, mp3 and flac, **not** the Genesis files.
- `ARCADE_DYNAMIC_MUSIC.md` says to ship no copyrighted soundtracks. His Smash TV voices and Sonic 2 credits idea are
  fine at home. A release needs its own.

## 8. Both monster sets at once (he asked)

Not today. `MonsterRecolour/babel/README.md`: "load one set of tier packs or the other, never both". Measured: Babel's
Red pack has 1,311 picture names and 848 are also in the Brutal and XMVE Red pack. Both also replace the same Doom
monsters, so the last one loaded wins. A fix would rename Babel's pictures when its packs are built, and choose the set
at each spawn in `RS_Roster.zs`, where Vanilla, BD22 and ColorfulHell are already chosen. Check the engine's limit of
65,535 sprite frames first: 55,746 were in use on 2026-11-16.

## 9. The art

- `RENDERS` 01 to 32 are the first concept pictures. **33 to 47 are looping animations sized for a README** (800x600,
  under 8 MB each). 48 is the trailer: a small one for Discord and an HQ one. 49 is the first
  try at the Boss tips, replaced by 50. 51 is the thin alphabet. 52 to 54 are the boot screen and main menu.
- They are **concept art, not gameplay.** Say so wherever they are used until the real thing exists. Scores, prices and
  weapon bars are made up. Map shapes, names, monster counts and health are real, read from the packs.
- The trailer's music was written for it and can be released. **31 (lights follow the song) uses a SynthDoom song:** ask
  before putting it in public.
- The score table and staff roll show real modders' names. Ask them before release.
- The scripts that draw everything are in the kit, `art_scripts/`. They expect the paths of the session they were made in.

## 10. How he works

- He directs and Claude writes all the code. Plain words, short answers, pictures over paragraphs.
- **No subagents or background workers without a clear yes first.** Say how many and what they cost.
- Never write to `__CurrentRotationDONOTDELETE`. Deliver pk3s to `Desktop\TEST`, pictures to `Desktop\RENDERS`.
- Do not push without him. American spelling in anything a player reads. "Miniboss" and "Big Boss".
- Two motion controllers, every feature. No camera shake, no forced camera moves.
- The December 19 economy work has had no headset report yet. Do not change gold, XP or Rank until he gives one.
- He does not want monster behavior changed.

## 11. Running the tests again

1. Freedoom 0.13.0 from GitHub gives `freedoom2.wad`. Copy `tools/rig/bin` to a scratch folder, with `tools/rig/PINS`
   beside `qz`.
2. `probe/exits` proves where exits go: `-warp 2 +icp_way N`, N from 1 to 7.
3. `probe/route` walks a route: `+icr_route MM103,ICA05,HTP04 "+icr_card run|0" +map RSQJ00`. Look for lines that start
   with `ICR`.
4. `probe/go.sh` wraps it. Settings used: `EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 QZ_RES=200`.
5. A run that ends with rc 124 is only the timeout. The log says whether the route finished.
