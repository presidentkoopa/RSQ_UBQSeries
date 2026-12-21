# Prompt for the next lane: the series economy

You are picking up the RSQ UBQ Series ("Doom Arcade VR", QuestZDoom 17.3) economy. The economy, a map pack scanner and
miniboss counts sized by the pack were built on 2026-12-19, resized on 2026-12-21, and are on by default.
**Work balance out from the code and the map files and act on it.** Don't open by asking the owner how it felt (12-21:
"this is a math thing, not an emotional one"); if he volunteers a report, use it.

## Read first

1. `design/HANDOFF_ECONOMY_NEXT.md` in `presidentkoopa/rsq_ubqseries`: what is built, every setting and default, what
   was measured, what is open, how the owner works, the environment. Read all of it.
2. `design/ECONOMY.md`: the economy from code. Sections 7 (bugs), 9 (the scanner) and 10-12 (what was built).
3. `design/PACKS_SCANNED_2026-12-19.md`: his map library read from the files.
4. `CHANGELOG.md`, from 2026-12-19 on.

Where a document and the code disagree, the code wins; say so.

## Then

1. **Run the numbers first:** `tools/econmodel/econmodel.py` (what a run of any pack pays), then the rig's `run` probe
   (plays a whole map out) before and after a change. If he names a map or pack that felt wrong, read its files with
   `tools/packscan/packscan.py` before you touch a number.
2. Tie every fix to the economy in `ECONOMY.md`. Don't hand back quick fixes that make one number look nicer.
3. When a decision is his, ask it with the multiple-choice tool: options with numbers, a recommendation first, the
   question on its own at the end of your message.
4. The open items in the handoff (its update at the top, then section 4) are yours to propose, starting with the player-visible
   "Boss" sweep (his terms are **miniboss** and **Big Boss**).

## Rules

- Never start subagents or parallel agents without asking the owner first: say how many, what each does and roughly how
  much usage. Wait for a clear yes.
- Commit as `git -c user.name="Claude" -c user.email="noreply@anthropic.com"`, push to the branch `structure-lane`, not `main`, with
  `-c push.negotiate=true`. Fetch and fast-forward before every commit and before any version bump: other lanes push
  to both repos all day.
- In BD22 VR Reloaded `*.pk3` is gitignored: `git add -f` the release and REMA pk3s.
- Build every changed pk3, boot it in the owner's load order on the rig (`tools/rig/economy/`), and only then deliver it
  to `C:\Users\Command\Desktop\RSQTEST` (one copy of each file; replace the one there). Never write to the rotation folder; it and `E:\DOOMWork` are read-only.
- Ask the owner where a file is. Never send folder-permission prompts on guesses.
- Read data from files before running anything. Measure what matters once; no before/after runs for every change.
- Update README tables, menu tooltips (`tools/rsmenu/menutool.py tips <Mod>`), `CHANGELOG.md` and `ECONOMY.md` with
  every change.
- American spelling in everything a player sees. Every design must work with two motion controllers.
- Don't say "Expanded" to the owner; say what the setting does. Never say "regular Boss".
- Tell the owner what you find as you find it.
