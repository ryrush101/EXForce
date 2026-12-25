shader_type canvas_item;
// Rolling fog in world space, blocky enough to sit with the sprites.
uniform vec2 origin;
uniform vec4 tint : source_color = vec4(0.6, 0.85, 0.8, 1.0);
uniform float amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear;
void fragment() {
	vec2 p = floor(UV * vec2(320.0, 180.0)) * 2.0 + floor(origin * 0.5) * 2.0;
	float a = texture(noise, p / 620.0 + vec2(TIME * 0.012, TIME * 0.004)).r;
	float b = texture(noise, p / 300.0 - vec2(TIME * 0.02, TIME * -0.007)).r;
	float f = smoothstep(0.35, 0.85, a * 0.65 + b * 0.45);
	float edge = smoothstep(0.12, 0.7, distance(UV * vec2(1.0, 0.7), vec2(0.5, 0.38)));
	COLOR = vec4(tint.rgb, floor((f * mix(0.35, 0.85, edge) + edge * 0.3) * amount * 14.0) / 14.0);
}
