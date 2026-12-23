// RSQ Arcade Systems: a ball's polish (bowling, ski ball). Its color rolls with it; the lamps on it stay where the lamps are.
void SetupMaterial(inout Material material)
{
	vec4 c = getTexel(vTexCoord.st);
	vec3 n = normalize(vWorldNormal.xyz);
	vec3 v = normalize(uCameraPos.xyz - pixelpos.xyz);
	vec3 r = reflect(-v, n);
	float e = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float f = 0.10 + 0.55 * e * e * e;
	vec3 room = mix(vec3(0.05, 0.04, 0.06), vec3(0.20, 0.17, 0.26), smoothstep(-0.2, 0.9, r.y));
	room += vec3(1.0, 0.88, 0.70) * 5.0 * pow(max(dot(r, vec3(0.30, 0.90, -0.32)), 0.0), 160.0);         // the lamp over the return
	room += vec3(1.0, 0.24, 0.60) * 1.6 * exp(-(r.y - 0.16) * (r.y - 0.16) * 420.0) * smoothstep(0.1, 0.6, r.z);     // the line of light over the pins
	room += vec3(0.45, 0.35, 1.0) * 0.7 * exp(-(r.y - 0.22) * (r.y - 0.22) * 90.0) * smoothstep(0.2, 0.8, abs(r.x));
	vec3 col = c.rgb * (0.42 + 0.52 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0)) + room * f;
	material.Base = vec4(min(col, vec3(1.0)), c.a);
}
