// the little window in the gun's ring: what the last portal sees, straight ahead of it, a little round at its edge
vec4 ProcessTexel()
{
	vec2 p = (vTexCoord.st - 0.5) * 2.0; float r = dot(p, p); vec2 t = p * (0.40 + 0.10 * r);
	vec3 c = getTexel(vec2(0.5 + t.x, 0.5 + t.y)).rgb;
	return vec4(c * (1.0 - smoothstep(0.72, 1.0, r) * 0.85) + vec3(0.0, 0.020, 0.020), 1.0);
}
