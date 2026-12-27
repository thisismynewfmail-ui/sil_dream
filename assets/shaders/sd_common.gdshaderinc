// Shared by every material in the game. The hotel's breaker panel drives these globals.
global uniform float sd_time;        // world time: stops when the dream is stopped
global uniform float sd_textures;    // 1 textured, 0 unassigned grey
global uniform float sd_smooth;      // 1 smooth shading, 0 faceted
global uniform float sd_radiosity;   // 1 baked bounce light, 0 flat ambient
global uniform vec3 sd_sun_dir;      // direction light travels
global uniform vec4 sd_ambient : source_color;
// xyz normal, w distance: mirror cameras drop whatever is behind the glass. Three can be live at once.
global uniform vec4 sd_mirror_plane;
global uniform vec4 sd_mirror_plane_b;
global uniform vec4 sd_mirror_plane_c;

bool sd_mirror_clip(uint camera_layers, vec3 world) {
	if ((camera_layers & 917504u) == 0u) return false;
	vec4 p = (camera_layers & 524288u) != 0u ? sd_mirror_plane : ((camera_layers & 262144u) != 0u ? sd_mirror_plane_b : sd_mirror_plane_c);
	return dot(p.xyz, world) < p.w - 0.003;
}

float sd_hash1(vec2 p) { p = fract(p * vec2(443.897, 441.423)); p += dot(p, p.yx + 19.19); return fract((p.x + p.y) * p.x); }
vec2 sd_hash2(vec2 p) { return vec2(sd_hash1(p + 3.1), sd_hash1(p + 71.7)); }
float sd_hash3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

float sd_vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(sd_hash3(i), sd_hash3(i + vec3(1, 0, 0)), f.x), mix(sd_hash3(i + vec3(0, 1, 0)), sd_hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(sd_hash3(i + vec3(0, 0, 1)), sd_hash3(i + vec3(1, 0, 1)), f.x), mix(sd_hash3(i + vec3(0, 1, 1)), sd_hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec2 sd_equirect(vec3 d) { return vec2(atan(d.x, -d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI); }

// Box projection in metres. n is the geometric normal in the same space as p.
vec2 sd_box_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y >= a.x && a.y >= a.z) return p.xz;
	if (a.x >= a.z) return vec2(-p.z * sign(n.x), -p.y);
	return vec2(p.x * sign(n.z), -p.y);
}

// Tools are drawn with their own 54 degree lens and squeezed against the near plane.
vec4 sd_viewmodel(vec4 clip, mat4 proj, float on) {
	if (on < 0.5) return clip;
	clip.xy *= (1.0 / tan(radians(27.0))) / abs(proj[1][1]);
	clip.z = clip.w * 0.93 + clip.z * 0.07;
	return clip;
}
