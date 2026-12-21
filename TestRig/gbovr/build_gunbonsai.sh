#!/bin/bash
# TEST ONLY. Builds Gun Bonsai 0.10.6 from ToxicFrog's tagged source (MIT) for the rig: GBOVR compiles against it.
#   sh TestRig/gbovr/build_gunbonsai.sh [out.pk3]   (default /tmp/GunBonsai-0.10.6.pk3)
# Uses GunBonsaiOffhandVR/tools/zspp.py (his zspp, ported); DEBUG lines are dropped (ZSPP_ELIDE_DEBUG), HUD textures
# are not generated (a compile check and the probes don't need them).
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; ZSPP="$HERE/../../GunBonsaiOffhandVR/tools/zspp.py"
OUT="${1:-/tmp/GunBonsai-0.10.6.pk3}"; SRC=/tmp/gbsrc; PK=$(mktemp -d)
[ -d "$SRC/.git" ] || git clone -q --filter=blob:none --no-checkout https://github.com/ToxicFrog/doom-mods "$SRC"
git -C "$SRC" checkout -q gun-bonsai-0.10.6 -- gun-bonsai libtooltipmenu
cd "$SRC/gun-bonsai"
cp -r zscript.txt LANGUAGE.* MAPINFO CVARINFO SNDINFO KEYCONF MENUDEF GLDEFS BONSAIRC sprites sounds textures "$PK/"
find ca.ancilla.bonsai -name "*.zs" | while read f; do mkdir -p "$PK/$(dirname $f)"; ZSPP_ELIDE_DEBUG=1 python3 "$ZSPP" "$f" "$PK/${f%.zs}.zsc"; done
mkdir -p "$PK/ca.ancilla.bonsai/libtooltipmenu"
for f in TooltipListMenu TooltipOptionMenu Tooltips; do
  sed -E 's,TF_,TFLV_,g; s,ItemTooltip,ItemTFLV_Tooltip,g' "$SRC/libtooltipmenu/ca.ancilla.libtooltipmenu/$f.zsc" > "$PK/ca.ancilla.bonsai/libtooltipmenu/$f.zsc"
done
cp -rn "$SRC/libtooltipmenu/textures/"* "$PK/textures/" 2>/dev/null || true
rm -f "$OUT"; (cd "$PK" && zip -q -r "$OUT" .); rm -rf "$PK"; echo "built $OUT"
