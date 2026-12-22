// Con l'antialias a più campioni (telefoni) un triangolo sottile può coprire un campione senza coprire il centro del punto:
// i valori interpolati si leggono lì, FUORI dal triangolo, e su un'isola lontana vista di sbieco finiscono a centinaia di
// metri. Ne uscivano buchi (quota sotto il mare, scartata) e puntini di colori presi altrove. Due rimedi:
//   da lontano, dall'alto e in pianura il punto è dove lo sguardo incontra un piano orizzontale: quello di un atollo (3 m)
//   finché l'errore sta dentro due punti dello schermo, se no il più vicino alla quota del triangolo. Così tutti i campioni
//   di un punto leggono lo stesso posto, le texture si sfumano quanto serve e l'isola non brulica;
//   altrimenti si resta entro una cella dal primo vertice, dove il triangolo sta di sicuro (dentro non cambia niente).
varying flat vec4 v_cella;          // primo vertice del triangolo: x, z nella scena, lato della cella (negativo = ripido), quota del piano
varying flat vec4 v_cielo_fermo;    // luce del cielo e quota nello stesso vertice: da lontano si usano queste, non quelle interpolate

const float PIANO_DA = 1200.0;      // metri: da qui lo scarto fra piano e terreno sta dentro due punti
const float PIANO_QUOTA = 3.0;
const float PIANO_ERRORE = 0.0026;  // di quota per metro di distanza: due punti di schermo del telefono
const float PIANO_SGUARDO = 0.005;  // sotto questa pendenza dello sguardo il piano è di taglio

vec4 cella_di(vec3 w, float quota, float lato, vec3 occhio) {
	float errore = length(w.xz - occhio.xz) * PIANO_ERRORE;
	return vec4(w.xz, lato, clamp(PIANO_QUOTA, quota - errore, quota + errore));
}

bool da_lontano(vec3 occhio) {
	return length(v_cella.xy - occhio.xz) > PIANO_DA;
}

vec2 punto_a_terra(vec3 m, vec3 occhio) {
	vec3 d = m - occhio;
	float giu = occhio.y - v_cella.w;
	vec2 verso = v_cella.xy - occhio.xz;
	float via = length(verso);
	if (v_cella.z > 0.0 && via > PIANO_DA && giu > via * PIANO_SGUARDO && abs(d.y) > 1e-3) {
		return occhio.xz - d.xz * (giu / d.y);
	}
	float lato = abs(v_cella.z) * 1.01 + 0.01;
	return clamp(m.xz, v_cella.xy - lato, v_cella.xy + lato);
}
