# Structure lane: copies game files (read-only sources) into work\structlane\data so the cloud test engine can load the same order.
import shutil, os
ROT = r"D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE"
DVR = r"D:\SteamLibrary\steamapps\Common\DooM VR"
OUT = r"E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\structlane\data"
os.makedirs(OUT, exist_ok=True)
L = [os.path.join(ROT, f) for f in ("0.99-LegenDoom_3.0.pk3", "1.1-Brutal_Difficulties.pk3", "1.2_BD22_VR-Reloaded_3.0.6.6.pk3", "1.3-XMVE_MonsterExpansion1.3.1-BD22.pk3",
 "1.4-XMVE_MonsterExpansion_Doom2.pk3", "1.5-XMVE_MonsterExpansion_TUD.pk3", "1.6-XMVE_MonstersNoDropGuns-BD22.pk3", "2.1-Enemies_LegionOfBones_v1.05.pk3",
 "2.5-Enemies_SpawnAdjuster_SliderBar10.5.zip", "3.01-Environmental_BloomBoost.pk3", "3.02-Environmental_Subtlelights.pk3", "3.03-Environmental_LiveReverb.pk3",
 "3.04-Environmental_MTOLiquids.pk3", "3.06-Environmental_OpenWindows.pk3", "4.01-GunBonsai-0.10.6.pk3", "4.02-Gameplay_RegenShield.zip", "RSQ_Ballistics.pk3")]
L += [os.path.join(DVR, "___Sourceport", "doom.wad"), os.path.join(DVR, "__Levels", "_MegaWADs_", "MapsOfChaos_OVERKILL.wad")]
L += [os.path.expanduser(r"~\Documents\My Games\QZDoom\qzdoom.ini")]
for p in L:
    if not os.path.exists(p): print("MISSING", p); continue
    shutil.copyfile(p, os.path.join(OUT, os.path.basename(p))); print(os.path.getsize(p), p)
import subprocess
print(subprocess.run(['tasklist', '/FI', 'IMAGENAME eq qzdoom.exe'], capture_output=True, text=True).stdout)
