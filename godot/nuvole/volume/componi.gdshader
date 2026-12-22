// Rimette sullo schermo le nuvole calcolate piccole: colora (sole, cielo, aria dalla stessa libreria di tutto il resto)
// e ingrandisce scegliendo i pixel vicini che stanno alla stessa distanza, così i bordi di aerei e isole restano netti.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D nuvole : filter_nearest, repeat_disable;
uniform sampler2D distanze : filter_nearest, repeat_disable;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;

const float FORZA_SOLE = 0.82;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float z = texture(profondita, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	v.xyz /= v.w;
	float scena = z <= 0.0 ? 65000.0 : min(length(v.xyz), 65000.0);

	ivec2 misura = textureSize(nuvole, 0);
	vec2 st = SCREEN_UV * vec2(misura) - 0.5;
	vec2 base = floor(st + 0.5);
	// filtro a campana su 3 x 3 pixel piccoli: toglie la grana della marcia senza impastare i bordi
	vec4 somma = vec4(0.0);
	float pesi = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 p = clamp(ivec2(base) + ivec2(i, j), ivec2(0), misura - 1);
			vec2 d = (base + vec2(float(i), float(j)) - st);
			float w = exp(-dot(d, d) * 2.0);
			float ds = texelFetch(distanze, p, 0).r;
			w *= 1.0 / (1.0 + 60.0 * abs(ds - scena) / max(scena, 1.0)) + 1e-5;
			somma += texelFetch(nuvole, p, 0) * w;
			pesi += w;
		}
	}
	vec4 n = somma / max(pesi, 1e-6);
	if (n.a < 0.004) {
		discard;
	}
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(normalize(v.xyz), 0.0)).xyz);
	vec3 alto = luce_cielo(vec3(0.0, 1.0, 0.0));
	vec3 basso = luce_cielo(vec3(0.0, -1.0, 0.0)) * vec3(0.55, 0.65, 0.78) + sole_colore * 0.04;   // più il riverbero del sole sul mare
	// stessi colori delle sagome dei telefoni: n.g = cielo visto dalla parte alta, n.b da quella bassa
	vec3 col = sole_colore * n.r * FORZA_SOLE * mix(1.0, 0.25, tempesta) + alto * n.g + basso * n.b;
	// la distanza delle nuvole: la più vicina che copre qualcosa qui intorno
	float lontana = 65000.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 p = clamp(ivec2(base) + ivec2(i, j), ivec2(0), misura - 1);
			if (texelFetch(nuvole, p, 0).a > 0.02) lontana = min(lontana, texelFetch(distanze, p, 0).g);
		}
	}
	vec4 aria = aria_verso(CAMERA_POSITION_WORLD + dir * min(lontana, 42000.0), CAMERA_POSITION_WORLD);
	col = mix(col, aria.rgb * n.a, aria.a);
	ALBEDO = col;
	ALPHA = n.a;
}
