#!/usr/bin/env python3
"""Writes pk3/GLDEFS.txt: the screen grade and the Heat Shimmer material on Doom 2's explosion/fireball/fog frames."""
import os, sys
SETS = [("MISL","BCD"),("BEXP","BCDE"),("BAL1","CDE"),("BAL2","CDE"),("BAL7","CDE"),("BFE1","ABCDEF"),
        ("FBXP","ABC"),("PLSE","ABCDE"),("APBX","ABCDE"),("FIRE","ABCDEFGH"),("IFOG","ABCDE")]
out = ["// RSQ BlastFX -- the screen grade (one colour-only pass per eye, off whenever nothing shows; handler.zs).",
"HardwareShader PostProcess scene","{",'\tName "RSBX_Grade"','\tShader "shaders/rsbx/grade.fp" 330',
"\tUniform float sxFlash","\tUniform float sxAge","\tUniform float sxDrain","\tUniform float sxPulse",
"\tUniform float sxUp","\tUniform float sxUpAge","\tUniform float sxFail","}","",
"// Heat Shimmer on Doom 2's explosion, fireball, flame and fog frames (Brutal Doom 22 draws its own art under these names",
"// where it replaces them). Only BlastFX's own fire copies ripple; everything else on these textures draws as stock (heat.fp)."]
for spr, letters in SETS:
    for L in letters:
        out.append(f'material sprite "{spr}{L}0" {{ shader "shaders/rsbx/heat.fp" }}')
pk3 = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "pk3")
open(os.path.join(pk3, "GLDEFS.txt"), "w").write("\n".join(out) + "\n")
