// RSQ FnF -- THE FIELD (2026-12-18). The series plays with the game's dynamic lights off (owner: "we aren't using
// dynamic lights anymore"), and the flashlight's pool and a flare's glow were dynamic lights: they lit nothing.
// RSQ Texture Lights has THE FIELD: every wall, floor, ceiling and monster works light out for its own pixels in its
// own shader. So when the field is there, the flashlight is a real cone of light from the lens and a flare a point
// light, both worked out by the surfaces themselves, and this mod makes no dynamic light at all.
//
// NO DEPENDENCY EITHER WAY. Texture Lights is asked by name (its service RSTL_Service; TextureLights zscript/rstl/
// torch.zs has the words). Not loaded, too old to answer, its field switched off, or its Flashlight And Flares row
// off: the answer is "not shown", and the flashlight's pool light and the flare's light are made exactly as before.
// The answer is asked again every time a light is told, so a switch thrown in mid game is followed at once.
//
// WHAT IS SENT (GetInt on RSTL_Service; 1 back means the field shows it):
//   "torch.ready"                              asked once a tic at most
//   "torch.beam", numbers, the player's number every tic the flashlight is on:
//        "x y z dx dy dz inner outer reach rgb strength mx my mz ax ay az [hx hy hz]"
//        the lens, the light's direction (the weighted one: torch.zs THE WEIGHT), Beam Size's angles (the battery's
//        narrowing in them), the reach, Beam Color, the strength (the battery's dim x the warm-up), how far the lens
//        and the direction will move in this tic (the field places the beam every frame along them), and where the
//        beam's middle lands, when it lands (the field's bounce light comes from there)
//   "torch.beam.off", "", the player's number  switched off or put away
//   "torch.flare", numbers, 0, 0, the flare    at each flicker step, and for the held flare every tic:
//        "zofs reach rgb strength [mx my mz]"  reach = twice the light's radius (what a dynamic light of that
//        radius lit); mx my mz only for the flare in the hand: how far the hand will carry it this tic
//   "torch.flare.off", "", 0, 0, the flare     dark, spent or gone

// THE ANSWER, kept for the tic (a service: the only script object the engine keeps for a whole session in every scope)
class RSQFF_FieldAsk : Service
{
	private Service tl;
	private bool looked;
	private int askTic;
	private bool answer;

	play Service Lights()
	{
		if (!looked)
		{
			looked = true;
			let it = ServiceIterator.Find("RSTL_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') { tl = s; break; }
		}
		return tl;
	}

	play bool Ready()
	{
		int now = level.maptime + 1;
		if (askTic == now) return answer;
		askTic = now;
		let s = Lights();
		answer = s && s.GetInt("torch.ready") == 1;
		return answer;
	}
}

class RSQFF_Field play
{
	static RSQFF_FieldAsk Ask() { return RSQFF_FieldAsk(Service.Find("RSQFF_FieldAsk")); }

	static bool Ready()
	{
		let a = Ask();
		return a && a.Ready();
	}

	// the flashlight's beam for this tic. true: the field shows it (make no light).
	static bool Beam(int n, Vector3 lens, Vector3 dir, double inner, double outer, double reach, Color col, double strength,
		Vector3 mv, Vector3 dv, bool lands, Vector3 hit)
	{
		let a = Ask();
		if (!a || !a.Ready()) return false;
		String s = String.Format("%.3f %.3f %.3f %.6f %.6f %.6f %.2f %.2f %.0f %d %.3f %.3f %.3f %.3f %.6f %.6f %.6f",
			lens.x, lens.y, lens.z, dir.x, dir.y, dir.z, inner, outer, reach, (col.r << 16) | (col.g << 8) | col.b, strength,
			mv.x, mv.y, mv.z, dv.x, dv.y, dv.z);
		if (lands) s = s .. String.Format(" %.2f %.2f %.2f", hit.x, hit.y, hit.z);
		return a.Lights().GetInt("torch.beam", s, n) == 1;
	}

	static void BeamOff(int n)
	{
		let a = Ask();
		let s = a ? a.Lights() : null;
		if (s) s.GetInt("torch.beam.off", "", n);
	}

	// a flare's light. led: it is carried in a hand (placed each tic), mv is how far it will be carried this tic.
	static bool Flare(Actor f, double zofs, double reach, Color col, bool led, Vector3 mv)
	{
		let a = Ask();
		if (!f || !a || !a.Ready()) return false;
		String s = String.Format("%.2f %.1f %d 1", zofs, reach, (col.r << 16) | (col.g << 8) | col.b);
		if (led) s = s .. String.Format(" %.3f %.3f %.3f", mv.x, mv.y, mv.z);
		return a.Lights().GetInt("torch.flare", s, 0, 0, f) == 1;
	}

	static void FlareOff(Actor f)
	{
		let a = Ask();
		let s = a ? a.Lights() : null;
		if (s && f) s.GetInt("torch.flare.off", "", 0, 0, f);
	}
}
