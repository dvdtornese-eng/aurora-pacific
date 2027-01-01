// Casuarine, scaevola, erba secca, palme e blocchi di corallo: foto delle foglie ritagliata e ricolorata (verdi spenti e
// grigiastri, mai verde prato), vento leggero, normali gonfiate perché la chioma prenda luce come un volume. Vicino al
// limite di distanza la pianta si rimpicciolisce fino a sparire, così non salta. Una lettura di texture per pixel.
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, ambient_light_disabled, fog_disabled;      // l'aria la mette light(): vedi luce_tutta in aria.gdshaderinc
#else
render_mode cull_disabled, ambient_light_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://isole/ombra.gdshaderinc"
#include "res://isole/casuarina.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(0.3);
uniform float quanto_tinta = 0.8;
uniform float luce_foto = 9.0;       // quanto schiarisce la foto prima della tinta (la fotografia della latifoglia è già scura di suo)
uniform float centro = 1.0;          // altezza del centro della chioma nel modello
uniform float vento_forza = 1.0;
uniform bool ciuffo = false;         // cartoncini d'erba: normale in su, niente gonfiore
uniform bool piena = false;          // senza ritaglio (blocchi di corallo)
uniform bool cartoncino = false;     // la pianta lontana: la fotografia di quella vera, di lato o dall'alto, girata verso la camera
uniform bool canna = false;          // canna da zucchero: cartoncini chiari come il campo
uniform bool casuarina = false;      // chioma a pennacchi, rada, verde grigio su tronco chiaro
uniform float cella = 128.0;         // solo `cartoncino`: lato delle celle, e fra quali distanze (celle, albero) c'è la fotografia
uniform float celle_da = 0.0;
uniform float celle_a = 1e6;
uniform float sfuma = 0.0;           // distanza alla quale sparisce (0 = mai)
// solo `cartoncino`: fotografie delle celle vicine messe insieme per quartiere (VegetazioneAlta). Ognuna si vede secondo la distanza
// del centro della sua cella, lo stesso conto che il motore fa per il modello vero; in INSTANCE_CUSTOM: quanto dista quel centro
// dalla pianta (x, z), la sua quota, e da che distanza comincia la fotografia
uniform float blocco_fino = 0.0;     // … e fin dove arriva (0 = non sono messe insieme)
// la parte delle due fotografie che ha qualcosa dentro (x0, y0, x1, y1, y dall'alto): il resto erano pixel letti e poi scartati
uniform vec4 ritaglio_lato = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 ritaglio_sopra = vec4(0.0, 0.0, 1.0, 1.0);
uniform float cima = 1.0;            // canna ed erba alta: in alto la foto è vuota, il cartoncino si ferma qui

varying vec3 mondo;
varying vec3 n_mondo;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float alto;
varying float ombra_nubi;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float resta = 1.0;               // quanto ne resta (0 = non si vede)
	if (sfuma > 0.0) {
		float fine = sfuma;
		if (canna) {
			// ogni cespo sparisce a una distanza sua: il limite della canna vera non è un cerchio netto
			vec2 q = base.xz + origine.xz;
			fine *= mix(0.55, 1.0, fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453));
		}
		resta = 1.0 - smoothstep(fine * (canna ? 0.55 : 0.72), fine, distance(base, CAMERA_POSITION_WORLD));
	}
	if (cartoncino) {
		// la cella di questo albero è vicina: lì c'è il modello vero, la fotografia si chiude in un punto
		vec2 mia = (floor((base.xz + origine.xz) / cella) + 0.5) * cella - origine.xz;
		bool vero = celle_da > 0.0 && distance(vec3(mia.x, base.y, mia.y), CAMERA_POSITION_WORLD) < celle_da;
		resta *= vero ? 0.0 : 1.0 - smoothstep(celle_a * 0.85, celle_a, distance(base, CAMERA_POSITION_WORLD));
		if (blocco_fino > 0.0) {
			float d = distance(vec3(base.x + INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z, base.z + INSTANCE_CUSTOM.y), CAMERA_POSITION_WORLD);
			resta *= d >= INSTANCE_CUSTOM.w && d <= blocco_fino ? 1.0 : 0.0;
		}
	}
	// chi non si vede non paga il vento, la luce, l'aria e l'ombra: sono quattro letture di texture a vertice
	if (resta > 0.0) {
		if (sfuma > 0.0) {
			VERTEX *= resta;
		}
		alto = clamp(VERTEX.y / max(centro * 1.3, 0.3), 0.0, 1.0);
		if (casuarina && !cartoncino) {
			VERTEX = casuarina_forma(VERTEX, base.xz + origine.xz);
		}
		if (vento_forza > 0.0) {
			if (!ciuffo) {
				// la chioma prende luce come una palla; sotto la chioma il tronco guarda di lato (guardava in giù: metà era nera)
				NORMAL = normalize(mix(NORMAL, normalize(vec3(VERTEX.x, max(VERTEX.y - centro * 0.6, 0.0), VERTEX.z) + vec3(0.0, 0.2, 0.0)), 0.7));
			}
			vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec2 p = base.xz + origine.xz;
			float fase = p.x * 0.11 + p.y * 0.07;
			float spinta = clamp(length(vento) / 9.0, 0.3, 2.0) * vento_forza * alto;
			vec2 muovi = normalize(vento + 1e-4) * spinta * (0.10 + 0.07 * sin(tempo_mondo * 1.3 + fase));
			muovi += vec2(sin(tempo_mondo * 3.1 + VERTEX.y * 1.7 + fase), cos(tempo_mondo * 2.7 + VERTEX.x * 1.3 + fase)) * 0.03 * spinta;
			mat3 inversa = inverse(mat3(MODEL_MATRIX));
			VERTEX += inversa * vec3(muovi.x, 0.0, muovi.y) * cima;
		}
		if (cima < 1.0) {
			// il cartoncino si ferma dove finisce la foto: il bordo di sopra sta dove stava quel punto di quello intero (quello di
			// sotto, a zero, non si muove), quindi sullo schermo ci sono gli stessi pixel
			VERTEX.y *= cima;
			alto *= cima;
			UV.y = 1.0 - (1.0 - UV.y) * cima;
		}
		mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
		if (cartoncino) {
			// VERTEX.xy va da -1 a 1. Da sotto i 40 gradi la foto di lato, più in alto quella presa da sopra
			vec2 q = VERTEX.xy;
			float largo = length(MODEL_MATRIX[0].xyz), lungo = length(MODEL_MATRIX[1].xyz);
			vec3 mezzo = base + vec3(0.0, FOTO_LATO.y * 0.5 * lungo, 0.0);
			vec3 verso = normalize(CAMERA_POSITION_WORLD - mezzo);
			bool sopra = verso.y > 0.64;
			// dall'alto ogni chioma tiene il giro della sua pianta; di lato metà delle foto sono allo specchio, così non pendono tutte uguali
			vec3 giro = normalize(MODEL_MATRIX[0].xyz);
			vec3 destra = sopra ? normalize(giro - verso * dot(giro, verso)) : normalize(cross(vec3(0.0, 1.0, 0.0), verso) + vec3(1e-5, 0.0, 0.0));
			vec3 su = sopra ? cross(verso, destra) : vec3(0.0, 1.0, 0.0);
			vec2 grande = sopra ? vec2(largo) * FOTO_LATO.x : vec2(largo * FOTO_LATO.x, lungo * FOTO_LATO.y);
			grande *= resta;
			// l'angolo nella foto (t, da -1 a 1), solo fin dove c'è qualcosa, e lo stesso angolo sul cartoncino (p)
			vec4 r = sopra ? ritaglio_sopra : ritaglio_lato;
			vec2 t = mix(vec2(r.x, 1.0 - r.w), vec2(r.z, 1.0 - r.y), q * 0.5 + 0.5) * 2.0 - 1.0;
			vec2 p = vec2(!sopra && giro.x < 0.0 ? -t.x : t.x, t.y);
			mondo = mezzo + (destra * p.x * grande.x + su * p.y * grande.y) * 0.5;
			// la chioma prende luce come un volume: normale che gira dai bordi verso la camera (le direzioni sono quelle degli angoli
			// del cartoncino intero, così il ritaglio non cambia la luce)
			vec3 fronte = verso * 0.6 + vec3(0.0, 0.35, 0.0);
			vec3 di_lato = destra * 0.9, in_alto = su * 0.7;
			vec2 k = p * 0.5 + 0.5;
			n_mondo = mix(mix(normalize(fronte - di_lato - in_alto), normalize(fronte + di_lato - in_alto), k.x),
					mix(normalize(fronte - di_lato + in_alto), normalize(fronte + di_lato + in_alto), k.x), k.y);
			UV = vec2((t.x * 0.5 + 0.5) * 0.5 + (sopra ? 0.5 : 0.0), 0.5 - t.y * 0.5);
			alto = sopra ? 0.8 : p.y * 0.5 + 0.5;
			VERTEX = (inverse(MODEL_MATRIX) * vec4(mondo, 1.0)).xyz;
		}
		v_cielo = luce_cielo(n_mondo);
		v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
		ombra_nubi = sole_tra_nuvole(base);
	} else {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 t = texture(foto, UV);
	if (cartoncino) {
		t.a *= step(casuarina ? 0.02 : 0.04, UV.y);          // la foto si ripete: senza, il piede del tronco si affaccia sopra la chioma (puntini nel cielo)
	}
	t.rgb = da_foto(t.rgb);
	vec3 verde_suo = da_foto(tinta);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	float verde = quanto_foglia(t.rgb);
	// la fotografia ha già dentro le ombre della chioma: niente minimo, se no diventa una macchia piatta
	vec3 foglie = verde_suo * (cartoncino ? min(lum * luce_foto, 1.9) : clamp(lum * 9.0, 0.45, 1.9));
	vec3 col;
	if (piena) {
		col = verde_suo * clamp(lum * 5.0 + 0.2, 0.5, 1.4);
		col *= 0.8 + 0.4 * alto;
	} else if (cartoncino && casuarina) {
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = 0.35;
		col = t.rgb;
	} else {
		ALPHA = t.a;
		// lontano le mipmap assottigliano le foglie: si abbassa la soglia per non spelacchiare le chiome
		// (la fotografia no: le sue mipmap tengono già la chioma piena)
		ALPHA_SCISSOR_THRESHOLD = cartoncino ? 0.35 : mix(0.42, 0.14, smoothstep(20.0, 220.0, length(mondo - CAMERA_POSITION_WORLD)));
		// tronchi e rami: grigio-bruno
		vec3 legno = t.rgb * vec3(1.05, 0.9, 0.75);
		if (casuarina) {
			legno = CASUARINA_LEGNO * lum;
			ALPHA *= verde > 0.5 ? casuarina_aghi(UV) : 1.0;
		}
		col = mix(legno, mix(FOGLIA_VERA * lum, foglie, quanto_tinta), verde);
	}
	col *= COLOR.rgb;
	// la chioma rada lascia passare il cielo: meno ombra verso il basso
	float ao = mix(casuarina ? 0.82 : 0.68, 1.0, alto);
	vec3 nm = normalize(n_mondo);
	if (ciuffo) {
		col = t.rgb * COLOR.rgb;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	ALBEDO = al_motore(col * ao);
	ROUGHNESS = 0.95;
	float schiarita = piena ? 1.0 : schiarita_fogliame(aria_sole_vero().y, 1.0);
	vec3 riempie = col * (mix(v_cielo, vec3(dot(v_cielo, vec3(0.33))), 0.45) * 1.2 * schiarita + sole_colore * 0.02
			+ ombra_chiara(ombra_nubi, sole_colore, sole_dir.y)) * ao;
	if (casuarina) {
		// controluce l'ombra propria e quelle degli altri rami la farebbero nera: il cielo passa fra gli aghi
		riempie *= 1.9;
	}
#ifdef NEL_BROWSER
	v_riempie = riempie;
#else
	EMISSION = riempie;
	FOG = v_aria;
#endif
}

void light() {
	float d = dot(NORMAL, LIGHT);
	// una chioma non ha un lato nero: la luce filtra fra le foglie e, controluce, le accende (gli alberi di Oahu al mattino erano macchie nere)
	float diffusa = clamp(d * 0.55 + 0.45, 0.0, 1.0);
	float attraverso = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.45;
	if (casuarina) {
		// aghi sottili: la luce li attraversa e non c'è mai un lato nero
		diffusa = clamp(d * 0.45 + 0.55, 0.0, 1.0);
		attraverso *= 1.45;
	}
	// sotto una nuvola passa una parte del sole (il riempimento azzurro sta nell'emissione)
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(OMBRA_SOLE_MINIMO, 1.0, ombra_nubi) : 1.0;
	float al_sole = ATTENUATION;
#ifdef NEL_BROWSER
	// ombre vere (solo Ultra): nell'ombra di un aereo alle foglie resta un po' di sole, se no vengono nere. Senza ombre vale 1
	if (LIGHT_IS_DIRECTIONAL) {
		al_sole = mix(0.4, 1.0, al_sole);
	}
#endif
	vec3 arriva = (diffusa + attraverso) * al_sole * LIGHT_COLOR / PI * ombra;
#ifdef NEL_BROWSER
	SPECULAR_LIGHT += luce_tutta(arriva * ALBEDO, LIGHT, VIEW_MATRIX, v_riempie, v_aria);
#else
	DIFFUSE_LIGHT += arriva;
#endif
}
