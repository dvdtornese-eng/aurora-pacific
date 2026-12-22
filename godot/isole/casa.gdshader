// Case, fabbriche e ciminiere delle città (mezzi/citta/): una fotografia sola per tutte, con le ombre degli angoli già dentro. Stessa
// luce e stessa aria di terreno e piante. Verso il limite di distanza la casa si abbassa fino al tetto dipinto sul terreno.
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode ambient_light_disabled, fog_disabled;      // l'aria la mette light(): vedi luce_tutta in aria.gdshaderinc
#else
render_mode ambient_light_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://isole/ombra.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform float sfuma = 1000.0;        // distanza alla quale la casa è sparita

varying vec3 n_mondo;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float resta = 1.0 - smoothstep(sfuma * 0.78, sfuma, distance(base, CAMERA_POSITION_WORLD));
	VERTEX = resta > 0.0 ? VERTEX * vec3(1.0, resta, 1.0) : vec3(0.0);
	n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_cielo = luce_cielo(n_mondo);
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	ombra_nubi = sole_tra_nuvole(base);
}

void fragment() {
	vec3 col = da_foto(texture(foto, UV).rgb) * COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n_mondo), 0.0)).xyz);
	ALBEDO = al_motore(col);
	ROUGHNESS = 0.9;
	vec3 riempie = col * (mix(v_cielo, vec3(dot(v_cielo, vec3(0.33))), 0.3) + sole_colore * 0.02 + ombra_chiara(ombra_nubi, sole_colore, sole_dir.y));
#ifdef NEL_BROWSER
	v_riempie = riempie;
#else
	EMISSION = riempie;
	FOG = v_aria;
#endif
}

void light() {
	// sotto una nuvola passa una parte del sole (il riempimento azzurro sta in `riempie`)
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(OMBRA_SOLE_MINIMO, 1.0, ombra_nubi) : 1.0;
	vec3 arriva = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * ombra;
#ifdef NEL_BROWSER
	SPECULAR_LIGHT += luce_tutta(arriva * ALBEDO, LIGHT, VIEW_MATRIX, v_riempie, v_aria);
#else
	DIFFUSE_LIGHT += arriva;
#endif
}
