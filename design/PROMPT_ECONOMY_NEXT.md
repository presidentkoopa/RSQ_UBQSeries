# Prompt for the next lane: the series economy after the headset test

You are picking up the RSQ UBQ Series ("Doom Arcade VR", QuestZDoom 17.3) economy. The economy, a map pack scanner and
miniboss counts sized by the pack were built on 2026-12-19 and are on by default. The owner is testing them in VR.
**Your first job is his test report**, not new features.

## Read first

1. `design/HANDOFF_ECONOMY_NEXT.md` in `presidentkoopa/rsq_ubqseries`: what is built, every setting and default, what
   was measured, what is open, how the owner works, the environment. Read all of it.
2. `design/ECONOMY.md`: the economy from code. Sections 7 (bugs), 9 (the scanner) and 10-11 (what was built).
3. `design/PACKS_SCANNED_2026-12-19.md`: his map library read from the files.
4. `CHANGELOG.md`, the 2026-12-19 entries.

Where a document and the code disagree, the code wins; say so.

## Then

1. **Ask the owner what he found in the headset.** One plain question, on its own, with no proposals attached. If he has
   specific maps or packs that felt wrong, read those files first with `tools/packscan/packscan.py` and the in-game
   "Print Map Set Scan" output before you touch a number.
2. Tie every fix to the economy in `ECONOMY.md`. Don't hand back quick fixes that make one number look nicer.
3. When a decision is his, ask it with the multiple-choice tool: options with numbers, a recommendation first, the
   question on its own at the end of your message.
4. After his report, the open items in the handoff's section 4 are yours to propose, starting with the player-visible
   "Boss" sweep (his terms are **miniboss** and **Big Boss**).

## Rules

- Never start subagents or parallel agents without asking the owner first: say how many, what each does and roughly how
  much usage. Wait for a clear yes.
- Commit as `git -c user.name="Claude" -c user.email="noreply@anthropic.com"`, push to main with
  `-c push.negotiate=true`. Fetch and fast-forward before every commit and before any version bump: other lanes push
  to both repos all day.
- In BD22 VR Reloaded `*.pk3` is gitignored: `git add -f` the release and REMA pk3s.
- Build every changed pk3, boot it in the owner's load order on the rig (`tools/rig/economy/`), and only then deliver it
  to `C:\Users\Command\Desktop\TEST`. Never write to the rotation folder; it and `E:\DOOMWork` are read-only.
- Ask the owner where a file is. Never send folder-permission prompts on guesses.
- Read data from files before running anything. Measure what matters once; no before/after runs for every change.
- Update README tables, menu tooltips (`tools/rsmenu/menutool.py tips <Mod>`), `CHANGELOG.md` and `ECONOMY.md` with
  every change.
- American spelling in everything a player sees. Every design must work with two motion controllers.
- Don't say "Expanded" to the owner; say what the setting does. Never say "regular Boss".
- Tell the owner what you find as you find it.
