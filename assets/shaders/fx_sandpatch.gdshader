shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
#include "sd_common.gdshaderinc"
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grow = 1.0;
uniform float fade = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x), r = length(p);
	float edge = 0.80 + 0.10 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 7.0) + 0.03 * sin(a * 13.0 + 2.0);
	float d = 1.0 - smoothstep(edge * grow - 0.22, edge * grow, r);
	float g = sd_hash1(floor(UV * 420.0));
	ALBEDO = texture(sand_tex, UV * 2.2).rgb;
	ROUGHNESS = 1.0;
	ALPHA = step(g, d * 1.25) * fade * step(0.001, d);
}
