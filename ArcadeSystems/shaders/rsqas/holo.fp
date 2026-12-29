// RSQ Arcade Systems: A MAP AS A HOLOGRAM (zscript/rsqas/hologram.zs). One model, sixteen clear level sheets over each other, and one painted picture of the map
// for all of them: a wall's dot holds its foot (red), its top (green) and that it is there (blue). Each sheet looks on through the picture along the line of
// sight down to the next sheet, so between them they show the walls standing, with a hot top edge, a dim foot and a breath of light between.
// Heights in the picture: 4 room units under the lowest floor is 0, 64 over that is 1. A green of nearly nothing is no wall but a light: 0 a monster's, 2 an item's.
// Marks in the picture's corners: which way up this driver holds it, its size in the room, its color. Floats carry a dot everywhere: GLSL ES 3.10.
const float HOLO_BASE = -14.0;
float HoloOver(float lo, float hi, float a, float b) { return max(0.0, min(hi, b) - max(lo, a)); }

void SetupMaterial(inout Material material)
{
	vec3 m = texture(ink, vec2(0.0156, 0.0054)).rgb;
	bool turned = m.g > m.r;
	float my = turned ? 0.9946 : 0.0054;
	vec3 dims = texture(ink, vec2(0.0859, my)).rgb * 255.0;
	vec3 hue = texture(ink, vec2(0.1484, my)).rgb;
	vec2 size = max(vec2(dims.r * 2.0, dims.g), vec2(1.0));
	float gap = max(dims.b * 0.25, 1.0) / 16.0;                     // from sheet to sheet

	vec3 dir = normalize(pixelpos.xyz - uCameraPos.xyz);
	float fall = max(abs(dir.y), 0.06);
	float reach = min(gap / fall, 40.0);                            // to the next sheet, along the line of sight
	int n = int(clamp(ceil(reach * length(dir.xz) / 1.1), 1.0, 14.0));
	float len = reach / float(n);
	float dz = len * fall;
	vec2 go = vec2(dir.x, -dir.z) / size;
	vec3 hot = hue + (vec3(1.0) - hue) * 0.45;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < n; i++)
	{
		float s = (float(i) + 0.5) * len;
		vec2 uv = vTexCoord.st + go * s;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.018 || uv.y > 0.982) continue;
		if (turned) uv.y = 1.0 - uv.y;
		vec3 c = textureLod(ink, uv, 0.0).rgb;
		if (c.b < 0.35) continue;                                   // (nearer its edge than that, a dot no longer says how high it is)
		float foot = c.r / c.b * 64.0, top = c.g / c.b * 64.0;
		float z = pixelpos.y + dir.y * s - HOLO_BASE, lo = z - dz * 0.5, hi = z + dz * 0.5;
		float k = c.b / (fall * 1.2);                               // (a wall is 1.2 thick)
		if (top < 1.0)
			sum += (top < 0.25 ? vec3(1.0, 0.91, 0.25) : vec3(0.59, 0.82, 1.0)) * HoloOver(lo, hi, foot - 1.2, foot + 1.2) * k;
		else
		{
			sum += hot * HoloOver(lo, hi, top - 0.8, top) * 0.85 * k;
			sum += hue * (HoloOver(lo, hi, foot, foot + 0.6) * 0.55 + HoloOver(lo, hi, foot, top) * 0.09) * k;
		}
	}
	material.Base = vec4(min(sum, vec3(1.0)), 1.0);
}
