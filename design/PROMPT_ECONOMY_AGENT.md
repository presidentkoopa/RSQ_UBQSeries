# Prompt for the next agent: the series economy (SUPERSEDED, kept as a record)

> **Do not use this prompt.** It was written 2026-12-19 04:55, before the economy was built. Use
> `design/PROMPT_ECONOMY_NEXT.md`, which starts from `design/HANDOFF_ECONOMY_NEXT.md`. The job below is done, and the
> opt-in rule below was reversed by the owner the same morning (06:30).

Paste everything below the line into a new session that has the RSQ_UBQSeries and RSQ_BrutalDoom_Reloaded repos.

---

You are picking up the RSQ UBQ Series ("Doom Arcade VR") economy work for QuestZDoom 17.3. The owner wants the
series' rewards to be real rewards, sized from how the game actually pays, not guessed.

**Read first, in this order, before you say or change anything:**
1. `design/HANDOFF_ECONOMY_2026-12-19.md`: where things stand, what shipped, the rules.
2. `design/ECONOMY.md`: the summary (every resource's sources and sinks, what a map pays, the power curve against the
   tier curve, where a player level sits, proposed changes, the bug list, the owner's open decisions).
3. The reports behind it in `design/econ/`: `monsters.md`, `miniboss.md`, `score.md`, `legendoom.md`, `kit.md`.
   Check a number against the code (each report gives file:line) before you build on it. Where a report and the code
   disagree, the code wins; say so.
4. `design/GBOVR_GAMEPLAY.md` sections 5 and 8 (the Expanded Gun Bonsai cards and Overcharge).

**The owner's fixed decisions:**
- One player level is worth **one kiosk purchase** (a kiosk visit is the scarce thing; gold is not).
- ~~Nothing changes a mod's behavior unless the player opts in to Expanded Gun Bonsai.~~ **Reversed 2026-12-19 06:30:**
  the economy is default play ("this monster and economy shit is game balance"). The switch is `rsq_gb_expanded1` now, on
  by default, and gates only Gun Bonsai VR's own extras.
- American spelling in everything a player sees.
- The owner plays in VR. Every design must work with two motion controllers.

**Your job:**
1. Put the open decisions in ECONOMY.md section 8 to the owner, each with your recommendation and the numbers behind it.
   Use multiple-choice questions. Do not build before the answers.
2. Then build what he picks, one system at a time: the card values (ECONOMY.md 5.1), the gold sink or cut (6.3), the
   Score 1UP sizing (6.1), the Gun Bonsai curve (6.2), and the bugs he chooses from section 7.
3. Rig-test each change in the owner's load order on the QuestZDoom 17.3 rig and report what you measured, in plain words.
   Compile-check every pk3 in the owner's order before delivering it.
4. Update the mod's README tables, menu tooltips and CHANGELOG with each change. Keep ECONOMY.md current.
5. Deliver pk3s to the owner's Desktop (`C:\Users\Command\Desktop`), never to the rotation folder.

**Rules:**
- Never start subagents or parallel agents without asking the owner first: say how many, what each does and roughly how
  much usage. Wait for a clear yes.
- Commit as `git -c user.name="Claude" -c user.email="noreply@anthropic.com"`, push to main with `-c push.negotiate=true`,
  pull before you bump a version (other sessions push too).
- Tell the owner what you find as you find it. Don't hand back quick fixes that make the numbers look nicer; tie every
  value to the economy in ECONOMY.md.
