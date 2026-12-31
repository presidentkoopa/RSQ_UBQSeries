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

## Where it was left

On `lanes/companion_map` (branch `companion-engine-hands`) and in the installed pk3s:

- every wall board was rewritten in plain words and redrawn (`c1739421c8`, `16c87e7d6b`)
- YOUR BODY's grip-and-trigger step was removed (`8ec2bd6011`)
- RSQ Companion takes Pad A as the main grip (`fbc1aa4f00`); the installed RSQ_Avatar.pk3 does too, in the pk3 only
- an on-screen message was added and taken out again

Not finished: YOUR COMPANION's pointing and fist-bump steps were being removed and a skip made from its floor pad.
That build failed its check (`classes.zs` SkipTick) and was **not installed**; the change sits uncommitted in the lane.

The owner's verdict above stands: the Tutorial does not teach.
