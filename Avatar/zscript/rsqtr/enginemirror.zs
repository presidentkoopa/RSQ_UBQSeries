// THE FLOATING COPY ON RS ENGINE'S OWN BODY (mirror.zs). That body is no set of pieces to copy one by one: the engine is asked, by name, to draw it once more where the copy
// stands (RSA_BodyCopyService: the body as it is at every picture, its helmet, its holsters with the guns in them, and what the hands hold). QuestZDoom 17.3 has no such
// service, and an engine without it answers nothing: the copy is then what it always was.
class RSQTR_EngineMirror play
{
	const SHOWN = 1; const MAIN = 2; const OFF = 4;      // what comes back: it stands there; a model of that hand's gun is in its hand

	static Service Ask(PlayerPawn pmo)
	{
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		if (!av || !pmo || !av.EngineBody(pmo)) return null;
		let sv = RSQTR_Lookup.Find(/*keep*/"RSA_BodyCopyService").Next();
		return sv && sv.GetInt("ready", "", 0, 0, pmo) ? sv : null;
	}
	// `v` as it is about to be drawn: its plane, side, back or web. 0: the engine draws none
	static int Show(RSQTR_MirrorView v, PlayerPawn pmo)
	{
		let sv = Ask(pmo);
		if (!sv) return 0;
		Vector3 a, b;
		double ya, yb, pb = 0, size = 1;
		bool flip = !v.back || v.web;
		if (v.web)
		{
			a = v.anchor; ya = atan2(v.bF.y, v.bF.x);
			b = v.wO; yb = atan2(-v.wRt.x, v.wRt.y); pb = -asin(clamp(v.wN.z, -1.0, 1.0));
			size = v.wk;
		}
		else
		{
			Vector2 to = (-v.n.y, v.n.x) * v.side;
			ya = v.yaw;
			if (v.back)
			{
				a = v.head;
				to += a.xy + v.n * (2 * ((v.plane - a.xy) dot v.n));
				yb = ya;
			}
			else
			{
				a = (v.plane.x, v.plane.y, v.head.z);
				to += v.plane;
				yb = ya + 180;
			}
			b = (to.x, to.y, a.z);
		}
		return sv.GetInt("show", String.Format("%.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.5f", a.x, a.y, a.z, ya, b.x, b.y, b.z, yb, pb, size), v.slot, flip ? 1 : 0, pmo);
	}
	static void Hide(int slot)
	{
		let sv = RSQTR_Lookup.Find(/*keep*/"RSA_BodyCopyService").Next();
		if (sv) sv.GetInt("hide", "", slot);
	}
}
