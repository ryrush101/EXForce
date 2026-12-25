shader_type canvas_item;
// Multiplies the scene by a small light map, in stepped shades so it stays pixel art.
render_mode blend_mul;
uniform sampler2D lights : filter_linear;
void fragment() {
	vec3 l = texture(lights, UV).rgb;
	vec2 cell = floor(UV * vec2(640.0, 360.0));
	float d = mod(cell.x + cell.y * 2.0, 4.0) / 4.0 - 0.375;
	l = floor(l * 18.0 + d + 0.5) / 18.0;
	COLOR = vec4(clamp(l, 0.0, 1.0), 1.0);
}
