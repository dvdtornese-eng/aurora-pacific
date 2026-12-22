// Casuarine, scaevola, erba secca, palme e blocchi di corallo: foto delle foglie ritagliata e ricolorata (verdi spenti e
// grigiastri, mai verde prato), vento leggero, normali gonfiate perché la chioma prenda luce come un volume. Vicino al
// limite di distanza la pianta si rimpicciolisce fino a sparire, così non salta. Una lettura di texture per pixel.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(0.3);
uniform float quanto_tinta = 0.8;
uniform float centro = 1.0;          // altezza del centro della chioma nel modello
uniform float vento_forza = 1.0;
uniform bool ciuffo = false;         // cartoncini d'erba: normale in su, niente gonfiore
uniform bool piena = false;          // senza ritaglio (blocchi e chiome lontane)
uniform float sfuma = 0.0;           // distanza alla quale sparisce (0 = mai)

varying vec3 mondo;
varying vec3 n_mondo;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float alto;
varying float ombra_nubi;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	if (sfuma > 0.0) {
		VERTEX *= 1.0 - smoothstep(sfuma * 0.72, sfuma, distance(base, CAMERA_POSITION_WORLD));
	}
	alto = clamp(VERTEX.y / max(centro * 1.3, 0.3), 0.0, 1.0);
	if (vento_forza > 0.0) {
		if (!ciuffo) {
			NORMAL = normalize(mix(NORMAL, normalize(vec3(VERTEX.x, VERTEX.y - centro * 0.6, VERTEX.z) + vec3(0.0, 0.2, 0.0)), 0.7));
		}
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 p = base.xz + origine.xz;
		float fase = p.x * 0.11 + p.y * 0.07;
		float spinta = clamp(length(vento) / 9.0, 0.3, 2.0) * vento_forza * alto;
		vec2 muovi = normalize(vento + 1e-4) * spinta * (0.10 + 0.07 * sin(tempo_mondo * 1.3 + fase));
		muovi += vec2(sin(tempo_mondo * 3.1 + VERTEX.y * 1.7 + fase), cos(tempo_mondo * 2.7 + VERTEX.x * 1.3 + fase)) * 0.03 * spinta;
		mat3 inversa = inverse(mat3(MODEL_MATRIX));
		VERTEX += inversa * vec3(muovi.x, 0.0, muovi.y);
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_cielo = luce_cielo(n_mondo);
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
	ombra_nubi = sole_tra_nuvole(base);
}

void fragment() {
	vec4 t = texture(foto, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	float verde = smoothstep(0.96, 1.12, t.g / max(t.r, 0.004));
	vec3 foglie = tinta * clamp(lum * 9.0, 0.45, 1.9);
	vec3 col;
	if (piena) {
		// chiome lontane: il colore è uno; i blocchi tengono la loro grana
		col = tinta * clamp(lum * (vento_forza > 0.0 || centro > 2.0 ? 0.0 : 5.0) + (centro > 2.0 ? 0.85 : 0.2), 0.5, 1.4);
		col *= 0.8 + 0.4 * alto;
	} else {
		ALPHA = t.a;
		// lontano le mipmap assottigliano le foglie: si abbassa la soglia per non spelacchiare le chiome
		ALPHA_SCISSOR_THRESHOLD = mix(0.42, 0.14, smoothstep(20.0, 220.0, length(mondo - CAMERA_POSITION_WORLD)));
		// tronchi e rami: grigio-bruno
		col = mix(t.rgb * vec3(1.05, 0.9, 0.75), mix(t.rgb, foglie, quanto_tinta), verde);
	}
	col *= COLOR.rgb;
	float ao = mix(0.55, 1.0, alto);
	vec3 nm = normalize(n_mondo);
	if (ciuffo) {
		col = t.rgb * COLOR.rgb;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	ALBEDO = col * ao;
	ROUGHNESS = 0.95;
	EMISSION = col * (mix(v_cielo, vec3(dot(v_cielo, vec3(0.33))), 0.45) * 1.2 + sole_colore * 0.02) * ao;
	FOG = v_aria;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float diffusa = clamp(d * 0.75 + 0.25, 0.0, 1.0);
	float attraverso = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.3;
	// sotto una nuvola arriva ancora un poco di luce diffusa: la terra non diventa grigio cupo
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(0.22, 1.0, ombra_nubi) : 1.0;
	DIFFUSE_LIGHT += (diffusa + attraverso) * ATTENUATION * LIGHT_COLOR / PI * ombra;
}
