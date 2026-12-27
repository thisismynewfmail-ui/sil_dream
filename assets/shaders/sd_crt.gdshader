shader_type spatial;
render_mode unshaded, cull_disabled;
#include "sd_common.gdshaderinc"
// Glass, phosphor, 480 lines.
uniform sampler2D screen : source_color, filter_linear, repeat_disable, hint_default_black;
uniform int mode = 0;                 // 0 off, 1 texture, 2 static, 3 bars, 4 cursor blink, 5 dream tunnel
uniform float gain = 1.25;
uniform vec3 phosphor : source_color = vec3(1.0);
uniform float lines = 240.0;
instance uniform float glow : instance_index(3) = 1.0;
instance uniform float use_probes : instance_index(5) = 0.0;
void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.012, 0.016, 0.016);
	float t = TIME;
	if (mode == 1) c = texture(screen, uv).rgb * phosphor;
	else if (mode == 2) c = vec3(sd_hash1(floor(uv * vec2(160.0, 120.0)) + floor(t * 24.0) * 1.37)) * 0.55;
	else if (mode == 3) {
		int i = int(floor(uv.x * 7.0));
		vec3 b[7] = vec3[](vec3(.75), vec3(.75, .75, 0.0), vec3(0.0, .75, .75), vec3(0.0, .75, 0.0), vec3(.75, 0.0, .75), vec3(.75, 0.0, 0.0), vec3(0.0, 0.0, .75));
		c = b[clamp(i, 0, 6)] * (uv.y > 0.74 ? 0.25 : 1.0);
	} else if (mode == 4) c = phosphor * step(abs(uv.x - 0.08), 0.018) * step(abs(uv.y - 0.12), 0.030) * step(0.5, fract(t));
	else if (mode == 5) {
		vec2 p = uv - 0.5; float a = atan(p.y, p.x), r = length(p);
		c = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + 8.0 / (r + 0.12) - t * 2.0 + a * 3.0); c *= smoothstep(0.0, 0.3, r) * 0.8;
	}
	if (mode > 0) {
		c *= 0.80 + 0.20 * sin(uv.y * lines * PI * 2.0);
		c *= 0.94 + 0.06 * sin((uv.y * 3.0 + t * 1.3) * 2.0);
		vec2 v = uv * (1.0 - uv); c *= clamp(pow(16.0 * v.x * v.y, 0.18), 0.0, 1.0);
	}
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * gain * glow + vec3(0.05, 0.055, 0.06) * (0.35 + f);
}
