shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx, shadows_disabled;
#include "sd_common.gdshaderinc"
uniform vec4 tint_color : source_color = vec4(0.80, 0.94, 0.95, 0.06);
uniform sampler2D env_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float env_strength = 1.0;
uniform float edge = 0.55;
uniform float roughness = 0.04;
instance uniform float reveal = 1.0;
void fragment() {
	vec3 n = FRONT_FACING ? normalize(NORMAL) : -normalize(NORMAL);
	NORMAL = n;
	float nv = clamp(dot(n, VIEW), 0.0, 1.0);
	float f = 0.04 + 0.96 * pow(1.0 - nv, 4.0);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 e = textureLod(env_tex, sd_equirect(r), 1.0).rgb * env_strength;
	ALBEDO = tint_color.rgb * 0.25;
	ROUGHNESS = roughness;
	EMISSION = e * f * 0.42 + tint_color.rgb * pow(1.0 - nv, 2.5) * edge * 0.10;
	ALPHA = clamp(tint_color.a + f * 0.40 + edge * 0.18 * pow(1.0 - nv, 3.0), 0.0, 0.95) * reveal;
}
