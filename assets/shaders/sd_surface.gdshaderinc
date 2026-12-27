// One surface shader for the whole game: textured or plain, stone, wood, metal, plastic, baked or dynamic.
group_uniforms surface;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength : hint_range(0.0, 3.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 uv_scale = vec2(1.0);
uniform int uv_mode : hint_enum("Mesh UV", "World box", "Object box") = 0;
group_uniforms wear;
uniform sampler2D polish_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wear : hint_range(0.0, 1.0) = 0.0;
group_uniforms environment;
uniform sampler2D env_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float env_strength : hint_range(0.0, 3.0) = 0.0;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.0;
group_uniforms emission;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform sampler2D emission_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;
uniform float rim : hint_range(0.0, 2.0) = 0.0;
group_uniforms baked;
global uniform sampler2DArray sd_lightmaps;
global uniform sampler3D sd_probe_px;
global uniform sampler3D sd_probe_nx;
global uniform vec3 sd_probe_min;
global uniform vec3 sd_probe_inv;
instance uniform int lm_layer : instance_index(6) = -1;               // >=0 reads the baked radiosity
instance uniform float use_probes : instance_index(5) = 0.0;          // moving things read the light grid instead
instance uniform float reveal : instance_index(0) = 1.0;              // 0 not rendered .. 1 finished
instance uniform vec2 reveal_y : instance_index(1) = vec2(0.0, 1.0);  // object-space height range
instance uniform vec4 tint : source_color, instance_index(2) = vec4(1.0);
instance uniform float glow : instance_index(3) = 1.0;
instance uniform float viewmodel : instance_index(4) = 0.0;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	POSITION = sd_viewmodel(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), PROJECTION_MATRIX, viewmodel);
}

void fragment() {
	if (sd_mirror_clip(CAMERA_VISIBLE_LAYERS, wp)) discard;
	vec3 gn = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(gn, VIEW) < 0.0) gn = -gn;
	vec3 n = normalize(NORMAL);
	n = normalize(mix(gn, n, sd_smooth));
	vec2 uv = UV;
	if (uv_mode == 1) uv = sd_box_uv(wp, wn);
	else if (uv_mode == 2) uv = sd_box_uv(op, on);
	uv *= uv_scale;

	vec4 a = texture(albedo_tex, uv) * albedo * tint;
	float rough = roughness;
	vec3 pol = vec3(0.0);
	if (wear > 0.0) {
		pol = texture(polish_tex, uv * 0.7).rgb;
		rough = clamp(rough + wear * (0.30 * (pol.r - 0.4) + 0.25 * pol.g + 0.18 * pol.b), 0.03, 1.0);
		a.rgb *= 1.0 - wear * 0.22 * pol.r * pol.b;
	}
	if (normal_strength > 0.0 && sd_textures > 0.5) {
		vec3 t = texture(normal_tex, uv).xyz * 2.0 - 1.0;
		vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
		vec2 u1 = dFdx(uv), u2 = dFdy(uv);
		vec3 c1 = cross(p2, n), c2 = cross(n, p1);
		vec3 T = c1 * u1.x + c2 * u2.x, B = c1 * u1.y + c2 * u2.y;
		float inv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
		n = normalize(T * inv * t.x * normal_strength - B * inv * t.y * normal_strength + n * max(t.z, 0.2));
	}

	vec3 glow_add = vec3(0.0);
	float flat_mix = 0.0;
	if (reveal < 1.0) {   // rendered in from the top down, the way these pictures always arrived
		float h = 1.0 - (op.y - reveal_y.x) / max(reveal_y.y - reveal_y.x, 1e-4);
		float front = reveal * 1.45 - 0.02;
		if (h > front) discard;
		float band = front - h;
		flat_mix = 1.0 - smoothstep(0.16, 0.42, band);
		glow_add = vec3(0.35, 0.95, 1.0) * (1.0 - smoothstep(0.0, 0.035, band)) * 2.2;
		n = normalize(mix(n, gn, step(0.5, flat_mix)));
	}
	vec3 grey = vec3(0.46) * tint.rgb;
	ALBEDO = mix(a.rgb, grey, max(1.0 - sd_textures, flat_mix));
	float met = metallic * sd_textures * (1.0 - flat_mix);
	METALLIC = met;
	ROUGHNESS = mix(rough, 0.8, max(1.0 - sd_textures, flat_mix));
	SPECULAR = specular;
	NORMAL = n;

	vec3 em = emission.rgb * texture(emission_tex, uv).rgb * emission_energy * glow * tint.rgb;
	if (env_strength > 0.0) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		float nv = clamp(dot(n, VIEW), 0.0, 1.0);
		vec3 f0 = mix(vec3(0.04), a.rgb, met);
		vec3 f = f0 + (max(vec3(1.0 - rough), f0) - f0) * pow(1.0 - nv, 5.0);
		em += textureLod(env_tex, sd_equirect(r), rough * 7.0).rgb * f * env_strength * mix(clearcoat_amount, 1.0, met);
	}
	if (rim > 0.0) em += a.rgb * rim * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	EMISSION = em * sd_textures + glow_add;

	if (lm_layer >= 0) {
		vec3 lm = texture(sd_lightmaps, vec3(UV2, float(lm_layer))).rgb;
		IRRADIANCE = vec4(mix(vec3(0.34), lm, sd_radiosity), 1.0);
	} else if (use_probes > 0.5) {
		// HL2's ambient cube, stored as two volumes: +axes and -axes, one light value per axis plus shared colour
		vec3 hs = 0.5 / vec3(textureSize(sd_probe_px, 0));
		hs.z *= 3.0;
		vec3 g = clamp((wp + normalize(wn) * 0.15 - sd_probe_min) * sd_probe_inv, hs, 1.0 - hs);
		vec3 wnn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 w2 = wnn * wnn;
		float third = 1.0 / 3.0;
		vec3 gx = vec3(g.x, g.y, g.z * third);
		vec3 L = vec3(0.0);
		L += w2.x * (wnn.x > 0.0 ? texture(sd_probe_px, gx).rgb : texture(sd_probe_nx, gx).rgb);
		gx.z = g.z * third + third;
		L += w2.y * (wnn.y > 0.0 ? texture(sd_probe_px, gx).rgb : texture(sd_probe_nx, gx).rgb);
		gx.z = g.z * third + 2.0 * third;
		L += w2.z * (wnn.z > 0.0 ? texture(sd_probe_px, gx).rgb : texture(sd_probe_nx, gx).rgb);
		IRRADIANCE = vec4(mix(vec3(0.34), L, sd_radiosity), 1.0);
	}
}
