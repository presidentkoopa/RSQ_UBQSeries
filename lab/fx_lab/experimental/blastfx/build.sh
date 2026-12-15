#!/bin/bash
# Builds RSQ_BlastFX_EXPERIMENTAL.pk3 from src/pk3 (GLDEFS regenerated first). Writes the pk3 one folder up from src/.
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="$(dirname "$SRC")/RSQ_BlastFX_EXPERIMENTAL.pk3"
python3 "$SRC/tools/gen_gldefs.py" "$SRC/pk3"
TMP="$OUT.tmp"
rm -f "$TMP"
(cd "$SRC/pk3" && zip -q -r -X "$TMP" .)
mv -f "$TMP" "$OUT"
echo "built $OUT ($(stat -c %s "$OUT") bytes)"
