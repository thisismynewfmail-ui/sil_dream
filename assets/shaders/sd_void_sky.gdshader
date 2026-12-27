shader_type sky;
// The view. Guests are reminded that it is a gradient.
uniform vec3 top : source_color = vec3(0.30, 0.34, 0.52);
uniform vec3 horizon : source_color = vec3(0.72, 0.74, 0.82);
uniform vec3 below : source_color = vec3(0.42, 0.44, 0.52);
void sky() {
	float y = EYEDIR.y;
	COLOR = y > 0.0 ? mix(horizon, top, pow(clamp(y, 0.0, 1.0), 0.55)) : mix(horizon, below, pow(clamp(-y, 0.0, 1.0), 0.4));
}
