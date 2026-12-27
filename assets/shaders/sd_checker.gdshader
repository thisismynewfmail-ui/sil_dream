shader_type spatial;
render_mode cull_back, depth_draw_opaque;
#include "sd_common.gdshaderinc"
#include "checker.gdshaderinc"
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform float refl_on = 0.0;
uniform float refl_y = 0.0;            // height of the mirror plane this surface belongs to
uniform float refl_f0 = 0.095;
instance uniform float reveal : instance_index(0) = 1.0;   // tiles arrive one by one
instance uniform float carried : instance_index(7) = 0.0;   // 1: the pattern belongs to the piece, not the place
instance uniform vec3 carried_from : instance_index(8) = vec3(0.0);
instance uniform vec2 reveal_y : instance_index(1) = vec2(0.0, 1.0);
varying vec3 wp;
varying vec3 wn;
varying vec3 pp;
varying vec3 pn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	pp = carried > 0.5 ? VERTEX + carried_from : wp;
	pn = carried > 0.5 ? NORMAL : wn;
}

void fragment() {
	if (sd_mirror_clip(CAMERA_VISIBLE_LAYERS, wp)) discard;
	vec3 n = normalize(wn), q = normalize(pn);
	Checker c = checker_at(pp, q, dFdx(pp), dFdy(pp));
	if (reveal < 1.0) {
		vec2 id = floor((pp - q * 0.02).xz);
		float t = sd_hash1(id * 1.7) * 0.8 + 0.2 * reveal;
		if (reveal < t) discard;
		float fresh = 1.0 - smoothstep(0.0, 0.16, reveal - t);
		c.albedo = mix(c.albedo, vec3(0.55), fresh);
		EMISSION += vec3(0.25, 0.9, 1.0) * fresh * 0.9;
	}
	ALBEDO = mix(vec3(0.42), c.albedo, sd_textures);
	ROUGHNESS = c.rough;
	SPECULAR = 0.5;
	float up = step(0.9, n.y) * step(abs(wp.y - refl_y), 0.02) * refl_on;
	if (up > 0.0) {
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float f = refl_f0 + (1.0 - refl_f0) * pow(1.0 - nv, 5.0);
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + c.bevel * 0.0022;
		vec3 r = texture(refl_tex, uv).rgb;
		SPECULAR = 0.04;                    // the mirror already contains the sun
		EMISSION += r * f * (1.0 - 0.7 * c.seam);
		ALBEDO *= 1.0 - 0.6 * f;
	}
}
