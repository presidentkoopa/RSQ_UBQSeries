// RSQ Optimization, Light Fire Sky (zscript/rsqgo/firesky.zs): the burning sky of Doom 64: Unseen Evil. Its own shader
// (shaders/d64ue/sky_3d.fp, ISFIRESKY) lays a 64 x 128 picture round the sky, twelve times about, its foot on the horizon, mirrored below
// it. The same here, from one picture of 128 ready frames (16 x 8, 64 x 80 each: above that the fire is out), 17.5 a second.
vec4 Process(vec4 color)
{
	vec3 p = normalize(pixelpos.xyz);
	float up = abs(p.y);
	float row = up * 128.0;
	if (up <= 0.005 || row >= 80.0) return vec4(0.0, 0.0, 0.0, 1.0);
	float u = fract(atan(p.z, p.x) * (6.0 / 3.14159265358979));
	int f = int(mod(floor(timer * 17.5), 128.0));
	int x = min(int(u * 64.0), 63) + (f - (f / 16) * 16) * 64;
	int y = 79 - int(row) + (f / 16) * 80;
	return vec4(texelFetch(fireTex, ivec2(x, y), 0).rgb, 1.0);
}
