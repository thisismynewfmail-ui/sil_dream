shader_type spatial;
// Index of refraction 1.52. Whatever is behind him arrives late, bent, and slightly the wrong colour.
render_mode blend_mix, cull_back, depth_draw_opaque, unshaded, shadows_disabled;
#include "sd_common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D env_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 body : source_color = vec3(0.90, 0.97, 1.0);
uniform float bend = 0.055;
uniform float env_strength = 1.1;
instance uniform float reveal : instance_index(0) = 1.0;
instance uniform vec2 reveal_y : instance_index(1) = vec2(0.0, 1.0);
instance uniform float use_probes : instance_index(5) = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 n = normalize(NORMAL);
	float nv = clamp(dot(n, VIEW), 0.0, 1.0);
	float f = 0.045 + 0.955 * pow(1.0 - nv, 3.6);
	float aspect = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	float k = bend * (0.35 + 0.65 * (1.0 - nv)) * clamp(2.2 / -VERTEX.z, 0.25, 1.1);
	vec2 d = -n.xy * vec2(aspect, -1.0) * k;
	vec3 c = vec3(texture(screen, SCREEN_UV + d * 0.978).r, texture(screen, SCREEN_UV + d).g, texture(screen, SCREEN_UV + d * 1.022).b);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 e = textureLod(env_tex, sd_equirect(r), 1.5).rgb * env_strength;
	vec3 thick = mix(vec3(1.0), body * body, 0.35 + 0.65 * (1.0 - nv));      // more glass along the edges, so more colour
	ALBEDO = c * thick * (1.0 - f) + e * f * 0.85 + vec3(0.55, 0.80, 1.0) * pow(1.0 - nv, 5.0) * 0.22;
	ALPHA = smoothstep(0.0, 0.02, reveal - (reveal_y.y - op.y) / max(reveal_y.y - reveal_y.x, 0.001)) + step(0.999, reveal);
}
