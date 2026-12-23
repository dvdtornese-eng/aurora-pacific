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
const float STACCO = 0.065;          // mezza distanza fra due case, in case
uniform float sfuma = 1000.0;        // distanza alla quale la casa è sparita
uniform float cella = 128.0;         // solo le copie leggere dei palazzi, che stanno a quartieri interi: nelle celle più vicine di così
uniform float celle_da = 0.0;        // (dal centro, che il motore mette 30 m sopra il suolo) c'è già il modello vero

varying vec3 n_mondo;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;
varying float v_lungo;              // lungo la fila, in case: da 0 a quante ce ne sono
varying float v_seme;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float resta = 1.0 - smoothstep(sfuma * 0.78, sfuma, distance(base, CAMERA_POSITION_WORLD));
	if (celle_da > 0.0) {
		vec2 mia = (floor((base.xz + origine.xz) / cella) + 0.5) * cella - origine.xz;
		resta *= step(celle_da, distance(vec3(mia.x, base.y + 30.35, mia.y), CAMERA_POSITION_WORLD));
	}
	// la casa sparita non paga la luce, l'aria e l'ombra: quattro letture di texture a vertice per triangoli che non si vedono
	if (resta > 0.0) {
		VERTEX *= vec3(1.0, resta, 1.0);
		n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
		v_cielo = luce_cielo(n_mondo);
		v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
		ombra_nubi = sole_tra_nuvole(base);
		v_lungo = (VERTEX.x / 12.02 + 0.5) * COLOR.a;
		v_seme = fract(base.x * 0.137 + base.z * 0.291);
	} else {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 col = da_foto(texture(foto, UV).rgb) * COLOR.rgb;
	if (COLOR.a > 1.5) {
		// un tetto solo per più case (i quartieri lontani): uno stacco scuro fra l'una e l'altra e un tono per ciascuna, così non
		// sembra una baracca lunga. Dove uno stacco è più stretto di un pixel ne resta solo la media
		float largo = max(fwidth(v_lungo), 0.001);
		float bordo = abs(v_lungo - clamp(round(v_lungo), 1.0, COLOR.a - 1.0));
		float stacco = clamp((STACCO - bordo) / max(largo, 0.02) + 0.5, 0.0, 1.0) * min(4.0 * STACCO / largo, 1.0);
		float quale = clamp(floor(v_lungo), 0.0, COLOR.a - 1.0);
		col *= mix(0.78, 1.2, fract(v_seme + quale * 0.618)) * (1.0 - 0.72 * stacco);
	}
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
