shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
#include "res://comune/aria.gdshaderinc"
// mare o terra di sfondo, senza pretese: colore giusto, riflesso del cielo, luccichio del sole
uniform float terra = 0.0;
varying vec3 pos;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float onde(vec2 p) {
	float t = tempo_mondo;
	return 0.6 * rumore(p * 0.045 + t * vec2(0.10, 0.13)) + 0.28 * rumore(p * 0.16 - t * vec2(0.22, 0.12)) + 0.12 * rumore(p * 0.55 + t * vec2(0.5, 0.31));
}
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = CAMERA_POSITION_WORLD - pos;
	float d = length(v); v /= d;
	vec3 c;
	if (terra > 0.5) {
		float n = 0.5 * rumore(pos.xz * 0.02) + 0.3 * rumore(pos.xz * 0.11) + 0.2 * rumore(pos.xz * 0.9);
		vec3 base = mix(vec3(0.30, 0.24, 0.15), vec3(0.10, 0.13, 0.05), smoothstep(0.42, 0.62, n));
		c = base * (sole_colore * max(sole_dir.y, 0.0) * 0.8 + luce_cielo(vec3(0.0, 1.0, 0.0))) * (0.8 + 0.4 * n);
	} else {
		float e = 0.6 + d * 0.002, f = 1.0 / (1.0 + d * 0.0035);
		float a = onde(pos.xz), dx = onde(pos.xz + vec2(e, 0.0)) - a, dz = onde(pos.xz + vec2(0.0, e)) - a;
		vec3 n = normalize(vec3(-dx * 2.6 * f / e, 1.0, -dz * 2.6 * f / e));
		float fr = 0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
		vec3 r = reflect(-v, n); r.y = abs(r.y);
		vec3 acqua = vec3(0.012, 0.075, 0.115) * (sole_colore * max(sole_dir.y, 0.0) * 0.6 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.9);
		c = mix(acqua, cielo_colore(normalize(r)), fr * 0.75);
		c += sole_colore * pow(max(dot(normalize(sole_dir + v), n), 0.0), 380.0) * 1.6 * (1.0 - tempesta);
	}
	vec4 aria = aria_verso(pos, CAMERA_POSITION_WORLD);
	ALBEDO = mix(c, aria.rgb, aria.a);
}
