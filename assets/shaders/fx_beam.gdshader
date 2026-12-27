shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec4 color : source_color = vec4(1.0);
uniform float energy = 3.0;
uniform vec3 a;
uniform vec3 b;
uniform float width = 0.035;
void vertex() {
	vec3 va = (VIEW_MATRIX * vec4(a, 1.0)).xyz, vb = (VIEW_MATRIX * vec4(b, 1.0)).xyz;
	vec3 p = mix(va, vb, UV.y);
	vec3 side = normalize(cross(vb - va, p));
	p += side * (UV.x - 0.5) * (width + length(p) * 0.0022);
	VERTEX = p;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = abs(UV.x - 0.5) * 2.0;
	float core = smoothstep(0.32, 0.0, d), halo = pow(1.0 - d, 2.5);
	ALBEDO = mix(color.rgb, vec3(1.0), core * 0.8) * (core + halo * 0.5) * energy;
}
