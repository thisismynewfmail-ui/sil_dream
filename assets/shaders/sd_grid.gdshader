shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float x, float w) { float d = abs(fract(x - 0.5) - 0.5) / max(fwidth(x), 1e-5); return 1.0 - smoothstep(w, w + 1.0, d); }
void fragment() {
	float a = max(line(wp.x, 0.4), line(wp.z, 0.4)) * 0.35;
	a = max(a, max(line(wp.x * 0.1, 0.8), line(wp.z * 0.1, 0.8)) * 0.8);
	vec3 c = vec3(0.24, 0.26, 0.34);
	float ax = 1.0 - smoothstep(0.0, 1.5, abs(wp.x) / max(fwidth(wp.x), 1e-5)), az = 1.0 - smoothstep(0.0, 1.5, abs(wp.z) / max(fwidth(wp.z), 1e-5));
	c = mix(mix(c, vec3(0.75, 0.16, 0.20), az), vec3(0.16, 0.30, 0.75), ax);
	a = max(a, max(ax, az));
	ALBEDO = c;
	ALPHA = a * (1.0 - smoothstep(60.0, 210.0, length(wp.xz - CAMERA_POSITION_WORLD.xz)));
}
