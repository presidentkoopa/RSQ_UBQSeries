#!/usr/bin/env python3
"""Inline _common.glsl into each look and write the shipped, self-contained .fp files."""
import os, glob
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "src_shaders")
OUT = os.path.join(HERE, "..", "shaders")
os.makedirs(OUT, exist_ok=True)
common = open(os.path.join(SRC, "_common.glsl")).read().rstrip() + "\n"
for f in sorted(glob.glob(os.path.join(SRC, "RS_*.fp"))):
    s = open(f).read()
    assert "//@RS_COMMON" in s, f
    s = s.replace("//@RS_COMMON\n", common)
    open(os.path.join(OUT, os.path.basename(f)), "w").write(s)
    print("built", os.path.basename(f))
