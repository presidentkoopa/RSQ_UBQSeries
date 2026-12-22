# HANDOFF B: THE ARCADE LOOK

> **PARTLY OUT OF DATE, read this first.** Written at 12:16 by a chat that had not seen the 12:56 decision. **The theme is the neon hall and the
> stat wall is out** (top of `ARCADE_LOOK.md`), so sections 1 to 4 no longer say what to build. Push access works now. Still good: section 5, the
> timings measured from moving footage (`ARCADE_LOOK.md` had stills only), section 6, Red Earth's password screen, and section 7, how to step
> through footage. What that chat did next is in `SPRITE_CUTUP.md`.

Written 2026-12-22, 12:16. Paste this into a new chat. It follows `design/HANDOFF_ARCADE_LOOK_2026-12-22.md` (repo
`presidentkoopa/RSQ_UBQSeries`, branch `arcade-systems`). His rules, the art table and the engine traps in that file still
stand. **Its list of games to study does not.** See section 1.

---

## 1. What he said today

- "you're reading fantasy games to learn how to design a doom vr arcade game"
- "what ... is your plan ...? go study tetris?"
- "WHY ... AREN'T YOU LOOKING AT OTHER GAMES THAT MATTER"
- On a design I made up: "INVENT ONE BASED ON NOTHING"
- "WHAT ... GAME", "WHAT ... ARE YOU ... DOING", "WHAT ... IS TAKING YOU SO LONG TO SAY ANYTHING"

So:

1. **Study games that are like his game:** first person, guns, monsters, arcade, VR. Not fantasy brawlers.
2. **Build from a real screen in a real game.** Name the game and the screen for every part. Do not invent a design.
3. **Name one game, not a list.** Have something to show him within minutes.

## 2. What I did wrong

- I took Shadow over Mystara and Red Earth from the old handoff and spent 15 minutes on them without asking whether they fit.
- I showed him nothing in that time, while YouTube ran in the browser pane on his computer.
- When he objected I said "no more research" and described a stat wall I had made up: guns on a rack, bodies on the floor, a
  monster over the pile. He rejected it as invented. **Do not build it as an approved idea.**
- Then I gave him 14 games when he wanted one.

## 3. Where things stand

- **I built nothing, changed no repo file and pushed nothing.**
- The branch was at commit `843da9031`. An earlier chat had already pushed:
  - `design/ARCADE_LOOK.md`: rules, moves and a table of our screens. It is drawn mostly from fantasy games and from stills only,
    so check it against the right games before using it.
  - `design/arcade_systems/look_2026-12-22/portrait.png` and `.mp4`: a stat wall as a group portrait. A picture and a film,
    **not in the game**. I do not know what he thinks of it. Ask.
  - `look_2026-12-22/rejected/`: three stills he threw out ("this is not a casino game").
- **Push access:** auto mode blocked me from attaching the repo with push. Reading works. Get push access first, or nothing
  you make will be saved.

## 4. Start here

1. Get push access to the repo.
2. Open **House of the Dead 2** and look at what it shows when a stage ends. I chose it because it is an arcade gun game in first
   person with monsters, and the Big Boss card (`Miniboss/zscript/rsqmb/bigcard.zs`) already uses a House of the Dead look.
   **He has not confirmed this choice, and I never got to look at it.**
3. Tell him in a few lines what is on that screen, with a link to the moment.
4. Build the stat wall in the game from that screen, with our own art. Film it on the rig and send him the film.

Other games that fit, **none looked at yet**:

- VR shooters: Robo Recall, Pistol Whip, Space Pirate Trainer
- Gun games: House of the Dead 1, Time Crisis, Area 51, CarnEvil, Terminator 2
- Shooters: Smash TV, Alien vs. Predator, Metal Slug, Contra
- Doom: the 1993 end-of-map screen, Doom 2016's arcade mode, Doom Eternal

Footage found by search, not opened (YouTube ids):

| Game | Id |
|---|---|
| Alien vs. Predator, 4K 60 | `oyrd5w7aGWg` |
| Metal Slug X, 60 | `5VKDPpciE-Q` |
| Metal Slug 3, 4K 60 | `ivCJHOhie1s` |
| Contra, 60 | `0u1JJAYm8x0` |
| The Punisher, 60 | `YYJk8laqUC0` |
| Radiant Silvergun | `dt7jngiVj7c` |
| Sunset Riders, 4K 60 | `-VKgod-c-HI` |

## 5. Timings I measured

From the wrong games, so use them for timing only, not for the look. Read off 60 frames a second footage; tics are at 35 a second.

| Move | Seen in | Time | Tics |
|---|---|---:|---:|
| Words open from a flat line to full height | Red Earth, LEVEL UP | 0.25 s | 9 |
| The big word then holds, squashes flat and leaves | same | holds about 0.6 s | 21 |
| A huge figure slides in from the side | same | 0.25 s | 9 |
| Hollow outline letters, wider than the screen, shrink to size and fill in | Red Earth, fight start | 0.5 s | 17 |
| Tally rows land one after another | Red Earth, end of fight | one each 0.35 to 0.4 s | 12 to 14 |
| Whole tally, first word to last | same | under 3 s | 100 |
| Stage dims, the body stays, numbers land over it, gone | Mystara, end of boss | under 2 s | 65 |
| Camera pulls back over a map, then dives at the next place | Red Earth | 0.6 s each way | 21 |
| Two halves of a picture close from the sides | Red Earth, before GAME OVER | about 1.3 s | 45 |
| Digits land one at a time, big then down to size | Red Earth password | ten in 0.65 s | 2 each |

- Red Earth's start words also flicker between two colors. Do not copy that: his rule is that nothing flashes.
- Mystara reuses shop pictures with new colors and a different keeper. Five shops look like two drawn rooms (judged by eye).

Sources: Red Earth `DAjc39PZGZE` (2:27, 2:35, 3:31, 1:20) and `7psCpVwwDoU`; Mystara `E76yFFX27Bg` (15:01, 14:05, 20:43, 26:22,
33:42, 38:07).

## 6. For the password job (Part 3 of the old handoff)

Seen in `7psCpVwwDoU` and `hsEcLJXAEYA`:

- Ten digits. All four passwords I read use only 1 to 6, and the entry box draws six buttons, 1 2 3 over 4 5 6. You press the
  button and the one on screen sinks.
- It is asked for on the character select: YES or NO, then ten question marks in two rows of five, then OK in the same box.
- It is handed out on the continue screen, beside the beaten fighter.
- Six choices, ten places, is about 60 million passwords. That is enough for a seed, not for a loadout.
- Not known: exactly what it stores, and why some cheat codes show small pictures between the digits.

## 7. How to step through footage

Open a YouTube video in the built-in browser and mute it at once. `javascript_tool` can then seek and draw frames onto a canvas,
and a screenshot of that canvas is a contact sheet. **It runs on his computer, so tell him first and keep it short.** The cloud
browser stays off his computer but has no script tool, only screenshots.

```js
window.V=()=>document.querySelector('video');
window.P=()=>document.getElementById('movie_player');
window.seek=async t=>{const v=V();v.pause();await new Promise(r=>{v.addEventListener('seeked',r,{once:true});v.currentTime=t;setTimeout(r,8000)});await new Promise(r=>setTimeout(r,150))};
window.sheet=async(times,cols,cw)=>{const v=V(),ch=Math.round(cw*3/4);document.getElementById('ovl')?.remove();const o=document.createElement('canvas');o.id='ovl';o.width=cols*cw;o.height=Math.ceil(times.length/cols)*ch;o.style.cssText='position:fixed;left:0;top:0;z-index:2147483647';const g=o.getContext('2d');for(let i=0;i<times.length;i++){await seek(times[i]);const x=(i%cols)*cw,y=Math.floor(i/cols)*ch;g.drawImage(v,x,y,cw-2,ch-2);g.fillStyle='#ff0';g.font='bold 11px sans-serif';g.fillText(times[i].toFixed(2),x+3,y+11)}document.body.appendChild(o)};
// next video without losing these functions: P().mute(); P().loadVideoById('ID')
// 35 frames across a video:                  await sheet(Array.from({length:35},(_,i)=>1+i*V().duration/36),7,146)
// every 3rd frame from 147.75 s:              await sheet(Array.from({length:30},(_,i)=>147.75+i*3/60),6,170)
```

Wait for ads to finish before calling `sheet`, or you will draw the ad.
