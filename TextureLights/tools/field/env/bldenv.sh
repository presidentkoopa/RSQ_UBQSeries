#!/bin/sh
# bldenv.sh: the owner's own RSQ_Environment_EXPERIMENTAL.pk3 with the Living Sky's two files put in -> ./new/RSQ_Environment_FIELD_EXPERIMENTAL.pk3
w="$(cd "$(dirname "$0")" && pwd)"; out="$w/new/RSQ_Environment_FIELD_EXPERIMENTAL.pk3"
cp /mnt/user-data/uploads/__CurrentRotationDONOTDELETE/RSQ_Environment_EXPERIMENTAL.pk3 "$out" && chmod u+w "$out" && cd "$w/Env" && zip -q -X "$out" shaders/rsenv/sky.fp GLDEFS.rsenvsky && ls -la "$out"
