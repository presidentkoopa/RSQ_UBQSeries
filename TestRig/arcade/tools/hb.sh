# hb.sh name secs "extra" : the room, hand board; errors only, then its own lines
L=30 EVERY=${EVERY:-2} RES=${RES:-900} /home/claude/work/mc.sh $1 $2 "$3" >/dev/null 2>&1; grep -A3 "zs\" line\|zs, line\|VM exec\|hand board\|hand to\|tiles,\|sends you\|Unknown" /home/claude/rigdata/logs/$1.log | grep -v "GL_\|^--" | cut -c1-170 | tail -${T:-24}
