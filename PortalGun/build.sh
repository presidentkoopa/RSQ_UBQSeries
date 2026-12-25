#!/bin/sh
# build.sh -- pack RSQ_PortalGun.pk3 (an explicit list; tools/ stays out)
cd "$(dirname "$0")" && rm -f RSQ_PortalGun.pk3 && zip -q -r -X RSQ_PortalGun.pk3 $(ls -d *.txt GLDEFS.* MODELDEF.* 2>/dev/null | sort -u) $(ls -d README.md language.rstips graphics 2>/dev/null) zscript shaders models sounds && echo "built RSQ_PortalGun.pk3"
