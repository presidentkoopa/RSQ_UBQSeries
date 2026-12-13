# Defaults audit brief (read-only: no edits, no engine)
Repo: /home/claude/rsq_ubqseries (branch bugfix/code-read). The owner: "It's a video game. Doom, just in VR, with a
bunch of new, potentially overwhelming systems. We need to understand our default setting for each mod and make them
comfortable." The guiding statement: "Doom Arcade VR". Tone: arcade, fun, not punishing, not noisy.

For each of your mods read CVARINFO.txt (defaults), MENUDEF (what the menu shows first; preset rows written by
tools/rsmenu/presets.py, where "Standard" = the CVARINFO defaults), README.md (what each thing does) and code where a
default's effect isn't clear. List what a BRAND-NEW player meets with zero setup, sorted into:
 A. ON SCREEN / IN THE WORLD all the time (HUD pieces, words, numbers, bars, gems, markers, cards, lasers)
 B. HAPPENS TO YOU by itself (time slows, the world goes grey, view or body moved, health held, monsters arrive,
    bosses, fling, knockback, rumble, flashes, sounds)
 C. FIRES FROM A GESTURE you might do by accident (flick reload, wrist cross, punches, throws, bashes, holster grabs)
 D. VR COMFORT risks (camera moves/rotates/zooms, time-scaling of the view, strong flashes or screen tints, vignettes,
    forced movement, brightness changes)
 E. DIFFICULTY / numbers (damage, health, how hard things are by default)
For every item: the cvar(s), the default, the menu label, one line on how it lands on a first-time player, and a
recommendation: KEEP (core to the mod's fun), SOFTEN (a gentler default: say the value), OFF BY DEFAULT (opt-in),
or TEACH (fine, but the Training Room must show it). Be concrete and sparing: don't list every tuning number, only
what a player would notice. Note each mod's ONE identity feature that must stay on.
Write /home/claude/review/defaults/<Mod>.md per mod, and end with a 5-line summary of your mods' biggest comfort risks.
