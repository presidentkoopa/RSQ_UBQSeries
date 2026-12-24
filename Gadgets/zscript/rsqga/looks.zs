// RSQ Gadgets -- WHAT A SKIN CAN WEAR (tools/looks.py; shaders/rsqga/RSQGA_Look.fp): RSQ FX Lab's effects on our own meshes. A look is put on one thing in
// the world by A_ChangeModel, surface by surface, as FX Lab Guns puts its own on a gun.
//   skins   a letter a surface of the model: 1 the cannon, 2 the heavy, 3 the light sentry, S the old yoke, M missile head, F flame head, K shock head,
//           D decoy, E shield, 4 wall charge, 5 clamp, 6 laser, 7 ball, P pads, 8 burner, 9 car, T stinger, O razor mite; - leaves that surface as it is
//   look    A1-A8 burning away in fire, G1-G8 in green (pad and disc), L1-L3 running dry, R0 empty (red), H0 overdriven, V0 charged; "" its own skin again
class RSQGA_Looks play
{
	static void Wear(Actor a, int which, String skins, String look)
	{
		if (!a) return;
		for (int i = 0; i < int(skins.Length()); i++)
		{
			String c = skins.Mid(i, 1);
			if (c == "-") continue;
			Name sk = 'None';
			if (look != "") sk = String.Format("QGX%s%s", c, look);
			a.A_ChangeModel("", which, "", "", i, "", sk, CMDL_USESURFACESKIN);
		}
	}
	// square sparks off a thing that burns away (FX Lab Hits' DISSOLVE DEATHS), n of them out of a box r by h
	static void Embers(Actor a, int n, double r, double h, bool green)
	{
		FSpawnParticleParams p;
		p.flags = SPF_FULLBRIGHT; p.style = STYLE_Add; p.startalpha = 1.0; p.fadestep = -1; p.sizestep = -0.06;
		for (int i = 0; i < n; i++)
		{
			int k = random[RSQGA_Fx](0, 9);
			p.color1 = k < 3 ? 0xFFF4D0 : green ? 0x40FF60 : k < 8 ? 0xFF8020 : 0x702010;
			p.size = frandom[RSQGA_Fx](1.5, 3.5);
			p.lifetime = random[RSQGA_Fx](14, 30);
			p.pos = a.pos + (frandom[RSQGA_Fx](-r, r), frandom[RSQGA_Fx](-r, r), frandom[RSQGA_Fx](0, h));
			p.vel = (frandom[RSQGA_Fx](-0.4, 0.4), frandom[RSQGA_Fx](-0.4, 0.4), frandom[RSQGA_Fx](0.4, 1.4));
			p.accel = (0, 0, 0.02);
			Level.SpawnParticle(p);
		}
	}
}
