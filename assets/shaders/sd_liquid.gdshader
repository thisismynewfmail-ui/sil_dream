shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always, shadows_disabled;
#include "sd_common.gdshaderinc"
// What Ior is drinking. `level` is a height in object space; the surface tilts when he does.
uniform vec4 color : source_color = vec4(0.16, 0.36, 0.95, 1.0);
instance uniform float level : instance_index(9) = 0.5;
instance uniform vec4 tint : source_color, instance_index(2) = vec4(1.0);
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float h = level + sin(TIME * 1.7 + op.x * 9.0) * 0.003;
	if (op.y > h) discard;
	vec3 c = color.rgb * tint.rgb;
	float top = smoothstep(0.03, 0.0, h - op.y);
	float nv = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	ALBEDO = c * 0.35;
	EMISSION = c * (0.10 + 0.30 * pow(1.0 - nv, 2.0) + 0.55 * top) + (FRONT_FACING ? vec3(0.0) : c * 0.25);
	ROUGHNESS = 0.05;
	ALPHA = 0.78;
}
