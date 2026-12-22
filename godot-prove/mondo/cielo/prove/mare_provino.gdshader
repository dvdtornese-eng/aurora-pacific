// Mare di comodo per il provino del cielo (NON è l'oceano del gioco): riflette cielo_colore e usa aria_verso.
shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://comune/aria.gdshaderinc"

varying vec3 vp;

void vertex() {
	vp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vp.xz;
	float d = distance(vp, CAMERA_POSITION_WORLD);
	vec2 g = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 2.4 + 0.7, l = 3.0 * pow(1.9, float(i));
		vec2 v = vec2(cos(a), sin(a));
		g += v * cos(dot(p, v) * TAU / l + tempo_mondo * sqrt(61.0 / l)) * 0.06 * (1.0 - smoothstep(l * 60.0, l * 220.0, d));
	}
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - vp);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 acqua = vec3(0.006, 0.045, 0.075) * (luce_cielo(vec3(0.0, 1.0, 0.0)) * 2.2 + sole_colore * 0.5 * max(sole_dir.y, 0.0));
	vec3 c = mix(acqua, cielo_colore(r), f);
	c += sole_colore * pow(max(dot(r, sole_dir), 0.0), 350.0) * 9.0;
	ALBEDO = c;
	FOG = aria_verso(vp, CAMERA_POSITION_WORLD);
}
