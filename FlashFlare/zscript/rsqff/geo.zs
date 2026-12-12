// RSQ FlashFlare -- WHERE THINGS ARE: the hands, the eyes, the body the pocket hangs on, and the drawn flare's burning end.
// Everything here is the series' rig-proven geometry, copied under this pack's prefix (no pack links against another):
//   Eyes / FromEyes        RSQ Grenade hand.zs RSQGN_Geo (the headset's real height, the head's own frame)
//   HandPoint              RSQ Tactical Rig cig.zs RSQTR_Cig.HandPoint (a point of a prop baked into Brutal Doom 22 VR's
//                          hand mesh, through the engine's own hand-model transform; rig-checked there with a marker)
//   the body               RSQ Tactical Rig's body ("body.yaw", asked by name) when it is loaded; else a body of our own
//                          that turns with snap / stick turns and eases under the head while you are not looking down.
class RSQFF_Geo play
{
	// the burning end of flare_h.md3, md3 cm in the hand mesh's space (tools/gen_flare.py prints it)
	const TIP_X = 8.29;
	const TIP_Y = 2.84;
	const TIP_Z = 15.57;
	// the flare's axis in that space (the magazine hold's gripped cylinder, tools/fit_grip.py)
	const AX_X = 0.235;
	const AX_Y = -0.109;
	const AX_Z = 0.966;

	static bool InVR(PlayerPawn pmo) { return pmo && pmo.player && pmo.OverrideAttackPosDir; }
	static Vector3 Pos(PlayerPawn pmo, int h) { return h == 0 ? pmo.AttackPos : pmo.OffhandPos; }

	// THE ENGINE'S FIXED EYE HEIGHT (owner 2026-11-11, design/rigtest_2026-11-10/RESULTS_DOWNSHOT.md). With
	// vr_crouch_use_button on, QuestZDoom 17.3 places the eyes and the hands at viewz + the headset's height - a height it
	// caches ONCE (hw_openxrdevice.cpp:158-170, getDoomPlayerHeightWithoutCrouch: the pawn's ViewHeight at its first
	// frame). RSQ SlowMo's DOWN scales the pawn's ViewHeight to 40% while you are down, so pmo.ViewHeight is not that number
	// then; the pawn class's default (pmo.Default) is, crouched or not. A crouch still reaches the eyes through viewz. Code only, not shown.
	static clearscope double StandEyeHeight(PlayerPawn pmo) { return pmo ? pmo.Default.ViewHeight : 41.0; }

	static double Ps(PlayerPawn pmo)
	{
		double ps = pmo.Level.pixelstretch;
		return ps > 0 ? ps : 1.2;
	}

	static double Vu()
	{
		let cv = RSQFF_CvKeep.Find("vr_vunits_per_meter");
		double v = cv ? cv.GetFloat() : 34;
		return v > 0 ? v : 34;
	}

	// a map-space vector's real length in metres
	static double Metres(PlayerPawn pmo, Vector3 v) { return (v.x, v.y, v.z * Ps(pmo)).Length() / Vu(); }

	// YOUR REAL EYES (RSQ Grenade RSQGN_Geo.Eyes): the pawn's place at the headset's height, as the engine places the hands
	static Vector3 Eyes(PlayerPawn pmo)
	{
		let p = pmo.player;
		double vz = p ? p.viewz : pmo.pos.z + pmo.height * 0.9;
		double hy = pmo.HmdPosition.y;
		let cb = RSQFF_CvKeep.Find("vr_crouch_use_button");
		if (p && hy > 0.3 && (!cb || cb.GetBool()))
		{
			let ha = RSQFF_CvKeep.Find("vr_height_adjust");
			vz += (hy + (ha ? ha.GetFloat() : 0)) * Vu() / Ps(pmo) - StandEyeHeight(pmo);
		}
		return (pmo.pos.x, pmo.pos.y, vz);
	}

	// metres forward along where you look and down from the eyes, in the head's frame
	static Vector3 FromEyes(PlayerPawn pmo, double fwd, double down)
	{
		double u = Vu();
		double hp = clamp(pmo.pitch, -89, 89);
		double horiz = fwd * cos(hp) - down * sin(hp);
		double vert = -fwd * sin(hp) - down * cos(hp);
		return Eyes(pmo) + (cos(pmo.angle) * horiz * u, sin(pmo.angle) * horiz * u, vert * u / Ps(pmo));
	}

	static bool LeftHanded()
	{
		let cs = RSQFF_CvKeep.Find("vr_control_scheme");
		return cs && cs.GetInt() >= 10;
	}

	// THE POCKET: on the chest, toward the MAIN hand's side, taken by the OFF hand reaching across (the cigarette pocket of
	// RSQ Tactical Rig is the mirror of it, taken by the main hand). Hung from the neck, not the face (Tactical Rig body.zs:
	// a nod swings the headset forward round the neck; the neck is 0.10 m behind and under the eyes in the head's frame),
	// turned by the body's yaw. Free of every Tactical Rig place: 0.21 m over its main-side chest holster, 0.25 m from
	// the shoulder, the cigarette pocket on the other side.
	static Vector3 Pocket(PlayerPawn pmo, double bodyYaw)
	{
		let p = pmo.player;
		double f = RSQFF_CvKeep.Get("rsqff_pocket_f", p) ? RSQFF_CvKeep.Get("rsqff_pocket_f", p).GetFloat() : 0.12;
		double l = RSQFF_CvKeep.Get("rsqff_pocket_l", p) ? RSQFF_CvKeep.Get("rsqff_pocket_l", p).GetFloat() : 0.15;
		double u = RSQFF_CvKeep.Get("rsqff_pocket_u", p) ? RSQFF_CvKeep.Get("rsqff_pocket_u", p).GetFloat() : -0.28;
		// toward the main hand: the right for a right-handed player (a negative "left")
		double left = LeftHanded() ? l : -l;
		Vector3 neck = FromEyes(pmo, -0.10, 0.10);
		double vu = Vu();
		f += 0.10; u += 0.10;     // the neck back to the eyes' line in the body's frame
		Vector2 fw = (cos(bodyYaw), sin(bodyYaw)), lf = (-sin(bodyYaw), cos(bodyYaw));
		Vector2 xy = (fw * f + lf * left) * vu;
		return neck + (xy.x, xy.y, u * vu / Ps(pmo));
	}

	// THE FLARES' ONE HOME (owner 11-11 15:19: "another diamond holster which seems to spawn a flare, i want that gone, flare
	// has its own"). With RSQ Tactical Rig's flare holster live for this player (asked by name: RSQTR_RigService
	// "flare.home" 1), the flares live there only and this pack's chest pocket is OFF: no grab, no zone published (so the rig
	// draws no diamond there), no flare drawn there. 0: the pocket is their home. No rig, or a rig too old to answer (-1):
	// the pocket, as before.
	static bool RigFlareHome(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next())
		{
			int v = s.GetInt("flare.home", "", 0, 0, pmo);
			if (v >= 0) return v == 1;
		}
		return false;
	}

	// THE FLASHLIGHT CLIP BESIDE THE FLARE HOLSTER (owner 11-11 15:19: "lets move the flashlight adjacent to the flare, you
	// pick where"): with RSQ Tactical Rig on, the rig says where the clip hangs (RSQTR_RigService "torch.x/y/z": a hand's
	// width behind its flare holster, in the rig's own body frame; its rig.zs RSQTR_Region.TORCH_F note has the measures).
	// false: no rig answer, the clip hangs at this pack's own place (RSQFF_Torches.Clip).
	// ONE PLACE, WORKED OUT ONCE (performance, 2026-11-27): "torch.y" and "torch.z" each made the rig work the whole place
	// out again (its TorchAt), three times for one point, several times a tic (the clip drawn, the clip published). The y
	// and z are asked as "torch.y.last" / "torch.z.last" now, straight after "torch.x" with nothing run between: the rig
	// hands out the y and z of the place it just worked out for "torch.x" (TacticalRig hooks.zs), the same numbers
	// "torch.y" / ".z" would work out again. A rig from before this answers 1e9 to those (it does not know them, and
	// does nothing else); then "torch.y" / ".z" are asked as before.
	static bool, Vector3 RigTorch(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next())
		{
			double x = s.GetDouble("torch.x", "", 0, 0, pmo);
			if (x >= 1e8) continue;
			double y = s.GetDouble("torch.y.last", "", 0, 0, pmo);
			if (y >= 1e8) y = s.GetDouble("torch.y", "", 0, 0, pmo);
			double z = s.GetDouble("torch.z.last", "", 0, 0, pmo);
			if (z >= 1e8) z = s.GetDouble("torch.z", "", 0, 0, pmo);
			return true, (x, y, z);
		}
		return false, (0, 0, 0);
	}

	// A POINT OF THE FLARE DRAWN IN THE OFF HAND: md3 cm (mx, my, mz) of flare_h.md3 through the engine's hand-model
	// transform (RSQ Tactical Rig RSQTR_Cig.HandPoint, unchanged but for the hand: always the off hand here).
	static Vector3 HandPoint(PlayerPawn pmo, int h, double mx, double my, double mz)
	{
		let wsv = RSQFF_CvKeep.Find("vr_weaponScale");
		double ws = wsv ? wsv.GetFloat() : 1.02;
		Vector3 v = (-ws * my, ws * mz - 10 + 5, -ws * mx - 24 + 30) * 0.01;
		bool rightHanded = !LeftHanded();
		int idx = (h == 1) ? (rightHanded ? 0 : 1) : (rightHanded ? 1 : 0);
		Weapon w = h == 0 ? pmo.player.ReadyWeapon : pmo.player.OffhandWeapon;
		if (idx == 0 && !(w && w.bNoAutoReverse)) v.x = -v.x;
		double yw = h == 0 ? pmo.AttackAngle : pmo.OffhandAngle;
		double pt = h == 0 ? pmo.AttackPitch : pmo.OffhandPitch;
		double rl = -(h == 0 ? pmo.AttackRoll : pmo.OffhandRoll);
		v = (v.x * cos(rl) - v.y * sin(rl), v.x * sin(rl) + v.y * cos(rl), v.z);
		v = (v.x, v.y * cos(pt) - v.z * sin(pt), v.y * sin(pt) + v.z * cos(pt));
		v = (v.x * cos(yw) + v.z * sin(yw), v.y, -v.x * sin(yw) + v.z * cos(yw));
		double vu = Vu();
		// 2026-12-12 code read: the hand was read from the raw field (Pos), which is where the LAST FRAME drew it -- the
		// frame's interpolated eye, not the body now -- so the lens (and the beam, the held flare's Tip / Axis) trailed the
		// walking body by up to most of a tic, and on a tic with no frame before it (a hitch) stood a whole step behind,
		// then jumped. RSQFF_HandSync was included and registered but never asked: now the hand on the body NOW, as
		// Distance Grab, Grapple, Melee and Tactical Rig read it.
		Vector3 base = Pos(pmo, h);
		if (pmo.player) base = RSQFF_HandSync.Fix(pmo, base, h);
		return base + (vu * v.x, -vu * v.z, vu * v.y / Ps(pmo));
	}

	static Vector3 Tip(PlayerPawn pmo) { return HandPoint(pmo, 1, TIP_X, TIP_Y, TIP_Z); }
	// the flare's direction in the world, butt to burning end (for a flare that leaves the hand)
	static Vector3 Axis(PlayerPawn pmo)
	{
		Vector3 a = HandPoint(pmo, 1, TIP_X, TIP_Y, TIP_Z), b = HandPoint(pmo, 1, TIP_X - AX_X * 10, TIP_Y - AX_Y * 10, TIP_Z - AX_Z * 10);
		Vector3 d = a - b;
		d.z *= Ps(pmo);
		double l = d.Length();
		return l > 0 ? d / l : (1, 0, 0);
	}
}
