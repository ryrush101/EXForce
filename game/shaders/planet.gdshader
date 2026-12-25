shader_type canvas_item;
// A spinning pixel-art planet: banded noise terrain, drifting clouds, a hard terminator and a rim of air.
uniform vec4 c0 : source_color; uniform vec4 c1 : source_color; uniform vec4 c2 : source_color; uniform vec4 c3 : source_color;
uniform vec4 atmos : source_color;
uniform float clouds = 0.4; uniform float seed = 1.0; uniform float banding = 0.3;
uniform float px = 96.0; uniform float spin = 0.03; uniform vec2 sun = vec2(-0.6, -0.5);
uniform float sweep = -1.0;
float h(vec3 p) { p = fract(p * 0.3183 + vec3(0.1, 0.2, 0.3)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n3(p); p *= 2.05; a *= 0.5; } return s; }
void fragment() {
	vec2 g = floor(UV * px);
	vec2 q = (g + 0.5) / px * 2.0 - 1.0;
	q *= 1.12;
	float r = length(q);
	float dither = mod(g.x + g.y, 2.0) * 0.5 - 0.25;
	vec4 col = vec4(0.0);
	if (r < 1.0) {
		vec3 n = vec3(q, sqrt(1.0 - r * r));
		float a = TIME * spin;
		vec3 p = vec3(n.x * cos(a) + n.z * sin(a), n.y, -n.x * sin(a) + n.z * cos(a));
		float t = fbm(p * vec3(2.4, 2.4 + banding * 5.0, 2.4) + seed);
		t += (fbm(p * 7.0 + seed * 2.0) - 0.5) * 0.35;
		t = clamp((t - 0.24) * 2.1, 0.0, 1.0);
		float s = floor(t * 7.0 + dither) / 7.0;
		vec3 c = s < 0.33 ? mix(c0.rgb, c1.rgb, s * 3.0) : (s < 0.7 ? mix(c1.rgb, c2.rgb, (s - 0.33) * 2.7) : mix(c2.rgb, c3.rgb, (s - 0.7) * 3.3));
		float cl = fbm(vec3(p.x, p.y * 2.2, p.z) * 2.6 + vec3(TIME * 0.02, seed, 0.0));
		c = mix(c, mix(atmos.rgb, vec3(1.0), 0.45), step(1.0 - clouds * 0.72, cl + dither * 0.05) * 0.75);
		float l = dot(n, normalize(vec3(sun, 0.55)));
		l = floor(clamp(l * 1.25 + 0.18, 0.05, 1.0) * 6.0 + dither) / 6.0;
		c *= mix(vec3(0.10, 0.10, 0.22), vec3(1.08), clamp(l, 0.0, 1.0));
		c += atmos.rgb * pow(1.0 - n.z, 2.5) * 0.7 * clamp(l + 0.25, 0.0, 1.0);
		if (sweep >= 0.0) {
			float d = abs(q.y - (sweep * 2.4 - 1.2));
			c += atmos.rgb * smoothstep(0.12, 0.0, d);
		}
		col = vec4(c, 1.0);
	} else {
		float k = floor((1.0 - smoothstep(1.0, 1.12, r)) * 4.0 + dither) / 4.0;
		float side = clamp(dot(normalize(q), normalize(sun)) * 0.6 + 0.5, 0.05, 1.0);
		col = vec4(atmos.rgb, clamp(k, 0.0, 1.0) * 0.5 * side);
	}
	COLOR = col;
}
