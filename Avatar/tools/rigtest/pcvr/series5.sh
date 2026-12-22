W=/home/claude/work; O=/home/claude/rigdata/out; U=/home/claude/rsq_ubqseries/pk3; BD="/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3"
cd $W; X='wait 60; qz_lstick "0 1"; wait 60; qz_lstick "0 0"; wait 30; netevent rsqav_wallmirror; wait 40; quit'
./series_all.sh bj /home/claude/bwii/ZMC-BWIIv0.2.pk3 $O/std/bj.pk3 "wait 40; give RSQBW_MP40; use RSQBW_MP40; $X" 400
./series_all.sh simon $O/cv_stub.pk3 $O/std/simon.pk3 "wait 40; give RSCV_VampireKiller; use RSCV_VampireKiller; $X" 400
./series_all.sh mac "" $O/std/mac.pk3 "$X" 400
./series_all.sh jones /home/claude/venturous/x/Venturous_1.7.2.pk3 $O/jp.pk3 "$X" 400
MODS="Ballistics DistanceGrab Droplets Environment FXLab_Guns FXLab_Hits FnF GlowInTheDark Grapple Graveyard Grenade GunCards LaserSight Melee Miniboss Monsters Optimization PlayLog Saber Score ShieldSaw SlowMo TextureLights VisualRewards Wheel Whip" ./series_all.sh slayer "" $U/RSQ_Avatar.pk3 "$X" 400
MODS="Ballistics DistanceGrab Droplets Environment FXLab_Guns FXLab_Hits FnF GlowInTheDark Grapple Graveyard Grenade GunCards LaserSight Melee Miniboss Monsters Optimization PlayLog Saber Score ShieldSaw SlowMo TextureLights VisualRewards Wheel Whip" ./series_all.sh tacrig "" $U/RSQ_TacticalRig.pk3 "$X" 400
