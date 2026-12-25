shader_type spatial;
// Three-band stylised lighting with a rim light and a hit flash.
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow = 0.0;
uniform float gloss = 0.25;
uniform float rim = 0.35;
uniform vec4 rim_color : source_color = vec4(0.65, 0.8, 1.0, 1.0);
uniform float grime = 0.12;
uniform float flash = 0.0;
varying vec3 local_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { local_pos = VERTEX; }
void fragment() {
	float n = noise(local_pos * 9.0) * 0.6 + noise(local_pos * 31.0) * 0.4;
	vec3 c = albedo.rgb * (1.0 - grime + grime * 2.0 * n);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emission.rgb * glow + rim_color.rgb * fres * rim * (0.25 + 0.75 * albedo.rgb) + vec3(flash * 0.9);
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.02, 0.06, d) * 0.5 + smoothstep(0.42, 0.5, d) * 0.35 + smoothstep(0.82, 0.88, d) * 0.15;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float s = smoothstep(0.972, 0.988, dot(NORMAL, h)) * step(0.0, d);
	SPECULAR_LIGHT += s * gloss * 0.6 * ATTENUATION * LIGHT_COLOR / PI;
}
