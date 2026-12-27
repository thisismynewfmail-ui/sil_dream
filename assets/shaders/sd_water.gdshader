shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
#include "sd_common.gdshaderinc"
// The pool in the atrium. Very still.
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform float refl_on = 0.0;
uniform float refl_y = 0.0;
uniform float ripple = 0.35;
uniform vec3 deep : source_color = vec3(0.02, 0.10, 0.12);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.35;
	vec2 p = wp.xz;
	vec2 d = vec2(sin(p.x * 3.1 + t * 1.7) + sin((p.x + p.y) * 5.3 - t * 2.3) * 0.5, cos(p.y * 3.7 - t * 1.4) + sin((p.y - p.x) * 4.7 + t * 1.9) * 0.5) * 0.0016 * ripple;
	vec3 n = normalize(vec3(d.x * 9.0, 1.0, d.y * 9.0));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float f = 0.10 + 0.90 * pow(1.0 - nv, 4.0);
	vec3 r = texture(refl_tex, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + d).rgb * refl_on;
	ALBEDO = vec3(0.0);
	EMISSION = r * f + deep * 0.25 * (1.0 - f);
	ROUGHNESS = 0.05;
	SPECULAR = 0.4;
	ALPHA = clamp(0.35 + f, 0.0, 1.0);
}
