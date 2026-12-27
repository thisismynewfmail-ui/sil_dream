shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying vec4 d;
void vertex() { d = INSTANCE_CUSTOM; }
void fragment() {
	float on = step(0.45, fract(sin(floor(TIME * (1.0 + d.x * 9.0) + d.y * 40.0) * 12.9898 + d.z * 78.2) * 43758.5));
	vec3 c = d.w < 0.6 ? vec3(0.25, 1.0, 0.35) : (d.w < 0.85 ? vec3(1.0, 0.70, 0.18) : vec3(1.0, 0.20, 0.14));
	ALBEDO = c * mix(0.10, 2.2, on);
}
