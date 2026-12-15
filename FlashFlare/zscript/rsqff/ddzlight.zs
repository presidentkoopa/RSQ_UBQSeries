// RSQ FlashFlare -- THE DARKDOOMZ LIGHT, from our flashlight (owner 11-06, BUGS_1.0 item 9: "if we can re-write and
// optimize that flashlight and have it come from our model with our tapered cone as an optional visual, then i am happy").
//
// ALTERED SOURCE. This file is NOT the original DarkDoomZ. It is a rewrite, for RSQ FnF, of the flashlight part of
// DarkDoomZ's zscript.zsc (github.com/caligari87/darkdoomz, classes DarkDoomZ_Flashlight and DarkDoomZ_Spotlight):
//   CARRIED: its four flashlight types (Incandescent, Halogen, LED, Red Filter) with their colours, beam and spill angles
//     and radii, number for number; its Simple quality (one light from the average of beam and spill).
//   CHANGED: the light is FnF's own (torch.zs PlacePool, 2026-12-15): one attenuated point light where our flashlight's
//     beam lands, from OUR flashlight model's lens, never on the player; the type's averaged angles size the pool and
//     twice its averaged radius is the reach (the engine lights twice a light's intensity). Switched by our flashlight's
//     trigger, not an inventory item; no shadow maps. Our own spring on the light's aim (torch.zs, THE WEIGHT) stands
//     in for DarkDoomZ's damped-spring follow.
//   NOT CARRIED: its Fancy quality (a second, spill light: dropped 2026-12-15, one light only), its mounts (handheld /
//     shoulders / helmet: in VR the hand is the mount), the toggle key, the item given to every player, the click sound
//     (mshahen's, CC BY 3.0: the series uses stock Doom sounds only) and all of DarkDoomZ's darkness.
// Original credits (DarkDoomZ credits.md): Caligari87 (Sterling Parker); code by Kinsie, Gutawer, FishyClockwork,
// phantombeta, Marisa Kirisame, Accensus; testing Fort of Hard Knox, a1337spy, Orange Bomb.
// Class names are RSQFF_ only: DarkDoomZ itself can load alongside.
//
// ---- DarkDoomZ's licence, as its license.md ships it (zlib) ----
// zlib License
//
// (C) 2022 Sterling Parker (aka "Caligari87")
//
// This software is provided 'as-is', without any express or implied
// warranty.  In no event will the authors be held liable for any damages
// arising from the use of this software.
//
// Permission is granted to anyone to use this software for any purpose,
// including commercial applications, and to alter it and redistribute it
// freely, subject to the following restrictions:
//
// 1. The origin of this software must not be misrepresented; you must not
//    claim that you wrote the original software. If you use this software
//    in a product, an acknowledgment in the product documentation would be
//    appreciated but is not required.
// 2. Altered source versions must be plainly marked as such, and must not be
//    misrepresented as being the original software.
// 3. This notice may not be removed or altered from any source distribution.
// ----

// One DarkDoomZ flashlight type: its numbers (DarkDoomZ_Flashlight.DoEffect's switch on ddz_fl_type)
class RSQFF_DdzType play
{
	int r, g, b;
	double beamInner, beamOuter, beamRadius;
	double spillInner, spillOuter, spillRadius;
}

class RSQFF_DdzLight play
{
	// Light Style row: 0 FnF's own beam, 1 DarkDoomZ's
	static bool On() { let c = RSQFF_CvKeep.Find("rsqff_fl_style"); return c && c.GetInt() == 1; }
	static int Kind() { let c = RSQFF_CvKeep.Find("rsqff_fl_ddz_type"); return c ? clamp(c.GetInt(), 0, 3) : 1; }

	// a new object: the flashlight keeps it while the type stays the same (torch.zs Beam)
	static RSQFF_DdzType Get()
	{
		let t = new("RSQFF_DdzType");
		switch (Kind())
		{
		case 0: // Incandescent
			t.r = 255; t.g = 214; t.b = 170;
			t.beamInner = 0; t.beamOuter = 25; t.beamRadius = 384;
			t.spillInner = 15; t.spillOuter = 45; t.spillRadius = 128;
			break;
		case 1: // Halogen
			t.r = 255; t.g = 241; t.b = 224;
			t.beamInner = 0; t.beamOuter = 20; t.beamRadius = 512;
			t.spillInner = 10; t.spillOuter = 60; t.spillRadius = 384;
			break;
		case 2: // LED
			t.r = 248; t.g = 255; t.b = 255;
			t.beamInner = 0; t.beamOuter = 15; t.beamRadius = 640;
			t.spillInner = 15; t.spillOuter = 75; t.spillRadius = 256;
			break;
		default: // Red filter
			t.r = 192; t.g = 36; t.b = 34;
			t.beamInner = 0; t.beamOuter = 20; t.beamRadius = 256;
			t.spillInner = 10; t.spillOuter = 60; t.spillRadius = 128;
			break;
		}
		return t;
	}

	// the light: DarkDoomZ's Simple quality, the average of beam and spill; the reach is twice the averaged radius
	static void Main(RSQFF_DdzType t, out Color col, out double inner, out double outer, out int reach)
	{
		col = Color(255, t.r, t.g, t.b);
		inner = (t.beamInner + t.spillInner) / 2; outer = (t.beamOuter + t.spillOuter) / 2;
		reach = int(t.beamRadius + t.spillRadius);
	}
}

// DarkDoomZ's old spill light (until 2026-12-15), kept by name only so a savegame made with it on still loads: such a
// light goes out on its first tic
class RSQFF_TorchSpill : SpotLight
{
	override void Tick() { Destroy(); }
}
