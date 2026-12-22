# The break room, from 2.83 to 3.0

Owner, 2026-12-22 01:15: "where do i see this route map? in the break room? can i touch it or do things? are there other
menus or things i can bring in? when we move to REMA engine we will have netplay and many social features so plan [for] us to
expand this before we hit 3.0". This is that plan. **The steps below are not built, and none gets built until he picks it.**

## Where it stands (2.83)

The room has the stand, the two lanes, the holograms in the pit, and the route map board, on the left behind the stand.
The board is a picture: nothing on it can be touched. You pick a map by walking into a lane.

## What each engine allows

| | QuestZDoom 17.3 (now) | REMA (3.0) |
|---|---|---|
| Your hands | A script can read where both hands are, so buttons you press with a fist or a gun barrel can be built | Same, plus the engine itself tells a thing when a hand touches, grabs or hits it |
| Opening a menu from the room | Works; the menu opens on the flat screen, as menus do now. No laser pointer in menus | Panels that hang in the room and take a touch |
| Online | **None.** | Up to a full lobby: room list, voice, late join, ready, map vote, everyone's real hands seen by everyone |

Sources: `RSQ_EngineSurvey` QZD_17.3 surveys 06, 19 (§11), 22; UZDXREMA reports 04, 05, 06, 11. All read from code there, none
of it run by us.

**Built since (2026-12-22 02:20): the memory card**, floating on the stand's right: slap it and the run is saved in a new slot. It is the first
thing in the room a hand can touch, and its touch code is what the steps below would use.

**And (07:20): step 1, the board**, on the west wall. After it he said "none of it for now" to the rest.

## The steps, on QuestZDoom

Each is finished and worth having alone. Order is a proposal.

1. **The board you can touch.** Touch any map on the route and it comes up as the big hologram in the pit, with its numbers.
   Touch one of the two on offer twice to go there; the lanes still work. One button makes a new route. The touch code
   written here (a hand, a button, a click in the controller) is what every later step uses.
2. **The machine wall.** A row of buttons, one for each thing that is loaded: the Training Room, Memory Card, Ranking, the bonus
   list, and the settings page of every RSQ mod in the game. All of those exist already; they are only brought into the room.
3. **The jukebox.** Pick the room's and the run's music. It also makes the title's dim RADIO row real.
4. **The punch machine.** Hit it, it shows how hard, and it keeps the best.
5. **The record wall.** The ranking on the wall all the time, with your last run lit up on it.

No store until there is something to sell. The shooting gallery waits until the punch machine has shown whether games in the
room are fun.

## What makes it ready for friends

Done along the way, not at the end, because it is cheap now and expensive later:

- Every button, record and pick belongs to **a player**, never to "the player".
- The run (`rsqas_card`) and the ranking are kept in settings on one PC. Online, every PC must have the same run, so the host's
  has to be the one that counts. This is the biggest piece of the move.
- The room has to hold a group: places to stand, and boards readable from more than one spot.
- Already switched off online and needing a group version: the continue screen, writing the run down, the ranking.
- A button must be worked out the same on every PC. On REMA that means its own touch events or the hands it sends round, and
  not where a floating panel was touched (report 11: that one can differ between PCs).

## 3.0, on REMA

The break room becomes the lobby.

1. Everyone arrives in the room as his avatar, with real hands and voice.
2. The route is picked together: walk into a lane to vote for it. REMA's own map vote counts the same on every PC and
   gives a tie to the host.
3. Late friends turn up in the room, or in the map being played.
4. Punch machine turns, and one ranking for the group.
5. **The continue, together:** when you fall, the ring closes on you and the count runs; a friend who reaches you puts it out.
   (An idea from the ring of fire. His to like or not.)

**First on REMA's side:** report 06 says that somebody dying and coming back can put the PCs out of step, and that the repair can
bring the same fault back. Coming back from the dead is what the continue is, so that fix goes before any of this.
