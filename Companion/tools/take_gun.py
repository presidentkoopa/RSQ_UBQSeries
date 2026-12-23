#!/usr/bin/env python3
"""take_gun.py: put a gun in the companion's hands.

The gun is the owner's own: Doom II's shotgun as his Vanilla Doom VR set builds it from the game's drawings
(RSQ_VanillaDoomGuns guns/shotgun.py, Forge 2). It is not kept as files in that repo, only inside its packs, so this tool
takes it out of one. READS the pack and WRITES ONLY INTO Companion/:

  models/rsqco/gun/shotgun_body.md3, shotgun_charge.md3 (the pump), shotgun_flash.md3, shotgun.jpg, shotgun_flash.png
  MODELDEF.gun                the three pieces bound to the companion's own classes
  sprites/RQCGA0.png          the clear pixel they stand on

The models are in centimetres, x along the aim, x = 0 at the trigger, z = 0 on the bore (guns/shotgun.py). Where the hands
sit on it is in body.zs, from the same pack's RSQAVHND.txt and zscript/vdvr_avatar_wrists.zs.

  python3 tools/take_gun.py [--pack <Vanilla_Doom_VR_*.pk3>]
"""
import argparse, os, shutil, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__)); COMP = os.path.dirname(HERE)
WANT = ["shotgun_body.md3", "shotgun_charge.md3", "shotgun_flash.md3", "shotgun.jpg", "shotgun_flash.png"]
FLAGS = "\tScale 1.0 1.0 1.0\n\tUSEACTORPITCH\n\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n"

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--pack", default=""); a = ap.parse_args()
    pack = ""
    for p in [a.pack, os.path.join(COMP, "..", "..", "rsq_vanilladoomguns", "pk3", "Vanilla_Doom_VR_Arms_Test_3.pk3"),
              "/home/claude/presidentkoopa/rsq_vanilladoomguns/pk3/Vanilla_Doom_VR_Arms_Test_3.pk3"]:
        if p and os.path.exists(p): pack = os.path.abspath(p); break
    if not pack: sys.exit("take_gun: no Vanilla Doom VR pack found; give --pack. STOP: tell the owner.")
    z = zipfile.ZipFile(pack); names = set(z.namelist())
    dst = os.path.join(COMP, "models", "rsqco", "gun")
    if os.path.isdir(dst): shutil.rmtree(dst)
    os.makedirs(dst)
    for f in WANT:
        n = "models/vdvr/" + f
        if n not in names: sys.exit("take_gun: %s is not in %s. STOP: tell the owner." % (n, pack))
        open(os.path.join(dst, f), "wb").write(z.read(n))
    stamp = "MADE BY tools/take_gun.py FROM %s. DO NOT EDIT BY HAND: run the tool again." % os.path.basename(pack)
    md = ["// RSQ Companion: the gun in his hands. " + stamp,
          "// The owner's Doom II shotgun (RSQ_VanillaDoomGuns): centimetres, x along the aim, the trigger at 0.", ""]
    for cls, model, skin, frames in [("RSQCO_GunBody", "shotgun_body.md3", "shotgun.jpg", 1), ("RSQCO_GunPump", "shotgun_charge.md3", "shotgun.jpg", 1),
                                     ("RSQCO_GunFlash", "shotgun_flash.md3", "shotgun_flash.png", 3)]:
        md.append('Model %s\n{\n\tPath "models/rsqco/gun"\n\tModel 0 "%s"\n\tSurfaceSkin 0 0 "%s"\n%s%s}\n' % (
            cls, model, skin, FLAGS, "".join("\tFrameIndex RQCG %s 0 %d\n" % ("ABC"[i], i) for i in range(frames))))
    open(os.path.join(COMP, "MODELDEF.gun"), "w", encoding="utf-8").write("\n".join(md))
    shutil.copyfile(os.path.join(COMP, "sprites", "RQCAA0.png"), os.path.join(COMP, "sprites", "RQCGA0.png"))
    print("take_gun: %d files from %s" % (len(WANT), pack))

if __name__ == "__main__":
    main()
