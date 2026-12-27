shader_type canvas_item;
// Losing fidelity shows at the edges first, as edges do: they go jagged.
uniform float flash = 0.0;
uniform float low = 0.0;
uniform float sand = 0.0;
uniform float dir_angle = 0.0;
uniform float dir_amount = 0.0;
float h(vec2 p) { p = fract(p * vec2(443.897, 441.423)); p += dot(p, p.yx + 19.19); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 px = 1.0 / SCREEN_PIXEL_SIZE;
	float cell = mix(14.0, 26.0, low);
	vec2 q = (floor(FRAGCOORD.xy / cell) + 0.5) * cell / px * 2.0 - 1.0;
	float e = max(abs(q.x), abs(q.y));
	float n = h(floor(FRAGCOORD.xy / cell) + floor(TIME * 5.0) * 0.37);
	float a = smoothstep(1.02 - 0.34 * low, 1.06, e + n * 0.18 * low) * low * 0.85;
	a = max(a, smoothstep(0.80, 1.05, e + n * 0.12) * flash * 0.75);
	vec3 c = mix(vec3(0.55, 0.04, 0.05), vec3(0.03, 0.0, 0.05), step(0.55, n) * low);
	vec2 p = (UV - 0.5) * vec2(px.x / px.y, 1.0);
	float ang = atan(p.x, -p.y), d = abs(atan(sin(ang - dir_angle), cos(ang - dir_angle)));
	float r = length(p);
	float arc = step(d, 0.30) * step(0.235, r) * step(r, 0.25) * dir_amount;
	c = mix(c, vec3(1.0, 0.30, 0.22), step(0.01, arc));
	a = max(a, arc * 0.9);
	float g = smoothstep(0.55, 1.2, e) * clamp(sand, 0.0, 1.0) * 0.5 * (0.6 + 0.4 * h(FRAGCOORD.xy * 0.5 + floor(TIME * 9.0)));
	COLOR = vec4(mix(c, vec3(0.62, 0.45, 0.37), step(a, g)), max(a, g));
}
