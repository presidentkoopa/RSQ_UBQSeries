#!/usr/bin/env python3
"""Compile every RS look the way QZD 17.3 assembles a user material shader, with glslangValidator.

Assembly mirrors the engine source (read from the QZD tree, not copied by hand):
  GL backend   gl_shader.cpp FShader::Load (lines ~214-480): '#version 310 es' on Quest (__MOBILE__,
               gl_shader.cpp:402-403) or '#version 330 core' on desktop, then $placeholder$, the
               defines, i_data (uniform block), main.fp, the user shader, func_defaultlight.fp when
               the user file has no ProcessLight, then material_normal.fp.
  GLES backend gles_shader.cpp FShader::Load (lines ~243-495): '#version 300 es', precision, the
               variant DEF_* defines (gles_shader.cpp:690-725), shaders_gles/glsl/*.
Each look is compiled with exactly the defines its GLDEFS block passes (looks.py).
Linked with -l so a missing light hook (e.g. the word ProcessLight only in a comment) also fails.
Usage: glsl_check.py [/path/to/qzd]
"""
import os, re, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from looks import ALL

QZD = sys.argv[1] if len(sys.argv) > 1 else "/tmp/qzd"
SHD = os.path.join(HERE, "..", "shaders")


def rd(p):
    return open(os.path.join(QZD, p), encoding="utf-8", errors="replace").read()


def idata(cpp_path):
    src = rd(cpp_path)
    m = re.search(r'i_data\s*\+?=\s*R"\((.*?)\)";', src, re.S)
    return m.group(1)


def remove_layout(code, kw):
    # hw_shaderpatcher.cpp RemoveLayoutLocationDecl: blank 'layout(location..)' before kw
    return re.sub(r"layout\(location[^)]*\)\s*(?=%s\s)" % kw, "", code)


def remove_legacy_uniforms(code):
    # hw_shaderpatcher.cpp RemoveLegacyUserUniforms: drops 'uniform float timer;' etc.
    return re.sub(r"uniform\s+(float|int)\s+timer\s*;", "", code)


GL_IDATA = idata("src/common/rendering/gl/gl_shader.cpp")
GLES_IDATA = idata("src/common/rendering/gles/gles_shader.cpp")
GLES_PREC = "precision highp int;\n precision highp float;\n"


def user_part(user, base):
    s = "#line 1\n" + remove_legacy_uniforms(user)
    if "ProcessLight" not in user:
        s += "\n" + rd(base + "func_defaultlight.fp")
    return s


def assemble_gl(user, defines, version, lite=False):
    head = "#version %s\n#define SUPPORTS_SHADOWMAPS\n" % version
    if version.endswith("es"):
        head += "#define NO_CLIPDISTANCE_SUPPORT\n"
    head += "#define NUM_UBO_LIGHTS 256\n#define NUM_UBO_BONES 64\n"
    d = defines + ("#define SHADER_LITE\n" if lite else "")
    fp = head + "\n" + d + GL_IDATA + "#line 1\n" + remove_layout(rd("wadsrc/static/shaders/glsl/main.fp"), "in") + "\n"
    fp += user_part(user, "wadsrc/static/shaders/glsl/")
    fp += rd("wadsrc/static/shaders/glsl/material_normal.fp") + "\n"
    return fp


GLES_VARIANT = """
#define MAXIMUM_LIGHT_VECTORS 32
#define DEF_TEXTURE_MODE 0
#define DEF_TEXTURE_FLAGS %d
#define DEF_BLEND_FLAGS 0
#define DEF_FOG_2D 0
#define DEF_FOG_ENABLED 1
#define DEF_FOG_RADIAL 0
#define DEF_FOG_COLOURED 0
#define DEF_USE_U_LIGHT_LEVEL %d
#define DEF_DO_DESATURATE 0
#define DEF_DYNAMIC_LIGHTS_MOD 1
#define DEF_DYNAMIC_LIGHTS_SUB 0
#define DEF_DYNAMIC_LIGHTS_ADD 1
#define DEF_USE_OBJECT_COLOR_2 0
#define DEF_USE_GLOW_TOP_COLOR 0
#define DEF_USE_GLOW_BOTTOM_COLOR 0
#define DEF_USE_COLOR_MAP 0
#define DEF_BUILD_LIGHTING 0
#define DEF_BANDED_SW_LIGHTING 0
#define USE_GLSL_V100 0
#define DEF_HAS_SPOTLIGHT 1
#define DEF_PALETTE_INTERPOLATE 0
"""


def assemble_gles(user, defines, flags=0, ulight=1):
    head = "#version 300 es\n\n#define NO_CLIPDISTANCE_SUPPORT\n"
    d = defines + (GLES_VARIANT % (flags, ulight))
    fp = head + "\n" + d + GLES_PREC + GLES_IDATA + "#line 1\n" + remove_layout(rd("wadsrc/static/shaders_gles/glsl/main.fp"), "in") + "\n"
    fp += user_part(user, "wadsrc/static/shaders_gles/glsl/")
    fp += rd("wadsrc/static/shaders_gles/glsl/material_normal.fp") + "\n"
    return fp


def defines_for(lk):
    # gldefs.cpp:1873 '#define NAME VALUE', then :1898 '#define <tex> textureN' from 5 (SHADER_Default)
    s = ""
    for k, v in lk["defines"].items():
        s += "#define %s %s\n" % (k, v)
    for i, k in enumerate(lk["textures"]):
        s += "#define %s texture%d\n" % (k, i + 5)
    return s


def compile_frag(src):
    with tempfile.NamedTemporaryFile("w", suffix=".frag", delete=False) as f:
        f.write(src)
        p = f.name
    r = subprocess.run(["glslangValidator", "-l", p], capture_output=True, text=True)
    os.unlink(p)
    return r.returncode, (r.stdout + r.stderr).strip()


def main():
    targets = [
        ("GL es310 (Quest)", lambda u, d: assemble_gl(u, d, "310 es")),
        ("GL es310 lite", lambda u, d: assemble_gl(u, d, "310 es", lite=True)),
        ("GL 330 core", lambda u, d: assemble_gl(u, d, "330 core")),
        ("GLES 300es", lambda u, d: assemble_gles(u, d, 0, 1)),
        ("GLES 300es bm+glow", lambda u, d: assemble_gles(u, d, 5, 0)),
    ]
    # sanity: the engine's own default shader must compile with this harness
    stock = rd("wadsrc/static/shaders/glsl/func_normal.fp")
    bad = 0
    for tname, fn in targets:
        st = stock if "GLES" not in tname else rd("wadsrc/static/shaders_gles/glsl/func_normal.fp")
        rc, out = compile_frag(fn(st, ""))
        print("%-22s stock func_normal.fp : %s" % (tname, "OK" if rc == 0 else "FAIL\n" + out[:1500]))
        bad += rc != 0
    for lk in ALL:
        user = open(os.path.join(SHD, lk["shader"] + ".fp")).read()
        d = defines_for(lk)
        res = []
        for tname, fn in targets:
            rc, out = compile_frag(fn(user, d))
            res.append("OK" if rc == 0 else "FAIL")
            if rc != 0:
                bad += 1
                print("---- %s [%s] %s\n%s" % (lk["skin"], lk["shader"], tname, out[:3000]))
        print("%-10s %-16s %s" % (lk["skin"], lk["shader"], " ".join(res)))
    print("RESULT:", "ALL PASS" if bad == 0 else "%d FAILURES" % bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
