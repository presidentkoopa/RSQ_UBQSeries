// Builds "Light Without Lights" (the RSQ lighting write-up) as a Word file.
const fs = require('fs');
const path = require('path');
const { imageSize } = (() => { try { return require('image-size'); } catch (e) { return {}; } })();
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, ImageRun, AlignmentType, LevelFormat,
  Table, TableRow, TableCell, WidthType, ShadingType, BorderStyle, PageBreak, Footer, PageNumber,
  TableOfContents,
} = require('docx');

const IMG = '/home/claude/doc/img';
const FONT = 'Calibri';

// **bold** and `code` inside a string become runs
function runs(text, base = {}) {
  const out = [];
  const re = /(\*\*[^*]+\*\*|`[^`]+`)/g;
  let last = 0, m;
  while ((m = re.exec(text))) {
    if (m.index > last) out.push(new TextRun({ text: text.slice(last, m.index), ...base }));
    const t = m[0];
    if (t.startsWith('**')) out.push(new TextRun({ text: t.slice(2, -2), bold: true, ...base }));
    else out.push(new TextRun({ text: t.slice(1, -1), font: 'Consolas', size: 19, ...base }));
    last = m.index + t.length;
  }
  if (last < text.length) out.push(new TextRun({ text: text.slice(last), ...base }));
  return out;
}
const P = (t, o = {}) => new Paragraph({ children: runs(t), spacing: { after: 140, line: 288 }, ...o });
const H1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const H2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(t)] });
const H3 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_3, children: [new TextRun(t)] });
const B = (t, lvl = 0) => new Paragraph({ numbering: { reference: 'bul', level: lvl }, children: runs(t), spacing: { after: 80, line: 276 } });
const Q = (t) => new Paragraph({ children: [new TextRun({ text: t, italics: true, color: '444444' })], indent: { left: 540, right: 540 }, spacing: { after: 160, line: 288 } });
const BR = () => new Paragraph({ children: [new PageBreak()] });

function pic(name, caption, maxHOverride) {
  const file = path.join(IMG, name + '.jpg');
  const data = fs.readFileSync(file);
  // read JPEG size from the SOF marker
  let w = 0, h = 0, i = 2;
  while (i < data.length) {
    if (data[i] !== 0xFF) { i++; continue; }
    const mk = data[i + 1], len = data.readUInt16BE(i + 2);
    if (mk >= 0xC0 && mk <= 0xC3) { h = data.readUInt16BE(i + 5); w = data.readUInt16BE(i + 7); break; }
    i += 2 + len;
  }
  const maxW = 624; // 6.5 inches at 96 dpi
  const maxH = maxHOverride || 520;
  let s = Math.min(maxW / w, maxH / h);
  const W = Math.round(w * s), Hh = Math.round(h * s);
  return [
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 60 }, keepNext: true,
      children: [new ImageRun({ type: 'jpg', data, transformation: { width: W, height: Hh } })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 220 },
      children: [new TextRun({ text: caption, italics: true, size: 19, color: '555555' })] }),
  ];
}

const border = { style: BorderStyle.SINGLE, size: 4, color: 'BBBBBB' };
const borders = { top: border, bottom: border, left: border, right: border };
function table(head, rows, widths) {
  const total = widths.reduce((a, b) => a + b, 0);
  const cell = (t, w, hdr) => new TableCell({
    borders, width: { size: w, type: WidthType.DXA },
    shading: hdr ? { fill: 'E4E8EE', type: ShadingType.CLEAR, color: 'auto' } : undefined,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: [new Paragraph({ children: runs(t, hdr ? { bold: true, size: 20 } : { size: 20 }) })],
  });
  return new Table({
    width: { size: total, type: WidthType.DXA }, columnWidths: widths,
    rows: [new TableRow({ tableHeader: true, children: head.map((t, k) => cell(t, widths[k], true)) }),
      ...rows.map(r => new TableRow({ children: r.map((t, k) => cell(t, widths[k], false)) }))],
  });
}
const gap = () => new Paragraph({ spacing: { after: 120 }, children: [] });

const body = [];
const add = (...xs) => xs.forEach(x => Array.isArray(x) ? body.push(...x) : body.push(x));

// ---------------------------------------------------------------- title
add(
  new Paragraph({ spacing: { before: 1800, after: 120 }, alignment: AlignmentType.CENTER,
    children: [new TextRun({ text: 'Light Without Lights', bold: true, size: 64, font: FONT })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 480 },
    children: [new TextRun({ text: 'How the RSQ series lights Doom with the dynamic lights switched off', size: 30, color: '444444' })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 80 },
    children: [new TextRun({ text: 'Texture Lights, Glow In The Dark, Environment, and the Field that ties them together', size: 24 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 1200 },
    children: [new TextRun({ text: 'Written for presidentkoopa by Claude, December 19, 2026 (state of build 34)', size: 22, color: '666666' })] }),
  ...pic('e1m1_eight_views_with_profile_names', 'Doom E1M1 from eight spots, in several color profiles. No dynamic light is on in any of them.'),
  BR(),
);

// ---------------------------------------------------------------- contents
add(
  new Paragraph({ children: [new TextRun({ text: 'Contents', bold: true, size: 32 })], spacing: { after: 200 } }),
  P('**Part One: The Story**'),
  B('The short version'), B('Where each piece came from: Glow In The Dark, Texture Lights, Environment'),
  B('The night it turned out to be possible'), B('What it grew into (with the renders)'), B('The honest part: what it costs'),
  P('**Part Two: Technical Deep Dive**', { spacing: { before: 200, after: 140 } }),
  B('The rules we work inside'), B('The big idea: the map as a picture'), B('The canvases'), B('The header: numbers in a picture'),
  B('The script side'), B('The shader side'), B('Traps we fell into'), B('Building and testing'), B('Known limits'),
  BR(),
);

// ================================================================ PART ONE
add(H1('Part One: The Story'));

add(H2('The short version'));
add(
  P('Doom\'s engine has two ways to light a room. The old one is the sector\'s light level: one number for a whole room, set by the mapper. The newer one is dynamic lights: little actors that shine on everything around them. Dynamic lights look great, but every one of them makes the engine draw the room again, and in a big fight with a modded arsenal the frame rate falls off a cliff. In VR, where every frame is drawn twice and a dropped frame makes people sick, that is a wall you cannot climb.'),
  P('What we built instead treats light as a **picture**. Every tic, the game\'s scripts paint a set of hidden images that cover the map like a satellite photo: where the lamps\' light falls, how high each lamp hangs, where the walls and ledges are, what the sky is doing, where a rocket is right now. Then every wall, floor, ceiling and monster reads its own spot of those pictures while it is being drawn, and lights itself. No light actors. No extra passes. The room is drawn once, and the light is already in it.'),
  P('That is what "faux dynamic lights" means here. A rocket lights the corridor as it flies. A lamp throws its color on the floor, shadowed by the pillar in front of it. A window spills daylight across the floor and the sun lands in the window\'s shape. A neon line runs along every edge of the map. All of it with the game\'s Dynamic Lights option off, on a stock engine that we were not allowed to touch.'),
);
add(...pic('field_moving_light', 'A rocket lighting the room as it flies, with the game\'s dynamic lights OFF. Its position lives in four pixels of a picture; every surface reads them and lights itself.'));

add(H2('Where each piece came from'));
add(H3('Glow In The Dark (2021 to now)'));
add(
  P('This one is yours. Glow In The Dark 1.1 came out in October 2021: your idea, your menu, and your floor and ceiling glow script, built from a modified offshoot of ColorfulMaps (Solid_Head, then NightFright\'s "Lite" version), with liquid glow built from Finder153\'s GlowingLiquids and a Glow list you typed out by hand for every liquid in Doom, the HD liquids and Brutal Doom\'s splashes. Later you folded in Jakie\'s More Lights, which shared a lot of its spirit.'),
  P('For the RSQ series it was rewritten from scratch in ZScript for stock QuestZDoom 17.3. It kept the behavior and added a great deal: DarkDoomZ built in, so the map gets darker and the glow carries it; named color profiles; living liquids that breathe at their own pace; switches, exits and locked doors lit in their key\'s color; reactions to bosses, kill chains, slow motion and level ups.'),
  P('Then came **GITD Neon**, an add-on that put a material shader (a small GPU program) on every Doom 1 and Doom 2 wall and flat. It turned the glow band into a crisp neon line, made liquids glow on their own face, and let floors burn through Doom\'s fire colors when a blast went off. Nobody planned it this way, but that add-on is the reason the rest of this document was possible: it meant every surface in the game already ran our code while being drawn.'),
);
add(H3('Texture Lights (Marisa Kirisame, then the rebuild, then the Field)'));
add(
  P('Texture Lights is Marisa Kirisame\'s idea: the lamps painted into Doom\'s textures should actually give light. Her version kept a table of lamp pixels and spawned real dynamic light actors for them while the map loaded. That works, but it does nothing at all with dynamic lights off, which is how the series runs, and on a big map it spent a long time searching every wall while the level loaded.'),
  P('The RSQ rebuild (December 16) changed how the lamps are found and how the light is shown. A tool reads the IWAD\'s own pictures and finds the lamps by their bright pixels: 112 Doom II textures, 178 lamps, each with its own place, color and reach. In the game a lamp is just a row of numbers, not an actor. Each lamp\'s light on the floor is worked out with a line traced from the lamp to every spot, so a wall or a pillar leaves a shadow, and the work is spread a slice per tic so loading stays fast. The finished light was painted into small pictures and shown on flat squares laid over the floor.'),
  P('It looked good on a screenshot, but those squares were the weak point. A square laid over a floor can only add color on top of what is there, so the light sat on the floor like a gray film. It had edges, it could not reach ceilings or other walls, and a monster walking through a pool of light stayed dark.'),
);
add(H3('Environment (four community mods, then a living world)'));
add(
  P('RSQ Environment began as four community mods that the series used to load side by side: FancyWorld v2, Universal Ambience, Ambient Decorations and Universal Rain and Snow v3. Folded into one pack, it became the world\'s sound and weather. Walls and doors sound like what they are made of, rooms hum and drip, and the weather is a place: Phobos\' meteors, Deimos tearing open onto Hell, Mars\' dust storms, Earth\'s rain and thunder, Hell\'s ash and hellfire. Every map gets its own kind of day and time of day.'),
  P('For lighting, the part that matters is that Environment knows what the sky is doing. It became a service the other mods can ask: how bright is the daylight, what color is the sky, where is the sun, how strong is it, is there a lightning flash right now. Glow In The Dark asks it to darken the rooms under open sky at night. The Field asks it to pour that daylight through every window.'),
);

add(H2('The night it turned out to be possible'));
add(
  P('You came in with three mods, three screenshots, and a hunch:'),
  Q('"We are close to a hilariously clever way to get real time lighting, with no dynamic lights(!!!) ... we are not permitted to do engine work on QZD, so that is the challenge."'),
  P('The rules were tight. No changes to the engine. No dynamic lights. Only what a mod is allowed to ship: scripts, shaders, pictures and definition files. So the question became: what can a mod already reach?'),
  P('Three things, as it turned out, and nobody had put them together before:'),
  B('**Every surface already runs our shader.** GITD Neon had put a material shader on every wall and flat. A material shader is allowed to read extra pictures besides the wall\'s own texture.'),
  B('**A script can paint a picture every tic.** The engine supports "canvas textures": images that ZScript can draw into while the game runs. Texture Lights was already painting its light that way.'),
  B('**A shader knows where it is.** While a wall pixel is being drawn, its shader is handed that pixel\'s position in the map. So it can work out which spot of a map-shaped picture belongs to it, with no other help from the engine.'),
  P('Put those together and the gray squares are unnecessary. Paint the light into one big canvas laid over the whole map, and let every wall, floor, ceiling and sprite look up its own spot and add that light exactly where a brightmap would go. The engine then multiplies the texture by it, which is what real light does. That idea is what we call **the Field**.'),
  P('And because a picture can carry numbers as well as colors, a few pixels can hold a moving light\'s position, color and reach. The shader reads them and lights itself from them. That is the faux dynamic light: a rocket lighting the room as it flies, with the lights option off.'),
  P('The first build went to your PC on December 18 and everything flashed gold, constantly. The culprit was another mod, LiveReverb, which fires invisible missiles from the player twice a second to measure the room; every one of them had become a gold light. Once only things that are visibly glowing and can do damage counted as lights, it settled. Your next message was "this is unreal."'),
);
add(...pic('field_before_after', 'The first proof. Top: Texture Lights\' old flat light squares. Below: the Field, where the floor, walls, ceiling and monsters read the light themselves.'));

add(H2('What it grew into'));
add(P('Thirty-four builds in about two days. In rough order:'));
add(
  B('**Lamps that light everything.** The light reaches walls, ceilings, monsters and your hands, falling off with height so a ceiling lamp lights the floor below it and not the far wall.'),
  B('**Lit pixels that glow.** A lamp\'s own pixels bleed softly into the dark around them instead of sitting there like stickers.'),
  B('**Soft room light.** Bright ceilings and floors fade into their dark neighbors instead of stopping at a hard square.'),
  B('**Neon everywhere it belongs.** Lines along the bottom and top of every wall, then on floors and ceilings, then up the corners, along ledges, windowsills, steps and lifts, joined cleanly at the corners.'),
  B('**Shadows.** Lamps, the flashlight, flares and moving lights are stopped by the map, and things (barrels, monsters) cast shadows of their own.'),
  B('**The flashlight and flares.** A helmet or chest flashlight with a battery meter, and a flare gun whose flares light the room as they fall.'),
  B('**Wireframe World and Blackout.** Looks where the room goes black and only the lines and lamps are left.'),
  B('**Daylight through windows and doors.** The sky\'s light spills in, follows the door as it opens and closes, and one sun moves with the clock and lands in the window\'s shape. Lightning lights the room for a moment.'),
  B('**Smoke that takes light.** The flashlight\'s beam shows in a cloud; a flare lights the whole cloud from inside.'),
  B('**See By Sound, Music Pulse.** A gunshot sends a ring of light outward; the neon pulses on the beat of the music. All 350 songs of your music mix have beat tracks.'),
  B('**One pack and Global Styles.** Glow In The Dark, Texture Lights and the Field became one pack, and one Global Style row changes all three mods at once.'),
  B('**Texture packs.** A tool that teaches the lighting a new texture pack\'s lamps. OTEX 1.1 and HAMTEX have add-ons.'),
);
add(...pic('lit_pixel_glow', 'Lit Pixel Glow off (left) and on (right): the lamp pixels on the hanging block bleed softly into the dark.'));
add(...pic('room_light', 'Soft Room Light off (left): hard squares of light under the bright ceilings. On (right): soft pools in the lamps\' red.'));
add(...pic('shadows_e1m1', 'Shadows in E1M1: the hanging display block shades the ceiling behind it.'));
add(...pic('thing_shadows_off_on', 'Things cast shadows: a flare behind the barrel throws its shadow across the floor (off left, on right).'));
add(...pic('neon_floor_and_ceiling_edges', 'Neon on floors and ceilings: the line runs along every edge of the map, not only the walls.'));
add(...pic('vertical_neon', 'Vertical neon: the lines climb the corners and frame the openings.'));
add(...pic('wireframe_world', 'Wireframe World: the room goes black and the map is drawn in its own lines and lamps.'));
add(...pic('light_shafts_noon_and_dusk', 'Daylight through a window at noon (left) and at dusk (right).'));
add(...pic('lightning_through_windows', 'A lightning flash outside lights the window jambs and the floor inside for a moment.'));
add(...pic('smoke_none_beam_flare', 'Smoke that takes light: no light (left), the flashlight\'s beam showing in the cloud (middle), a flare lighting the whole cloud (right).'));
add(...pic('four_global_styles', 'Four of the Global Styles on the same room: one row changes Glow In The Dark, Environment and Texture Lights together.'));
add(...pic('lamps_only_noir_noir_flashlight', 'Lamps Only, Noir, and Noir with the flashlight: the darkness styles, where the map\'s own lamps carry the room.'));
add(...pic('blackout', 'Blackout: walls, floors and ceilings go to black and only the neon and the sky are left.', 330));

add(H2('The honest part: what it costs'));
add(
  P('You said it yourself: we let it run wild, and there is a bill. Every pixel of every wall, floor, ceiling and sprite now does dozens of extra lookups into those pictures, in both eyes, every frame. On your RTX 3080 Ti, Maps of Chaos runs under 60 frames per second.'),
  P('The cost is in the shader, so it is the kind of cost that can be cut without losing the look. The same answer can be worked out once per spot of the map instead of once per pixel, a feature nobody can see in a room can skip its lookups, and many of the per-pixel questions ("is there an edge here?", "is this in the sun?") can be answered from a cheaper picture. The optimization lane has a full handoff (`design/OPTIMIZATION_LANE_HANDOFF.md`): measure first, then a plan you approve, then cuts that keep the picture.'),
  P('Things nobody has checked yet: how it all looks in the headset beyond your own play, saved games with RSQ Score\'s life flash, the GLES backend (where the Field showed nothing), and a long list of small corners written up in the handoff.'),
  P('Looking at those renders, it is worth it. I don\'t know of another stock-engine Doom mod that lights the world this way, and the trick underneath is simple enough to keep while the cost comes down.'),
);
add(BR());

// ================================================================ PART TWO
add(H1('Part Two: Technical Deep Dive'));
add(P('This part is for whoever works on the code next, you or another session. It is written from the code as of build 34 (branch `field-experimental`, commit `02dca3941`).'));

add(H2('The rules we work inside'));
add(
  B('**Engine:** QuestZDoom 17.3 (GZDoom 4.14.3, ZScript 4.14.2), unmodified. PCVR is the target; the Quest is not.'),
  B('**Allowed:** ZScript, GLSL material shaders declared in GLDEFS, canvas textures declared in ANIMDEFS, ordinary lumps.'),
  B('**A material** can bind at most **8 custom textures**. Naming a custom texture that does not exist is **fatal at start**, so every material line must match what is declared.'),
  B('**A material shader** receives `pixelpos` (the pixel\'s place in the map) and `uCameraPos` (the eye), but no uniform we control. Everything it learns, it learns from textures.'),
  B('**Canvas textures** are drawn into from ZScript in `UiTick` with `TexMan.GetCanvas` and ordinary draw calls. None of ours is wider than 512.'),
  B('**Output path:** the light is added to `material.Bright`, the brightmap\'s path. The engine adds it to the sector light, clamps it and multiplies the texture. It survives the lite shader.'),
);

add(H2('The big idea: the map as a picture'));
add(
  P('The map is cut into texels 16 map units square. A cell of 32 by 32 texels covers 512 by 512 units. The picture wraps every 4096 units, so a texel is `floor(x / 16)` and `floor(y / 16)`, each wrapped to 256 (`RF_W`). Light fades out well before the wrap comes back into view, and the painter only fills the cells near the eye.'),
  P('Which way up a driver reads a canvas with `texelFetch` is not guaranteed, so early builds painted a magenta and a green marker pixel and the shader learned the row order from them, adding no light at all unless it found exactly that pair. That also made the Field safe when Texture Lights is not loaded or a canvas was never painted.'),
);

add(H2('The canvases'));
add(table(['Canvas', 'Size', 'What it holds'], [
  ['`RSTLFLD`', '512 x 256', 'The lamps\' light at floor level (left) and the height of the strongest lamp over each texel and how high it hangs (right).'],
  ['`RSTLHDR`', '512 x 256', 'The header: row 0 is a strip of numbers every shader reads (below). The right half is the sky\'s light as geometry: where daylight and the sun fall through openings.'],
  ['`RSTLGLF` / `RSTLGLC`', '512 x 256', 'Floor and ceiling edges. Left: each texel\'s floor or ceiling height, flags, sector and corner code. Right: the two nearest edges, as distance and angle.'],
  ['`RSTLGLS`', '512 x 256', 'The second edge\'s angles and a pointer to the nearest corner the texel can actually see (for neon corners and ledges).'],
  ['`RSTLGLX`', '512 x 256', 'Each nearby edge\'s own height, floor side and ceiling side, two 12-bit values per texel (window side lines, steps, ledges).'],
  ['`RSTLRML`', '512 x 256', 'Soft room light: the bright floors and ceilings and how their light spreads into dark neighbors.'],
  ['`RSTLBATL`', 'atlas', 'The ballistics lane\'s bullet marks, so the lighting can read them.'],
  ['`RSTLC00` to `RSTLC39`', '32 x 32 each', 'The older lit sheets (Texture Lights without the Field). Still painted when the Field is off.'],
], [1900, 1300, 6160]));
add(gap());

add(H2('The header: numbers in a picture'));
add(
  P('Row 0 of `RSTLHDR` is how the scripts talk to every shader at once. One fill changes a number for the whole map, so a slider, the weather or the music costs one texel a tic, not a repaint. The slots in use include: the sky\'s light color and a lightning flash, the moving lights (up to four, each a few texels of position, color and reach), door openness, the darkness and neon sliders, the Global Style\'s switches (Wireframe, grid, Blackout, glow bands), the weather (what falls, how wet, how much snow lies), and slot 18: Neon Line Glow, Blend Room Colors and the music level for Music Pulse.'),
  P('`field.zs` (`HeaderPaint` and the lines around `sk13` and `sk18`) is the list of record. Add a slot there and read it in the shader with `RF_H(slot, 0)`.'),
);

add(H2('The script side (ZScript, worked out a slice per tic)'));
add(
  B('**Lamps** (`tools/gen_lights.py`, `RSTLDEFS.txt`): found in the textures\' pixels at build time. In the map a lamp is a row of numbers; its repeats along a wall are computed, not searched.'),
  B('**Lamp light and shadows** (`sheets.zs`): for each 512-unit sheet a lamp reaches, a line is traced from the lamp to every texel, so the map shadows it. Worked out once, a slice per tic; redone when a lamp is shot out or a switch changes its texture.'),
  B('**Painting** (`paint.zs`, `field.zs FieldPaint`): canvases are filled with clipped rectangle draws, one row of a cell at a time, so a cell is never seen half painted. (Drawing a canvas directly is wrong in VR; a clip rectangle is not.)'),
  B('**Moving lights** (`field.zs`): a thing counts only if it can do damage, is visibly glowing (a fullbright frame, +BRIGHT or additive, never TNT1) and moves no faster than a rocket. A blast counts only if it shone in flight.'),
  B('**Edges and corners** (`glow.zs`): every floor and ceiling edge near the eye is written into the GL canvases with its own height; each texel learns its two nearest edges and the nearest corner it can see.'),
  B('**Rooms** (`rooms.zs`): bright floor and ceiling groups and their borders, for soft room light.'),
  B('**Windows and the sun** (`windows.zs`): every opening from a roofed room to open sky is found; daylight is traced in from it and the sun by a trace toward the sun that gets out. Reworked as doors move and every time the sun moves 4 degrees.'),
  B('**Environment\'s service** (`Environment/zscript/rsenv/doors.zs`): the outside light, sky color, sun direction and strength, the flash, what falls and how much snow lies, answered by name.'),
  B('**Glow In The Dark** (`gitd_experimental/zscript/rsqgd`): the room colors (profiles, Variety), DarkDoomZ\'s darkness, and the glow palette the shader reads.'),
  B('**Music** (`music.zs`, `tools/field/music_beats.py`): MUS and MIDI songs are read note by note (kicks and snares weigh most); recordings use a beat track made ahead of time from the audio file.'),
);

add(H2('The shader side (per pixel)'));
add(
  P('`tools/field/field.glsl` is the single source. `build_field.py` merges it into GITD Neon\'s wall and floor shaders and writes the material lines (27,403 of them in the merged pack), plus a sprite shader for monsters, items and hands. Roughly in order, a pixel:'),
  B('reads the header and stops early where nothing applies (the Field off, too far from the eye);'),
  B('reads the lamp light at floor level under it. Anything above the floor takes that light times `gain * h^2 / (h^2 + dz^2)`, where `h` is how high the lamp hangs and `dz` is the pixel\'s height from it. A wall reads the floor a few units in front of itself, never exactly on a texel boundary (see the traps below);'),
  B('adds soft room light, the sky\'s light and the sun where the opening lets them in, and the moving lights (a small loop over the header\'s slots, shadowed by the map);'),
  B('draws neon from the edge canvases: distance to the nearest edge becomes a line widened with distance so it stays crisp; corners, ledges and window side lines use the per-edge heights so a line only appears where the opening actually is;'),
  B('blends the floor and ceiling glow colors across room borders on a 32-unit lattice;'),
  B('applies darkness, the styles, weather on the ground and Music Pulse, then adds the total into `material.Bright`.'),
);

add(H2('Traps we fell into (so the next person does not)'));
add(
  B('**Texel boundaries dither.** A lookup that lands exactly on a texel boundary flips from pixel to pixel. Never sample at 8 units in front of a wall or at 32k+16 along it; use 5.3 and 32k+8.3.'),
  B('**Invisible missiles.** Other mods fire invisible projectiles for their own reasons (LiveReverb\'s room probes). Only visibly glowing, damaging things may become lights.'),
  B('**Stencil sprites.** A `RenderStyle "Stencil"` sprite of ours left its flat fill on for models drawn after it: Brutal Doom 22 VR\'s voxel models turned solid gray. Colored translucent sprites replaced it. The exact trigger was never isolated.'),
  B('**Additive sprites have no alpha test.** They are drawn with `uAlphaThreshold` below zero; dimming them like solid sprites put a pale disc over lamps and pickups. `RT_Soft()` handles them separately.'),
  B('**ZScript is case-insensitive.** A cvar named like a class (`rstl_music` and `RSTL_Music`) breaks compilation.'),
  B('**Map start gray.** Glow In The Dark\'s life flash was tested against a zero end time, so every map opened in the flash\'s gray and steady looks never repainted. Fixed in build 33.'),
);

add(H2('Building and testing'));
add(
  B('`TextureLights/tools/field/build_all.sh` and `build_field.py`: the shaders and material lines. Generated shaders are never edited by hand.'),
  B('`tools/field/merge_packs.py`: Glow In The Dark, Texture Lights and the Field as one pack.'),
  B('`tools/learn_pack.py`: a texture pack\'s lamps, brightmaps and materials as an add-on pack.'),
  B('`tools/rsmenu/gen_rslook.py`, `style_rows.py`: the Global Styles, their parts and the menu rows in all three mods.'),
  B('The test rig (`TestRig`): a headless QuestZDoom on Linux with software rendering, test maps `rig02` to `rig08`, and probes that place the player and darken rooms. It shows whether something appears and where; it cannot measure GPU cost or show what a headset sees.'),
  B('`TextureLights/FIELD_HANDOFF.md`: every build, what was seen and what was not. The record of truth.'),
);

add(H2('Known limits'));
add(
  B('One value per spot of the map: 3D floors and bridges over rooms cannot both be right.'),
  B('Walls thinner than 16 units can leak light; edges shorter than 16 units get no neon; two corners in one texel lose one.'),
  B('The GLES backend showed nothing from the Field when it was last checked.'),
  B('Cost grows with screen pixels, not with the number of lights, which is the whole point, but it starts high. See the optimization handoff.'),
);

// ---------------------------------------------------------------- doc
const doc = new Document({
  creator: 'Claude', title: 'Light Without Lights',
  styles: {
    default: { document: { run: { font: FONT, size: 22 } } },
    paragraphStyles: [
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 36, bold: true, color: '1F3864' }, paragraph: { spacing: { before: 360, after: 200 }, keepNext: true, outlineLevel: 0 } },
      { id: 'Heading2', name: 'Heading 2', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 28, bold: true, color: '2E5395' }, paragraph: { spacing: { before: 300, after: 140 }, keepNext: true, outlineLevel: 1 } },
      { id: 'Heading3', name: 'Heading 3', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 24, bold: true, color: '333333' }, paragraph: { spacing: { before: 220, after: 100 }, keepNext: true, outlineLevel: 2 } },
    ],
  },
  numbering: { config: [{ reference: 'bul', levels: [
    { level: 0, format: LevelFormat.BULLET, text: '\u2022', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 270 } } } },
    { level: 1, format: LevelFormat.BULLET, text: '\u2013', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 1080, hanging: 270 } } } },
  ] }] },
  
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1440, bottom: 1440, left: 1440, right: 1440 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER,
      children: [new TextRun({ children: ['Light Without Lights  |  ', PageNumber.CURRENT], size: 18, color: '888888' })] })] }) },
    children: body,
  }],
});
Packer.toBuffer(doc).then(b => { fs.writeFileSync('/home/claude/doc/Light Without Lights.docx', b); console.log('ok', b.length); });
