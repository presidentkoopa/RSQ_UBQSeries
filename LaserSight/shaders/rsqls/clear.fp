// clear.fp -- RSQ LaserSight: the rod's second surface, never drawn (owner 2026-12-15 15:11: the beam showed a rectangle on
// one side and not the other). The rod's flair planes are flat sheets along the beam; a sheet seen face-on draws a band and
// edge-on nothing, so in the headset it read as a rectangle that hides on one side. Every look is now drawn on the beam's
// own core (tools/gen_beams.py LOOKS); this surface's skin is this shader, which draws no pixel at all, whatever the
// render style, fog or filtering.
vec4 ProcessTexel()
{
	discard;
	return vec4(0.0);
}
