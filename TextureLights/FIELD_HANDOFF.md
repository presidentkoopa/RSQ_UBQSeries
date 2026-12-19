# RSQ Texture Lights: THE FIELD (experimental) — handoff

State as of 2026-12-18, fourth build of the day. Written from the code and from rig runs on QuestZDoom 17.3
(tools/rig/bin, `gl_lights=false`). The owner ran the first build on his PC (Windows, flat screen, RTX 3080 Ti) and the second
("this is unreal"); nothing here has been seen on a headset.

## What it is, in one paragraph

Texture Lights works its light out well (lamps from the pictures, a trace per texel, a slice a tic). What was wrong was
only the last step: the light was SHOWN on flat models drawn additive over the floor. An additive quad can only add a
colour on top of what is there, so the light sat on the floor as a grey film, had the quad's edges, and could not reach
ceilings, other walls or monsters. The Field keeps every line of the working-out and throws the quads away: the light
goes into ONE canvas laid over the map, and every wall, floor, ceiling and sprite reads its own spot of that canvas in
its own material shader and puts it where a brightmap goes. The engine then MULTIPLIES the texture by it. And because a
canvas can carry numbers as well as pictures, four texels a light is enough to give the shaders moving lights: a rocket
lights the room as it flies, with the game's dynamic lights off.

## The two packs, and why any load order works

A texture has ONE material shader. GITD Neon already owns every wall and flat, so the field's lookup lives INSIDE Neon's
`wall.fp` and `floor.fp`. `tools/field/build_field.py` writes those two merged shaders, and Neon's own material lines
with the three canvases added, into BOTH packs, byte for byte the same:

- `RSQ_TextureLights_FIELD_EXPERIMENTAL.pk3`: the lamps, the working-out, the painter, the canvases, the sprites'
  shader, and a copy of the merged wall and floor shaders with Neon's lines for them (`filter/<game>/GLDEFS.rstlworld`).
  Alone, it works: Neon's shader with no Glow In The Dark behind it is a plain wall with the field on it.
- `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3`: Glow In The Dark experimental as it was, with the same two shaders, its
  24,300 material lines given the canvases, and the canvases declared (`ANIMDEFS.rstlfield`).

Either order gives the same thing (checked both ways). If a Glow In The Dark WITHOUT the field is loaded after Texture
Lights, its wall shader wins and nothing reads the field: Texture Lights sees that (`FieldAsk`, field.zs), shows the lit
sheets as before, and says so once in the console (checked).

## What went wrong in the first build (2026-12-18, the owner's report: "everything is flashing gold, constantly")

1. **Every +MISSILE actor was a light.** LiveReverb fires 8 invisible `DistanceCheckerCeiling` from the player every 18
   tics to measure the room. Each became a gold light at the player, and its "blast" when it stopped: the whole view
   flashed gold twice a second. Not seen on the rig until the owner's own files were loaded in his own order (it then
   showed at once: every third frame). Brutal Doom's `Headkicking` and `BrutalTeleportDest`, smoke and flame trails
   were tracked too. **Now:** a thing is tracked only if it can do damage, and shines only while it is drawn, glowing
   (a fullbright frame, +BRIGHT or additive; never TNT1) and no faster than a rocket; a blast only if it shone in
   flight. Same files, same order, fixed build: 0 tracked, the frames steady.
2. **Load order.** The first build put a plain field shader in Texture Lights too; the owner's folder loads Glow In The
   Dark first (alphabetical), so the plain shader won and Neon's lines and liquids vanished. Fixed as above.
3. **No switch.** There were no menu rows, so nothing he changed could help. There are three now.

## The sky's light follows the door, the hour and the lightning (third build; owner: "the light coming in only appears once the door is fully open ... ideally it would fill and lessen with the opening and closing")

Why it was all or nothing: the sky's light was painted in the sky's colour AS THE DOORS STOOD when a sheet was worked
out. A door at the opening was looked at once a second and meant working the sheet out again; a door between the room
and the opening (a porch, a second door) was never watched; and a door shut when the map started got no sheets at all
(`WindowSheets` asked the shut opening how tall it was). On TestRig/maps/rig03.wad (new: rig02's room with a real door
in the doorway) the door's light never came.

Now, in the field only (the sheets keep the old way):
- **Doors are known** (`FindDoors`, windows.zs): every sector a door special moves, with its ceiling when fully open.
- **The sky's light is worked out as GEOMETRY, every door taken as open** (`Reaches`, `SunReaches`): a line of light
  stopped by a door is carried on from the door's far side if it passes under the door's open height, and the first
  door it passed is remembered. Per texel: how much of the spill it gets, whether the sun reaches it, which door.
  That is the third run list of a sheet and the fourth canvas, `RSTLSKY`.
- **What changes is a number** in a fifth canvas, `RSTLHDR` (256 x 2, `HeaderPaint` in field.zs), written only when it
  changes and read by every surface's shader: the sky's colour times its strength, the sun's, the lightning flash, and
  how far each of the first 255 doors stands open. So a door, the weather's every step of light and a flash cost one
  fill and no working-out. A window sheet is worked out again only when the time or the kind of day changes (the sun
  moves) or the weather's light goes on or off.
- Checked on rig03: the floor's brightness in front of the door goes 51, 54, 56 ... 74 as the door rises a unit a tic,
  holds, and falls back the same way (tools/field/proof/door_light.png).

Not done: lamps' light is still painted as the doors stood (a lamp in the next room does not follow the door). Doors
past the 255th share numbers. A door moved by a script with no door special on any line is not known (the opening is
then worked out as it stands, as before). The sun's patch through a door was not seen on the rig (overcast).

## Explosions, rings, shots, and the mods' monsters and guns (fourth build; owner: "explosions, effects ... tackle this however you want")

- **Blasts** (`zscript/rstl/events.zs`): an explosion lights the room for 14 tics, white-hot then orange. Found the way
  GITD Neon finds them: RSQ Grenade's `RSQGN_Boom`, a barrel dying, something hurt by explosion damage (25 or more), an
  explosive missile going off. Blasts within 96 units and 3 tics are one.
- **Rings**: a shell of light runs out from a blast across floor, walls, ceiling and things, 640 units in 22 tics.
  Two at once (columns 4 and 5 of `RSTLDYN`); no more than one every 6 tics. tools/field/proof/blast_ring.png.
- **Shots**: 3 tics of warm light at the muzzle, each hand (`AttackPos` / `OffhandPos`; the eye when the hand's place is
  not known). A shot is the gun's flash going up or its ammo going down, as Neon reads it.
- **The mods' things read the field** (`tools/field/build_things.py`, `filter/doom/GLDEFS.rstlmods`): 21,156 sprites
  of Brutal Doom, XMVE, Legion of Bones and LegenDoom (monsters, gore, items, decorations, projectiles; NOT weapons' 2D
  pictures or HUD art) and 384 model skins (BD22 VR Reloaded's hands and guns). Names another pack gives a shader are
  left alone. Names not loaded are passed over in silence by the engine (checked). The thing shader also refuses a
  pixel whose place does not agree with its depth (a sprite drawn on the HUD).
- **A model's skin is tinted as well as lit** (`field_skin.fp`): BD22 VR Reloaded's hands and guns are drawn at full
  brightness whatever the room is, and light added to full brightness shows nothing. So a skin is 14% darker with no
  light on it, and brighter and coloured in light. Seen on the rig: the rifle lit by a rocket passing it.
- Menu: Explosion Light, Explosion Rings; Gun Flash Light now means every shot.

Checked on the rig with the owner's load: nothing tracked and no flashing at rest. NOT seen: a shot's flash (the rig's
trigger did not fire the gun), a barrel, RSQ Grenade, and any of this on a flat screen's 2D weapon pictures.

Not done: the tier packs' monsters (their own shader: the lookup goes into Monsters/tools/tierlooks/shaders_src and the
twelve packs are rebuilt); FX Lab's own gun skins (their own shaders); the ring and the moving lights are written once
a tic, so at 90 frames a second a ring moves in steps of 29 units.

## Soft room light, lit pixels that glow, the wall band switch, screens and liquids (fifth build; owner 13:30: "the ceiling is still off. could we somehow fade the edges there? and those red ceiling lights on the lowered part of the ceiling, below the displays, should they be 'casting' a column of light down? ... the lit pixels from the textures, could they softly glow? they harshly stand out ... if i do not have a way to go 'no wall glow, yes neon, yes darkdoom' i could see this more")

His screenshots were E1M1's computer room (the same sectors in Maps of Chaos): two display cubes hang from the ceiling,
each with a small sector under it at light 255 in a room at 128, and an 8-unit rim of light 255 on the high ceiling
round each cube. Doom draws those as bright polygons with knife edges, white whatever colour the lamps are.

- **Soft room light** (`zscript/rstl/rooms.zs`, `RF_Room` in field.glsl, canvas `RSTLRML`). A sector clearly brighter
  than a neighbour (a quarter or more, in light level) is a bright room; touching sectors of the same light are one
  group. What the group has over the light round it is given a slope across its edge: 85% at the edge, all of it 20
  units inside, nothing at Room Light Reach (96 units) outside, a line traced from the edge to every spot outside so it
  does not soak through walls. Floors, walls, ceilings and things all read it. The map's sectors are not touched.
- **Red lamps, red light.** A group with a lamp flat from the table (`TLITE6_5` under the cubes) takes the lamp's
  colour, inside the sector and in its skirt, at the same brightness (Lamp Colour In Room Light, 0.6). Above the lamps'
  own height (the ceiling round a hanging fixture) the soft edge stays but in plain light.
- **It is worked out in brightness, not light level.** First try faded the level: with DarkDoom on, 255 and 128 become
  159 and 32, Doom's light equation turns three quarters of 159 into nearly black, and the pools shrank. The shader now
  takes the bright room's brightness from the engine's own equation (`R_DoomLightingEquation`, callable from a material
  shader) and adds the share of it over the surface's own. So both sides of an edge meet, near or far.
- **A strobing fixture's skirt strobes with it.** The canvas holds the share only; how bright each group is now against
  when it was worked out is one texel a group in `RSTLHDR` (row 2, with its colour), written when it changes. Every
  sector's light is watched for a second before the rooms are found and counts at its brightest. If a quarter of the
  map's sectors move by more than 8 (DarkDoom's settings, night indoors) the rooms are found again.
- **Lit pixels glow** (`RF_Halo`): on a texture with a brightmap, the lit pixels within 6 texels of a pixel are added
  up (12 reads of the brightmap and the texture) and their light falls on it. Lit Pixel Glow, 0 to 2.
- **The wall band switch** (`RF_Band`): Glow In The Dark's wide colour band is the engine's sector glow, added to the
  room's light before the brightmap slot. The shader does the same sum and takes that much back out (Glow In The Dark
  Wall Bands, 1 all of it to 0 none). Neon's lines and DarkDoom's darkness stay. There was no such switch: Glow In The
  Dark's Floors And Ceilings off takes the neon lines with the band.
- **Neon runs first now.** Its emissive write keeps Bright at or above nothing (`NE_Emit`: max), so anything the field
  took away before it was put straight back wherever a wall has a band. `build_field.py` renames Neon's function to
  `NE_Setup` and appends a `SetupMaterial` that calls it and then the field.
- **Screens and liquids read the field**: all eight of Neon's shaders are merged, not two. E1M1's computer walls
  (`COMPTALL`, `COMPSPAN`, `COMPUTE2`...) are screens: until now they took no lamp light at all.
- A ZScript trap that cost an hour: names are not case sensitive, so a local `g` in a function that also uses the
  constant `G` (texels a side) silently IS the constant's replacement. No local in `RoomStep` may be called g.
- `tools/field/build_all.sh` is the whole build in one line (both packs, the mods' sprite list).

Menu (Texture Lights' page): Soft Room Light, Room Light Reach, Lamp Colour In Room Light, Lit Pixel Glow, Glow In The
Dark Wall Bands. Cvars: `rstl_room` (the work itself, on), `rstl_roomsoft`, `rstl_roomlight`, `rstl_roomtint`,
`rstl_pixglow`, `rstl_gdband`.

Checked on the rig (doom.wad E1M1, both packs): the pools under the cubes off and on, the ceiling round the cubes,
the band on and off in one run, the glow off and on in one run (tools/field/proof/room_light.png, room_light_ceiling.png, wall_band.png, lit_pixel_glow.png).
Both load orders, Texture Lights alone, a stock Glow In The Dark loaded last (sheets and the console line), the lite
shader, `rstl_field` off and on in mid game (the rooms are found again), and the owner's load on Maps of Chaos E1M1
(51 bright groups, no script errors, 0.64 ms a tic on the rig).

Not done, known wrong:
- **A door.** The skirt is traced once with the doors as they stand. A bright room behind a shut door throws nothing
  into the corridor when the door opens. (The sky's layer shows how: the door's number in the texel, its openness in
  the header.)
- **A room that changes on its own** (a light switch, lights going out): its own brightness follows (the header), but
  a room that BECOMES bright gets no skirt until the rooms are found again.
- One group a texel: where two skirts cross, the stronger wins; they do not add.
- Things are only ever given light, never have it taken: a monster in a red pool stays in plain light.
- The glow's reach is in texels of the texture, so on a high-resolution texture pack it is smaller.
- Cost: 4 more reads a pixel for the room canvas and 2 header reads where a bright room is near; 24 more on a
  brightmapped texture while Lit Pixel Glow is above 0. Not measured on a Quest.
- More than 255 groups in a map share numbers (colour and strobe of the wrong group on some).

## The glow runs across the floor and the ceiling; PCVR only (sixth build; owner 14:15: "fuck quest. pcvr all the way ... the right side wall is glowing in the first frame, but the floor it is connected to has no neon and no glow? does our floor and ceiling glow have these weird kind of limits?")

- **OWNER'S DECISION: PCVR ONLY.** Quest cost is no longer a reason to hold anything back. Work budgets are raised
  (`GL_WORK` 8000, `RM_WORK` 2500, the painter's fills x 6).
- **Yes, it had that limit, and it was the engine's.** Glow In The Dark's colour is the engine's sector glow, which
  exists on walls only. `zscript/rstl/glow.zs` + `RF_Glow` carry the same band across the floor and the ceiling: as
  strong as the wall's at the seam, gone one glow height out from the wall (tools/field/proof/floor_ceiling_glow.png).
  Three more canvases: `RSTLGLF` / `RSTLGLC` (per texel, the floor's / ceiling's height and the distance to the nearest
  wall rising from it / coming down from it; negative inside a wall) and `RSTLGLS` (the sector).
- **The palette.** Each sector's glow colours and heights are three texels in `RSTLHDR` (rows 4 to 249), read straight
  from the sector every tic for the sectors near the eye (`Sector.GetGlowColor`). A pulse, a re-roll, a flash, DOWN red:
  one or two fills, nothing repainted. A map's own glowing sectors work too; Glow In The Dark's code is not touched.
- **No seam between rooms on one level**: the colours of the texels on the pixel's own level are blended. A texel on
  a higher floor counts as a wall right there; one on a lower floor is ignored. A cell is worked out again when one of
  its floors or ceilings moves (a door, a lift).
- **A neon line on screens and on liquids used as walls** (`RF_Line`): only `wall.fp` drew Neon's line, so E1M1's
  computer walls had the band and no line. Every other Neon shader now gets the line from the field's part.
- **A MATERIAL MAY BE GIVEN 8 TEXTURES OF ITS OWN** (`texture5` to `texture12`; the ninth fails to compile:
  "texture13 undeclared"). The field has exactly 8 now: FLD, FLZ, SKY, HDR, RML, GLF, GLC, GLS. To get there the
  moving lights and the marker moved from their own canvas (`RSTLDYN`, gone) into `RSTLHDR` rows 250 to 253, and the
  palette went into `RSTLHDR` too. **The next canvas has to share one of these** (FLZ's blue and RML's blue are
  nearly free; SKY and GLS could be one).
- Two names that were taken: `rstl_glow` (Light On Walls) and `GlowTick` (events.zs). Mine are `rstl_gdfloor` and
  `PlaneGlowTick`.
- Menu: Floor And Ceiling Glow (0 to 2). Cvars: `rstl_gdfloor` (the work), `rstl_gdplanes` (how much is shown).

Checked on the rig (doom.wad E1M1): off and on in one run, both load orders, Texture Lights alone, a stock Glow In
The Dark loaded last, the lite shader compiles. NOT run with the owner's full load this time.

Known wrong: next to a wall thinner than a texel the distance is a few units long (the band a little weak at its
foot); slopes get none; a floor that is moving has none until it stops; no neon line on the floor's own side of the
seam (the field's 16-unit texels cannot place a 1.4-unit line; the wall's line is there).

## Pools: liquids and lit floors throw their colour (seventh build; owner 14:46: "continue, get weird")

- A sector whose floor is a lit flat of the table (nukage, lava, blood, water, a lit floor panel) is a POOL
  (`rooms.zs`, a group with light 0 as its mark). It uses the bright rooms' machinery (edges, a traced skirt, the same
  canvas `RSTLRML`, a number in `RSTLHDR`), but throws its own colour at its own strength, whatever the room's light
  is: on the floor round it, up the walls beside it (fading over 150 units of height) and on things standing there.
- Its colour is the sector's floor glow when Glow In The Dark has given the liquid one (so it pulses with it), else the
  table's. Written by the painter when it changes.
- **The light swims out of the pool** (`RF_Room`'s pool branch). First try was two sine waves across the world; owner
  15:57: "a zebra stripe texture moving horizontally ... it doesn't really look like it comes from the pool. now, maybe
  a spiral shape that originates from every here and there in a given body of liquid?" Now: SPRINGS. The world is cut
  into 144-unit squares with one spot each at a hashed place; a spot whose texel says "inside this pool" is a spring,
  and a two-armed spiral of light turns out of it across the liquid, the floor and up the walls (3D distance from the
  spring). Each spring's say fades to nothing where its square leaves the four nearest (no seams). A pool with no
  spring gets rings running out from its edge. The liquid's own face shows the same spirals: it is drawn at full
  brightness, so the world shaders scale its texture instead (`RF_pool`).
- **OWNER'S RULE, 15:57: AMERICAN SPELLING in the options menu and the tooltips** ("you know we aren't british, right,
  so keep those Us out"): color, around, gray, center. Code comments are not his concern; anything a player reads is.
- The owner saw the pool's light on walls but not on flats on his PC (seventh build). On the rig (vanilla E1M1, both
  packs) the walkway beside the nukage is lit. NOT EXPLAINED. Ask for the map and a screenshot if it is still so.
- In field mode the old point glow round a lit floor (`FloorTerms`) is off: the pool does it in the floor's own shape.
- Menu: Liquid Light (0 to 2). Cvars: `rstl_liquid` (the work), `rstl_liqlight`.
- Checked on the rig: E1M1's nukage room off and on (tools/field/proof/liquid_light.png); Texture Lights alone.
- Not done: a pool does not light the ceiling above it differently from a wall (same height fade); the liquid's own
  face gets a little of its own light too.

## Liquids, third look; the level-up wave as a ring (ninth build; owner 16:03: "i'm not entirely pleased with the sprial. keep in mind im not technically competent so we shoudnl;t alkways instant-do what i say, ok? i need you to be creative here ... please finsh up 1 and let's get started on 2")

- **OWNER'S RULE: do not just build what he describes.** He names a feeling, not a design. Say what you think will look
  best and build that; he judges it in the headset.
- **Liquid light is now caustics** (`RF_Caustic`, `RF_Room`'s pool branch): the net of bright wavy lines a rippled
  liquid throws, drawn in each surface's own plane (a floor's; on a wall, along it and up it), fading with distance
  from the pool. Lava (an orange pool) flickers like fire with slow wide veins instead. The liquid's own face carries
  the net too (`RF_pool`). The spirals and their springs are gone.
- **The level-up wave is a ring of light** in every surface's shader: `events.zs Wave`, at Glow In The Dark's own speed
  (30 units a tic), in its color, a band 120 units wide that stays strong for most of its run. The merged Glow In The
  Dark calls Texture Lights' service from `StartWave` (`build_field.py` adds three lines to its `handler.zs`; request
  "wave"), so every wave it starts has one: a level-up, the smoke mayhem, another mod asking its service.
  `netevent RSTLWave` starts one for a test. Three rings at once now (columns 4 to 6); a ring's reach is kept in 16s.
- Checked on the rig: the net on the walkway by E1M1's nukage; a real wave through Glow In The Dark's service
  ("event.wave") lights the room; the ring alone (RSTLWave) crosses floor, wall and ceiling.
- The owner asked why he sees no bubbles: RSQ Environment's Liquid Pops (FancyWorld v3) are its own and need RSQ
  Environment loaded. At 14:45 I told him Environment was only for the sky's light; that was wrong by omission.

## Soft room light follows doors (tenth build; owner 16:11: "please continue on soft room light")

- A door sector is no longer a wall to the bright rooms and pools (`rooms.zs RoomWall`). The line from an edge to a
  spot outside is walked with the windows' door-aware walk (`windows.zs Reaches`); a texel whose light passed a door
  keeps the door's number in `RSTLRML`'s blue, and `RF_Room` lets through as much as the door stands open (`RSTLHDR`
  row 1, the numbers the sky's light already used). Nothing is repainted when a door moves.
- `RSTLRML`'s layout changed to make room: red = the share in 4s with "inside" as its lowest bit, green = the group,
  blue = the door. `RF_RoomTap` unpacks it.
- Checked on the rig's door map (rig03, no Environment so the bright outdoors is a bright room): the floor inside the
  door goes 12 -> 37 as the door rises and back as it shuts, step by step with it.
- Not done: a lift or a moving floor between a bright room and a spot; doors are found once a map.
- **OWNER'S QUESTION 16:11: can the neon be vertical (a wireframe world)?** Answered yes, not built. How: a corner is
  a vertex where walls change direction. `glow.zs` already walks every line near a cell: have it mark the texel a
  corner falls in, with the corner's place inside the texel in `RSTLGLS`'s blue (free today; 15 x 15 places, about a
  unit each). A wall pixel asks the four texels around it, measures its true distance to each corner in 2D, and draws
  Neon's line where that is under 1.4 units, in the room's glow (floor color at the foot blending to the ceiling's).
  No new texture needed.

## The mods' own textures, vertical neon, lifts, Babel and the tiers (eleventh build; owner 16:26 work order: "let's go on vertical neon, a lift or moving floor between a bright room and the spot it lights. i want us to get on babelmonsters ... get an agent looking at RSQ FnF ... and another agent on ... darkness ... (yes i said agents)")

- **WHY HE SAW NO LIQUID LIGHT ON FLATS (found).** With only the two packs the walkway by E1M1's nukage was lit; with
  his whole list it was not. The probe said the floor under him was `METAL52`, a Brutal Doom texture, not the map's
  `FLOOR5_2`. The field lives in a texture's material shader, and only textures with a GLDEFS line have one: the
  IWADs' (Neon's lists). **Every texture a mod brings was outside the field: no lamp light, no room light, no glow.**
  `tools/field/build_world.py` now gives every wall texture and flat the owner's mods and maps bring (531 for his
  list; skies, weather and effects left out) Neon's wall or floor shader with the field: `GLDEFS.rstlmodworld`.
  Checked with his whole list on Maps of Chaos E1M1: the walkway is lit (before: black).
  A line for a texture that is not loaded prints "Material definition refers nonexistent texture" once in the console
  and does nothing else: a player without those mods sees 531 such lines at startup.
- **Vertical neon** (`glow.zs GlowCorners`, `RF_Corner`, `RF_Upright`): a neon line up every corner (a vertex where the
  walls turn by more than about 20 degrees, or where a wall ends), in the room's glow, floor color at the foot to
  ceiling color at the top. The corner's place inside its texel is in `RSTLGLS`'s blue (14ths of a texel), so the line
  is placed to about a unit. Menu: Neon Corners (`rstl_gdcorner`). Rig: E1M1's computer room and start room.
- **Lifts and moving floors**: a room-light cell is worked out again when the heights of its sectors change
  (`rooms.zs RoomSum`, checked every 35 tics; doors left out). NOT seen on the rig (no lift in the test views).
- **Babel monsters**: the Babel monsters themselves (plain sprites in `RSQ_BabelTiers_Common`) are in the thing list
  now. **The tier packs' monsters (Babel's and BDXM's, 76,356 frames, 12 tier shaders)** get the field from ONE new
  small pack, `RSQ_TierLights_FIELD_EXPERIMENTAL.pk3` (`tools/field/build_tiers.py`): each tier's own shader with the
  field added, and every tier pack's material line again pointing at it. Load it with the tier packs. It is separate
  because of the console line above (76,000 of them without the tier packs). Rig: the tier shader with the field
  compiles and draws (forced onto a wall, `probes/lt`); NO tier monster was seen lit.
- **Hooks for two more pieces** (built by two agents in sandboxes, merged here): `tools/field/torch.glsl` +
  `zscript/rstl/torch.zs` (the flashlight and flares; `RSTLHDR` row 254) and `tools/field/dark.glsl` +
  `zscript/rstl/dark.zs` (darkness; row 255).

## The flashlight, flares and darkness (eleventh build, built by two agents in sandboxes and merged; the owner asked for agents)

- **Flashlight and flares in the field** (`tools/field/torch.glsl`, `zscript/rstl/torch.zs`; the full contract is the
  header comment of torch.zs). RSQ FnF tells Texture Lights where its beam and flares are through `RSTL_Service`
  ("torch.ready", "torch.beam", "torch.beam.off", "torch.flare", "torch.flare.off"); when the field takes them FnF makes
  no dynamic light, when it does not (not loaded, `rstl_field 0`, `rstl_torch 0`) FnF works as before. The beam is a
  cone worked out per pixel (soft edge, hot middle, a bounce light where it lands); flares are point lights with a
  hot core and a waver. 2 beams and 8 flares, `RSTLHDR` row 254, placed again every frame (`RenderOverlay`).
  FnF's changed source is `FlashFlare/` (new `zscript/rsqff/field.zs`); its pack is `RSQ_FnF_FIELD_EXPERIMENTAL.pk3`
  (`bldfnf.sh`). Test without FnF: `rstl_torchtest 1` (beam), 2 (flare), 3 both.
  KNOWN WRONG: nothing shadows a beam or a flare, so a flare near a wall lights the room behind it.
- **Darkness** (`tools/field/dark.glsl`, `zscript/rstl/dark.zs`; header comment of dark.zs has the whole story).
  `RF_Dark` works out the room's own light as the engine is about to and takes that much back, so at Darkness 1 a
  spot nothing lights is true black while the field's light, the glow bands, neon and lit pixels stay. Lamp spots
  keep their pools; other bright rooms go dark with their soft edge. Distance fade, corner shading, monsters, and
  the open sky each have a slider. `RSTLHDR` row 255.
  IT MARKS THE MAP: so a shader can tell a monster in a bright room from a thing drawn at full brightness, a
  thinker (`RSTL_DarkMarker`) nudges every sector's sprite color by 1/255 (and sky sectors' floor and wall color)
  while the field is on. `rstl_darkmark 0` takes the marks off. Not seen with Neon's Monsters Take The Glow on tier
  monsters.
  Recommended for pure black: Darkness 1, Darkness On Monsters 1, DarkDoom left on (it is all that dims what has
  no field shader). Ships at 0.
- Checked here after the merge: all four packs load together, no script or shader errors; Darkness 1 then the test
  beam in E1M1's computer room. Each agent's own tests are in its report (proof images: tools/field/proof/agents).
- **ASKED 17:17 and 17:19, NOT BUILT:** (1) a flashlight mount choice as DarkDoom had: held in the hand (FnF does this
  today) or fixed just off the top left of the helmet; (2) a light bulb icon and a drain meter in the style of the
  other HUD meters, to the right of the boss meter (Miniboss `zscript/rsqmb/hud.zs` draws that one); (3) a hotkey for
  the mounted light: he suggests a double press of the off hand's grip; (4) "at the end of this, we will need to
  re-design all our GITD profiles".

## Neon ledges; the flashlight on the helmet, its switch and its meter; the flare gun (twelfth and thirteenth builds; owner 17:39 work order: "there are still one or two places we need the neon. windosils, tops of steps, see how the red light textures below the displays should have neon around it?", "no agents this time")

**Neon Ledges** (`rstl_gdledge`, menu row "Neon Ledges", header texel x4 blue). `RF_Ledge` in `tools/field/field.glsl`
(world-only block), called from the world wrapper after `RF_Upright`. On a wall pixel it reads the floor and ceiling
height canvases (`RSTLGLF`, `RSTLGLC`) a few units behind the wall: where a lower part's floor ends at this height
(a step's top, a sill, a desk) or an upper part's ceiling ends here (the underside of a hanging block, a lowered light
panel), it draws a neon line along that edge in that sector's glow color. Skipped within 3 units of the wall's own
foot and top, where the wall band already draws. Follows the Neon Walls switch.
Checked on the rig (E1M1 computer room): lines round the undersides of the display blocks and the red light panels
under them, and along the desk tops; no script or shader errors. NOT checked: stairs with many narrow steps (lines
may crowd), the owner's load.

**Flashlight Mount: Helmet** (RSQ FnF, `rsqff_fl_mount` 0 Hand / 1 Helmet; owner 17:17: "can you and i find a way to
get it just off the top left of the helmet as a selectable option?"; 17:39: "if we already draw the model on the tac
rig, why not draw it on the helmet? it'll look good in a mirror"). `zscript/rsqff/torch.zs`: `Helmet()`,
`HelmetAt()` (4 cm behind the eyes, 11 cm up, 9 cm left: out of the player's own sight), `KeepHelmet`, `HelmetPress`,
a helmet branch in `Beam` (out of the lens along the view), a guard in the hand's input function.
`zscript/rsqff/stowed.zs` places the clip's own model (`RSQFF_TorchStowed`) there every tic, turning with the head.
**The switch**: two presses of the off hand's grip within 12 tics, counted as the presses arrive (NetworkProcess), with
NO guard against an accident (owner 17:39: "it's hardly the same thing as an accidential grenade").
`netevent rsqff_fl_toggle` does the same for a key. Switching the mount back to Hand puts the light away.
Checked on the rig: the double press switches it on (with the field and with FnF alone), the beam lands where the
view points, the model shows over the helmet's left in a chase view, Hand <-> Helmet mid-game without errors.
NOT checked: a headset (where the model sits against the real head, whether it shows in the eye's corner), a mirror,
netplay, saves. KNOWN: the grip's other uses (taking a flare at the pocket, the Tactical Rig's grabs) still fire on
the same presses.

**The flashlight's meter** (RSQ FnF `zscript/rsqff/meter.zs`, handler `RSQFF_Meter`; art `graphics/RSQFFLB0.png` dim
bulb, `RSQFFLB1.png` lit bulb, `RSQFFHE` / `RSQFFHW` the series' bar; owner 17:19: "a lightbulb icon and a drain meter
for it in the same style as our other meters ... to the right of the boss meter"). FIRST CUT WAS IN RSQ MINIBOSS (to
borrow its bar code); owner 17:58: "why the hell is flashlight shit in miniboss does that seem right to you?" No: it is
in FnF now, with its own copy of the bar drawing, the way RSQ SlowMo owns its rows; RSQ MINIBOSS IS UNCHANGED and no
Miniboss pack is delivered (throw away RSQ_Miniboss_FIELD_EXPERIMENTAL.pk3). It asks the Boss meter's place by name
(`RSQMB_Service` "meter.x" / ".w" / ".h") and RSQ Score's bar for the row's height.
PLACE: straight after the Boss meter's bar. Owner 17:58: "i thought big boss bar and miniboss bar share the same
realestate?" They do (Miniboss hud.zs, "ONE BAR", 2026-11-25: the Big Boss bar is drawn in the Boss meter's own rect);
the first cut put the flashlight after a second bar's width that is no longer drawn. FOUND, NOT CHANGED: Miniboss
`MeterRect` still asks for room for two rows when Big Boss is on (`rows = ExShown() ? 2.0 * per + PGAP : per`), a
leftover from the pair: on a screen short of room the bar is drawn smaller than it has to be. One line to fix, in
Miniboss, when the owner says so (RSQ SlowMo's `Slot` mirrors the same numbers: check it with it).
Flashlight Meter (rsqff_fl_meter): Off / Helmet Only / Always. No battery in use: no meter. Without RSQ Miniboss the
row takes the Boss meter's place; while the Boss meter hides (a Bossfight) it stays where it was.
Checked on the rig with the owner's RSQ_Miniboss.pk3 and RSQ_Score.pk3: after the bar, no gap; off / on; full / 13%.
NOT checked: a headset, the fit with the side gauges, a Bossfight running.

**The flare gun** (RSQ FnF `zscript/rsqff/gun.zs`; owner 17:58: "get flaregun mesh from RSQ Blood repo and write us up a
flaregun, give it the range of our quick-grenade but make sure it comes out of the flaregun, not our face like the
quick-grenade. have it use our flares for ammo, and live in the flare's tacrig spot"). Flare Pocket (rsqff_gun, default
Flare Gun / Hand Flares). The pocket's take gives `RSQFF_Gun` (an off-hand weapon) instead of a loose flare (handler
phase `PH_GUN` 3); the off hand's trigger sends `rsqff_gunfire`: one `RSQFF_Ammo`, one lit `RSQFF_Flare` from the
muzzle (`GunPoint`: the hand's own fields through `RSQFF_Geo.HandPoint`, corrected for the gun's MODELDEF Offset) along
the barrel at the Quick Grenade's numbers (45 units a tic + half the pawn's speed, gravity 0.7), 18 tics between shots.
THE RIG IS UNCHANGED: `RSQFF_Service` "flare.phase" answers 1 while the gun is out, so the rig's holster sends
`rsqff_back`; its `rsqff_take` gives the gun; the `RSQFF_Stowed` it draws at the holster shows the gun (barrel down)
while Flare Pocket says Flare Gun, and nothing while the gun is out (items.zs Tick).
Mesh: RSQ Blood Reloaded pk3 0.2 `models/rsqbl/flaregun` body.obj + barrels.obj + two textures (iAmErmac's ZBloody Hell
VR pack; that repo's CREDITS says no licence text came with Ermac's pack), copied to `models/rsqff/flaregun`.
Checked on the rig (FnF alone): take, two shots (7 -> 5 flares), back; the gun drawn in the hand; the stowed gun
shown, hidden while out, shown again; the muzzle point 19 cm ahead of and 8 cm above the hand point along the hand's
line. NOT checked: a headset (how it sits in the hand, where the barrel points against the controller), the Tactical
Rig's holster, where a shot lands against a quick grenade thrown from the same spot, netplay, saves, a level change
with the gun out. KNOWN: no hand drawn on the gun; no reload motion; the fire sound is the flare's strike; the rig's
texts still say "flare"; Gun Cards / the weapon wheel do not know the gun.

**Owner, noted for later (17:17, 17:40)**: "at the end of this, we will need to re-design all our GITD profiles";
"your shader will need to learn some texture packs from me, mark that for the GITD profile pass, we will do the tex
pack first". ORDER: 1. his texture packs (each texture needs a material line: `build_world.py` does this for the mods'
textures today, and the Neon shaders need to know which are lights, screens, liquids), 2. the GITD profile redesign.

## Shadows (fourteenth build, STARTED; owner 17:58: "do not wait on my reply before beginning Shadow work")

`rstl_shadow` (menu row "Shadows", 0 to 1, header texel x5 red). `RF_Shadow(n, lightPlace)` in `tools/field/field.glsl`
(world-only block; the things' shaders get a stub that answers "lit"): the line from a pixel to a light is walked
across the two height pictures (`RSTLGLF`, `RSTLGLC`) and cut inside a wall, under a floor or over a ceiling. Used by
the flashlight beams and the flares (`torch.glsl`) and the four moving lights (`RF_Moving`). Its own comment says how:
long safe steps from the pictures' wall distances (40 at most), a dithered start, the pixel's and the light's own
texel never walls, a face turned away from the light unlit.
THIN WALLS: `glow.zs` marks every texel that a solid line passes through when there is open room again 20 units behind
it (`glThin`, RSTLGLF blue + 128; `RF_Glow` takes the mark off before it reads the distance).
Test room: `TestRig/maps/make_rig04.py` (rig04.wad: a pillar, a 48-high box, a block hanging to 96, an 8-unit wall);
probes in `TestRig/probes_field` (fl: a test flare at a place; bt: drain the battery; gs: stand the stowed model).
Checked on the rig in rig04: a flare beside the pillar: the hanging block's far faces and the ceiling and wall
behind it go dark, the pillar and the box throw shadows; a flare 36 units behind the 8-unit wall: nothing comes
through (before the thin-wall mark: all of it did).
E1M1's computer room with a test flare on the floor: the big pillar throws a wide shadow across the floor, the
hanging display block shades the ceiling behind it, lit walls show no banding (tools/field/proof/shadows_e1m1.png).
NOT checked: any other real map, a headset, the cost on the owner's PC, doors opening and closing, the flashlight
beam on its own (from the eyes its shadows hide behind what throws them), monsters (they throw no shadow and take
light through walls). KNOWN: a shadow's edge is as coarse as the pictures (16 units) with a dither grain; the
flashlight's bounce and the blast rings are not shadowed; nothing past 1500 units from the eye is shadowed.

## Neon that lines up, neon's own sliders, Blackout; the flare gun reloads and is recolored (fifteenth build; owner 18:39)

**Upright neon only where there is an edge** (owner: "see where the vertical and horizontal do not line up? i see this
a lot"). At a window's or a doorway's side the wall under the sill and over the lintel runs on flat, and the upright
line ran down it to the floor. `glow.zs GlowCorners` now walks each corner's lines by height: a corner where, at some
height, exactly two walls meet in one straight line is an OPENING'S EDGE (`glCornPart`, RSTLGLC blue + 128; `RF_Glow`
and `RF_Shadow` take the mark off). `RF_Upright` draws such a corner only where `RF_EdgeHere` finds no floor above
the pixel and no ceiling below it close behind the wall. **A ledge's line ends at its corner** (`RF_Ledge`: cut on the
far side of the nearest corner from the ledge's own texel; it ran up to a texel past the sill's end).
Checked on the rig: E1M1's start room windows: no upright lines under the sills, sill lines meet the jambs.
NOT checked: the owner's screenshot's own map and spot, doors, stairs.

**Neon's own sliders** (`RF_Neon`, RSTLHDR x5 green / blue, x6 red; every neon line goes through it: Neon's own line
in `NE_Band` is patched by `build_field.py`, with `RF_Begin` now run inside `NE_Setup`):
Neon Brightness (`rstl_neon`, 0 to 2), Neon Pulse (`rstl_neonpulse`, default 0.4: packets of white light along the
lines), Neon Static (`rstl_neonstatic`: television snow). Glow In The Dark's Glow Height slider now goes to 512
(MENUDEF patched in the built pack; it never touched the neon line, which is why "low glow, full neon" already worked
at Glow Height 8).
**Blackout** (`rstl_blackout`, `RF_Blackout`, x6 green; wall.fp and floor.fp only): walls, floors and ceilings toward
black, their brightest pixels kept; liquids, screens, the sky and everything that is not the world untouched.
Checked on the rig: Blackout 1 + Neon Brightness 1.5 in the start room (tools/field/proof/blackout.png).
NOT checked: the pulse and the static in motion (stills only), a headset.
ASKED, NOT BUILT: the neon in the monster tier's color, breathing ("could we have it reflect the monster tier"): needs
the strongest living monster's tier per room from RSQ Monsters, written into the palette rows; then pulse + tier both.

**The height pictures run whenever shadows, upright neon or ledges are on** (they ran only with `rstl_gdfloor`).

**The flare gun** (RSQ FnF): ONE FLARE IN THE BARREL: after a shot, a flick down of the gun hand (the flare's strike,
Flick Speed) or the engine's reload buttons (BT_RELOAD, BT_OFFHANDRELOAD) load the next (`rsqff_gunload`, `GunLoad`);
an unloaded pull is a dry click and "Flick down to reload". Recolored for Doom: the red wood to UAC olive drab, the
brass to gunmetal, the barrel a cooler steel (`models/rsqff/flaregun/flaregun.png`; the atlas's unused hand blacked).
Checked on the rig: fire, dry click, load by event, fire; the recolored gun in the hand. NOT checked: the flick and
the button themselves (no hands on the rig), a headset.

## Wireframe World, the grid, kill pings; neon has one home; the new looks are ON (sixteenth build; owner 19:02)

Owner 19:02: "pure blac, just liquid and wireframe seems badass ... just pick a home for neon ok? change our defaults
to have the new features on, why the fuck do you send me experimental with optins i have to go fuckin find ... this is
meant to be an fast paced, neon violent bloodsoaked kinda romp. do flares still illuminate anything in blackout?"

- **Wireframe World** (`rstl_blackout`, `RF_Blackout(m, n)`; the fifteenth build's "Blackout", renamed: the series'
  Global Style list already has a look called Blackout). NEW: LIGHT SHOWS THE REAL WORLD: the flashlight, flares, shot
  flashes, rockets, blasts and rings bring the texture back where they land (and only where: shadows cut it).
  `RF_dyn` is worked out once in `RF_Blackout` and used again by `RF_All`.
- **Wireframe Grid** (`rstl_grid`, x6 blue): lines every 64 units on the black surfaces in the room's glow color (a
  floor's and a ceiling's from the glow palette, a wall's from the engine's glow colors; no glow there: cold cyan).
  From the owner's old engine: DXR `wadsrc/static/shaders/glsl/main.fp`, mapped in DXR
  `Documentation/GITD_MAIN_FP_SHADER_FEATURE_MAP.md` (the "Tron" regime's world-space grid and its "sonar ping").
- **Kill Ping** (`rstl_killping`, `events.zs WorldThingDied`): every monster that dies sends a blood-red ring, 30
  units a tic for 600 units; in Wireframe World it shows the walls as it passes.
- **Neon's one home**: Glow In The Dark > Neon. `tools/field/neon_menu.txt` holds the rows; `build_field.py` puts them
  under Neon Walls in the built pack's MENUDEF and their tooltips in its language.rstips. Texture Lights' own page
  no longer has Neon Corners, Neon Ledges, Neon Brightness, Neon Pulse, Neon Static or Blackout. The settings are
  still Texture Lights' (`rstl_*`): without Texture Lights loaded those rows do nothing.
- **Defaults ON**: Wireframe World 1, Grid 0.5, Kill Ping on, Neon Brightness 1.3, Pulse 0.5, Static 0.2, Shadows 1.
  A config that already holds the old numbers gets them written ONCE (`rstl_cfgver` 16, `core.zs WorldLoaded`; a
  console line says so). RSQ FnF settings version 8: Flashlight Mount Helmet and the flare gun, once.
- Checked on the rig (E1M1 computer room, tools/field/proof/wireframe_world.png): the black room with its lines and
  grid; a flare shows the floor and the hanging display round it and the pillar's shadow stays black; a kill.
  NOT checked: any of it moving (the pulse, the static, the ring), a headset, the owner's load, readability of doors,
  switches and keys in the black (they are black too, until light lands on them).
- ASKED FOR LATER (owner: "as a profile for later ... we can talk about it later"): a look that keeps only what More
  Lights marks (in Glow In The Dark it is glow entries, not brightmaps: the shader cannot tell those textures apart
  today; it needs a per-texture mark in the material lines), and "pure black, just liquid and wireframe".
- IDEAS FROM THE OLD SHADER NOT TAKEN YET: the neon number panel (digits from an SDF font atlas, `textures/neonfont.png`,
  and tube strokes: `gitd_segDist`), the neon tube's buzz and brownout (`gitd_neonFlicker`), the hex-tile flip wave
  and the other 12 floor patterns, "Digital Noir" (color floods back when you are hurt), the kill streak feeding the
  grid's color.

## Frames, door numbers, tier colors, the streak, three looks (seventeenth build; owner 19:19: "this is your next work order")

All in `zscript/rstl/frames.zs` (its header says how each works) and `tools/field/field.glsl`; rows on Glow In The Dark's
Neon page (`tools/field/neon_menu.txt`); all ON by default.
1. **Neon Frames** (`rstl_frames`): locked doors framed in their key's color, switches (a use line with an SW1 / SW2
   texture) in pale cyan, breathing. Bars are actors (`RSTL_Bar`, wall sprites in one flat color, sprites/rstl/RSTB*).
2. **Monster Tier Colors** (`rstl_tiercol`; `TierTick`, `RF_TierAt`): a sector's tier (RSQ Monsters'
   `RSQMN_RosterService` "tier") is the blue of its palette heights row (100 + tier); neon lines and the grid take the
   tier's color and breathe. `rstl_tiertest N` forces a tier for a look without RSQ Monsters.
3. **Door Numbers** (`rstl_doornums`; the owner is not sure he wants them): red seven-segment digits over a door:
   living monsters within 640 units behind it, counted once a second.
4. **Kill streak and hurt** (RSTLHDR x7 green / blue): the grid hotter and brighter with the streak; a hit floods the
   color back, reddened, for a second.
5. **Wireframe Shows** (`rstl_wfmode`, x7 red): Lamps And Light (default) / Pure Black / Glowing Only. THE GLOWING
   TEXTURES are Texture Lights' own lamp table (RSTLDEFS.txt: 48 wall textures and 13 flats in Doom) plus Glow In The
   Dark's glow list (which holds only the liquids; More Lights' lamps were not in it): `build_field.py` points their
   material lines at `wallk.fp` / `floork.fp` (the same programs with `RF_KEEPER`), which Wireframe World leaves alone
   except in Pure Black. Mod textures (GLDEFS.rstlmodworld) have no keepers yet.
Checked on the rig: E1M2's red door: the red frame and a red 3 over it; `rstl_tiertest 4`: the room's lines and grid
purple; all four packs load without script or shader errors. NOT checked: switch frames (none in view), the streak
and the hurt flood, Pure Black and Glowing Only, real tiers from RSQ Monsters, a headset, saves, netplay (the bars
are spawned on every machine from the map; the tier and streak numbers are this machine's).
OWNER 19:19: "after this, let's not focus too much on this look because we are getting distracted from development of
the shader itself". ASKED, NOT LOOKED AT: what the neon lines share with RSQ LaserSight's laser.

## Lamps that are things, the texture packs, door numbers off, the Living Sky (eighteenth build; owner 20:05)

Owner 20:05: "no door numbers, at least not in that font ... let's table door numbers, turn them off, and get back on
developing our dynamic-light free lighting system with miracle tricks. BD22 decorations need to 'illuminate' ... here
are the texture packs i mentioned earlier. could MoreLights play well with these? ... We want to move to the
environmental mod. you had mentioned a few ideas regarding the skybox so start with that."

- **Door Numbers OFF** (`rstl_doornums` false, and written off once: `rstl_cfgver` 17). The font was mine, not one of the
  series'. TABLED, the owner's idea for later: "Kill X in Y" on a door ("Kill 10 in :08"); a 3D keypad he has, on doors.
- **Lamps That Are Things** (`zscript/rstl/things.zs`, `rstl_thinglamps`): a decoration that is a light joins the lamp
  list as a lamp at its head (F_THING). Found by NAME on the class, the classes it is built on and the class it
  replaces (TechLamp, Candelabra, Candle, Torch, BurningBarrel, Column ...), so Brutal Doom 22 VR Reloaded's voxel
  decorations (TechLamp2VOX : TechLamp21, ColumnVOX : Column1, CandelabraVOX, EvilCandleVOX) count. Checked on the rig:
  a TechLamp and a Candelabra summoned in E1M1 light the floor and the pillar beside them. NOT checked: BD22 itself.
- **Texture packs** (uploaded: D3TX Doc Edition 1.0, OTEX for Classic Doom 1.2, Heretex 1.1, HAMTEX for Vanilla Doom
  Maps, OTEX 1.1, and the IWADs). D3TX, OTEX 1.2 and Heretex each CARRY Marisa Kirisame's Texture Lights
  (`ZSCRIPT.TxLights`, handler `LightTextureHandler`, table `LTEXDEFS`) and brightmaps for their own art.
  `core.zs ReadTable` now reads every LTEXDEFS after our RSTLDEFS (a texture it names loses our lamps: ours were
  measured on the IWAD's pictures); `things.zs PackLightsOff` deactivates the dynamic lights their handler spawns
  (`rstl_packlights`). Checked on the rig with D3TX loaded AFTER Texture Lights and Glow In The Dark: 145 lamps read,
  182 dynamic lights put out, the pack's own lit pixels glow, neon and field work. LOAD ORDER: the texture pack last,
  so its brightmaps win over ours. NOT checked: OTEX 1.2, Heretex (and Heretic / Hexen at all).
  NOT LEARNED YET: HAMTEX (no table, no brightmaps: its lamps must be measured from its pictures, tools/gen_lights.py
  needs to read hires pictures) and OTEX 1.1 (7980 new textures for mappers, no table).
  MORE LIGHTS: its data is for the IWAD's art. On these packs the pack's own brightmaps and table do its job; what
  Glow In The Dark keeps of More Lights (glow entries by flat name: the liquids) still applies, the names are the same.
- **The Living Sky** (RSQ Environment: `Env/shaders/rsenv/sky.fp`, `Env/GLDEFS.rsenvsky`, built into the owner's own
  RSQ_Environment_EXPERIMENTAL.pk3 by `bldenv.sh`; switches `rstl_sky`, `rstl_skystars`, RSTLHDR x8): a material
  shader on Environment's 896 weather sky frames and the IWADs' skies that reads the field's numbers: lightning (x2)
  lights the clouds, the picture leans to the hour's sky color (x0), stars in a dark sky. Checked on the rig: it
  loads, and at night Living Sky off / on changes the sky (dimmer, bluer, stars). NOT seen: the lightning flash.
- NOTE FOR THE OWNER'S ENGINE (REMA), 20:05: "if only we could oscilate them with the music": the neon lines beating
  with the music needs the music's loudness (or a few frequency bands) as a number a shader or ZScript can read. Stock
  QuestZDoom gives neither. One float uniform updated a frame would do it.
- THE OWNER'S CRASH SCREENSHOT (20:07, "this does happen when i press Reset RSQ to Defaults"): the fatal line is
  "GetPacket: NOTINITIALISED", an engine network error, after "Sound device disconnected; restarting"; all 26 menus
  had finished resetting. Not traced to a script. Also on it: "Infinite state loop in weapon state
  'RSQ_Off_Shot_Gun.542'" (BD22 VR's off-hand shotgun): NOT looked into; FnF hands the off hand back with RaiseOff.

### WEATHER: the plan of action (asked for 20:05)
1. LIGHTNING IS LIGHT. A strike has a place: the sky brightens on that side, the flash comes through the windows that
   face it, with shadows, and its room-filling flash is the field's (no dynamic light). Then thunder by distance.
2. WET. Under open sky in rain: floors darken and shine, the strongest lamp over each spot streaks toward the eye (the
   field already knows that lamp and its height), ripples where drops land, puddles in low sectors.
3. THE SUN AND THE HOUR FROM ONE NUMBER. The sun's patches through windows move with the hour, the sky's color, the
   stars and a moon follow; dawn and dusk are long and colored.
4. AIR. Haze by distance in the sky's color (Mars dust, Hell ash, fog), thicker outdoors, in the surface shaders.
5. EACH PLACE ITS OWN STORM on the same numbers: snow settling on upward faces, ash, heat shimmer, the Deimos tear
   as a real light.
6. Then the profiles: each look is a set of these numbers.

## What is in this build

| File | What |
|---|---|
| `zscript/rstl/field.zs` | `FieldAsk` / `FieldMode` (is the field's wall shader the one that won), `GiveField`, the tracked missiles and what counts as glowing (`DynGlows`), `FieldPaint` (ui: the three canvases and the marker). |
| `zscript/rstl/sheets.zs` | Each floor sheet also keeps a second run list (the strongest lamp's height over each texel) and a version. The sheets themselves are untouched. |
| `zscript/rstl/paint.zs`, `show.zs`, `core.zs` | One or two lines each: the field's painter and `GiveField` in place of the sheets' when `FieldMode()`. |
| `tools/field/field.glsl`, `build_field.py` | The shader's source and the one build (see above). |
| `shaders/rsqne/*.fp` (eight), `filter/*/GLDEFS.rstlworld` | GENERATED copies of Neon's, with the field. Never edit. |
| `shaders/rstl/field_thing.fp`, `filter/*/GLDEFS.rstlthing` | GENERATED: the field on the IWADs' sprites (764 shared, 617 Doom II's own). |
| `zscript/rstl/windows.zs` | The doors, `Reaches` / `SunReaches`, and the sky's light as geometry when `FieldMode()`. |
| `ANIMDEFS.rstl` | `RSTLFLD` 256x256 (the lamps' light), `RSTLFLZ` 256x256 (lamp heights), `RSTLSKY` 256x256 (the sky's light as geometry), `RSTLRML` 256x256 (soft room light), `RSTLGLF` / `RSTLGLC` / `RSTLGLS` 256x256 (the glow on floors and ceilings), `RSTLHDR` 256x256 (the numbers, the glow's palette, the moving lights and the marker: field.zs `HeaderPaint` lists every texel). |
| `zscript/rstl/rooms.zs` | Soft room light: the bright groups, their edges, a 512-unit cell's picture worked out a slice a tic. |
| `tools/field/build_all.sh`, `build_things.py` | The whole build in one line; the mods' sprites and skins. |
| `CVARINFO.txt`, `MENUDEF.txt` | `rstl_field` (Surfaces Read The Light), `rstl_dyn` (Moving Lights, 0 to 4), `rstl_dynflash` (Gun Flash Light). Tips regenerated with tools/rsmenu/menutool.py; its `check` passes. |

## How it works

- **Place to texel with no uniform.** A material shader cannot be handed a number, but it is handed the pixel's place
  in the map (`pixelpos`, main.vp:70) and the eye (`uCameraPos`). The canvas is the map wrapped round every 4096 units:
  texel = floor(x / 16) & 255, floor(y / 16) & 255. Past 1536 units from the eye the light fades to nothing, so the next
  wrap is never seen. The painter keeps only sheets within 1792 units of the eye in the canvas.
- **The marker.** Which way up a driver reads a canvas with `texelFetch` was only ever seen on the rig (GLES: upside
  down). So the painter puts magenta at the top of column 15 of `RSTLDYN` and green at the bottom, every tic, and the
  shader reads both: it learns the row order from them, and adds no light at all unless it finds exactly that pair
  (the field off, Texture Lights not loaded, a canvas never painted).
- **Bright, not Base.** The light is added to `material.Bright`. main.fp:756 adds that to the room's light, clamps at 1
  and multiplies the texture. It is the brightmap's own path, so it survives the lite shader (checked).
- **Walls, ceilings and things.** The canvas holds the light at the floor. `RSTLFLZ` holds, for each texel, the height of
  the strongest lamp and how high it hangs over the floor (h). Anything not a floor takes the floor's light times
  `gain * h^2 / (h^2 + dz^2)`, dz its height above or below the lamp. A wall reads the floor 10 units into its own room.
  A rule of thumb, not a solution.
- **Moving lights.** `RSTLDYN` holds up to 4: x, y, z and reach, colour, one texel each. The painter rewrites them every
  tic. The shader loops the 4 and lights the pixel itself.
- **Painting.** The scissored fills of paint.zs. A cell of the canvas (32x32, one sheet's footprint) is painted a row at
  a time, black then every sheet's runs on that row, so a cell is never seen half empty.

## Checked on the rig

- Doom II MAP01: lamps light the floor's own picture, the walls, the ceiling and the monsters; no quad, no edge
  (tools/field/proof/field_before_after.png). A rocket lights the room as it flies (field_moving_light.png).
- `gl_lite_shader=true`: the field shows.
- The owner's load (doom.wad, Maps of Chaos E1M1, LegenDoom, Brutal Doom, BD22 VR Reloaded, XMVE, Legion of Bones, Gun
  Bonsai, the RSQ series without Controls and the tier packs): first build flashes, this build does not
  (tools/field/proof/gold_flash_fixed.png).
- Both load orders of the two packs; Texture Lights alone; a Glow In The Dark without the field loaded last (sheets, and
  the console line); `rstl_field` 1 to 0 in mid game.

## Not checked, and known wrong

- **Not on a headset, and this build not yet on the owner's PC.** The marker is there because desktop GL may read a
  canvas the other way up; that it does its job there is unseen.
- **`vid_preferbackend 2` (the GLES backend): the field shows NOTHING.** Checked on the first build; not looked into.
- **Cost on a Quest is unknown.** A floor pixel makes 10 texture reads (4 lamps, 4 sky, 2 marker), and 4 more where
  sky light falls; a wall, ceiling or sprite pixel 14; the moving lights add 4 when none is on and up to 16 when 4
  are. Both eyes. Step "Cost" below halves it.
- Save and load, a net game: not run.
- Gun Flash Light: `extralight` stayed 0 in every run (nobody fired). Unseen with BD22 VR Reloaded's guns.
- A lit floor on a lift, and a dark room dimming its lamps (`Lit`): the sheets handled both; the field does not yet.
- Light leaks through a wall thinner than a texel (16 units). One value per spot: 3D floors and bridges cannot be right.
- A wall lamp's halo on its own wall is weaker than the sheet's was; multiplied light is quieter than the film on a dark
  floor. Brightness is tuned by eye on MAP01 only.
- Only named textures and sprites read the field: Brutal Doom's own monsters, XMVE's, the tier packs' and the hands and
  guns do not yet (see the plan).

## THE PLAN: how far this goes (owner 2026-12-18: "scope maxxing-out GITD, environment, us and monsters being lit by lamps, soft room lighting")

Nothing below needs the engine changed. In the order I would build it. Each step is a thing to look at on the rig.

### 1. Everything is lit (monsters, you, liquids)
- **Brutal Doom, XMVE, Legion of Bones, LegenDoom sprites**: 17,206 + 8,944 + 1,655 + 1,895 sprite lumps, none with a
  shader of its own. A generated list gives them `field_thing.fp`. They belong in a pack of their own (as the tier
  packs are), because the names exist only with those mods loaded.
- **The tier packs** (12 x 12,546 lumps) already have a shader each (Monsters/tools/tierlooks, sources in the repo):
  the lookup goes into `shaders_src/common.glsl` and the twelve are rebuilt.
- **Your hands and gun**: BD22 VR Reloaded has 318 skin pictures with no shader. A model variant of the thing shader
  (real normals) on them: the gun in your hand is lit by the lamp you stand under and by your own muzzle flash. FX Lab's
  own gun skins have shaders (RS_LegendFX and five more, lab/fx_lab/guns): the lookup is merged into those.
- **Neon's liquids and screens**: DONE (fifth build), all eight shaders.
- A wall lamp's own halo (STARTED: Lit Pixel Glow lights the lamp's own texture round it); a "Punch" slider (add a little of the light on top, for the arcade look); `Lit`; lifts.

### 2. One header canvas: numbers every shader can read, changed by one fill (STARTED: `RSTLHDR` holds the sky, the doors, three of this machine's sliders and the bright rooms)
A canvas of settings, read by every surface: brightness and punch (the sliders act at once, nothing repainted),
the sky's colour and strength, the lightning flash, a ring (centre, radius, colour), a palette of room colours.
Everything in 3 and 4 hangs off this.

### 3. Environment, maxed
- **The sky is baked once (DONE for the spill and the sun, third build).** Per texel: how much open sky that spot sees through windows and doorways (what windows.zs
  traces now), kept as a channel. What the sky IS doing is one header texel. Dawn to dusk, a storm rolling in, a
  lightning flash through every window in the map at the same instant: one fill a tic, no repaint ever.
- **The sun's patch** the same way: baked per sun position (a few a day), its strength from the header.
- **Rain**: a wet floor is the lamp's colour mirrored toward the eye. The field already knows the strongest lamp over
  each spot and its height, so the floor shader can put a streak of that lamp on the floor under the rain.
- Light in the AIR (shafts through a window, a glow round a lamp in fog) is where additive quads belong; the sheets'
  machinery can be kept for that.

### 4. Glow In The Dark, maxed
- **Floors and ceilings glow** (DONE, sixth build; its Limits: "a floor's or ceiling's own face never glows"): each room's colour pair as a
  palette slot per texel, the colours in the header. A profile's pulse, a re-roll, Boss Tint, SlowMo Drain, DOWN red:
  the header changes, the canvas does not.
- **No seams between rooms** (DONE on one level, sixth build): the field has no sector edges, so neighbouring colours blend across a doorway.
- **Reactions as real light**: the Level Up Wave and an explosion's ripple as a ring in the header (centre and radius):
  it crosses floors, walls and monsters as one expanding circle instead of room by room.
- **Liquids throw their colour** (DONE, seventh build) on the floor and walls round the pool (they are emitters like any lamp; today they
  only light walls through the sector's glow).

### 5. Soft room lighting (DONE in the fifth build, doors in the tenth; left: rooms that change, skirts that add)

### 6. Shadows from moving lights (hard; PCVR first)
Doom's map is a height field. Bake floor and ceiling height per texel; the shader steps from the pixel toward the light
and stops the light where the line dips under a floor or over a ceiling. Six to eight more reads a light.

### Always running beside these
- **Cost**: the lamp's height into the light canvas's alpha (two fills a run), the marker read once from the header:
  4 reads on a floor, 4 on a wall. Then a Quest measurement.
- **The GLES backend**: find out why it shows nothing.
- **One owner**: the proper home of the world shader is Neon's own generator, whose sources (`shaders_src/`,
  `build.py`, `check_glsl.py`, named in its README) are not in the repo. Until they are, `build_field.py` patches the
  generated files and stamps the same copies into both packs.

## Run it

```
tools/field/build_all.sh <RSQ_GlowInTheDark_EXPERIMENTAL.pk3> <out dir> <doom.wad> <doom2.wad> <a file listing the owner's mods> [the series' pk3 folder]
```
Menu: Options > Radiant Silvergun Options > RSQ Texture Lights > Surfaces Read The Light, Moving Lights, Gun Flash Light.
Console: `rstl_debug 1` prints the tracked moving lights every second (a + after a name: it has shone).
The owner's load on the rig: tools/field/proof/hisrun.sh (his folder staged; no music, tier packs or Controls).
