#!/bin/sh
# gen_cvkeep.sh <PREFIX> <out.zs> -- writes a series mod's copy of the kept cvar objects (cvkeep_template.zs).
# #include it in the mod's zscript.txt; then <PREFIX>_CvKeep.Find(n) / .Get(n, p) replace CVar.FindCVar(n) / CVar.GetCVar(n, p).
sed "s/@P@/$1/g" "$(dirname "$0")/cvkeep_template.zs" > "$2" && echo "wrote $2 ($1_CvKeep)"
