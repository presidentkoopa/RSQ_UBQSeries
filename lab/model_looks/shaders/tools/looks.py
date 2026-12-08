"""The RS Model Looks catalogue: one entry per GLDEFS block (skin).

key      short id used by the previewer
shader   .fp base name in shaders/
skin     skin lump base name (models/rslooks/skins/<skin>.png in the pk3)
defines  GLDEFS Define lines (values are GLSL text)
textures GLDEFS Texture lines: shader sampler name -> fx texture base name
demo     False = extra variant only shipped in the pk3 (steps / alt modes), not a gallery entry
"""

FX_PATH = "models/rslooks/fx/"
SKIN_PATH = "models/rslooks/skins/"
SHADER_PATH = "shaders/rslooks/"

TIERS = [
    ("common", "vec3(0.85, 0.88, 0.92)"),
    ("uncommon", "vec3(0.3, 1.0, 0.35)"),
    ("rare", "vec3(0.25, 0.55, 1.0)"),
    ("epic", "vec3(0.75, 0.3, 1.0)"),
    ("legendary", "vec3(1.0, 0.6, 0.1)"),
]

LOOKS = [
    dict(key="rim", shader="RS_RimGlow", skin="RSL_RIM", title="Rim Glow",
         defines={"RS_RIM_COLOR": "vec3(0.25, 0.85, 1.0)"}, textures={}),
    dict(key="scroll", shader="RS_EnergyScroll", skin="RSL_SCROL", title="Energy Scroll",
         defines={}, textures={"RSScrollTex": "RSL_FLOW", "RSMaskTex": "RSL_MASK"}),
    dict(key="dissolve", shader="RS_Dissolve", skin="RSL_DISS", title="Dissolve",
         defines={}, textures={"RSNoiseTex": "RSL_NOISE"}),
    dict(key="holo", shader="RS_Hologram", skin="RSL_HOLO", title="Hologram",
         defines={}, textures={}),
    dict(key="flash", shader="RS_HitFlash", skin="RSL_FLASH", title="Hit Flash",
         defines={}, textures={}),
    dict(key="tier", shader="RS_TierPulse", skin="RSL_TIER3", title="Tier Pulse",
         defines={"RS_TIER_COLOR": TIERS[2][1]}, textures={}),
    dict(key="chrome", shader="RS_Chrome", skin="RSL_CHRM", title="Chrome (matcap)",
         defines={"RS_CHROME_MASK": ""}, textures={"RSMatcapTex": "RSL_MATCAP", "RSMaskTex": "RSL_MASK"}),
    dict(key="overheat", shader="RS_Overheat", skin="RSL_OVHT", title="Overheat",
         defines={}, textures={"RSHeatMask": "RSL_HEAT"}),
    dict(key="gold", shader="RS_GoldShimmer", skin="RSL_GOLD", title="Gold Shimmer",
         defines={}, textures={}),
    dict(key="toon", shader="RS_Toon", skin="RSL_TOON", title="Cel / Toon",
         defines={}, textures={}),
    dict(key="glitch", shader="RS_Glitch", skin="RSL_GLTCH", title="Glitch",
         defines={"RS_GLITCH_HOLES": ""}, textures={}),
    dict(key="veins", shader="RS_PlasmaVeins", skin="RSL_VEINS", title="Plasma Veins",
         defines={}, textures={"RSNoiseTex": "RSL_NOISE"}),
    dict(key="frost", shader="RS_Frost", skin="RSL_FROST", title="Frost",
         defines={}, textures={"RSNoiseTex": "RSL_NOISE"}),
    dict(key="shield", shader="RS_HexShield", skin="RSL_SHLD", title="Hex Shield",
         defines={}, textures={}),
    dict(key="iri", shader="RS_Iridescent", skin="RSL_IRIS", title="Iridescent",
         defines={}, textures={}),
]

# pk3-only variants -------------------------------------------------------------
EXTRA = []
for i, (tname, col) in enumerate(TIERS, 1):
    if i == 3:
        continue
    EXTRA.append(dict(key="tier%d" % i, shader="RS_TierPulse", skin="RSL_TIER%d" % i,
                      title="Tier Pulse (%s)" % tname, defines={"RS_TIER_COLOR": col}, textures={}))
EXTRA.append(dict(key="holod", shader="RS_Hologram", skin="RSL_HOLOD", title="Hologram (dither, opaque actors)",
                  defines={"RS_HOLO_DITHER": ""}, textures={}))
EXTRA.append(dict(key="brass", shader="RS_Chrome", skin="RSL_BRASS", title="Chrome (brass tint, whole model)",
                  defines={"RS_CHROME_TINT": "vec3(1.0, 0.8, 0.45)"},
                  textures={"RSMatcapTex": "RSL_MATCAP"}))
DISSOLVE_STEPS = [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]
for i, p in enumerate(DISSOLVE_STEPS, 1):
    EXTRA.append(dict(key="dis%d" % i, shader="RS_Dissolve", skin="RSL_DIS%d" % i,
                      title="Dissolve step %d (%.2f)" % (i, p),
                      defines={"RS_DISSOLVE_FIXED": "%.2f" % p}, textures={"RSNoiseTex": "RSL_NOISE"}))
HEAT_STEPS = [0.25, 0.5, 0.75, 1.0]
for i, p in enumerate(HEAT_STEPS, 1):
    EXTRA.append(dict(key="ovh%d" % i, shader="RS_Overheat", skin="RSL_OVH%d" % i,
                      title="Overheat level %d (%.2f)" % (i, p),
                      defines={"RS_HEAT_LEVEL": "%.2f" % p}, textures={"RSHeatMask": "RSL_HEAT"}))

ALL = LOOKS + EXTRA


def gldefs_block(lk, speed=1.0):
    lines = ['HardwareShader "%s%s.png"' % (SKIN_PATH, lk["skin"]), "{",
             '\tShader "%s%s.fp"' % (SHADER_PATH, lk["shader"]),
             "\tSpeed %.1f" % speed]
    for k, v in lk["textures"].items():
        lines.append('\tTexture "%s" "%s%s.png"' % (k, FX_PATH, v))
    for k, v in lk["defines"].items():
        if v == "":
            lines.append('\tDefine "%s"' % k)
        else:
            lines.append('\tDefine "%s" = "%s"' % (k, v))
    lines.append("}")
    return "\n".join(lines)
