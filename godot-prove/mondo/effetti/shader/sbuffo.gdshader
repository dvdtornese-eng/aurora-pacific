shader_type spatial;
// Fuoco, fumo, polvere e acqua: quadrati verso la camera con un flipbook cotto (effetti/cuoci). Il fumo è illuminato
// dal sole del gioco con la «luce da 6 direzioni», il fuoco viene dalla temperatura. Miscela premoltiplicata: fuoco
// (si somma) e fumo (copre) nello stesso disegno.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform sampler2D atlante_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D atlante_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D atlante_m : filter_linear_mipmap, repeat_disable;
uniform vec2 celle = vec2(8.0, 8.0);       // colonne, righe dell'atlante
uniform float usa_moto = 1.0;              // 0 = solo dissolvenza tra fotogrammi (telefono)
uniform float foto_da = 0.0;
uniform float foto_a = 63.0;
uniform float foto_esp = 1.0;              // < 1: i primi fotogrammi passano più in fretta
uniform vec3 colore : source_color = vec3(0.3);   // colore proprio di fumo, polvere, acqua
uniform float fuoco = 0.0;                 // forza della luce del fuoco
uniform float opacita = 1.0;
uniform float riflesso = 0.0;              // bagliore arancio del fuoco sotto, sulle particelle giovani
uniform float entra = 0.03;                // secondi per comparire
uniform float esce = 0.6;                  // frazione di vita da cui comincia a sparire
uniform float erosione = 0.3;              // quanto si sfrangia mentre sparisce
uniform float attrito = 2.0;
uniform vec3 limite = vec3(0.0);           // velocità finale (salita calda, caduta), m/s a scala 1
uniform float vento_peso = 0.0;
uniform float cresce = 2.0;                // quanto in fretta passa da taglia0 a taglia1
uniform float taglia_lenta = 0.0;          // crescita che continua, m/s a scala 1
uniform float ciclo = 0.0;                 // > 0: particelle che rinascono (incendio)
uniform float grana = 0.0;             // sfrangia il bordo con un rumore che cade (acqua, terra lanciata)
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float giro = 1.0;                  // 1 = ruotate a caso, 0 = dritte (acqua, terra lanciata)
uniform float alto_q = 1.0;                // altezza / larghezza del quadrato
uniform float base = 0.0;                  // 1 = appoggiato sul bordo basso e sempre verticale
uniform float scia_rottame = 0.0;          // 1 = sbuffi lungo la traiettoria dei rottami (vedi schegge)
uniform float rottame_attrito = 0.5;
uniform vec3 rottame_limite = vec3(0.0, -19.6, 0.0);

instance uniform float eta = 0.0;
instance uniform vec3 spinta = vec3(0.0);  // moto ereditato (aereo che scoppia), m/s nel mondo
instance uniform float suolo = -100000.0;  // quota di terra o mare: le particelle vi sfumano contro

varying flat vec3 v_cellaa;                // indice fotogramma 0, indice 1, miscela
varying flat vec3 v_su;                    // pesi delle 6 luci per il sole: +x +y +z
varying flat vec3 v_giu;                   //                              -x -y -z
varying flat vec3 v_csu;                   // idem per la luce dall'alto (cielo)
varying flat vec3 v_cgiu;
varying flat vec4 v_dati;                  // opacità, soglia di erosione, specchio, taglia
varying vec4 v_aria;
varying float v_quota;
varying flat vec3 v_alto;
varying flat vec3 v_basso;
varying flat float v_riflesso;

void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	float seme = CUSTOM2.z;
	float t = eta - CUSTOM0.w;
	float vita = CUSTOM1.w;
	if (ciclo > 0.0 && t > 0.0) {
		float g = floor(t / vita);
		t = mod(t, vita);
		seme = fract(seme + g * 0.61803);
	}
	float u = clamp(t / vita, 0.0, 1.0);
	bool viva = t > 0.0 && t < vita;

	vec3 v0 = mat3(MODEL_MATRIX) * CUSTOM1.xyz;
	vec3 centro = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 vl = limite * sqrt(scala) + vec3(vento.x, 0.0, vento.y) * vento_peso;
	if (scia_rottame > 0.5) {
		// lo sbuffo nasce dove il rottame passava all'istante CUSTOM0.w, poi si allarga sul posto
		vec3 vr = mat3(MODEL_MATRIX) * CUSTOM1.xyz + spinta;
		centro += traiettoria(vr, rottame_limite * sqrt(scala), rottame_attrito, CUSTOM0.w);
		v0 = vec3(caso(seme) - 0.5, caso(seme + 1.0) - 0.5, caso(seme + 2.0) - 0.5) * 3.0 * scala;
	} else {
		v0 += spinta * step(0.001, dot(CUSTOM1.xyz, CUSTOM1.xyz) + 0.002);
	}
	centro += traiettoria(v0, vl, attrito, max(t, 0.0));

	float taglia = mix(CUSTOM2.x, CUSTOM2.y, 1.0 - exp(-cresce * max(t, 0.0))) * scala + taglia_lenta * max(t, 0.0) * sqrt(scala);
	if (!viva) {
		taglia = 0.0;
	}

	vec3 avanti = normalize(CAMERA_POSITION_WORLD - centro);
	vec3 destra = INV_VIEW_MATRIX[0].xyz;
	vec3 su = INV_VIEW_MATRIX[1].xyz;
	if (base > 0.5) {
		su = vec3(0.0, 1.0, 0.0);
		destra = normalize(cross(su, avanti));
	} else {
		float a = (caso(seme + 3.0) * TAU + CUSTOM2.w * max(t, 0.0)) * giro;
		vec3 d0 = destra;
		destra = d0 * cos(a) + su * sin(a);
		su = su * cos(a) - d0 * sin(a);
	}
	float specchio = caso(seme + 5.0) > 0.5 ? -1.0 : 1.0;
	vec3 asse_x = destra * specchio;

	vec3 pos = centro + asse_x * VERTEX.x * taglia * 0.5 + su * (base > 0.5 ? (VERTEX.y * 0.5 + 0.44) : VERTEX.y * 0.5) * taglia * alto_q;
	v_quota = pos.y;

	// fotogramma
	float f = foto_da + (foto_a - foto_da) * pow(u, foto_esp);
	float f0 = floor(f);
	v_cellaa = vec3(f0, min(f0 + 1.0, foto_a), f - f0);

	vec3 s = vec3(dot(sole_dir, asse_x), dot(sole_dir, su), dot(sole_dir, avanti));
	v_su = max(s, 0.0) * max(s, 0.0);
	v_giu = max(-s, 0.0) * max(-s, 0.0);
	vec3 c = vec3(asse_x.y, su.y, avanti.y);
	v_csu = max(c, 0.0) * max(c, 0.0);
	v_cgiu = max(-c, 0.0) * max(-c, 0.0);
	// il cielo illumina il fumo, ma senza tingerlo troppo di blu
	vec3 sopra = luce_cielo(vec3(0.0, 1.0, 0.0));
	vec3 sotto = luce_cielo(vec3(0.0, -1.0, 0.0));
	v_alto = mix(sopra, vec3(dot(sopra, vec3(0.33))), 0.75);
	v_basso = mix(sotto, vec3(dot(sotto, vec3(0.33))), 0.4);

	float o = opacita * smoothstep(0.0, max(entra, 0.001), t) * (1.0 - smoothstep(esce, 1.0, u));
	o *= smoothstep(1.0, 6.0, distance(CAMERA_POSITION_WORLD, centro) / max(taglia * 0.25, 1.0) * 3.0);
	v_dati = vec4(o, erosione * smoothstep(esce * 0.6, 1.0, u), specchio, max(taglia, 0.01));
	v_aria = aria_verso(centro, CAMERA_POSITION_WORLD);
	v_riflesso = riflesso * exp(-max(t, 0.0) * 0.7);

	UV = vec2(VERTEX.x * 0.5 + 0.5, 0.5 - VERTEX.y * 0.5);
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

vec2 cella(float i, vec2 uv) {
	float r = floor(i / celle.x);
	return (vec2(i - r * celle.x, r) + clamp(uv, 0.004, 0.996)) / celle;
}

void fragment() {
	float k = v_cellaa.z;
	vec2 u0 = cella(v_cellaa.x, UV);
	vec2 u1 = cella(v_cellaa.y, UV);
	if (usa_moto > 0.5) {
		// MOTO_MAX = 8 pixel su 128 (cuoci.py)
		vec2 m0 = (texture(atlante_m, u0).rg - 0.5) * 2.0 * (8.0 / 128.0);
		vec2 m1 = (texture(atlante_m, u1).rg - 0.5) * 2.0 * (8.0 / 128.0);
		u0 = cella(v_cellaa.x, UV - m0 * k);
		u1 = cella(v_cellaa.y, UV + m1 * (1.0 - k));
	}
	vec4 a = mix(texture(atlante_a, u0), texture(atlante_a, u1), k);
	vec4 b = mix(texture(atlante_b, u0), texture(atlante_b, u1), k);

	float copre = a.a;
	float tagliata = clamp((copre - v_dati.y) / (1.0 - v_dati.y), 0.0, 1.0);
	float q = tagliata / max(copre, 0.001);
	if (grana > 0.0) {
		// dita e buchi: due scale di rumore che scorrono verso il basso con l'età
		float n = texture(rumore, UV * vec2(1.3, 2.6) + vec2(v_dati.z * 0.21, -v_cellaa.x * 0.018)).r;
		float n2 = texture(rumore, UV * vec2(3.7, 7.3) + vec2(0.37, -v_cellaa.x * 0.05)).r;
		float buco = smoothstep(0.30, 0.68, n * 0.6 + n2 * 0.4 + (copre - 0.6) * 0.45);
		q *= mix(1.0, buco * 1.35, grana);
	}
	if (suolo > -90000.0) {
		q *= smoothstep(-0.02, 0.10, (v_quota - suolo) / v_dati.w);
	}
	q *= v_dati.x;

	vec3 piu = vec3(a.r, a.g, b.g);      // destra, alto, davanti
	vec3 meno = vec3(a.b, b.r, b.b);     // sinistra, basso, dietro
	float al_sole = dot(piu, v_su) + dot(meno, v_giu);
	float dal_cielo = dot(piu, v_csu) + dot(meno, v_cgiu);
	float da_terra = dot(piu, v_cgiu) + dot(meno, v_csu);
	vec3 luce = sole_colore * al_sole * 1.1 + v_alto * (dal_cielo * 0.85 + copre * 0.15) + v_basso * da_terra * 0.6;
	vec3 c = colore * luce + vec3(1.0, 0.30, 0.05) * v_riflesso * (a.b * 0.3 + b.r * 1.4);

	vec3 fiamma = vec3(0.0);
	if (fuoco > 0.0) {
		// rampa da corpo nero: brace rossa, arancio, giallo, cuore quasi bianco
		float e = b.a;
		vec3 rampa = mix(vec3(0.20, 0.012, 0.001), vec3(0.95, 0.16, 0.012), smoothstep(0.08, 0.42, e));
		rampa = mix(rampa, vec3(1.0, 0.50, 0.08), smoothstep(0.42, 0.72, e));
		rampa = mix(rampa, vec3(1.0, 0.82, 0.48), smoothstep(0.78, 1.0, e));
		fiamma = rampa * (e * e * 1.6 + e * 0.18) * fuoco;
		c *= 1.0 - 0.6 * smoothstep(0.0, 0.5, e);
	}

	float alfa = copre * q;
	vec3 fuori = c * q;
	fuori = mix(fuori, v_aria.rgb * alfa, v_aria.a) + fiamma * min(q, 1.0) * (1.0 - v_aria.a);
	ALBEDO = fuori;
	ALPHA = clamp(alfa, 0.0, 1.0);
}
