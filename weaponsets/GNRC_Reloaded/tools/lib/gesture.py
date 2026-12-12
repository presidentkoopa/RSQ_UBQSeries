"""Owner 2026-12-05 06:40 ("why do we shoot ourselves when we point down to shoot to reload ... does not work in bd22 at
all"; answers: a lone gun reloads on the gesture; the self-hit fixed). Two patches to BD22 VR files this set ports, the
same in WoS_Reloaded and GNRC_Reloaded (each set carries its own copy of this file):

  rsq/playerrounds.zs  A True Bullets round (RSQ_PlayerRound, and the rail round) traces its path AS the shooter, so it
                       never finds him, but it delivers its hit with LineAttack from its own spot, 2 units short of what
                       it found. Pointed down, that spot is the floor at your feet, inside your own box, and the engine's
                       hitscan started there hit you (rig 2026-12-05: 6-12 Hitscan damage, source: the player). The
                       shooter is not shootable for the length of that one LineAttack.
  rsq/flick.zs         The House of the Dead gesture (Point Off-Screen + Trigger) ran only with a gun in each hand (and a
                       lone SSG / a lone rifle's launcher); a lone gun fired instead (2.0.5h left it to the hand reload).
                       Now a lone main gun pointed off-screen with its trigger pulled reloads (role 3): a rifle's empty
                       launcher first (as before), else the gun goes into its reload and the hand reload finishes by
                       itself (the Reload button's autoWatch); one already under way is finished. Flick style unchanged.
"""

PATCHES = {
    'rsq/playerrounds.zs': [
        ("\t\t\tRSQ_PlayerRounds.SetDelivering(true);\n\t\t\tLineAttack(shotAngle, max(rangeLeft, 4.0), shotPitch, dmg, dmgType, puffType,\n"
         "\t\t\t\tlaf | LAF_ABSPOSITION | LAF_TARGETISSOURCE, null, pos.z, pos.x, pos.y);\n\t\t\tRSQ_PlayerRounds.SetDelivering(false);\n",
         "\t\t\tRSQ_PlayerRounds.SetDelivering(true);\n"
         "\t\t\tbool shootable = src.bShootable;\t// this pack (owner 2026-12-05): from inside the shooter's own box (a gun pointed\n"
         "\t\t\tsrc.bShootable = false;\t\t\t// down) this hitscan hit him: he is not shootable for this one LineAttack\n"
         "\t\t\tLineAttack(shotAngle, max(rangeLeft, 4.0), shotPitch, dmg, dmgType, puffType,\n"
         "\t\t\t\tlaf | LAF_ABSPOSITION | LAF_TARGETISSOURCE, null, pos.z, pos.x, pos.y);\n"
         "\t\t\tsrc.bShootable = shootable;\n\t\t\tRSQ_PlayerRounds.SetDelivering(false);\n", 1),
        ("\t\tRSQ_PlayerRounds.SetDelivering(true);\n\t\tLineAttack(shotAngle, 6.0, shotPitch, damage, dmgType, puffType,\n"
         "\t\t\tLAF_ABSPOSITION | LAF_TARGETISSOURCE, null, from.z, from.x, from.y);\n\t\tRSQ_PlayerRounds.SetDelivering(false);\n",
         "\t\tRSQ_PlayerRounds.SetDelivering(true);\n"
         "\t\tbool shootable = src.bShootable;\t// this pack (owner 2026-12-05): the shooter is not shootable for his own round's hit\n"
         "\t\tsrc.bShootable = false;\n"
         "\t\tLineAttack(shotAngle, 6.0, shotPitch, damage, dmgType, puffType,\n"
         "\t\t\tLAF_ABSPOSITION | LAF_TARGETISSOURCE, null, from.z, from.x, from.y);\n"
         "\t\tsrc.bShootable = shootable;\n\t\tRSQ_PlayerRounds.SetDelivering(false);\n", 1),
    ],
    'rsq/flick.zs': [
        # owner 2026-12-05 07:15 ("offhand gun point down and reload too, right? even if no gun in mainhand?"): an off-hand gun
        # with no gun in the main hand gestures whatever Dual Reload Gesture (rsq_flick) says -- that row is for a gun in each hand
        ("\t\t\tbool hotd = (live || (base && !offGun)) && Style(mo) == 0;\n",
         "\t\t\tbool hotd = (live || (base && (!offGun || !IsGun(p.ReadyWeapon)))) && Style(mo) == 0;\t// this pack: + an off-hand gun alone\n", 1),
        ("\t\t\tbool on = live && offGun;",
         "\t\t\tbool on = (live || base && !IsGun(p.ReadyWeapon)) && offGun;\t// this pack: an off-hand gun alone gestures too", 1),
        ("\t\t\t\tbool m203Only = !run && h == 0 && loneM203;\t// a lone rifle: the launcher only\n"
         "\t\t\t\trole[n][h] = run ? 1 : (m203Only ? 2 : 0);\n\t\t\t\tif (!run && !m203Only)\n",
         "\t\t\t\tbool m203Only = !run && h == 0 && loneM203;\t// a lone rifle: the launcher only\n"
         "\t\t\t\t// this pack (owner 2026-12-05: a lone gun reloads on the gesture): any lone main gun, House of the Dead style (role 3)\n"
         "\t\t\t\tbool lone = !run && h == 0 && base && !offGun && IsGun(p.ReadyWeapon) && Style(mo) == 0;\n"
         "\t\t\t\trole[n][h] = run ? 1 : (lone ? 3 : (m203Only ? 2 : 0));\n\t\t\t\tif (role[n][h] == 0)\n", 1),
        ("\t\t\tif (role[n][h] == 2)\n",
         "\t\t\tif (role[n][h] == 3)\n"
         "\t\t\t{\n"
         "\t\t\t\t// this pack: a lone main gun. A hand reload under way: finished for you. A rifle's empty launcher: loaded (the\n"
         "\t\t\t\t// press holds, firing nothing, as role 2). Else the gun into its reload, which the hand reload finishes by itself.\n"
         "\t\t\t\tlet rs = RSR_ReloadHandler.StateOf(mo);\n"
         "\t\t\t\tif (rs && rs.phase != RSR.IDLE && rs.weap == w)\n"
         "\t\t\t\t{\n"
         "\t\t\t\t\trs.autoDone = true;\n"
         "\t\t\t\t\tpressLeft[n][h] = 0;\n"
         "\t\t\t\t\tcontinue;\n"
         "\t\t\t\t}\n"
         "\t\t\t\tif (!(p.WeaponState & ready))\n"
         "\t\t\t\t\tcontinue;\n"
         "\t\t\t\tpressLeft[n][h] = 0;\n"
         "\t\t\t\tif (RSM.IsAnyRifle(w) && RSM.FlickLoad(mo, false))\n"
         "\t\t\t\t{\n"
         "\t\t\t\t\tlet hs3 = GetDefaultByType('RSQ_HotdStates').FindState(\"Hold\");\n"
         "\t\t\t\t\tif (hs3)\n"
         "\t\t\t\t\t{\n"
         "\t\t\t\t\t\tp.SetPsprite(layer, hs3, false, w);\n"
         "\t\t\t\t\t\tholding[n][h] = true;\n"
         "\t\t\t\t\t}\n"
         "\t\t\t\t\tif (CVar.GetCVar('rsq_switch_log', p).GetInt() > 0)\n"
         "\t\t\t\t\t\tConsole.Printf(\"RSQ off-screen t%d: %s alone loaded its launcher\", level.maptime, w.GetClassName());\n"
         "\t\t\t\t\tcontinue;\n"
         "\t\t\t\t}\n"
         "\t\t\t\tif (Reload(p, h))\n"
         "\t\t\t\t{\n"
         "\t\t\t\t\tautoWatch[n] = BUTTON_TICS;\t// the hand reload this starts finishes by itself (Button)\n"
         "\t\t\t\t\tif (CVar.GetCVar('rsq_switch_log', p).GetInt() > 0)\n"
         "\t\t\t\t\t\tConsole.Printf(\"RSQ off-screen t%d: %s alone reloads\", level.maptime, w.GetClassName());\n"
         "\t\t\t\t}\n"
         "\t\t\t\tcontinue;\n"
         "\t\t\t}\n"
         "\t\t\tif (role[n][h] == 2)\n", 1),
        # 2026-12-12 code read: IsGun's notGuns are BD22's class names, none of them in this pack, so the chainsaw (the base
        # gun's Reload) and the BFG (its no-op Reload) counted as guns: role 3 turned a low trigger pull into a Reload that does
        # nothing (the saw's start delayed, the BFG's held trigger eaten). They are left out by BD22's name for them (RSQ_Alias).
        ('\t\treturn w.FindState("Reload") != null;\n',
         "\t\tName bn = RSQ_Alias.BD(w);\t// this pack (2026-12-12 code read): the saw and the BFG have no magazine (notGuns above are BD22's classes)\n"
         "\t\tif (bn == 'Chain_saw' || bn == 'BIG_FUCKING_GUN')\n\t\t\treturn false;\n"
         '\t\treturn w.FindState("Reload") != null;\n', 1),
    ],
}
