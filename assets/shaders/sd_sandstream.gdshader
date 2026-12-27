shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "sd_common.gdshaderinc"
uniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;
instance uniform float flow : instance_index(11) = 1.0;
void fragment() {
	float n = sd_hash1(floor(vec2(UV.x * 26.0, (UV.y + sd_time * 2.6) * 46.0)));
	if (n > flow * 0.82) discard;
	ALBEDO = texture(sand_tex, vec2(UV.x, UV.y + sd_time * 2.0)).rgb * 1.15;
	ROUGHNESS = 1.0;
}
