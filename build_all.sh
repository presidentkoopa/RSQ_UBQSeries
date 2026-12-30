#!/bin/sh
# build_all.sh -- pack every mod into pk3/ from the folders beside it.
# Needs `zip`. Each folder keeps its own original build script too (DistanceGrab: build.ps1;
# ShieldSaw, TacticalRig, SlowMo: build.sh); this does the same packing
# in one go on any machine with a shell. Include lists match those scripts exactly.
set -e
# Player-facing pk3 names (2026-10-28, the owner): RSQ_ everywhere, no "Badass". Old names to delete
# from a load order: UltraBadassQuestSaber.pk3 (now RSQ_Saber), UltraBadassShieldSaw.pk3 (RSQ_ShieldSaw),
# RSQ_TopHPBars.pk3 and RSQ_HPBars.pk3 (both now RSQ_VisualRewards, 2026-11-03), Gameplay_GB_VR_Offhand_Patch.0.10.6.pk3 (RSQ_GunBonsaiVR).
HUB="$(cd "$(dirname "$0")" && pwd)"
OUT="$HUB/pk3"
mkdir -p "$OUT"
# THE SHARED CORE (tools/core/stamp.py: the hand sync, ONE STANDARD THROW and the rest), as build_all.py: no pk3 is
# built while a stamped copy differs from its master
python3 "$HUB/tools/core/stamp.py" --check || { echo "not built: the shared core has drifted (see above)"; exit 1; }

# DistanceGrab: an EXPLICIT include list (see their build.ps1 for why:
# a stray file in a pk3 root can shadow a real lump).
pack_list() {   # <folder> <pk3 name> <model dir>
	cd "$HUB/$1"
	rm -f "$OUT/$2"
	F=""
	for f in zscript.txt MAPINFO.txt CVARINFO.txt TRNSLATE.txt KEYCONF.txt MENUDEF.txt MODELDEF.txt SNDINFO.txt MASSDEF.txt ANIMDEFS.txt TEXTURES.txt GLDEFS.txt RSQTRFIT.txt RSQTRLAY.txt CREDITS.txt README.md; do
		[ -e "$f" ] && F="$F $f"
	done
	for d in zscript graphics sprites sounds "$3"; do
		[ -d "$d" ] && F="$F $d"
	done
	zip -q -r -X "$OUT/$2" $F
	echo "built pk3/$2"
}
pack_list DistanceGrab RSQ_DistanceGrab.pk3 models/rsqdg
pack_list TacticalRig  RSQ_TacticalRig.pk3  models/rsqtr
pack_list SlowMo       RSQ_SlowMo.pk3       models/rsqsm

# Avatar: RSQ Tactical Rig with the whole body laid over it. Lumps both have are merged, which zip cannot do,
# so this one pack is built by the Python script (its 'over' mode).
python3 "$HUB/tools/build_all.py" Avatar
python3 "$HUB/Avatar/tools/fits_pack.py" "$HUB/pk3/RSQ_Avatar_Skins.pk3"

# ShieldSaw: everything but docs, tools, scripts, the handoff and git files (its build.sh).
# README.md ships: it carries the credits.
cd "$HUB/ShieldSaw"
rm -f "$OUT/RSQ_ShieldSaw.pk3"
zip -q -r -X "$OUT/RSQ_ShieldSaw.pk3" . -x 'docs/*' 'tools/*' '*.sh' '.gitignore' 'HANDOFF.md' 'README_draft.md'
echo "built pk3/RSQ_ShieldSaw.pk3"

# QuestSaber: everything but docs.
cd "$HUB/QuestSaber"
rm -f "$OUT/RSQ_Saber.pk3"
zip -q -r -X "$OUT/RSQ_Saber.pk3" . -x 'docs/*' '.gitignore' 'README_draft.md'
echo "built pk3/RSQ_Saber.pk3"

# LaserSight: its explicit include list (its build.sh); tools/ and docs/ stay out.
cd "$HUB/LaserSight"
rm -f "$OUT/RSQ_LaserSight.pk3"
zip -q -r -X "$OUT/RSQ_LaserSight.pk3" zscript.txt MAPINFO.txt CVARINFO.txt KEYCONF.txt MENUDEF.txt MODELDEF.txt CREDITS.txt README.md language.rstips \
	VOXELDEF.txt VOXELDEF.halo VOXELDEF.sets MODELDEF.rods TEXTURES.rsqls GLDEFS.rsqls ANIMDEFS.txt zscript sprites graphics models/rsqls shaders
echo "built pk3/RSQ_LaserSight.pk3"

# Grapple: its explicit include list (jp_original/ is source material and does not ship).
cd "$HUB/Grapple"
rm -f "$OUT/RSQ_Grapple.pk3"
zip -q -r -X "$OUT/RSQ_Grapple.pk3" zscript.txt MAPINFO.txt CVARINFO.txt KEYCONF.txt MENUDEF.txt SNDINFO.txt TRNSLATE.txt CREDITS.txt README.md zscript sprites sounds
echo "built pk3/RSQ_Grapple.pk3"

# VisualRewards (was TopHPBars, RSQ_HPBars.pk3, until 2026-11-03): the mod lives in pk3/ (its bar art is generated from
# coldcite's originals by tools/gen_art.py). HP bars, damage numbers, level-up displays and Kill Rewards.
cd "$HUB/VisualRewards"
rm -f "$OUT/RSQ_VisualRewards.pk3"
(cd pk3 && zip -q -r -X "$OUT/RSQ_VisualRewards.pk3" .)
zip -q -X "$OUT/RSQ_VisualRewards.pk3" README.md
echo "built pk3/RSQ_VisualRewards.pk3"

# Score: its explicit include list (its build.sh).
cd "$HUB/Score"
rm -f "$OUT/RSQ_Score.pk3"
zip -q -r -X "$OUT/RSQ_Score.pk3" zscript.txt MAPINFO.txt CVARINFO.txt SNDINFO.txt TEXTCOLO.txt TRNSLATE.txt MENUDEF.txt RSSCFON.fon2 RSSCFN2.fon2 CREDITS.md README.md zscript sounds graphics sprites MODELDEF.txt models 2>/dev/null
echo "built pk3/RSQ_Score.pk3"

# Miniboss: its explicit include list (original/ is Tartlman's mod, source material only).
cd "$HUB/Miniboss"
rm -f "$OUT/RSQ_Miniboss.pk3"
zip -q -r -X "$OUT/RSQ_Miniboss.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt CREDITS.txt README.md MODELDEF.txt VOXELDEF.txt TRNSLATE.txt SNDINFO.txt KEYCONF.txt DECORATE CVARINFO.ldlite MENUDEF.ldlite SNDINFO.ldlite LANGUAGE.ldlite GLDEFS.ldlite CREDITS.ldlite zscript graphics models sprites voxels decorate filter sounds
echo "built pk3/RSQ_Miniboss.pk3"

# Whip: a simulated bullwhip; its explicit include list (tools/ stays out).
cd "$HUB/Whip"
rm -f "$OUT/RSQ_Whip.pk3"
zip -q -r -X "$OUT/RSQ_Whip.pk3" zscript.txt MAPINFO.txt CVARINFO.txt KEYCONF.txt MENUDEF.txt SNDINFO.txt MODELDEF.txt GLDEFS.txt RSQAVHND.txt CREDITS.txt README.md zscript sounds models sprites
echo "built pk3/RSQ_Whip.pk3"

# Wheel: REMA's weapon wheel; its explicit include list (tools/ and the work queue stay out).
cd "$HUB/Wheel"
rm -f "$OUT/RS_Wheel.pk3"
zip -q -r -X "$OUT/RS_Wheel.pk3" zscript.txt MAPINFO.txt CVARINFO.txt KEYCONF MENUDEF.txt SNDINFO.txt MODELDEF.txt TEXTURES.txt WRPALS.txt WRFONTS.txt WRSETS.txt CREDITS.txt README.md language.rstips zscript sounds models sprites graphics
echo "built pk3/RS_Wheel.pk3"

# Gadgets: the tools you hold, throw and put down; its explicit include list (tools/ stays out).
cd "$HUB/Gadgets"
rm -f "$OUT/RSQ_Gadgets.pk3"
zip -q -r -X "$OUT/RSQ_Gadgets.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt KEYCONF.txt SNDINFO.txt MODELDEF.txt MODELDEF.forged RSQAVHND.txt GLDEFS.txt GLDEFS.forged GLDEFS.looks GLDEFS.holo MODELDEF.holo TEXTURES.txt TEXTURES.looks CREDITS.txt README.md language.rstips zscript shaders models sprites sounds graphics
echo "built pk3/RSQ_Gadgets.pk3"

# GunCards: the cards on the guns (moved out of Wheel 2026-10-31); its explicit include list (tools/ stays out).
cd "$HUB/GunCards"
rm -f "$OUT/RSQ_GunCards.pk3"
zip -q -r -X "$OUT/RSQ_GunCards.pk3" zscript.txt MAPINFO.txt CVARINFO.txt KEYCONF.txt MENUDEF.txt MODELDEF.txt TEXTURES.txt GLDEFS.txt VOXELDEF.txt CREDITS.txt README.md language.rstips zscript models sprites graphics graphics voxels shaders
echo "built pk3/RSQ_GunCards.pk3"
# (Gun Cards' off-hand small card on another pack's guns ships in that pack: BD22 VR Reloaded, RSQ Grenade; 2026-11-16,
# GunCards/tools/gen_modelcard.py. The RSQ_GunCards_<pack>.pk3 bridges are gone.)

# (Gestures: retired 2026-11-05; Accessibility, which took its reader, removed 2026-11-27. Old pk3 to delete from a load
# order: RSQ_Accessibility.pk3.)

# Grenade: the VR hand grenade (its own on plain Doom; stands down for Brutal Doom VR's) and the series' barrels
# (TRNSLATE.txt: the barrel's hot blink; sprites/rsqgn/barrel/ goes in with sprites, recursively); tools/ stays out.
cd "$HUB/Grenade"
rm -f "$OUT/RSQ_Grenade.pk3"
zip -q -r -X "$OUT/RSQ_Grenade.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt KEYCONF.txt MODELDEF.txt MODELDEF.kinds.txt MODELDEF.guncards.txt RSQGCOFF.txt SNDINFO.txt TRNSLATE.txt DECALDEF.txt CREDITS.txt README.md zscript models sounds sprites graphics
echo "built pk3/RSQ_Grenade.pk3"

# Melee: fighting with your body (the punch and gloves, Slappers Only, Guard, Hadouken, Wall Splat, Heavy Hands, the
# gun-butt shove, the Headlock); its explicit include list.
cd "$HUB/Melee"
rm -f "$OUT/RSQ_Melee.pk3"
zip -q -r -X "$OUT/RSQ_Melee.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt SNDINFO.txt LANGUAGE.txt CREDITS.txt README.md zscript models sounds sprites credits
echo "built pk3/RSQ_Melee.pk3"

# GlowInTheDark: the owner's Glow In The Dark 1.1 rebuilt in ZScript; original/, docs/ and tools/ stay out.
cd "$HUB/GlowInTheDark"
rm -f "$OUT/RSQ_GlowInTheDark.pk3"
zip -q -r -X "$OUT/RSQ_GlowInTheDark.pk3" zscript.txt MAPINFO.txt CVARINFO.txt CVARINFO.ddz MENUDEF.txt MENUDEF.ddz KEYCONF.txt GLDEFS.txt CREDITS.txt README.md zscript sprites DarkDoomZ
echo "built pk3/RSQ_GlowInTheDark.pk3"

# FlashFlare (RSQ FnF): the road flare and the flashlight; docs/ and tools/ stay out.
cd "$HUB/FlashFlare"
rm -f "$OUT/RSQ_FnF.pk3"
F=""
for f in zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt SNDINFO.txt CREDITS.txt README.md CREDITS.txt VOXELDEF.txt MODELDEF.torch RSQAVHND.txt zscript models sprites graphics voxels sounds; do
	[ -e "$f" ] && F="$F $f"
done
zip -q -r -X "$OUT/RSQ_FnF.pk3" $F
echo "built pk3/RSQ_FnF.pk3"

# Controls: RSQ Controls (2026-11-27), How To Play and RSQoopaControls; its console script RSQoopaControls.cfg goes BESIDE
# the pk3, not in it (the console's exec reads a file on disk), as tools/build_all.py has it (CFG_BESIDE).
cd "$HUB/Controls"
rm -f "$OUT/RSQ_Controls.pk3"
zip -q -r -X "$OUT/RSQ_Controls.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt README.md CREDITS.txt VOXELDEF.txt zscript maps voxels sprites textures flats
echo "built pk3/RSQ_Controls.pk3"

# Companion: a second marine in RSQ Avatar's body (2026-12-23); its explicit include list (tools/ and docs/ stay out).
cd "$HUB/Companion"
rm -f "$OUT/RSQ_Companion.pk3"
zip -q -r -X "$OUT/RSQ_Companion.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt MODELDEF.gun MODELDEF.lamp MODELDEF.wrist MODELDEF.std RSQCOSTD.txt MODELDEF.sets RSQCOSET.txt ANIMDEFS.txt TEXTURES.txt RQCMOVES.txt SNDINFO.txt CREDITS.txt README.md language.rstips zscript models sprites graphics sounds
echo "built pk3/RSQ_Companion.pk3"

# Portal Gun: its own build.sh packs it
sh "$HUB/PortalGun/build.sh" && mv "$HUB/PortalGun/RSQ_PortalGun.pk3" "$OUT/RSQ_PortalGun.pk3"

# Arcade Systems: its own build.sh checks every word a player reads (tools/arcade/words.py), then packs
sh "$HUB/ArcadeSystems/build.sh" && mv "$HUB/ArcadeSystems/RSQ_ArcadeSystems.pk3" "$OUT/RSQ_ArcadeSystems.pk3"

# Graveyard: m8f's Graveyards (GPLv3), RSQ Edition (presidentkoopa's changes); the folder ships, its licence
# (copying.txt), credits.txt and README.md included; tools/ (rig probes, generators), add-ons/ and docs/ (the README's
# GIFs) stay out, as tools/build_all.py has them (check 11-16 GY12).
cd "$HUB/Graveyard"
rm -f "$OUT/RSQ_Graveyard.pk3"
zip -q -r -X "$OUT/RSQ_Graveyard.pk3" . -x '.gitignore' 'tools/*' 'add-ons/*' 'docs/*'
echo "built pk3/RSQ_Graveyard.pk3"

# Ballistics: its own build.sh packs RSQ_Ballistics.pk3 (with the Doom 2 material list for the
# bullet holes, for play without the lighting packs; Ballistics/README.md "Limits").
OUT="$OUT" sh "$HUB/Ballistics/build.sh"

# RSQ_GunBonsaiVR (the Gun Bonsai Offhand VR patch): everything but the build script, notes, the old readme.txt, tools and git files (its build.ps1).
# Gun Bonsai 0.10.6 (ToxicFrog) is in the folder: one mod, loaded alone.
cd "$HUB/GunBonsaiOffhandVR"
rm -f "$OUT/RSQ_GunBonsaiVR.pk3"
zip -q -r -X "$OUT/RSQ_GunBonsaiVR.pk3" . -x '.git*' 'build.ps1' 'NOTES.md' 'readme.txt' 'tools/*' 'docs/*' '*.pk3'
echo "built pk3/RSQ_GunBonsaiVR.pk3"

# RSQ_BDXMTiers_<Colour> (the painted colour art for RSQ Monsters, one pk3 per colour, 2026-11-13): tools/build_monster_art.py
# (a zip holds 65,535 entries and GitHub 100 MB a file; it checks both and writes each colour's GLDEFS brightmaps).
cd "$HUB"
python3 tools/build_monster_art.py

# packs no longer in use go to OLD/, so pk3/ holds only what is current (owner 2026-12-25; tools/build_all.py has the same list)
mkdir -p "$HUB/OLD"
for n in GlowInTheDark TextureLights Melee ShieldSaw TacticalRig GunCards; do
	if [ -f "$OUT/RSQ_$n.pk3" ]; then mv "$OUT/RSQ_$n.pk3" "$HUB/OLD/"; fi
done
