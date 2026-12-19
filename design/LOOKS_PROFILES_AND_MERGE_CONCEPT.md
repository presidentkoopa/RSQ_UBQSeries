# Looks: a concept for profiles, the merge question, and what is on the table

Written 2026-12-19 by the lighting lane for presidentkoopa. Nothing here is built. It is a proposal to say yes,
no or "change this" to.

> **Correction, 2026-12-19 01:55.** The series already has a Looks row (`tools/rsmenu/gen_rslook.py`, yours from
> 12-17: Arcade, Neon, Blackout, Daylight, setting 20 values across Glow In The Dark, Environment and Texture Lights).
> I wrote this concept without having read it. The plan below stands, but it is built by extending that table and
> its menu row, not as a second system. "None of it in any profile" below is wrong for those 20 values.

## 1. The problem in numbers

- Glow In The Dark (the shipping source, `lab/fx_lab/experimental/gitd_experimental/`): 114 lines of settings,
  388 lines of menu, and 36 profiles (Custom, Random, and 34 named ones from Classic Doom to Minimal).
- Texture Lights: 67 lines of settings, 146 lines of menu, none of it in any profile.
- A Glow In The Dark profile today is one row that sets **color and pulse**: floor and ceiling colors, wander,
  strength, glow height, the pulse's shape, rate and depth, how liquids take color, and a darkness pairing.
- Everything built since is outside that row: neon (brightness, pulse, static, corners, ledges, floor edges,
  frames, monster-tier color), Wireframe World (amount, grid, what shows), shadows, lit pixels, soft room light,
  floor and ceiling glow, the flashlight and flares, Living Sky and stars, haze, wet ground.

So "Synthwave" today changes the colors and leaves forty other sliders wherever you last left them. That is why
the profiles need a redesign, and why a look you loved on Tuesday is hard to get back on Thursday.

## 2. The idea: a Look is four small picks, not one giant row

One giant row per look (60 numbers each, times 36) is unmaintainable and every new feature would mean editing all
of them. Instead a **Look** names one pick from each of four short tables:

| Part | What it sets | How many | Exists today? |
|---|---|---|---|
| **Color** | the palette and pulse | the 34 named rows | Yes, untouched |
| **Light** | darkness level, shadows, lit pixels, soft room light, floor and ceiling glow, glow height | about 6 | New table |
| **Lines** | neon brightness, pulse, static, corners, ledges, floor edges, frames, tier color, Wireframe World amount, grid and what shows | about 6 | New table |
| **Sky** | Living Sky, stars, haze, wet ground (only matters with RSQ Environment loaded) | about 4 | New table |

A Look is then one short line: `Synthwave | Color: Synthwave | Light: Dim | Lines: Wireframe | Sky: Night`.
A new feature adds one number to one small table. Sixteen curated Looks cover what you have asked for so far;
the other combinations are still reachable by picking the four parts yourself.

**Starter Looks** (names are placeholders, yours to change):

| Look | In one line |
|---|---|
| Doom Arcade | The default: today's defaults, neon on, textures on, shadows on |
| Wireframe | Wireframe World, "Lamps And Light": black rooms, neon edges, light reveals textures |
| Pure Black | Wireframe World, nothing but lines and what you light yourself |
| Lamps Only | Black, but every lamp texture stays whole (your More Lights idea) |
| Liquid And Wire | Pure Black plus glowing liquids (the one you called "badass") |
| Cyber Grid | The renders you compared to System Shock: grid floors, cyan and magenta lines |
| Noir | No neon at all, heavy shadows, low glow: the shadow and flashlight look |
| Classic Glow | Glow In The Dark as it was before the field: glow bands, no neon lines |
| Storm Night | Dark, wet, hazy, lightning: the weather look |
| Hell Ember | Low red glow, ash haze, slow candle flicker |
| ...and six more | built from your favorite existing color rows |

## 3. How you make one (no files, no numbers typed)

1. In the headset, move sliders until it looks right.
2. Press **Save This Look**. It goes to one of three slots: My Look 1, 2, 3. They sit in the Look list beside the
   built-in ones and survive restarts.
3. Press **Print This Look**. It writes one line to the console and the log, the whole look as text.
4. Send me that line and a name. It becomes a built-in Look in the next build.

That is the entire authoring loop. You design with your eyes; I do the typing.

## 4. How it behaves

- **One row at the very top of the menu: Look.** Under it, four rows for the parts, then everything else as now.
- Picking a Look **moves the sliders** to its values. Nothing is hidden behind the profile; what you see in the
  menu is always what is on screen.
- Touch any slider afterwards and the Look row reads "Custom (from Wireframe)". Reset puts that Look's values back.
- **Shuffle** stays, extended: Shuffle Color (today's), Shuffle Look (new), and New Look Each Map as an option.
- A Look can say where it fits. Wireframe looks wrong with some texture packs; a Look can be marked "not with
  Brutal Wolfenstein" and simply not offered there.
- **Netplay:** color and pulse are decided once for everyone, as Glow In The Dark does now. Light, Lines and Sky
  are each player's own, because they are only how your machine draws. Two players can see different looks of
  the same room. To be confirmed in code before building.

## 5. The other kind of profile: texture packs

Separate from Looks. A pack profile is **facts about a texture pack**: which textures are lamps and where their
bright pixels are, which flats are liquids, what color each texture glows.

- Learned already, because they ship their own light tables: D3TX, OTEX 1.2, Heretex.
- Not learned, because they have no tables: HAMTEX, OTEX 1.1.
- **Proposal:** a small tool that reads any texture pack and writes the table itself: bright pixels become lamps,
  the average color becomes the glow. You hand me a pack; the tool learns it; you correct the handful it gets wrong
  by pointing at them. This is the "tex pack pass" you asked to come before the profile pass, and I agree with
  that order: Looks should be tuned on top of correct lamp tables.

## 6. The merge: fold Texture Lights into Glow In The Dark

You left this to me. **My answer is yes: Texture Lights should become part of Glow In The Dark.** RSQ Environment
and RSQ FnF should stay separate.

Why merge:
1. **They are already one machine.** The field's light is drawn inside Glow In The Dark's own wall and floor
   shaders. Both packs must carry byte-identical copies of those shaders and of the canvas declarations. Last
   night's build needed both replaced together or it would break. That trap disappears.
2. **The menu is already split wrong.** Neon's sliders live on Glow In The Dark's page but are Texture Lights'
   settings. A Look has to set both mods at once.
3. **Load order stops mattering.** Earlier in this project the pack that loaded last won and neon vanished.
4. **One name for the player.** "Glow In The Dark" already says light and darkness. Texture Lights is by now
   the engine room, not a product.
5. One build script, one settings migration, one Reset.

Why Environment and FnF stay out:
- Environment is 34 MB of skies and weather and is useful without any of this. It talks to the lighting through a
  small service and that seam is clean.
- FnF is things you hold (flashlight, flares, flare gun). It reads the light; it is not the light.

What it costs and what could go wrong:
- A mechanical but large move. I would keep every setting's name (`rstl_...`) so nobody's saved settings reset.
- Glow In The Dark's neon shaders come from a generator whose sources are not in the repo. Today my build patches
  its output. A merge is the moment to bring that generator in, if you have it.
- The stable, non-experimental Texture Lights pack would end. Anyone using it alone would move to the merged pack.
- It breaks the series rule that no mod requires another only in the sense that there is one mod fewer.

When: together with the Looks build, after the texture pack pass, not before. Merging while features are still
landing every night would cost more than it saves.

## 7. Two new items I picked for lighting and environment

1. **Lighting: things cast shadows.** Walls cast shadows now; monsters, barrels and you do not. With the
   flashlight on your chest, a flare on the floor or a muzzle flash, a monster's shadow should race up the wall
   behind it. Up to eight nearest things as simple upright shapes in the shadow test.
2. **Environment: the air remembers the fight.** Shots and explosions leave smoke and dust in the room they
   happened in. That room gets hazier for a while, and the smoke takes the light: a flashlight beam shows in it,
   a flare makes it glow. It is the piece of the F.E.A.R. look that belongs to the lighting, and the ballistics
   lane can feed it.

## 8. Still parked or on the table

Owed fixes:
- Wet ground runs but cannot be seen in a storm; it needs a visible sheen.
- Lightning lighting a room has never been seen working.
- The crash on "Reset RSQ to Defaults" (`GetPacket: NOTINITIALISED`) and the `RSQ_Off_Shot_Gun` state loop: I asked
  whether it repeats and never heard back.
- Miniboss still reserves two meter rows when Big Boss is on.
- Never checked in a headset: Chest flashlight shadows, flare gun alt fire, Neon Floor Edges on slopes, the
  frame cost of everything since build 15.

Weather plan, remaining:
- Long colored dawns and dusks.
- Each place its own storm: snow settling on upward faces, ash, heat shimmer, the Deimos tear as a real light.
- Puddles in low spots and lamp streaks on wet ground.

Parked by you:
- Door numbers (you disliked the font). "Kill X in Y" on doors. A 3D keypad bolted to doors.
- Neon that moves with the music ("maybe a note for my engine").
- Your old shader's neon numbers: the code is saved, the font sheet `neonfont.png` is missing.

Ideas raised and not started:
- The 13 wall patterns and the flicker from your old `main.fp`.
- What the laser pointer and the neon lines could share (never examined).
- Lamps that can be shot out (now in the ballistics handoff as a joint item).
- Lamps with character: a dying tube's flicker, a buzz.
- Brutal Wolfenstein 3D is not supported, by your call.
