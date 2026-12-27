shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "sd_common.gdshaderinc"
uniform float planet_radius = 1414.0;
uniform float shell_radius = 1500.0;
uniform vec3 air : source_color = vec3(0.25, 0.23, 0.66);
uniform float strength = 0.55;
varying vec3 wp;
varying vec3 centre;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; centre = MODEL_MATRIX[3].xyz; }
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD), oc = centre - CAMERA_POSITION_WORLD;
	vec3 closest = d * dot(oc, d) - oc;
	float h = (length(closest) - planet_radius) / (shell_radius - planet_radius);
	float a = h < 0.0 ? 1.0 : exp(-h * 6.5) * (1.0 - smoothstep(0.75, 1.0, h));
	float lit = smoothstep(-0.25, 0.7, dot(normalize(closest), -normalize(sd_sun_dir)));
	ALBEDO = air * a * lit * strength;
}
