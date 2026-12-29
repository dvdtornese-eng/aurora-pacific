// I blocchi di pietra dei faraglioni e dei loro scogli (scogli.gd): la maglia è la roccia di modelli/piante.glb, ingrandita.
// La foto è piccola e stirata farebbe una macchia: si legge in metri del mondo, da tre lati e a due misure. Strati di
// pietra a fasce, riga scura bagnata sul filo dell'acqua, verde sui ripiani alti.
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, ambient_light_disabled, fog_disabled;      // l'aria la mette light(): vedi luce_tutta in aria.gdshaderinc
#else
render_mode cull_disabled, ambient_light_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://isole/ombra.gdshaderinc"
#include "res://oceano/piega.gdshaderinc"

uniform sampler2D foto : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 mondo;                 // nella scena, senza l'alzata dell'orizzonte
varying vec3 n_mondo;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// le misure sono diverse nei tre versi: la normale vuole l'inversa trasposta
	n_mondo = normalize(transpose(inverse(mat3(MODEL_MATRIX))) * NORMAL);
	v_cielo = luce_cielo(n_mondo);
	v_aria = aria_coperta(mondo, CAMERA_POSITION_WORLD, terra_coperta(mondo, CAMERA_POSITION_WORLD));
	ombra_nubi = sole_tra_nuvole(mondo);
	// da alta quota il mare lontano è alzato fino all'orizzonte vero: le pietre lo seguono come la terra
	float alza = terra_alzata(mondo, CAMERA_POSITION_WORLD) - mondo.y;
	if (alza != 0.0) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, alza, 0.0);
	}
}

vec3 pietra(vec3 p, vec3 n, float passo) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	return da_foto(texture(foto, p.zy / passo).rgb) * w.x + da_foto(texture(foto, p.xz / passo).rgb) * w.y
			+ da_foto(texture(foto, p.xy / passo).rgb) * w.z;
}

void fragment() {
	vec3 p = mondo + origine;
	vec3 n = normalize(n_mondo);
	vec3 grana = pietra(p, n, 13.0);
	vec3 grande = pietra(p.zxy * vec3(1.0, 1.6, 1.0), n.zxy, 71.0);
	float g = dot(grana, vec3(0.3, 0.6, 0.1));
	float m = dot(grande, vec3(0.3, 0.6, 0.1));
	// strati di pietra quasi orizzontali, mossi dalla grana: chiari e scuri, larghi da 3 a 12 metri
	float fascia = sin(p.y * 0.4 + m * 45.0 + sin(p.y * 0.13 + (p.x + p.z) * 0.021) * 4.0);
	vec3 col = da_foto(vec3(0.58, 0.53, 0.45)) * clamp(g * 5.5, 0.55, 1.6) * clamp(m * 6.0, 0.6, 1.45);
	col *= 1.0 + 0.13 * fascia;
	// sui ripiani in alto attecchisce la macchia
	float verde = smoothstep(0.3, 0.7, n.y + (m - 0.2) * 1.8 + (g - 0.2) * 1.2) * smoothstep(9.0, 22.0, p.y);
	col = mix(col, da_foto(vec3(0.20, 0.27, 0.12)) * clamp(g * 8.0, 0.5, 1.7), verde);
	// al piede la roccia è bagnata e scura, appena sopra incrostata di chiaro
	col *= mix(0.45, 1.0, smoothstep(0.8, 3.0, p.y + (g - 0.1) * 6.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = al_motore(col);
	ROUGHNESS = 0.95;
	vec3 cielo = mix(v_cielo, vec3(dot(v_cielo, vec3(0.33))), 0.5);
	vec3 riempie = col * (cielo * 2.1 + sole_colore * 0.05 + ombra_chiara(ombra_nubi, sole_colore, sole_dir.y));
	// controluce, come il terreno (oahu.gdshader): le pietre non sono blocchi neri. Il riverbero schiarisce più un fianco
	// dell'altro, così gli spigoli si leggono; il fondo minimo vale per le parti più scure
	float in_ombra = 1.0 - clamp(dot(n, sole_dir) * 3.0, 0.0, 1.0);
	float fianco = clamp(0.5 + dot(n.xz, vec2(-sole_verso.y, sole_verso.x) - sole_verso * 0.3) * 0.8 + n.y * 0.5, 0.0, 1.0);
	riempie += (col * 1.6 + vec3(0.022, 0.020, 0.016)) * (cielo + sole_colore * 0.07) * in_ombra * mix(1.0, 3.0, fianco);
#ifdef NEL_BROWSER
	v_riempie = riempie;
#else
	EMISSION = riempie;
	FOG = v_aria;
#endif
}

void light() {
	float diffusa = clamp(dot(NORMAL, LIGHT) * 0.85 + 0.15, 0.0, 1.0);
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(OMBRA_SOLE_MINIMO, 1.0, ombra_nubi) : 1.0;
	vec3 arriva = diffusa * ATTENUATION * LIGHT_COLOR / PI * ombra;
#ifdef NEL_BROWSER
	SPECULAR_LIGHT += luce_tutta(arriva * ALBEDO, LIGHT, VIEW_MATRIX, v_riempie, v_aria);
#else
	DIFFUSE_LIGHT += arriva;
#endif
}
