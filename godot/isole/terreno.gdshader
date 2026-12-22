// Il terreno di un atollo corallino: un solo shader per le isole (con le maschere cotte) e per la corona che affiora.
// La quota viene dalla mappa. Strati: sabbia asciutta e bagnata, terra di corallo, erba secca, macchia di scaevola,
// corallo battuto di strade e piazzole, cemento dell'idroscalo, asfalto delle piste con le tracce delle ruote.
// I bordi netti (riva, strade, piste) vengono da distanze con segno, non da maschere a quadretti.
// Letture di texture per pixel: 7 sul telefono, 8 col rilievo fine (più le ombre del motore).
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, ambient_light_disabled, fog_disabled;      // l'aria la mette light(): vedi luce_tutta in aria.gdshaderinc
#else
render_mode cull_disabled, ambient_light_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://isole/ombra.gdshaderinc"
#include "res://isole/centro.gdshaderinc"
#include "res://isole/quote.gdshaderinc"
#include "res://oceano/piega.gdshaderinc"

uniform sampler2D quote : repeat_disable, filter_linear;                 // quota (16 bit): si legge con quota_di()
uniform sampler2D maschere : repeat_disable, filter_linear_mipmap_anisotropic;       // R costa, G macchia, B strade, A erba/terra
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

#ifdef NEL_BROWSER
const float GRANA_FINO_A = 6.0;                                          // metri per pixel (le mattonelle sono di 5, 8 e 9 m)
// sabbia, detriti ed erba sono grana quasi uniforme: senza anisotropia a occhio non cambia e il terreno degli atolli
// costa circa il 10% in meno (misurato in Chromium, non su un iPhone). La macchia la tiene, come le maschere: senza,
// i bordi visti radenti si impastano
uniform sampler2D t_sabbia : source_color, filter_linear_mipmap;
uniform sampler2D t_detriti : source_color, filter_linear_mipmap;
uniform sampler2D t_erba : source_color, filter_linear_mipmap;
#else
uniform sampler2D t_sabbia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_detriti : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_erba : source_color, filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D n_sabbia : hint_normal, filter_linear_mipmap;
uniform sampler2D t_macchia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_rumore : filter_linear_mipmap;

// sugli atolli dove le piste sono di corallo (Roi, Wake) i rettangoli qui sotto sono corallo rullato, quasi bianco:
// dall'alto restano righe nette, il riferimento per riconoscere l'isola giusta
uniform bool piste_di_corallo = false;
uniform vec4 righe[3];                // come `piste` e `piste_misure`, per il corallo
uniform vec2 righe_misure[3];
uniform vec4 piste[3];              // centro x, z, direzione x, z
uniform vec2 piste_misure[3];       // mezza lunghezza, mezza larghezza
uniform vec4 piazzale;
uniform vec2 piazzale_misure;
uniform vec4 scivolo;               // da x, z a x, z

varying vec3 mondo;                 // nella scena
varying vec3 v_normale;
varying flat vec3 v_normale_ferma;
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

float leggi_quota(vec2 p) {
	return quota_di(quote, (p - area.xy) / area.zw) * scala_quote.y + scala_quote.x;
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
	v_cella = cella_di(w, h, length(MODEL_MATRIX[0].xyz) / gonna_celle, CAMERA_POSITION_WORLD);
	v_cielo = luce_cielo(v_normale);
	v_normale_ferma = v_normale;
	v_cielo_fermo = vec4(v_cielo, h);
	v_aria = aria_coperta(mondo, CAMERA_POSITION_WORLD, terra_coperta(mondo, CAMERA_POSITION_WORLD));
	ombra_nubi = sole_tra_nuvole(mondo);
	NORMAL = vec3(0.0, 1.0, 0.0);
	// da alta quota il mare lontano è alzato fino all'orizzonte vero: la terra lo segue, se no finisce sott'acqua
	VERTEX.y = terra_alzata(vec3(w.x, VERTEX.y, w.z), CAMERA_POSITION_WORLD);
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
	vec2 qui = punto_a_terra(mondo, CAMERA_POSITION_WORLD);
	vec2 p = qui + origine.xz;
	float h = qui == mondo.xz ? mondo.y : leggi_quota(p);
	if (corona && (dentro(p, taglio0) || dentro(p, taglio1) || dentro(p, taglio2) || h < -0.75)) {
		discard;
	}
	float dist = length(vec3(qui.x, h, qui.y) - CAMERA_POSITION_WORLD);
	float pix = max(length(fwidth(p)), 0.05);
	// lontano la terra sott'acqua non si disegna: la copre il mare (e con la profondità a 24 bit, che il mare tiene un
	// poco indietro, si vedrebbe attraverso)
	// (un triangolo che parte da terra resta: il taglio netto lungo la riva lo fa il mare, che l'antialias vede)
	float sommersa = mix(-4.0, -0.05, smoothstep(150.0, 600.0, dist));
	bool lontano = da_lontano(CAMERA_POSITION_WORLD);
	if (h < sommersa && !(lontano && v_cielo_fermo.w > sommersa)) {
		discard;
	}

	vec4 m = vec4(1.0, 0.0, 0.0, 0.0);
	if (!corona) {
		m = texture(maschere, (p - area.xy) / area.zw);
	}
	vec4 r1 = texture(t_rumore, p / 233.0);
	vec4 r2 = texture(t_rumore, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 29.0);
	vec2 p_sabbia = p / 5.3;
#ifdef NEL_BROWSER
	// quando un pixel copre una mattonella intera la grana è una tinta sola: tre letture e tre conversioni in meno (la media delle foto)
	vec4 sab = vec4(0.6853, 0.5804, 0.3964, 0.3756);
	vec3 det = vec3(0.3483, 0.2734, 0.1694);
	vec3 erb = vec3(0.3108, 0.2384, 0.1070);
	if (pix < GRANA_FINO_A) {
#else
	vec4 sab;
	vec3 det;
	vec3 erb;
	{
#endif
		sab = texture(t_sabbia, p_sabbia);
		sab.rgb = da_foto(sab.rgb);
		det = da_foto(texture(t_detriti, mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p / 7.7).rgb);
		erb = da_foto(texture(t_erba, p / 9.3 + (r2.ba - 0.5) * 0.12).rgb);
	}
	vec4 mac = texture(t_macchia, mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p / 21.0 + (r2.rg - 0.5) * 0.1);
	mac.rgb = da_foto(mac.rgb);

	float costa = (m.r - 0.5) * 128.0;        // metri dalla riva, positivi a terra
	float strada = (m.b - 0.5) * 8.0;         // metri dentro strade e spiazzi (fra -4 e 4)
	float chiazza = r1.g;                     // variazione a decine di metri
	float erba_secca = max(m.a * 2.0 - 1.0, 0.0);
	float usata = corona ? 0.0 : max(1.0 - m.a * 2.0, 0.0);
	float grana = dot(det, vec3(0.3, 0.6, 0.1));

	// ---- entroterra: terra di corallo, detriti, erba secca che sfuma nella sabbia ----
	// il corallo rotto è chiaro e quasi grigio, non terra bruna
	vec3 corallo_rotto = mix(det, vec3(grana), 0.30) * vec3(0.93, 0.95, 0.94);
	vec3 col = mix(sab.rgb * vec3(0.79, 0.77, 0.70), corallo_rotto, smoothstep(0.30, 0.70, chiazza + (r2.r - 0.5) * 0.5));
	col *= (0.82 + 0.26 * r1.r) * mix(0.90, 1.10, smoothstep(0.3, 0.7, r2.a));
	float w_erba = smoothstep(0.0, 0.85, erba_secca + (r2.g - 0.5) * 0.7 + (erb.g - 0.22) * 0.8);
	vec3 secca = mix(erb, vec3(dot(erb, vec3(0.3, 0.6, 0.1))), 0.15) * mix(vec3(0.74, 0.80, 0.66), vec3(1.08, 0.98, 0.80), smoothstep(0.32, 0.68, r1.a));
	col = mix(col, secca, w_erba * 0.95) * 0.97;
	col *= mix(vec3(1.0), vec3(0.74, 0.77, 0.60), w_erba * smoothstep(0.52, 0.70, r2.b * 0.5 + r1.g * 0.5));
	// terra consumata dal campo: corallo pestato, a tratti, con macchie d'unto
	vec3 pestata = mix(sab.rgb * vec3(0.93, 0.86, 0.73), det * 1.05, 0.35) * (0.86 + 0.28 * r2.r);
	pestata = mix(pestata, pestata * vec3(0.55, 0.50, 0.45), smoothstep(0.62, 0.78, r2.b * 0.6 + r1.b * 0.4));
	float w_usata = smoothstep(0.08, 0.80, usata + (r2.a - 0.5) * 0.6 + (r1.b - 0.5) * 0.4) * 0.78;
	col = mix(col, pestata, w_usata * (1.0 - 0.45 * smoothstep(0.46, 0.66, r2.g * 0.6 + r1.a * 0.4)));

	// ---- macchia di scaevola: la copertura è quella cotta (cespugli veri compresi), qui si sfrangia il bordo ----
	float fitto = m.g + (mac.a - 0.62) * 0.55 + (r2.b - 0.5) * 0.35;
	// da lontano un bordo sfrangiato diventa un velo: la transizione si allarga col pixel
	float largo_bordo = 0.10 + 0.20 * smoothstep(0.5, 4.0, pix);
	float w_macchia = smoothstep(0.42 - largo_bordo, 0.42 + largo_bordo, mix(fitto, m.g * 0.95, smoothstep(1.0, 6.0, pix)));
	// tre verdi: oliva (#3C4A24), verde argento della scaevola, paglia secca; il folto è più scuro del rado
	vec3 foglie = mix(vec3(0.040, 0.058, 0.016), vec3(0.095, 0.125, 0.062), smoothstep(0.42, 0.70, r1.b + (r2.g - 0.5) * 0.35));
	foglie = mix(foglie, vec3(0.130, 0.105, 0.032), smoothstep(0.62, 0.78, r1.a * 0.7 + r2.a * 0.3) * 0.85);
	foglie *= mix(1.45, 0.85, smoothstep(0.70, 0.98, m.g));
	// la foto dà le foglie e le ombre fra un cespuglio e l'altro (media circa 0,08): lontano resta il colore
	float tessuto = clamp(dot(mac.rgb, vec3(0.3, 0.6, 0.1)) * 11.0, 0.35, 1.9);
	foglie *= mix(tessuto, 1.0, smoothstep(250.0, 1400.0, dist));
	// da vicino ci sono i cespugli veri: sotto resta terra scura con foglie secche, non un tappeto di chiome
	float sotto = 1.0 - smoothstep(chiome_da * 0.45, chiome_da, dist);
	foglie = mix(foglie, det * vec3(0.22, 0.22, 0.13) + mac.rgb * 0.2, sotto * 0.75);
	// dall'alto l'aria e la sabbia fra i rami abbassano il contrasto fra macchia e terra
	float alta = smoothstep(700.0, 2600.0, dist);
	foglie = mix(foglie, vec3(0.038, 0.074, 0.030), alta * 0.60);
	// l'erba fitta e l'ombra al piede delle macchie
	col *= 1.0 - 0.22 * smoothstep(0.12, 0.45, fitto) * (1.0 - w_macchia);
	col = mix(col, foglie, w_macchia * 0.97);
	// da lontano l'erba secca e la terra prendono un verde spento: l'isola non deve sembrare bruciata
	col = mix(col, col * vec3(0.86, 0.98, 0.90), alta * (1.0 - w_macchia));

	// ---- spiaggia: sabbia pulita, linee dei detriti, sabbia umida e battigia ----
	float riva = costa + (r2.r - 0.5) * 5.0 + (r1.r - 0.5) * 7.0;
	float w_spiaggia = 1.0 - smoothstep(12.0, 24.0, riva + (sab.a - 0.5) * 5.0);
	vec3 chiara = sab.rgb * (0.84 + 0.14 * chiazza) * mix(0.93, 1.06, sab.a);
	// due linee di detriti (alta marea e ultima mareggiata): spezzate, di pezzetti scuri, non un filo continuo
	float pezzi = smoothstep(0.02, 0.12, 0.30 - grana);
	float alghe = riga(riva - 8.0 - (r2.a - 0.5) * 3.0, 1.3, 1.0 + pix) * smoothstep(0.34, 0.56, r2.g)
			+ 0.65 * riga(riva - 13.5, 2.0, 1.6 + pix) * smoothstep(0.40, 0.62, r1.b);
	chiara = mix(chiara, vec3(0.085, 0.064, 0.036), clamp(alghe * (0.55 + 0.45 * max(pezzi, smoothstep(0.5, 2.0, pix))), 0.0, 1.0) * 0.88);
	col = mix(col, chiara, w_spiaggia);
	float onda = 2.2 + 1.1 * sin(tempo_mondo * 0.8 + r1.a * 17.0) + (r2.g - 0.5) * 1.8;
	// umida per qualche metro (sfumata), bagnata e lucida dove arriva l'onda
	float umida = 1.0 - smoothstep(onda + 1.5, onda + 7.0, costa + (sab.a - 0.5) * 2.0 + (r2.b - 0.5) * 2.5);
	col *= mix(vec3(1.0), vec3(0.66, 0.63, 0.55), umida);
	float bagnata = max(1.0 - smoothstep(onda - 0.6, onda + 1.4, costa), 1.0 - smoothstep(0.05, 0.35, h));
	col *= mix(vec3(1.0), vec3(0.72, 0.68, 0.60), bagnata);
	float ruvido = mix(0.95, 0.30, bagnata * step(-0.2, h));
	// sotto il filo dell'acqua vira piano verso il colore del bassofondo
	col = mix(col, vec3(0.16, 0.36, 0.30), smoothstep(0.0, 1.3, -h) * 0.8);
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

	// ---- corallo battuto: strade, spiazzi, piazzole, tracce di ruote, sentieri ----
	float w_strada = bordo(strada + (r2.g - 0.5) * 1.6 + (sab.a - 0.5) * 0.8, min(pix * 0.5, 1.0) + 0.25);
	// da lontano vale la copertura media, che le mipmap conservano
	w_strada = mix(w_strada, clamp(m.b * 1.25, 0.0, 1.0), smoothstep(1.0, 3.0, pix));
	// le tracce strette (sentieri, ruote) si leggono meno di strade e piazzole
	float largo_battuto = smoothstep(1.3, 2.8, strada + (r2.b - 0.5) * 0.8);
	float polvere = smoothstep(-4.0, 0.0, strada) * (1.0 - w_strada) * (0.3 + 0.7 * largo_battuto);
	w_strada *= mix(0.62, 1.0, largo_battuto);
	if (!corona) {
		vec3 battuto = mix(sab.rgb * vec3(1.08, 1.02, 0.90), det * 1.25, 0.25) * (0.86 + 0.28 * r2.r);
		battuto = mix(battuto, vec3(0.16, 0.12, 0.075), smoothstep(0.55, 0.75, r2.b) * 0.35);
		// olio e gasolio dove stanno fermi gli aerei
		battuto = mix(battuto, vec3(0.035, 0.028, 0.02), smoothstep(0.62, 0.76, r2.a * 0.5 + r1.b * 0.5) * (0.25 + 0.6 * usata));
		// due solchi ai lati del centro della strada (a 3,6 m dal bordo)
		battuto *= 1.0 - 0.22 * riga(strada - 1.9, 0.45, 0.3 + pix) * smoothstep(0.3, 0.6, r1.a);
		col = mix(col, sab.rgb * vec3(0.66, 0.60, 0.50), polvere * 0.40);
		// dall'alto il corallo delle strade si confonde con la sabbia: niente ragnatela bianca
		col = mix(col, battuto, w_strada * (0.94 - 0.32 * alta));
		ruvido = mix(ruvido, 0.92, w_strada);
		rugoso *= 1.0 - 0.6 * w_strada;

		// ---- lavori di terra (terrapieni, trincee, sacchi): dove il suolo è ripido è terra smossa ----
		float scavo = smoothstep(0.010, 0.050, 1.0 - normalize(v_normale).y) * smoothstep(16.0, 24.0, costa);
		col = mix(col, mix(sab.rgb * vec3(1.12, 1.04, 0.86), det * 1.3, 0.3) * (0.80 + 0.4 * r2.r), scavo * 0.80);
		rugoso = mix(rugoso, 1.0, scavo);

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

		// ---- le piste d'asfalto di Eastern: grigio medio stinto dal sole, giunti, rattoppi, gomma, olio, sabbia ----
		float s_pista = -1000.0;
		vec2 uv_pista = vec2(0.0);
		float mezza_l = 1.0;
		float mezza_w = 1.0;
		for (int i = 0; i < 3; i++) {
			vec2 u;
			vec4 quale = piste_di_corallo ? righe[i] : piste[i];
			vec2 misura = piste_di_corallo ? righe_misure[i] : piste_misure[i];
			float s = rettangolo(p, quale, misura, u);
			if (s > s_pista) {
				s_pista = s;
				uv_pista = u;
				mezza_l = misura.x;
				mezza_w = misura.y;
			}
		}
		if (piste_di_corallo) {
			// bordo un poco sgretolato; da vicino restano i solchi e le macchie dipinti nella maschera
			float w_pista = bordo(s_pista + (r2.r - 0.5) * 3.0, pix * 0.6 + 0.3);
			vec3 rullato = vec3(0.70, 0.66, 0.55) * (0.88 + 0.24 * r2.a) * (0.94 + 0.12 * sab.a);
			col = mix(col, rullato, w_pista * mix(0.22, 0.94, alta));
		} else if (s_pista > -14.0) {
			float lungo = uv_pista.x;
			float largo = uv_pista.y;
			// il bordo non è tirato col righello: ondeggia e si sgretola
			float storto = (r2.r - 0.5) * 3.2 + (r1.a - 0.5) * 2.4 + (sab.a - 0.5) * 0.8;
			// striscia di corallo battuto chiaro ai due lati
			float banchina = bordo(s_pista + 9.0 + (r2.g - 0.5) * 6.0, 1.2 + pix);
			vec3 corallo = mix(sab.rgb * vec3(1.08, 1.03, 0.90), det * 1.25, 0.25) * (0.86 + 0.28 * r2.a);
			col = mix(col, corallo, banchina * 0.9);
			float w_asf = bordo(s_pista + storto, pix * 0.6 + 0.12);
			// pietrisco di corallo nel bitume: grana chiara che si vede da vicino
			float pietrisco = clamp(grana * 2.6, 0.5, 1.6);
			vec3 asfalto = vec3(0.290, 0.278, 0.240) * mix(0.86, 1.16, sab.a) * mix(1.0, pietrisco, 0.35) * (0.90 + 0.2 * r1.g);
			// le strisce di stesa, una diversa dall'altra, e le chiazze stinte
			float striscia = fract(sin(floor(largo / 6.1 + 40.0) * 91.7) * 43758.5);
			asfalto *= 0.93 + 0.14 * striscia;
			asfalto = mix(asfalto, vec3(0.385, 0.360, 0.290), smoothstep(0.50, 0.82, r2.r * 0.55 + r1.a * 0.45) * 0.7);
			asfalto = mix(asfalto, vec3(0.160, 0.156, 0.140), smoothstep(0.60, 0.72, r1.b) * 0.40);
			// rattoppi squadrati: di corallo chiaro (buche riempite) o di bitume nuovo
			vec2 cella = vec2((lungo + (r2.a - 0.5) * 9.0) / 19.0 + floor(largo / 9.0) * 0.37, (largo + (r2.g - 0.5) * 5.0) / 9.0);
			vec2 toppa = floor(cella);
			float sorte = fract(sin(dot(toppa, vec2(12.9898, 78.233))) * 43758.5);
			vec2 nella = abs(fract(cella) - 0.5);
			// forme diverse da toppa a toppa, col bordo mangiato
			float taglia = 0.14 + 0.24 * fract(sorte * 17.0);
			float dentro_toppa = (1.0 - smoothstep(taglia, taglia + 0.05 + pix * 0.1, nella.x + (sab.a - 0.5) * 0.18))
					* (1.0 - smoothstep(taglia + 0.06, taglia + 0.11 + pix * 0.14, nella.y + (grana - 0.2) * 0.3));
			asfalto = mix(asfalto, vec3(0.38, 0.34, 0.26) * mix(0.8, 1.15, grana * 2.5), dentro_toppa * step(0.97, sorte) * 0.65);
			asfalto *= 1.0 - 0.26 * dentro_toppa * step(sorte, 0.045);
			// solchi del carrello e gomma dove si tocca terra
			float da_centro = abs(largo);
			float solchi = riga(da_centro - 1.9, 0.4, 0.2 + pix) + 0.5 * riga(da_centro - 6.4, 0.5, 0.3 + pix);
			float tocco = smoothstep(mezza_l - 430.0, mezza_l - 260.0, abs(lungo)) * (1.0 - smoothstep(mezza_l - 130.0, mezza_l - 55.0, abs(lungo)));
			float onde = sin(lungo * 0.035 + floor(largo / 4.0) * 2.4) * 1.3;
			float strisce = max(riga(da_centro - 2.6 - onde, 0.45, 0.3 + pix), 0.7 * riga(da_centro - 5.2 + onde, 0.3, 0.3 + pix))
					+ 0.45 * (1.0 - smoothstep(4.0, 14.0, da_centro));
			asfalto *= 1.0 - 0.22 * solchi * smoothstep(0.25, 0.6, r2.b + 0.15) - 0.50 * tocco * min(strisce, 1.0) * (0.4 + r2.a);
			// macchie d'olio alle testate, dove si scaldano i motori, e sparse
			float testata = smoothstep(mezza_l - 90.0, mezza_l - 20.0, abs(lungo));
			asfalto = mix(asfalto, vec3(0.040, 0.036, 0.030), smoothstep(0.68, 0.80, r2.b * 0.6 + r2.g * 0.4) * (0.22 + 0.60 * testata));
			// giunti di stesa ogni sei metri di traverso e uno di ripresa ogni trentacinque per il lungo
			float giunti = riga(fract(largo / 6.1) - 0.5, 0.010 + pix * 0.08, 0.008 + pix * 0.08)
					+ riga(fract(lungo / 35.0 + striscia) - 0.5, 0.002 + pix * 0.014, 0.001 + pix * 0.014);
			asfalto *= 1.0 - 0.26 * min(giunti, 1.0) * (1.0 - smoothstep(0.3, 1.3, pix));
			// sabbia portata dal vento: lingue dai bordi verso il centro
			float lingue = smoothstep(0.42, 0.78, r2.g * 0.55 + r1.a * 0.45);
			float vento_sabbia = 1.0 - smoothstep(0.5, 4.0 + 20.0 * lingue, mezza_w - da_centro + storto);
			asfalto = mix(asfalto, vec3(0.43, 0.37, 0.26), vento_sabbia * (0.20 + 0.65 * lingue));
			col = mix(col, asfalto, w_asf);
			ruvido = mix(ruvido, 0.85, w_asf);
			rugoso *= 1.0 - 0.8 * w_asf;
		}
	}

	// ---- rilievo: la normale della mappa, più la grana da vicino ----
	// lontano in un punto stanno decine di dune: la loro normale media guarda in su
	vec3 n = lontano ? normalize(mix(v_normale_ferma, vec3(0.0, 1.0, 0.0), smoothstep(PIANO_DA, 4000.0, dist))) : normalize(v_normale);
	// sui lavori di terra le facce ripide si addolciscono: col sole basso quella in ombra non deve diventare un tratto nero
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.5 * smoothstep(0.010, 0.050, 1.0 - n.y)));
	if (rilievo_fine) {
		vec2 nf = texture(n_sabbia, p_sabbia).xy * 2.0 - 1.0;
		float quanto = rugoso * (1.0 - w_macchia) * (1.0 - smoothstep(60.0, 350.0, dist));
		n = normalize(n + vec3(nf.x, 0.0, nf.y) * quanto * 0.9);
	}
	// le chiome: chiare in cima e scure fra l'una e l'altra
	float ao = mix(1.0, 0.60 + 0.40 * mac.a, w_macchia * (1.0 - w_strada) * (1.0 - sotto) * (1.0 - alta));

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = al_motore(col * ao);
	ROUGHNESS = ruvido;
	// la macchia con il sole basso si schiarisce alla luce del cielo (dall'alto no: ci pensa già la foschia)
	float schiarita = mix(1.0, schiarita_fogliame(aria_sole_vero().y, 3.2), w_macchia * (1.0 - w_spiaggia) * (1.0 - w_strada)
			* (1.0 - smoothstep(1500.0, 4500.0, dist)));
	vec3 riempie = col * ((lontano ? v_cielo_fermo.rgb : v_cielo) * 1.35 * schiarita + sole_colore * 0.022 + ombra_chiara(ombra_nubi, sole_colore, sole_dir.y)) * ao;
#ifdef NEL_BROWSER
	v_riempie = riempie;
#else
	EMISSION = riempie;
	FOG = v_aria;
#endif
}

void light() {
	// sabbia e terra sono ruvide: col sole basso restano più chiare di una superficie liscia
	float nl = dot(NORMAL, LIGHT);
	float diffusa = clamp(nl * 0.85 + 0.17 * smoothstep(0.0, 0.25, nl), 0.0, 1.0);
	// sotto una nuvola passa una parte del sole (il riempimento azzurro sta nell'emissione)
	float ombra = LIGHT_IS_DIRECTIONAL ? mix(OMBRA_SOLE_MINIMO, 1.0, clamp(ombra_nubi, 0.0, 1.0)) : 1.0;
	vec3 arriva = ATTENUATION * LIGHT_COLOR / PI * ombra;
	float lucido = 0.0;
	if (ROUGHNESS < 0.5) {
		lucido = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 60.0) * (0.5 - ROUGHNESS);
	}
#ifdef NEL_BROWSER
	SPECULAR_LIGHT += luce_tutta(arriva * (ALBEDO * diffusa + lucido), LIGHT, VIEW_MATRIX, v_riempie, v_aria);
#else
	DIFFUSE_LIGHT += arriva * diffusa;
	SPECULAR_LIGHT += arriva * lucido;
#endif
}
