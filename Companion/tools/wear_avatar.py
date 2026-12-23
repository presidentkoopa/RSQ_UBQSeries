#!/usr/bin/env python3
"""wear_avatar.py: give the companion RSQ Avatar's body.

Owner, 2026-12-23 05:57: "i thoguith we were buulding a 3d I SAID AVATAR LIKE TEN TMIES".

READS RSQ Avatar's folder and WRITES ONLY INTO Companion/. Avatar/ is never changed.

What it makes, all of it marked as made by this tool:
  zscript/rsqco/gen_avatar.zs   Avatar's limb maths and both bodies' measures, under RSQCO_ names, so the companion
                                compiles and runs with or without RSQ Avatar loaded
  MODELDEF.txt                  one block for each of the fifteen pieces of each body, bound to the companion's own
                                piece classes (a MODELDEF block binds to exactly the class it names)
  models/rsqco/av, .../dg       the fifteen rigid MD3 pieces and the skin of each body, copied as they are
  sprites/RQCAA0.png, RQCDA0.png  the clear pixel a piece stands on (an actor with no sprite is never drawn)

DOOMGUY'S HANDS (owner 2026-12-23 06:34: "my avatar of that same model ha sfixed hands why doesn't he"). The avatar he wears gets
its Doomguy hands when a gun pack is built, not from Avatar/models: RSQ_VanillaDoomGuns avatar/dg_hands.py puts the first body's
gauntlets on him in his own green, and avatar/solid.py puts a wrist in his sleeve. Avatar/models/rsqavdg still holds the bare
fingerless-glove hands. This tool does what that build does, with that repo's own two tools: the first body's hand pieces
(gaunt_r.md3, gaunt_l.md3) wearing rsqav_dg.png, and the 3 cm wrist in farm_l.md3 and farm_r.md3.

Run it again whenever Avatar's models, maths or measures change:
  python3 tools/wear_avatar.py [--avatar ../Avatar] [--guns <RSQ_VanillaDoomGuns>]
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
COMP = os.path.dirname(HERE)

PIECES = ["Torso", "Collar", "Head", "UArmR", "UArmL", "FArmR", "FArmL", "HandR", "HandL",
          "ThighR", "ThighL", "ShinR", "ShinL", "FootR", "FootL"]
# body: (Avatar's MODELDEF lump, the sprite its plain unlit blocks use, our sprite, our folder)
BODIES = [("MODELDEF.txt", "RQAV", "RQCA", "av"), ("MODELDEF.rsqavdg", "RQDV", "RQCD", "dg")]
MATH_CLASSES = ["RSQAV_M", "RSQAV_Seg", "RSQAV_Limb"]


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def blocks(text):
    """every 'Model <class> { ... }' block: (class, body text)"""
    out = []
    for m in re.finditer(r"^Model[ \t]+(\w+)[ \t\r\n]*\{", text, re.M):
        depth, i = 1, m.end()
        while depth and i < len(text):
            c = text[i]
            depth += (c == "{") - (c == "}")
            i += 1
        out.append((m.group(1), text[m.end():i - 1]))
    return out


def zclass(text, name):
    """one whole ZScript class, by brace matching, with the comment lines right above it"""
    m = re.search(r"^class[ \t]+%s\b[^{;]*\{" % re.escape(name), text, re.M)
    if not m:
        sys.exit("wear_avatar: class %s is not in Avatar's script any more. STOP: tell the owner." % name)
    depth, i = 1, m.end()
    while depth and i < len(text):
        c = text[i]
        depth += (c == "{") - (c == "}")
        i += 1
    start = m.start()
    lines = text[:start].split("\n")
    k = len(lines) - 1
    while k > 0 and lines[k - 1].startswith("//"):
        k -= 1
    head = "\n".join(lines[k:len(lines) - 1])
    return (head + "\n" if head else "") + text[start:i]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--avatar", default=os.path.join(COMP, "..", "Avatar"))
    ap.add_argument("--guns", default="")
    a = ap.parse_args()
    av = os.path.abspath(a.avatar)
    guns = ""
    for g in [a.guns, os.path.join(COMP, "..", "..", "rsq_vanilladoomguns"), os.path.join(COMP, "..", "..", "RSQ_VanillaDoomGuns"),
              "/home/claude/presidentkoopa/rsq_vanilladoomguns"]:
        if g and os.path.exists(os.path.join(g, "avatar", "dg_hands.py")) and os.path.exists(os.path.join(g, "avatar", "solid.py")):
            guns = os.path.abspath(g)
            break
    if not guns:
        sys.exit("wear_avatar: RSQ_VanillaDoomGuns (avatar/dg_hands.py, avatar/solid.py) was not found; give --guns. STOP: tell the owner.")
    for need in ["MODELDEF.txt", "MODELDEF.rsqavdg", "zscript/rsqav/math.zs", "zscript/rsqav/consts.zs",
                 "zscript/rsqav/consts_doomguy.zs", "sprites/RQAVA0.png"]:
        if not os.path.exists(os.path.join(av, need)):
            sys.exit("wear_avatar: %s is missing from %s. STOP: tell the owner." % (need, av))
    try:
        rev = subprocess.run(["git", "-C", av, "log", "-1", "--format=%h %ci", "--", "."], capture_output=True,
                             text=True).stdout.strip()
    except OSError:
        rev = ""
    stamp = "MADE BY tools/wear_avatar.py FROM RSQ Avatar (%s). DO NOT EDIT BY HAND: run the tool again." % (rev or "?")

    # ---- the models and the MODELDEF
    md = ["// RSQ Companion: the marine's body. " + stamp,
          "// Each piece is one of RSQ Avatar's rigid MD3 models, bound here to the companion's own piece class.", ""]
    copied = 0
    for lump, theirs, ours, folder in BODIES:
        dst = os.path.join(COMP, "models", "rsqco", folder)
        if os.path.isdir(dst):
            shutil.rmtree(dst)
        os.makedirs(dst)
        got = {}
        for cls, body in blocks(read(os.path.join(av, lump))):
            if not cls.startswith("RSQAV_") or cls[6:] not in PIECES:
                continue
            sprites = set(re.findall(r"FrameIndex[ \t]+(\w{4})", body))
            if sprites != {theirs}:
                continue
            got[cls[6:]] = body
        for piece in PIECES:
            if piece not in got:
                sys.exit("wear_avatar: no plain %s block for %s in %s. STOP: tell the owner." % (theirs, piece, lump))
            body = got[piece]
            path = re.search(r'Path[ \t]+"([^"]+)"', body).group(1)
            for f in set(re.findall(r'(?:Model|Skin)[ \t]+\d+[ \t]+"([^"]+)"', body)):
                src = os.path.join(av, path, f)
                if not os.path.exists(src):
                    sys.exit("wear_avatar: %s is missing. STOP: tell the owner." % src)
                if not os.path.exists(os.path.join(dst, f)):
                    shutil.copyfile(src, os.path.join(dst, f))
                    copied += 1
            body = re.sub(r'Path[ \t]+"[^"]+"', 'Path "models/rsqco/%s"' % folder, body)
            body = re.sub(r"(FrameIndex[ \t]+)%s\b" % theirs, r"\1" + ours, body)
            if folder == "dg" and piece in ("HandR", "HandL"):
                continue                                    # his hands are the gauntlets, below
            md.append("Model RSQCO_%s\n{%s}\n" % (piece, body))
        if folder == "av":
            first_hands = {p: got[p] for p in ("HandR", "HandL")}
        else:
            # ---- Doomguy's hands and wrists, as RSQ_VanillaDoomGuns' build dresses the avatar he wears
            sys.path.insert(0, os.path.join(guns, "avatar"))
            import dg_hands
            import solid
            for side in ("r", "l"):
                shutil.copyfile(os.path.join(av, "models", "rsqav", "hand_%s.md3" % side), os.path.join(dst, "gaunt_%s.md3" % side))
                os.remove(os.path.join(dst, "hand_%s.md3" % side))
                copied += 1
            # where the hand pieces take their colour on the first body's picture (measured from their own UVs: x 358..824, y 226..417),
            # wider than dg_hands' own box, which is for the gauntlets on the guns
            dg_hands.BOX = (340, 216, 840, 432)
            dg_hands.recolour(os.path.join(av, "models", "rsqav", "rsqav.png"), os.path.join(av, "models", "rsqavdg", "doomguy.png"),
                              os.path.join(dst, "rsqav_dg.png"))
            copied += 1
            for piece, side in (("HandR", "r"), ("HandL", "l")):
                body = first_hands[piece]
                body = re.sub(r'Path[ \t]+"[^"]+"', 'Path "models/rsqco/dg"', body)
                body = body.replace('"hand_%s.md3"' % side, '"gaunt_%s.md3"' % side).replace('"rsqav.png"', '"rsqav_dg.png"')
                body = re.sub(r"(FrameIndex[ \t]+)RQAV\b", r"\1" + ours, body)
                assert "gaunt_" in body and "rsqav_dg.png" in body and ours in body, body
                md.append("Model RSQCO_%s\n{%s}\n" % (piece, body))
            cz = read(os.path.join(av, "zscript/rsqav/consts_doomguy.zs"))
            l2 = float(re.search(r"return ([\d.]+);", cz[cz.index("double ArmL2("):]).group(1))
            eye = float(re.search(r"EYEHEIGHT = ([\d.]+)", cz).group(1))
            for f in ("farm_l.md3", "farm_r.md3"):
                fp = os.path.join(dst, f)
                data = solid.wrist(open(fp, "rb").read(), os.path.join(dst, "doomguy.png"), l2, 3.0 / (165.0 / eye))
                open(fp, "wb").write(data)
    with open(os.path.join(COMP, "MODELDEF.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(md))

    # ---- the clear pixel each piece stands on
    os.makedirs(os.path.join(COMP, "sprites"), exist_ok=True)
    for _, _, ours, _ in BODIES:
        shutil.copyfile(os.path.join(av, "sprites", "RQAVA0.png"), os.path.join(COMP, "sprites", ours + "A0.png"))

    # ---- the maths and the measures
    zs = ["// RSQ Companion: RSQ Avatar's limb maths and both bodies' measures. " + stamp,
          "// The same code under RSQCO_ names, so this mod stands alone and nothing collides when RSQ Avatar is loaded too.", ""]
    math = read(os.path.join(av, "zscript/rsqav/math.zs"))
    for c in MATH_CLASSES:
        zs.append(zclass(math, c))
        zs.append("")
    for f, c in [("consts.zs", "RSQAV_C"), ("consts_doomguy.zs", "RSQAV_C_Doomguy")]:
        zs.append(zclass(read(os.path.join(av, "zscript/rsqav", f)), c))
        zs.append("")
    text = "\n".join(zs).replace("RSQAV_", "RSQCO_")
    left = re.findall(r"\b(?:RSQAV|RSQTR)_\w+", text)
    if left:
        sys.exit("wear_avatar: the copied script still names %s. STOP: tell the owner." % sorted(set(left)))
    with open(os.path.join(COMP, "zscript", "rsqco", "gen_avatar.zs"), "w", encoding="utf-8") as f:
        f.write(text)

    print("wear_avatar: Avatar at %s; Doomguy's hands and wrists by %s/avatar" % (rev or "?", guns))
    print("wear_avatar: %d files copied into models/rsqco, %d MODELDEF blocks, gen_avatar.zs %d lines"
          % (copied, len(PIECES) * len(BODIES), text.count("\n") + 1))


if __name__ == "__main__":
    main()
