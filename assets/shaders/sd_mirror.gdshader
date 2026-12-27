shader_type spatial;
render_mode unshaded, cull_back;
// A working mirror. Silvered glass, a little age round the edge, and no sign of you.
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform float refl_on = 0.0;
uniform float refl_y = 0.0;
uniform vec3 tint : source_color = vec3(0.90, 0.94, 0.93);
void fragment() {
	vec2 e = min(UV, 1.0 - UV);
	float edge = smoothstep(0.0, 0.03, min(e.x, e.y));
	vec3 r = texture(refl_tex, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y)).rgb;
	ALBEDO = mix(vec3(0.10, 0.11, 0.12), r * tint, refl_on * mix(0.72, 0.95, edge));
}
