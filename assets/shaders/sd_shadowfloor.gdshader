shader_type spatial;
// Shadows need something to fall on. Wherever one does, there is a floor.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, ambient_light_disabled;
#include "sd_common.gdshaderinc"
#include "checker.gdshaderinc"
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform float refl_on = 0.0;
uniform float refl_f0 = 0.095;
uniform float glow = 1.0;
uniform float presence = 1.0;        // 0 while the picture is still only a picture
uniform vec3 rim_color : source_color = vec3(0.62, 0.50, 1.0);
uniform float fade_radius = 150.0;
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 up = vec3(0.0, 1.0, 0.0);
	Checker c = checker_at(wp, up, dFdx(wp), dFdy(wp));
	vec3 n = (VIEW_MATRIX * vec4(up, 0.0)).xyz;
	NORMAL = n;
	float nv = clamp(abs(dot(n, VIEW)), 0.0, 1.0);
	float f = refl_f0 + (1.0 - refl_f0) * pow(1.0 - nv, 5.0);
	vec3 r = texture(refl_tex, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + c.bevel * 0.0022).rgb * refl_on;
	vec3 base = mix(vec3(0.42), c.albedo, sd_textures);
	// a shadow is lit only by what little is left, plus a breath of its own so you can trust it
	EMISSION = base * (sd_ambient.rgb * 1.15 + vec3(0.150, 0.130, 0.205) * glow) + r * f;
	ALBEDO = vec3(0.0);
	ALPHA = FRONT_FACING ? 1.0 : 0.85;
	ALPHA *= 1.0 - smoothstep(fade_radius * 0.8, fade_radius, length(wp.xz - CAMERA_POSITION_WORLD.xz));
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float s = 1.0 - ATTENUATION;
		ALPHA *= smoothstep(0.18, 0.62, s) * presence;
		float rim = smoothstep(0.12, 0.45, s) * (1.0 - smoothstep(0.55, 0.92, s));
		DIFFUSE_LIGHT += vec3(0.0);
		SPECULAR_LIGHT += rim_color * rim * 0.55 * glow * presence;
	} else {
		// any other light burns the floor away
		ALPHA *= 1.0 - smoothstep(0.02, 0.10, ATTENUATION * max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), LIGHT_COLOR.b));
	}
}
