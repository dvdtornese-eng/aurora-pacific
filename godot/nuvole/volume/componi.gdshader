// Rimette sullo schermo le nuvole calcolate piccole: colora (sole, cielo, aria dalla stessa libreria di tutto il resto)
// e ingrandisce scegliendo i pixel vicini che stanno alla stessa distanza, così i bordi di aerei e isole restano netti.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://nuvole/luce.gdshaderinc"

uniform sampler2D nuvole : filter_nearest, repeat_disable;
uniform sampler2D distanze : filter_nearest, repeat_disable;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;

const float NITIDEZZA = 0.75;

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
	// due filtri a campana sugli stessi 3 x 3 punti piccoli: quello stretto toglie la grana, la differenza con quello largo
	// ridà il filo ai bordi che l'ingrandimento (e la media fra i fotogrammi) avrebbero ammorbidito
	vec4 stretta = vec4(0.0);
	vec4 larga = vec4(0.0);
	vec2 pesi = vec2(0.0);
	vec4 minimo = vec4(1e5);
	vec4 massimo = vec4(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 p = clamp(ivec2(base) + ivec2(i, j), ivec2(0), misura - 1);
			vec2 d = (base + vec2(float(i), float(j)) - st);
			float ds = texelFetch(distanze, p, 0).r;
			float stessa = 1.0 / (1.0 + 60.0 * abs(ds - scena) / max(scena, 1.0)) + 1e-5;
			vec2 w = exp(-dot(d, d) * vec2(3.2, 0.9)) * stessa;
			vec4 c = texelFetch(nuvole, p, 0);
			stretta += c * w.x;
			larga += c * w.y;
			pesi += w;
			if (dot(d, d) < 2.0) {
				minimo = min(minimo, c);
				massimo = max(massimo, c);
			}
		}
	}
	stretta /= max(pesi.x, 1e-6);
	larga /= max(pesi.y, 1e-6);
	// mai oltre i valori dei vicini: niente aloni
	vec4 n = clamp(stretta + (stretta - larga) * NITIDEZZA, min(minimo, stretta), max(massimo, stretta));
	if (n.a < 0.004) {
		discard;
	}
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(normalize(v.xyz), 0.0)).xyz);
	vec3 alto;
	vec3 basso;
	nuvola_cielo(alto, basso);
	// stessi colori delle sagome dei telefoni: n.g = cielo visto dalla parte alta, n.b da quella bassa
	vec3 col = nuvola_sole() * n.r + alto * n.g + basso * n.b;
	// la distanza delle nuvole: la più vicina che copre qualcosa qui intorno
	float lontana = 65000.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 p = clamp(ivec2(base) + ivec2(i, j), ivec2(0), misura - 1);
			if (texelFetch(nuvole, p, 0).a > 0.02) lontana = min(lontana, texelFetch(distanze, p, 0).g);
		}
	}
	vec4 aria = aria_verso(CAMERA_POSITION_WORLD + dir * min(lontana, 50000.0), CAMERA_POSITION_WORLD);
	col = mix(col, aria.rgb * n.a, aria.a);
	ALBEDO = col;
	ALPHA = n.a;
}
