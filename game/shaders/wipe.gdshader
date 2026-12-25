shader_type canvas_item;
// Screen change for fights: the picture punches in, splits into chunky pixels and falls away in shards.
uniform sampler2D shot : filter_nearest;
uniform float k : hint_range(0.0, 1.0) = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	float zoom = 1.0 - k * 0.55;
	vec2 p = (UV - 0.5) * zoom + 0.5;
	float cells = mix(360.0, 26.0, smoothstep(0.1, 0.85, k));
	vec2 g = vec2(cells * 1.7778, cells);
	vec2 q = (floor(p * g) + 0.5) / g;
	vec3 c = texture(shot, k > 0.1 ? q : p).rgb;
	c += vec3(1.0, 0.85, 0.5) * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.08, 0.3, k)) * 0.8;
	float gone = smoothstep(0.55, 1.0, k);
	vec2 cell = floor(UV * vec2(32.0, 18.0));
	COLOR = vec4(mix(c, vec3(0.03, 0.03, 0.07), step(h(cell) * 0.9 + 0.02, gone)), 1.0);
}
