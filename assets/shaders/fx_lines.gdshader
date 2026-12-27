shader_type spatial;
// The wireframe preview of a place nobody has rendered yet. Vertex colour carries a build-up order in alpha.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(0.35, 0.95, 1.0);
uniform float energy = 0.55;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
varying float ord;
varying vec3 wp;
float h(float n) { return fract(sin(n * 91.7) * 43758.5453); }
void vertex() { ord = COLOR.a; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (ord > progress) discard;
	float fresh = smoothstep(progress - 0.05, progress, ord) * step(progress, 0.999);
	float scan = 0.72 + 0.28 * step(0.5, fract(wp.y * 1.1 - TIME * 0.35));        // the old monitor, refreshing
	float idle = 0.92 + 0.08 * h(floor(TIME * 9.0));
	ALBEDO = mix(color, vec3(1.0), fresh) * (energy * scan * idle + fresh * 1.6);
}
