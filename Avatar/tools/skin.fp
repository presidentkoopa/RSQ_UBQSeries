// SKIN THAT CATCHES LIGHT (Avatar/tools/skin.fp; tools/shine.py writes each pack's copy and the picture BODYMAP it reads).
// A body is painted, and paint does not move. Sweat, leather, plate and wet blood do: what they show of the room slides over them as you turn
// your arm. Two lamps, a sky and the ground are reflected here from where the eye is, so it works with no lamp in the map and differs between your eyes.
// One picture is read beside the skin (which way it leans, how much it gives back, how polished it is), and nothing loops: it has to run on a Quest.
// Where the picture says a thing gives nothing back (cloth), the skin comes out as it went in.
void SetupMaterial(inout Material mat)
{
	SetMaterialProps(mat, vTexCoord.st);
	vec4 m = texture(BODYMAP, vTexCoord.st);
	vec3 skin = mat.Base.rgb;
	float top = max(max(skin.r, max(skin.g, skin.b)), 0.02);
	// blood is wet: dark red gives back light whatever it lies on
	float wet = smoothstep(0.55, 0.85, (skin.r - max(skin.g, skin.b)) / top) * smoothstep(0.06, 0.14, skin.r);
	float back = max(m.b, 0.26 * wet), polish = max(m.a, 0.72 * wet);

	// the relief, stood up on the surface (the engine's own way: main.fp cotangent_frame)
	vec3 g = normalize(vWorldNormal.xyz), p1 = dFdx(pixelpos.xyz), p2 = dFdy(pixelpos.xyz);
	vec2 u1 = dFdx(vTexCoord.st), u2 = dFdy(vTexCoord.st), lean = (m.rg * 255.0 - 128.0) / 127.0;
	vec3 a = cross(g, p2), b = cross(p1, g), t = a * u1.x + b * u2.x, s = a * u1.y + b * u2.y;
	vec3 n = normalize(g + (t * lean.x + s * lean.y) * inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-12)));

	vec3 v = normalize(uCameraPos.xyz - pixelpos.xyz), r = reflect(-v, n);
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0), edge2 = edge * edge;
	float tight = mix(4.0, 70.0, polish * polish), bright = 0.35 + 1.75 * polish;
	vec3 room = mix(vec3(0.10, 0.08, 0.06), vec3(0.34, 0.37, 0.42), smoothstep(-0.5, 0.9, r.y));                       // ground to sky
	room += vec3(1.00, 0.90, 0.76) * bright * pow(max(dot(r, vec3(0.48, 0.80, 0.36)), 0.0), tight);                     // a warm lamp, high on one side
	room += vec3(0.62, 0.76, 0.95) * bright * 0.55 * pow(max(dot(r, vec3(-0.70, 0.45, -0.55)), 0.0), tight * 0.7);      // a cold one on the other
	float f = back * (0.42 + 0.58 * edge2 * edge2) + 0.10 * back * edge2;
	vec3 own = mix(vec3(1.0), skin / top, smoothstep(0.35, 0.75, back));                                               // metal keeps its own colour
	mat.Base.rgb = skin * (1.0 + 0.30 * back * dot(n - g, vec3(0.30, 0.85, 0.20))) + room * f * own * 1.35;
	mat.Normal = n;
}
