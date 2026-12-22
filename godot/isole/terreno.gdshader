// Il terreno di un atollo corallino: un solo shader per le isole (con le maschere cotte) e per la corona che affiora.
// La quota viene dalla mappa. Strati: sabbia asciutta e bagnata, terra di corallo, erba secca, macchia di scaevola,
// corallo battuto di strade e piazzole, cemento dell'idroscalo, asfalto delle piste con le tracce delle ruote.
// I bordi netti (riva, strade, piste) vengono da distanze con segno, non da maschere a quadretti.
// Letture di texture per pixel: 7 sul telefono, 8 col rilievo fine (più le ombre del motore).
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D quote : repeat_disable, filter_linear;                 // R: quota (16 bit)
uniform sampler2D maschere : repeat_disable, filter_linear_mipmap_anisotropic;       // R costa, G macchia, B strade, A erba secca
uniform vec4 area;                                                       // x0, z0, largo, lungo
uniform vec2 scala_quote;                                                // quota di R = 0, escursione
uniform float passo_quote = 2.0;
uniform float gonna_celle = 32.0;
uniform bool corona = false;
uniform bool rilievo_fine = true;
uniform float chiome_da = 250.0;                                         // oltre, la macchia la disegna solo il terreno
uniform vec4 taglio0;
uniform vec4 taglio1;
uniform vec4 taglio2;

uniform sampler2D t_sabbia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_sabbia : hint_normal, filter_linear_mipmap;
uniform sampler2D t_detriti : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_erba : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_macchia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_rumore : filter_linear_mipmap;

uniform vec4 piste[3];              // centro x, z, direzione x, z
uniform vec2 piste_misure[3];       // mezza lunghezza, mezza larghezza
uniform vec4 piazzale;
uniform vec2 piazzale_misure;
uniform vec4 scivolo;               // da x, z a x, z

varying vec3 mondo;                 // nella scena
varying vec3 v_normale;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;

float leggi_quota(vec2 p) {
	return textureLod(quote, (p - area.xy) / area.zw, 0.0).r * scala_quote.y + scala_quote.x;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = w.xz + origine.xz;
	float h = leggi_quota(p);
	float dx = leggi_quota(p + vec2(passo_quote, 0.0)) - leggi_quota(p - vec2(passo_quote, 0.0));
	float dz = leggi_quota(p + vec2(0.0, passo_quote)) - leggi_quota(p - vec2(0.0, passo_quote));
	v_normale = normalize(vec3(-dx, 2.0 * passo_quote, -dz));
	VERTEX.y = h + min(VERTEX.y, 0.0) * (length(MODEL_MATRIX[0].xyz) / gonna_celle * 0.6 + 0.5);
	mondo = vec3(w.x, h, w.z);
	v_cielo = luce_cielo(v_normale);
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
	ombra_nubi = sole_tra_nuvole(mondo);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

bool dentro(vec2 p, vec4 r) {
	return p.x > r.x && p.y > r.y && p.x < r.x + r.z && p.y < r.y + r.w;
}

// bordo netto ma senza scalette: la transizione è larga almeno quanto il pixel
float bordo(float s, float morbido) {
	return smoothstep(-morbido, morbido, s);
}

// distanza con segno (positiva dentro) da un rettangolo girato; `uv` = lungo e di traverso
float rettangolo(vec2 p, vec4 r, vec2 mezzo, out vec2 uv) {
	vec2 rel = p - r.xy;
	uv = vec2(dot(rel, r.zw), dot(rel, vec2(-r.w, r.z)));
	vec2 d = mezzo - abs(uv);
	return min(d.x, d.y);
}

float riga(float x, float mezza, float morbido) {
	return 1.0 - smoothstep(mezza - morbido, mezza + morbido, abs(x));
}

void fragment() {
	vec2 p = mondo.xz + origine.xz;
	float h = mondo.y;
	if (corona && (dentro(p, taglio0) || dentro(p, taglio1) || dentro(p, taglio2) || h < -0.75)) {
		discard;
	}
	float dist = length(mondo - CAMERA_POSITION_WORLD);
	float pix = max(length(fwidth(p)), 0.05);

	vec4 m = vec4(1.0, 0.0, 0.0, 0.0);
	if (!corona) {
		m = texture(maschere, (p - area.xy) / area.zw);
	}
	vec4 r1 = texture(t_rumore, p / 233.0);
	vec4 r2 = texture(t_rumore, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 29.0);
	vec2 p_sabbia = p / 5.3;
	vec4 sab = texture(t_sabbia, p_sabbia);
	vec3 det = texture(t_detriti, mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p / 7.7).rgb;
	vec3 erb = texture(t_erba, p / 9.3 + (r2.ba - 0.5) * 0.12).rgb;
	vec4 mac = texture(t_macchia, mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p / 21.0 + (r2.rg - 0.5) * 0.1);

	float costa = (m.r - 0.5) * 128.0;        // metri dalla riva, positivi a terra
	float strada = (m.b - 0.5) * 8.0;         // metri dentro strade e spiazzi (fra -4 e 4)
	float chiazza = r1.g;                     // variazione a decine di metri

	// ---- entroterra: terra di corallo, detriti, erba secca ----
	vec3 col = mix(sab.rgb * vec3(0.78, 0.74, 0.66), det * 0.92, smoothstep(0.35, 0.65, chiazza + (r2.r - 0.5) * 0.4));
	col *= (0.78 + 0.3 * r1.r) * mix(0.86, 1.14, smoothstep(0.3, 0.7, r2.a));
	float w_erba = smoothstep(0.15, 0.75, m.a * 1.15 + (r2.g - 0.5) * 0.9);
	vec3 secca = mix(erb, vec3(dot(erb, vec3(0.3, 0.6, 0.1))), 0.18) * mix(vec3(0.76, 0.8, 0.68), vec3(1.05, 0.98, 0.84), smoothstep(0.32, 0.68, r1.a));
	col = mix(col, secca, w_erba * 0.92) * 1.12;

	// ---- macchia di scaevola: cuscini scuri, mai un tappeto ----
	float fitto = m.g * 1.25 + (mac.a - 0.55) * 0.75 + (r2.b - 0.5) * 0.45;
	float w_macchia = smoothstep(0.38, 0.62, fitto);
	// da lontano le chiome si fondono nel loro colore medio
	vec3 foglie = mix(mac.rgb, vec3(0.040, 0.060, 0.022), smoothstep(350.0, 1800.0, dist));
	// verde grigio e scuro della scaevola: si toglie saturazione, poi cambia un poco da zona a zona
	foglie = mix(foglie, vec3(dot(foglie, vec3(0.3, 0.6, 0.1))), 0.36) * vec3(0.92, 0.86, 0.84);
	foglie *= mix(vec3(0.84, 0.9, 0.94), vec3(1.2, 1.08, 0.86), smoothstep(0.3, 0.7, r1.b));
	// da vicino ci sono i cespugli veri: sotto resta terra scura con foglie secche, non un tappeto di chiome
	float sotto = 1.0 - smoothstep(chiome_da * 0.45, chiome_da, dist);
	foglie = mix(foglie, det * vec3(0.20, 0.21, 0.13) + mac.rgb * 0.25, sotto * 0.85);
	col *= 1.0 - 0.3 * smoothstep(0.2, 0.55, fitto) * (1.0 - w_macchia);
	col = mix(col, foglie, w_macchia);

	// ---- spiaggia: sabbia pulita, linea dei detriti, battigia bagnata ----
	float riva = costa + (r2.r - 0.5) * 7.0 + (r1.r - 0.5) * 8.0;
	float w_spiaggia = 1.0 - smoothstep(13.0, 21.0, riva);
	vec3 chiara = sab.rgb * (0.82 + 0.16 * chiazza) * mix(0.9, 1.08, sab.a);
	float alghe = riga(riva - 8.5, 0.7, 0.8) * smoothstep(0.45, 0.65, r2.a);
	chiara = mix(chiara, vec3(0.085, 0.062, 0.032), alghe * 0.65);
	chiara *= 1.0 - 0.12 * riga(riva - 13.0, 1.5, 1.5) * r2.g;
	col = mix(col, chiara, w_spiaggia);
	float onda = 2.6 + 1.3 * sin(tempo_mondo * 0.8 + r1.a * 17.0) + (r2.g - 0.5) * 2.2;
	float bagnata = max(1.0 - smoothstep(onda, onda + 1.4, costa), 1.0 - smoothstep(0.08, 0.3, h));
	col *= mix(vec3(1.0), vec3(0.55, 0.50, 0.42), bagnata);
	float ruvido = mix(0.95, 0.25, bagnata * step(-0.2, h));
	// sotto il filo dell'acqua (si vede solo nei cavi delle onde)
	col *= mix(vec3(1.0), vec3(0.45, 0.72, 0.72), smoothstep(0.0, 0.9, -h));
	float rugoso = w_spiaggia * (1.0 - bagnata) + 0.35;

	if (corona) {
		// roccia di corallo morto e alghe calcaree, con pozze di sabbia
		vec3 roccia = det * mix(vec3(0.30, 0.22, 0.15), vec3(0.62, 0.50, 0.34), smoothstep(0.35, 0.65, r2.r));
		roccia = mix(roccia, roccia * vec3(1.35, 0.85, 0.8), smoothstep(0.6, 0.75, r1.b) * 0.7);
		col = mix(roccia, chiara * 0.75, smoothstep(0.62, 0.75, r2.b * 0.5 + r1.g * 0.5));
		col *= mix(0.55, 1.0, smoothstep(-0.05, 0.3, h));
		ruvido = mix(0.3, 0.8, smoothstep(0.0, 0.3, h));
		rugoso = 1.0;
	}

	// ---- corallo battuto: strade, spiazzi, piazzole, con solchi e macchie d'olio ----
	float w_strada = bordo(strada + (r2.g - 0.5) * 1.6 + (sab.a - 0.5) * 0.8, min(pix * 0.5, 1.0) + 0.25);
	// da lontano vale la copertura media, che le mipmap conservano
	w_strada = mix(w_strada, clamp(m.b * 1.25, 0.0, 1.0), smoothstep(1.0, 3.0, pix));
	float polvere = smoothstep(-4.0, 0.0, strada) * (1.0 - w_strada);
	if (!corona) {
		vec3 battuto = mix(sab.rgb * vec3(1.14, 1.08, 0.95), det * 1.3, 0.2) * (0.9 + 0.2 * r2.r);
		battuto = mix(battuto, vec3(0.16, 0.12, 0.075), smoothstep(0.55, 0.75, r2.b) * 0.35);
		battuto = mix(battuto, vec3(0.035, 0.028, 0.02), smoothstep(0.70, 0.80, r2.a * 0.5 + r1.b * 0.5) * 0.55);
		// due solchi ai lati del centro della strada (a 3,6 m dal bordo)
		battuto *= 1.0 - 0.2 * riga(strada - 1.9, 0.45, 0.3 + pix) * smoothstep(0.3, 0.6, r1.a);
		col = mix(col, sab.rgb * vec3(0.66, 0.60, 0.50), polvere * 0.45);
		col = mix(col, battuto, w_strada);
		ruvido = mix(ruvido, 0.92, w_strada);
		rugoso *= 1.0 - 0.6 * w_strada;

		// ---- cemento: piazzale degli idrovolanti e scivolo ----
		vec2 uc;
		float cemento = rettangolo(p, piazzale, piazzale_misure, uc);
		vec2 ab = scivolo.zw - scivolo.xy;
		vec2 us;
		float rampa = rettangolo(p, vec4((scivolo.xy + scivolo.zw) * 0.5, normalize(ab)), vec2(length(ab) * 0.5, 15.0), us);
		float w_cem = bordo(max(cemento, rampa), pix * 0.6 + 0.1);
		if (w_cem > 0.001) {
			vec2 lastra = floor(uc / 7.0);
			float tono = fract(sin(dot(lastra, vec2(12.9898, 78.233))) * 43758.5);
			vec2 lastre = abs(fract(uc / 7.0) - 0.5) * 7.0;
			float giunto = (1.0 - smoothstep(0.03, 0.10 + pix, 3.5 - max(lastre.x, lastre.y))) * (1.0 - smoothstep(0.4, 1.5, pix));
			vec3 cls = vec3(0.30, 0.275, 0.225) * (0.78 + 0.3 * sab.a + 0.25 * r2.r) * (0.8 + 0.4 * r1.g);
			cls *= mix(0.72, 1.12, smoothstep(0.35, 0.65, r2.g * 0.6 + r1.b * 0.4));
			cls *= mix(1.0, 0.84 + 0.3 * tono, 1.0 - smoothstep(1.5, 4.0, pix));
			// macchie d'olio e strisce dove si trascinano gli idrovolanti fino allo scivolo
			cls = mix(cls, vec3(0.055, 0.045, 0.032), smoothstep(0.50, 0.70, r2.b * 0.55 + r1.a * 0.45) * 0.75);
			cls *= 1.0 - 0.3 * (1.0 - smoothstep(1.0, 4.0 + pix, cemento)) * step(0.0, cemento);
			cls *= 1.0 - 0.16 * riga(abs(uc.x - 14.0) - 4.0, 1.4, 1.0 + pix) - 0.12 * riga(abs(uc.x + 46.0) - 4.0, 1.4, 1.0 + pix);
			cls *= 1.0 - 0.45 * giunto;
			// la rampa è bagnata e scura dove entra in acqua
			cls *= mix(1.0, 0.45, (1.0 - smoothstep(0.05, 0.6, h)) * step(0.0, rampa));
			col = mix(col, cls, w_cem);
			ruvido = mix(ruvido, 0.85, w_cem);
			rugoso *= 1.0 - w_cem;
		}

		// ---- le piste d'asfalto di Eastern: grigio scuro consumato, banchine di corallo, gomma e solchi ----
		float s_pista = -1000.0;
		vec2 uv_pista = vec2(0.0);
		float mezza_l = 1.0;
		for (int i = 0; i < 3; i++) {
			vec2 u;
			float s = rettangolo(p, piste[i], piste_misure[i], u);
			if (s > s_pista) {
				s_pista = s;
				uv_pista = u;
				mezza_l = piste_misure[i].x;
			}
		}
		if (s_pista > -11.0) {
			float lungo = uv_pista.x;
			float largo = uv_pista.y;
			float banchina = bordo(s_pista + 8.0 + (r2.g - 0.5) * 4.0, 0.8 + pix);
			col = mix(col, sab.rgb * vec3(0.66, 0.60, 0.50) * (0.8 + 0.4 * r2.r), banchina * 0.85);
			float w_asf = bordo(s_pista + (r2.a - 0.5) * 1.2, pix * 0.6 + 0.12);
			// bitume con pietrisco di corallo: grana chiara che si vede da vicino
			float pietrisco = dot(det, vec3(0.3, 0.6, 0.1)) * 2.6;
			vec3 asfalto = vec3(0.100, 0.108, 0.114) * mix(0.7, 1.35, sab.a) * mix(1.0, pietrisco, 0.45) * (0.86 + 0.3 * r1.g);
			// riprese di catrame, chiazze scolorite e polvere di corallo portata dal vento
			asfalto = mix(asfalto, vec3(0.055, 0.058, 0.062), smoothstep(0.58, 0.66, r1.b) * 0.65);
			// rattoppi squadrati: qualcuno più scuro (bitume nuovo), qualcuno più chiaro
			vec2 toppa = floor(vec2(lungo / 17.0 + floor(largo / 9.0) * 0.37, largo / 9.0));
			float sorte = fract(sin(dot(toppa, vec2(12.9898, 78.233))) * 43758.5);
			asfalto *= 1.0 - 0.35 * step(0.90, sorte) + 0.3 * step(sorte, 0.06);
			asfalto = mix(asfalto, vec3(0.19, 0.19, 0.18), smoothstep(0.55, 0.85, r2.r * 0.6 + r1.a * 0.4) * 0.45);
			asfalto = mix(asfalto, vec3(0.30, 0.27, 0.21), (1.0 - smoothstep(0.5, 9.0, s_pista)) * (0.25 + 0.55 * r2.g));
			// solchi del carrello (diritti, due vicini al centro e due più tenui) e gomma dove si tocca terra
			float da_centro = abs(largo);
			float solchi = riga(da_centro - 1.9, 0.4, 0.2 + pix) + 0.5 * riga(da_centro - 6.4, 0.5, 0.3 + pix);
			float tocco = smoothstep(mezza_l - 420.0, mezza_l - 260.0, abs(lungo)) * (1.0 - smoothstep(mezza_l - 130.0, mezza_l - 60.0, abs(lungo)));
			float strisce = max(riga(da_centro - 2.6, 0.5, 0.25 + pix), 0.7 * riga(da_centro - 4.3, 0.3, 0.2 + pix))
					+ 0.35 * (1.0 - smoothstep(3.0, 9.0, da_centro));
			asfalto *= 1.0 - 0.3 * solchi * smoothstep(0.25, 0.6, r2.b + 0.15) - 0.55 * tocco * min(strisce, 1.0) * (0.5 + r2.a);
			// giunte di stesa, ogni sei metri di traverso
			asfalto *= 1.0 - 0.18 * riga(fract(largo / 6.1) - 0.5, 0.012 + pix * 0.1, 0.01 + pix * 0.1) * (1.0 - smoothstep(0.3, 1.2, pix));
			col = mix(col, asfalto, w_asf);
			ruvido = mix(ruvido, 0.82, w_asf);
			rugoso *= 1.0 - 0.8 * w_asf;
		}
	}

	// ---- rilievo: la normale della mappa, più la grana da vicino ----
	vec3 n = normalize(v_normale);
	if (rilievo_fine) {
		vec2 nf = texture(n_sabbia, p_sabbia).xy * 2.0 - 1.0;
		float quanto = rugoso * (1.0 - w_macchia) * (1.0 - smoothstep(60.0, 350.0, dist));
		n = normalize(n + vec3(nf.x, 0.0, nf.y) * quanto * 0.9);
	}
	// le chiome: chiare in cima e scure fra l'una e l'altra
	float ao = mix(1.0, 0.55 + 0.45 * mac.a, w_macchia * (1.0 - w_strada) * (1.0 - sotto));

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = col * ao;
	ROUGHNESS = ruvido;
	EMISSION = col * (v_cielo * 1.35 + sole_colore * 0.022) * ao;
	FOG = v_aria;
}

void light() {
	// sabbia e terra sono ruvide: col sole basso restano più chiare di una superficie liscia
	float nl = dot(NORMAL, LIGHT);
	float diffusa = clamp(nl * 0.85 + 0.17 * smoothstep(0.0, 0.25, nl), 0.0, 1.0);
	// sotto una nuvola arriva ancora un poco di luce diffusa: la terra non diventa grigio cupo
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(0.22, 1.0, ombra_nubi) : 1.0;
	DIFFUSE_LIGHT += diffusa * ATTENUATION * LIGHT_COLOR / PI * ombra;
	if (ROUGHNESS < 0.5) {
		float lucido = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 60.0);
		SPECULAR_LIGHT += lucido * (0.5 - ROUGHNESS) * ATTENUATION * LIGHT_COLOR / PI * ombra;
	}
}
