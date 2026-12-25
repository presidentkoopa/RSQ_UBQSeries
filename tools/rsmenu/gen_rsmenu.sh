#!/bin/sh
# gen_rsmenu.sh -- writes every series mod's copy of rsmenu_template.zs under its own prefix.
# Run from anywhere; edit the template, never a copy. menutool.py check verifies the MENUDEF side.
H="$(cd "$(dirname "$0")/../.." && pwd)"
T="$H/tools/rsmenu/rsmenu_template.zs"
gen() {   # <prefix> <path in the hub>
	mkdir -p "$(dirname "$H/$2")"
	sed "s/@P@/$1/g" "$T" > "$H/$2" && echo "wrote $2 ($1)"
}
gen UBQS   QuestSaber/zscript/ubqs_rsmenu.zs
gen SSQ    ShieldSaw/zscript/ssq/rsmenu.zs
gen RSQDG  DistanceGrab/zscript/rsqdg/rsmenu.zs
gen RSQTR  TacticalRig/zscript/rsqtr/rsmenu.zs
gen RSQAV  Avatar/zscript/rsqav/rsmenu.zs
gen RSQSM  SlowMo/zscript/rsqsm/rsmenu.zs
gen RSQLS  LaserSight/zscript/rsqls/rsmenu.zs
gen RSQGR  Grapple/zscript/rsqgr/rsmenu.zs
gen RSQTHP VisualRewards/pk3/zscript/rsqthp/rsmenu.zs
gen RSQSC  Score/zscript/rsscore/rsmenu.zs
gen RSQMB  Miniboss/zscript/rsqmb/rsmenu.zs
gen RSQGBV GunBonsaiOffhandVR/rsq/zscript/rsmenu.zs
gen RSQWH  Wheel/zscript/wheel/rsmenu.zs
gen RSQWP  Whip/zscript/rsqwp/rsmenu.zs
gen RSQGA  Gadgets/zscript/rsqga/rsmenu.zs
gen RSQGC  GunCards/zscript/rsqgc/rsmenu.zs
gen RSQGN  Grenade/zscript/rsqgn/rsmenu.zs
gen RSQML  Melee/zscript/rsqml/rsmenu.zs
gen RSQPG  PortalGun/zscript/rsqpg/rsmenu.zs
gen RSQFF  FlashFlare/zscript/rsqff/rsmenu.zs
gen RSQGD  GlowInTheDark/zscript/rsqgd/rsmenu.zs
gen RSQGD  lab/fx_lab/experimental/gitd_experimental/zscript/rsqgd/rsmenu.zs   # the build that ships as RSQ_GlowInTheDark.pk3
gen RSQGY  Graveyard/zscript/rsqgy/rsmenu.zs
gen RSQBL  Ballistics/zscript/rsqbl/rsmenu.zs
gen RSQCT  Controls/zscript/rsqct/rsmenu.zs
gen RSQMN  Monsters/zscript/monsters/RSQ_MonsterMenu.zs
gen RSQGO  Gore/zscript/rsqgo/rsmenu.zs
gen RSQFXG lab/fx_lab/experimental/fxguns/zscript/rsqfxg_rsmenu.zs
gen RSQFXH lab/fx_lab/experimental/fxhits/zscript/rsqfxh/rsmenu.zs
gen RSENV  Environment/zscript/rsenv/rsmenu.zs
gen RSDR   Droplets/zscript/rsdr/rsmenu.zs
gen RSTL   TextureLights/zscript/rstl/rsmenu.zs
gen RSQPL  PlayLog/zscript/rsqpl/rsmenu.zs
gen RSQAS  ArcadeSystems/zscript/rsqas/rsmenu.zs
gen RSQCO  Companion/zscript/rsqco/rsmenu.zs
# the weapon sets (their pages' Class <P>_SeriesMenu is built on <P>_TipMenu): src/ is the build's source, the set's
# folder root is its pack tree (tools/build.py copies src/ there); Vanilla+ ships from its build tree only
gen WOSB   weaponsets/WoS_Reloaded/src/zscript/wos/rsmenu.zs
gen WOSB   weaponsets/WoS_Reloaded/zscript/wos/rsmenu.zs
gen GNRCB  weaponsets/GNRC_Reloaded/src/zscript/gnrc/rsmenu.zs
gen GNRCB  weaponsets/GNRC_Reloaded/zscript/gnrc/rsmenu.zs
gen RSVPB  weaponsets/VanillaPlus/src/zscript/rsvp/rsmenu.zs
