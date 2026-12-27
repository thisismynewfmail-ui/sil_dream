shader_type spatial;
// Skin that is only ever seen second-hand. Lit from wherever you are standing.
render_mode unshaded, cull_back, shadows_disabled;
#include "sd_common.gdshaderinc"
uniform vec3 skin : source_color = vec3(1.0, 0.80, 0.75);
uniform vec3 deep : source_color = vec3(0.62, 0.22, 0.26);
instance uniform float reveal : instance_index(0) = 1.0;
instance uniform vec2 reveal_y : instance_index(1) = vec2(0.0, 1.0);
instance uniform vec4 tint : source_color, instance_index(2) = vec4(1.0);
instance uniform float glow : instance_index(3) = 1.0;
varying vec3 wp;
varying vec3 op;
void vertex() { op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (sd_mirror_clip(CAMERA_VISIBLE_LAYERS, wp)) discard;
	if (reveal < 1.0 && op.y < mix(reveal_y.y, reveal_y.x, reveal)) discard;
	vec3 n = normalize(NORMAL);
	float nv = clamp(dot(n, VIEW), 0.0, 1.0);
	float side = 0.5 + 0.5 * dot(n, normalize(vec3(0.55, 0.45, 0.55)));
	float form = pow(nv, 1.25) * mix(0.42, 1.0, side * side);
	vec3 c = mix(deep * 0.35, skin, form) + skin * pow(clamp(dot(n, normalize(vec3(0.35, 0.5, 0.8))), 0.0, 1.0), 26.0) * 0.55;
	ALBEDO = c * tint.rgb * glow * 1.9;
}
