shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
#include "sd_common.gdshaderinc"
uniform sampler2D day_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // R cloud, G ocean, B city
uniform float exposure = 1.0;
uniform vec3 grade : source_color = vec3(1.0);      // the reference is a colder, darker planet than the real one
uniform float cloud_spin = 0.0011;
uniform vec3 air : source_color = vec3(0.23, 0.26, 0.62);
varying vec3 wn;
varying vec3 wp;
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize(wn), v = normalize(CAMERA_POSITION_WORLD - wp), l = -normalize(sd_sun_dir);
	vec3 day = texture(day_tex, UV).rgb;
	vec3 m = texture(mask_tex, UV).rgb;
	vec2 cuv = UV + vec2(sd_time * cloud_spin, 0.0);
	float cl = texture(mask_tex, cuv).r;
	float shade = texture(mask_tex, cuv + vec2(0.0016, -0.0010)).r;
	float nl = dot(n, l);
	float lit = smoothstep(-0.10, 0.75, nl);
	float nv = clamp(dot(n, v), 0.0, 1.0);
	vec3 g = mix(day, vec3(dot(day, vec3(0.33))) * vec3(0.55, 0.78, 1.20) + vec3(0.003, 0.007, 0.016), m.g);
	g = mix(g, vec3(dot(g, vec3(0.3, 0.55, 0.15))), 0.34);
	g *= 1.0 - 0.55 * smoothstep(0.1, 0.8, shade);
	vec3 h = normalize(l + v);
	g += vec3(1.0, 0.86, 0.66) * pow(max(dot(n, h), 0.0), 70.0) * m.g * 0.55 * (1.0 - cl);
	vec3 c = mix(g, vec3(0.52, 0.68, 0.84), smoothstep(0.12, 0.90, cl) * 0.88) * (vec3(lit) + (1.0 - lit) * vec3(0.045, 0.072, 0.130));      // never quite black: the reference keeps its far limb
	c += m.b * vec3(1.0, 0.66, 0.30) * (1.0 - smoothstep(-0.18, 0.06, nl)) * (1.0 - 0.8 * cl) * 0.85;
	float limb = pow(1.0 - nv, 2.6);
	c = mix(c, air * (0.04 + 0.60 * lit), limb * 0.60);
	ALBEDO = c * exposure * grade;
}
