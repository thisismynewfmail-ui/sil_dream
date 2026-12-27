// The floor of Level One: solid one-metre blocks of grey and rust marble, each cut from a different part of the slab.
uniform sampler2D grey_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D polish_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float marble_scale = 0.40;     // texture repeats per metre

struct Checker { vec3 albedo; float rough; float seam; vec2 bevel; };

Checker checker_at(vec3 wp, vec3 wn, vec3 dx, vec3 dy) {
	Checker c;
	vec3 inside = wp - wn * 0.02;
	vec2 id = floor(inside.xz);
	float par = mod(id.x + id.y, 2.0);
	vec2 h = sd_hash2(id);
	float rot = floor(h.x * 4.0) * (PI * 0.5);
	mat2 R = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot)));
	vec2 uv = R * sd_box_uv(wp, wn) * marble_scale + h * 7.0;
	vec2 gx = R * sd_box_uv(dx, wn) * marble_scale, gy = R * sd_box_uv(dy, wn) * marble_scale;
	vec3 a = par < 0.5 ? textureGrad(grey_tex, uv, gx, gy).rgb : textureGrad(rust_tex, uv, gx, gy).rgb;
	a *= 0.86 + 0.28 * h.y;
	// butt joints: a hairline, gone by the time it would alias
	vec2 e = abs(wn.y) > 0.5 ? fract(wp.xz) : (abs(wn.x) > 0.5 ? vec2(fract(wp.z), 0.5) : vec2(fract(wp.x), 0.5));
	vec2 d = min(e, 1.0 - e);
	float px = max(length(dx), length(dy));
	float seam = 1.0 - smoothstep(0.0015, 0.0045 + px, min(d.x, d.y));
	seam *= 1.0 - smoothstep(0.004, 0.02, px);
	vec3 pol = textureGrad(polish_tex, sd_box_uv(wp, wn) * 0.23, sd_box_uv(dx, wn) * 0.23, sd_box_uv(dy, wn) * 0.23).rgb;
	c.albedo = a * (1.0 - 0.62 * seam);
	c.rough = clamp(0.10 + 0.10 * pol.r + 0.10 * pol.g + 0.10 * pol.b + 0.5 * seam, 0.05, 1.0);
	c.seam = seam;
	c.bevel = (pol.rg - 0.5);
	return c;
}
