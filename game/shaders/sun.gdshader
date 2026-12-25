shader_type canvas_item;
uniform vec4 tint : source_color;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1,0)), f.x), mix(h(i + vec2(0,1)), h(i + vec2(1,1)), f.x), f.y); }
void fragment() {
	vec2 g = floor(UV * 100.0);
	vec2 q = (g + 0.5) / 50.0 - 1.0;
	float r = length(q); float a = atan(q.y, q.x);
	float d = mod(g.x + g.y, 2.0) * 0.12;
	float boil = n(q * 7.0 + TIME * 0.25) * 0.6 + n(q * 15.0 - TIME * 0.4) * 0.4;
	float flare = n(vec2(a * 3.0, TIME * 0.4)) * 0.12;
	vec3 c = mix(tint.rgb, vec3(1.0, 0.97, 0.82), floor((1.0 - r * 1.6 + boil * 0.6) * 5.0 + d) / 5.0);
	float disc = step(r, 0.42 + flare * 0.2);
	float glow = floor(pow(clamp(1.0 - (r - 0.4 - flare) / 0.6, 0.0, 1.0), 2.6) * 9.0 + d) / 9.0;
	COLOR = mix(vec4(tint.rgb, glow * 0.75), vec4(c, 1.0), disc);
}
