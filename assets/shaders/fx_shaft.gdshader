shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float nv = abs(dot(normalize(NORMAL), VIEW));
	float v = clamp(UV.y * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.93, 0.78) * pow(nv, 2.0) * mix(0.10, 0.035, v) * smoothstep(1.0, 0.85, v);
}
