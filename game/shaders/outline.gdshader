shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform vec4 color : source_color = vec4(0.03, 0.03, 0.07, 1.0);
uniform float width = 0.011;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = color.rgb; }
