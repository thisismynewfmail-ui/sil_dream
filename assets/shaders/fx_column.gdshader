shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.86, 0.5, 1.0);
uniform float strength = 0.30;
void fragment() {
	float up = 1.0 - UV.y * 2.0;
	float v = clamp(UV.y * 2.0, 0.0, 1.0);          // cylinder side occupies the top half of UV
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.5);
	float a = pow(v, 1.7) * (0.35 + 0.65 * edge);
	ALBEDO = color.rgb * a * strength * (0.92 + 0.08 * sin(TIME * 3.0 + UV.y * 20.0));
}
