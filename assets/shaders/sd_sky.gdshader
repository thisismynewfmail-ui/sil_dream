shader_type sky;
// Vacuum. Resolution-independent stars, plus the faintest dust so black is never dead.
uniform float star_density : hint_range(0.0, 1.0) = 0.13;
uniform float star_gain = 0.55;
uniform vec3 dust_color : source_color = vec3(0.10, 0.09, 0.20);
uniform vec3 radiance_top : source_color = vec3(0.03, 0.035, 0.06);
uniform vec3 radiance_bottom : source_color = vec3(0.07, 0.10, 0.18);

float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
vec3 h3(vec3 p) { return vec3(h1(p), h1(p + 17.3), h1(p + 41.9)); }
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1)), f.x), f.y), f.z);
}
vec3 stars(vec3 d, float scale, float keep, float gain, float px) {
	vec3 a = abs(d);
	float face; vec2 uv;
	if (a.x > a.y && a.x > a.z) { uv = d.yz / a.x; face = d.x > 0.0 ? 1.0 : 2.0; }
	else if (a.y > a.z) { uv = d.xz / a.y; face = d.y > 0.0 ? 3.0 : 4.0; }
	else { uv = d.xy / a.z; face = d.z > 0.0 ? 5.0 : 6.0; }
	uv *= scale;
	vec2 c = floor(uv);
	vec3 r = h3(vec3(c, face * 13.0 + scale));
	if (r.x > keep) return vec3(0.0);
	vec3 q = h3(vec3(c, face * 29.0 + scale));
	float dist = length(uv - c - 0.15 - 0.7 * q.xy) / scale;
	float mag = pow(q.z, 5.0);
	float rad = px * (0.62 + 0.85 * mag);
	float s = 1.0 - smoothstep(rad * 0.35, rad, dist);
	vec3 col = mix(vec3(1.0, 0.72, 0.48), vec3(0.62, 0.76, 1.0), smoothstep(0.15, 0.85, r.y));
	col = mix(vec3(1.0), col, 0.62);
	return col * s * gain * (0.10 + 1.6 * mag);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(radiance_bottom, radiance_top, smoothstep(-0.6, 0.5, d.y));
	} else {
		float px = max(length(dFdx(EYEDIR)), length(dFdy(EYEDIR))) * 1.15;
		vec3 c = vec3(0.0022, 0.0021, 0.0030);
		float n = vn(d * 2.2 + 4.0) * 0.6 + vn(d * 5.1) * 0.28 + vn(d * 11.0) * 0.12;
		c += dust_color * pow(max(n - 0.42, 0.0), 2.0) * 0.55;
		c += stars(d, 42.0, star_density * 0.55, star_gain, px);
		c += stars(d, 95.0, star_density * 0.50, star_gain * 0.42, px * 0.85);
		c += stars(d, 170.0, star_density * 0.40, star_gain * 0.20, px * 0.8);
		if (LIGHT0_ENABLED) {              // a small, hard, white sun with the flare every render of that year had
			float a = acos(clamp(dot(d, LIGHT0_DIRECTION), -1.0, 1.0));
			vec3 sc = LIGHT0_COLOR;
			float disc = 1.0 - smoothstep(0.0135, 0.0150, a);
			c = mix(c, sc * 9.0, disc);
			c += sc * (0.55 * exp(-a * 46.0) + 0.050 * exp(-a * 9.0));
			vec3 up = normalize(cross(LIGHT0_DIRECTION, vec3(0.0, 1.0, 0.0))), side = cross(LIGHT0_DIRECTION, up);
			vec2 q = vec2(dot(d, up), dot(d, side));
			float ang = atan(q.y, q.x);
			float rays = pow(abs(cos(ang * 4.0 + 0.3)), 90.0) + 0.55 * pow(abs(cos(ang * 6.0 + 1.1)), 140.0);
			c += sc * rays * exp(-a * 15.0) * 0.32 * step(0.0, dot(d, LIGHT0_DIRECTION));
			float ring = smoothstep(0.006, 0.0, abs(a - 0.21)) * 0.030;
			c += vec3(0.75, 0.35, 0.95) * ring;
		}
		COLOR = c;
	}
}
