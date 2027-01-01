# The Tutorial is broken (2026-12-31)

The owner, 2026-12-31: **the project is completely fucked. No single room in the tutorial has what it needs to teach
anything. All the text is bullshit slop. All images are pointless and unhelpful.**

Read this before any work on the Tutorial (RSQ Controls, the map RSQCLASS, `Controls/zscript/rsqct/classes.zs`,
`tools/classroom/`).

## What was found on 2026-12-31

- **The main-hand grip cannot be read on QuestZDoom 17.3.** With RSQoopaControls the grip button is the modifier
  (`vr_secondary_button_mappings`), and while it is one it sends no key (RSQ_EngineSurvey
  `QZD_17.3/surveys/21_INPUT.md` §9.2). The mods listened for key 446. Every step that needs the main grip could never
  be done: YOUR BODY's grip-and-trigger and the finger, YOUR COMPANION's hand signs, and others. In the owner's
  layout the main-hand grip is **Pad A (+use, key 448)**.
- **Finger touch never reaches a mod on QuestZDoom 17.3.** The controllers' touch sensors are read and thrown away;
  only the thumb-rest touch gets through (survey §9.1, §9.5). No capacitive pose can be taught.
- **YOUR COMPANION had no SKIP switch**: it is built round (`stage_room`), and the switch is only made by `dress()` for
  the square rooms.
- Lesson steps ask for gestures the player cannot make, and the words on the boards were shorthand.

## Where it is now (2027-01-01)

Everything below that lay only on his PC (`lanes/companion_map`, committed or not) is merged into branch `fix/rip-course` on GitHub, with fixes to
Rip's rooms and the walls: see CHANGELOG.md, 2026-12-31 and 2027-01-01. YOUR COMPANION's skip pad is finished there. The change to the installed
RSQ_Avatar.pk3 (Pad A) is NOT in it: that was made in the pk3 only. Nobody has played it yet.

## Where it was left

On `lanes/companion_map` (branch `companion-engine-hands`) and in the installed pk3s:

- every wall board was rewritten in plain words and redrawn (`c1739421c8`, `16c87e7d6b`)
- YOUR BODY's grip-and-trigger step was removed (`8ec2bd6011`)
- RSQ Companion takes Pad A as the main grip (`fbc1aa4f00`); the installed RSQ_Avatar.pk3 does too, in the pk3 only
- an on-screen message was added and taken out again

Not finished: YOUR COMPANION's pointing and fist-bump steps were being removed and a skip made from its floor pad.
That build failed its check (`classes.zs` SkipTick) and was **not installed**; the change sits uncommitted in the lane.

The owner's verdict above stands: the Tutorial does not teach.

## Time and money wasted on 2026-12-31 (Claude)

The owner: Claude wasted his time and money on this session. What it did wrong:

- Put a message on the HUD he never asked for, instead of rewriting the wall boards he was reading. Then took it out.
- Left the boards alone the first time and said so only at the end.
- Redrew about 2,000 board pictures through the old picture system instead of saying first that the boards could be
  drawn by code (Visual Rewards already puts live words in the world; `show.zs` builds letters at runtime), and
  without saying what that would cost.
- Told him the board pictures were not in the repo without checking git (they are: `Controls/textures/class`).
- Tested only on a desktop with no headset, which cannot show whether a grip registers, and did not say so.
- Shipped builds that failed on script errors it introduced (`Plain`, `PL_SAY`, register limit, `NEXT`, `SkipTick`);
  the checks caught them before install, but each cost him time.
- Asked him which game he plays after searching the disk for it, instead of asking first.

Lesson for the next session: ask before building, say what a change costs before spending it, and do not add what was
not asked for.

## Tutorial, Avatar and Rip (owner, end of 2026-12-31)

The owner: **the Tutorial, the Avatar and Rip are completely fucked.**

Claude changed how the installed RSQ_Avatar.pk3 and RSQ_Companion.pk3 read the hands on 2026-12-31 (Pad A, key 448,
counted as the main grip in `rig.zs`, `near.zs`, `door.zs` and Companion `hands.zs`; Companion's point, pull-in and
fist-bump reaches shortened in `hands.zs` and `bump.zs`). Those changes may be part of what is broken and must be
suspected first. The pk3s as they were before that day were kept by the session that made the changes (its
`originals` folder); they were not put back, by the owner's choice.
