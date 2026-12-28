#!/bin/sh
# build_all.sh <RSQ_GlowInTheDark_EXPERIMENTAL.pk3> <out dir> <doom.wad> <doom2.wad> <file listing the owner's mods, one path a line> [the series' pk3 folder]
# THE FIELD's whole build (TEST BUILD): the merged shaders and material lines into both packs, the mods' sprites and
# skins, then both pk3s into <out dir>. The list's monster and weapon mods get the thing shader; every other pack in it
# is only read for the names it already gives a shader to, and so is every pack of the series' pk3 folder (the tier
# packs' monsters have a shader each).
set -e
here="$(cd "$(dirname "$0")" && pwd)"; tl="$here/../.."
gitd="$1"; out="$2"; w1="$3"; w2="$4"; list="$5"; series="$6"
python3 "$here/build_field.py" "$gitd" "$out/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3" "$w1" "$w2"
mods=$(grep -iE "legendoom|brutal22|BD22_VR|XMVE|LegionOfBones" "$list" | tr '\n' ' ')
skip=$(grep -viE "legendoom|brutal22|BD22_VR|XMVE|LegionOfBones|TextureLights|GlowInTheDark" "$list" | tr '\n' ' ')
# (the Babel monsters themselves are plain sprites in RSQ_BabelTiers_Common: they get the thing shader like any mod's)
[ -n "$series" ] && skip="$skip $(ls "$series"/*.pk3 | grep -viE 'TextureLights|GlowInTheDark|BabelTiers_Common' | tr '\n' ' ')"
[ -n "$series" ] && [ -f "$series/RSQ_BabelTiers_Common.pk3" ] && mods="$mods $series/RSQ_BabelTiers_Common.pk3"
python3 "$here/build_things.py" --skip $skip "$out/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3" --mods $mods
[ -n "$series" ] && python3 "$here/build_tiers.py" "$series" "$out/RSQ_TierLights_BDXM_FIELD_EXPERIMENTAL.pk3"      # (merge_tiers.py starts faster; whether it draws slower is not settled: ENGINE_COST_RULEBOOK.md, 5)
# (then merge_tiers.py, then split_tiers.py: ONE LIST A TIER SET since 2026-12-22. RSQ_TierLights_BDXM_FIELD_EXPERIMENTAL.pk3 is the BDXM tiers' list and
#  RSQ_TierLights_Babel_FIELD_EXPERIMENTAL.pk3 the Babel tiers'; a player loads the one that goes with his tier packs)
# (after merge_packs.py, the merged pack unpacked: merge_programs.py <folder>, ten world programs -> four; FIELD_HANDOFF.md, "The exact test")
# (LAST, on the same folder: engine_neon.py <folder>. RS_Engine draws the neon itself; without this step it would show both)
python3 "$here/build_world.py" "$out/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3" "$list" $WORLD_EXTRA      # WORLD_EXTRA: maps (wads) and packs not in the list
(cd "$tl" && sh build.sh && mv RSQ_TextureLights.pk3 "$out/RSQ_TextureLights_FIELD_EXPERIMENTAL.pk3")
ls -la "$out"/RSQ_*FIELD*.pk3
