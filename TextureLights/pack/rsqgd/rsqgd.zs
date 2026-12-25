// RSQ Glow In The Dark -- every ZScript file, in one include (zscript.txt carries only this line).
#include "zscript/rsqgd/rsmenu.zs"     // Radiant Silvergun Options: the series' shared menu pieces (tools/rsmenu)
#include "zscript/rsqgd/liquids.zs"    // GENERATED from GLDEFS.txt by tools/gen_liquids.py
#include "zscript/rsqgd/liquid.zs"     // liquid kinds, colours, name guesses
#include "zscript/rsqgd/profiles.zs"   // the profile table
#include "zscript/rsqgd/handler.zs"    // the core: map-start pass, look, writer
#include "zscript/rsqgd/variety.zs"    // VARIETY (experimental): texture colours, harmony, drift, mixed and new pulses, sky tint
#include "zscript/rsqgd/react.zs"      // reactions to other mods (by name)
#include "zscript/rsqgd/mayhem.zs"     // the cigarette's smoke mayhem (RSQ Tactical Rig, by name; brought into this build 2026-12-15, owner 12:02)
#include "zscript/rsqgd/deep.zs"       // rooms with no ceiling, halls with no end: sectors another mod hands over (2026-12-23)
#include "zscript/rsqgd/things.zs"     // doors, switches, exits, items, the few lights
#include "zscript/rsqgd/service.zs"    // RSQGD_Service
#include "zscript/rsqgd/menu.zs"       // menu rows that read the profile table
#include "zscript/rsqgd/ddz.zs"        // DarkDoomZ (Caligari87, zlib), built in: altered copy, see its header
