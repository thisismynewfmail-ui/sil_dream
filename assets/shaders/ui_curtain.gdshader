shader_type canvas_item;
uniform float cover = 1.0;      // 1 hidden, 0 shown
uniform float tiles = 0.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
float h(vec2 p) { p = fract(p * vec2(443.897, 441.423)); p += dot(p, p.yx + 19.19); return fract((p.x + p.y) * p.x); }
void fragment() {
	float a = cover;
	vec3 c = tint.rgb;
	if (tiles > 0.5) {
		vec2 g = vec2(32.0, 18.0);
		vec2 id = floor(UV * g), f = fract(UV * g);
		float t = 1.0 - (id.y * 0.86 + h(id) * 2.6) / (g.y + 0.6);   // rows finish roughly in order
		float d = cover - t;
		a = step(0.0, d);
		float busy = step(0.0, d) * step(d, 0.055);
		vec2 e = min(f, 1.0 - f) * vec2(1.0, 1.0);
		float corner = step(min(e.x, e.y), 0.05) * step(max(e.x, e.y), 0.34);
		c = mix(c, vec3(1.0, 0.72, 0.30), busy * corner);
	}
	COLOR = vec4(c, a);
}
