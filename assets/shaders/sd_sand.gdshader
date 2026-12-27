shader_type spatial;
render_mode cull_disabled;
#include "sd_common.gdshaderinc"
// The mesh is a unit body; this shader pours it. Below the neck it heaps, above it funnels.
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float level : instance_index(9) = 0.5;        // 0 empty .. 1 full
instance uniform float upper : instance_index(10) = 0.0;        // 1 for the top bulb
uniform float half_h = 1.79;
varying vec3 p;
float glass_r(float t) { t = clamp(t, 0.0, 1.0); return t < 0.80 ? 0.062 + 0.538 * (1.0 - pow(1.0 - t / 0.80, 1.55)) : 0.600 - 0.03 * pow((t - 0.80) / 0.20, 2.0); }
void vertex() {
	vec2 dir = length(VERTEX.xz) > 1e-4 ? normalize(VERTEX.xz) : vec2(0.0);
	float full = pow(clamp(level, 0.0, 1.0), upper > 0.5 ? 0.5 : 0.62) * 0.80;
	float y, r, q = UV.x, v = 1.0 - UV.y;      // glTF counts V from the top
	if (upper > 0.5) {
		float top = full;
		if (v <= 1.0) { y = v * top; r = glass_r(y) - 0.010; }
		else { r = q * (glass_r(top) - 0.010); y = top - (1.0 - q) * min(top, 0.30) * 0.75; }
		y *= half_h;
	} else {
		float heap = full;                        // measured up from the floor of the bulb
		if (v <= 1.0) { float h = v * heap * 0.62; r = glass_r(1.0 - h) - 0.010; y = -(1.0 - h) * half_h; }
		else { float h = heap * 0.62; r = q * (glass_r(1.0 - h) - 0.010); y = -(1.0 - h - (1.0 - pow(q, 1.25)) * heap * 0.78) * half_h; }
	}
	VERTEX = vec3(dir.x * r, y, dir.y * r);
	NORMAL = normalize(v > 1.0 ? vec3(dir.x * 0.62 * (upper > 0.5 ? -1.0 : 1.0), 1.0, dir.y * 0.62 * (upper > 0.5 ? -1.0 : 1.0)) : vec3(dir.x, 0.0, dir.y));
	p = VERTEX;
}
void fragment() {
	if (level < 0.004) discard;
	vec3 gn = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = dot(gn, VIEW) < 0.0 ? -gn : gn;
	vec2 uv = sd_box_uv(p, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * 1.3;
	ALBEDO = mix(vec3(0.42), texture(sand_tex, uv).rgb, sd_textures);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
