shader_type spatial;
render_mode unshaded, wireframe, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float energy = 1.5;
void fragment() { ALBEDO = color.rgb * energy; }
