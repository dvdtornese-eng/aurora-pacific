// Il terreno di un'isola alta (Oahu): quote e normali dalla mappa larga, colore e maschere dalla mappa larga o da quella
// fitta dell'area. Foresta a chiome e pareti a pieghe verticali in montagna, campi a file, strade di terra rossa, piste.
// Ombre delle creste dal «profilo dell'orizzonte» cotto verso il sole del mattino. Letture di texture per pixel: 5
// lontano, 7 sotto i 1.500 m circa, 8 a terra; 2 in più sulle pareti (più le ombre del motore e l'aria).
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

#define PISTE 10
const float ERBA = 0.0;
const float CEMENTO = 1.0;
const float ASFALTO = 2.0;
// le isole inventate della Battaglia aperta si riconoscono dal riquadro della loro mappa: solo lì ombre riempite,
// dettaglio di spiaggia e prato a pochi metri e battigia viva (le altre mappe restano come sono)
const vec4 BATTAGLIA = vec4(-20480.0, -24576.0, 40960.0, 40960.0);

uniform sampler2D quote : repeat_disable, filter_linear;                 // quota (16 bit): si legge con quota_di()
uniform sampler2D normali : repeat_disable, filter_linear_mipmap;        // R, G normale x e z; B orizzonte del mattino
uniform sampler2D albedo : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D maschere : repeat_disable, filter_linear_mipmap;       // R strade, G chiome, B coltura, A verso delle file
uniform sampler2D dettagli : repeat_enable, filter_linear_mipmap_anisotropic;   // R chiome, G grana, B pareti
uniform sampler2D t_rumore : filter_linear_mipmap;
uniform vec4 area_quote;            // x0, z0, largo, lungo della mappa larga
uniform sampler2D quote_fine : repeat_disable, filter_linear;           // le stesse quote a pochi metri, con la riva vera
uniform vec4 area_fine = vec4(0.0);  // il loro riquadro; spento = largo zero
uniform vec4 area;                  // lo stesso per albedo e maschere (mappa larga o area fitta)
uniform vec2 scala_quote;           // quota di R = 0, escursione
uniform float celle = 16.0;
uniform vec3 orizzonte;             // verso il sole per cui è cotto (x, z) e angolo di B = 1 (radianti)
uniform vec3 terra_strade = vec3(0.285, 0.112, 0.052);   // strade e terra smossa: rossa a Oahu, bruna o grigia altrove
uniform vec3 tinta_monti = vec3(0.74, 0.86, 0.66);      // quanto si scurisce la foresta sopra i 320-650 m
uniform vec4 piste[PISTE];          // centro x, z, direzione x, z
uniform vec3 piste_misure[PISTE];   // mezza lunghezza, mezza larghezza, tipo (la parte decimale è l'usura dell'erba)
uniform vec4 attorno_piste;         // il rettangolo (x0, z0, x1, z1) che le contiene quasi tutte, per saltare i conti
uniform int piste_da = 0;           // nell'area di questo materiale cadono solo le piste da piste_da a piste_a (esclusa):
uniform int piste_a = PISTE;        // le altre non si contano

varying vec3 mondo;                 // nella scena
varying vec3 v_cielo;
varying vec4 v_aria;
varying float ombra_nubi;
varying float ombra_monti;
#ifdef NEL_BROWSER
varying vec3 v_riempie;             // da fragment() a light(): la luce del cielo
#endif

vec2 uv_quote(vec2 p) {
	return (p - area_quote.xy) / area_quote.zw;
}

float leggi_quota(vec2 p) {
	if (area_fine.z > 0.0) {
		vec2 u = (p - area_fine.xy) / area_fine.zw;
		if (u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) {
			return quota_di(quote_fine, u) * scala_quote.y + scala_quote.x;
		}
	}
	return quota_di(quote, uv_quote(p)) * scala_quote.y + scala_quote.x;
}

vec3 leggi_normale(vec2 nn) {
	vec2 n = nn * 2.0 - 1.0;
	return vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.04)), n.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = w.xz + origine.xz;
	float h = leggi_quota(p);
	// la «gonna» chiude le fessure fra riquadri di misura diversa
	VERTEX.y = h + min(VERTEX.y, 0.0) * (length(MODEL_MATRIX[0].xyz) / celle * 0.5 + 3.0);
	mondo = vec3(w.x, h, w.z);
	vec3 n = leggi_normale(textureLod(normali, uv_quote(p), 1.0).rg);
	v_cella = cella_di(w, h, length(MODEL_MATRIX[0].xyz) / celle * (n.y > 0.995 ? 1.0 : -1.0), CAMERA_POSITION_WORLD);
	v_cielo = luce_cielo(n);
	v_cielo_fermo = vec4(v_cielo, h);
	v_aria = aria_coperta(mondo, CAMERA_POSITION_WORLD, terra_coperta(mondo, CAMERA_POSITION_WORLD));
	ombra_nubi = sole_tra_nuvole(mondo);
	NORMAL = vec3(0.0, 1.0, 0.0);
	// da alta quota il mare lontano è alzato fino all'orizzonte vero: la terra lo segue, se no finisce sott'acqua
	VERTEX.y = terra_alzata(vec3(w.x, VERTEX.y, w.z), CAMERA_POSITION_WORLD);
}

float riga(float x, float mezza, float morbido) {
	return 1.0 - smoothstep(mezza - morbido, mezza + morbido, abs(x));
}

float caso(vec2 v) {
	return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453);
}

// rumore calcolato a tre dimensioni (nessuna lettura di foto): sui fianchi ripidi non si stira come le trame viste dall'alto
float rumore3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = x - i;
	f = f * f * (3.0 - 2.0 * f);
	uvec3 c = uvec3(ivec3(i));
	uint k = c.x * 1597u + c.y * 51749u + c.z * 1299709u;
	vec4 sotto = vec4(float(aria_hash(k) >> 8u), float(aria_hash(k + 1597u) >> 8u), float(aria_hash(k + 51749u) >> 8u),
			float(aria_hash(k + 53346u) >> 8u));
	vec4 sopra = vec4(float(aria_hash(k + 1299709u) >> 8u), float(aria_hash(k + 1301306u) >> 8u), float(aria_hash(k + 1351458u) >> 8u),
			float(aria_hash(k + 1353055u) >> 8u));
	vec4 v = mix(sotto, sopra, f.z);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y) / 16777216.0;
}

void fragment() {
	vec2 qui = punto_a_terra(mondo, CAMERA_POSITION_WORLD);
	vec2 p = qui + origine.xz;
	float h = qui == mondo.xz ? mondo.y : leggi_quota(p);
	bool battaglia = area_quote == BATTAGLIA;
	float largo_h = fwidth(h);                  // di quanto cambia la quota dentro un pixel: serve al filo dell'acqua
	float dist = length(vec3(qui.x, h, qui.y) - CAMERA_POSITION_WORLD);
	// sott'acqua non si disegna; lontano nemmeno l'ultimo palmo (vedi terreno.gdshader)
	float sommersa = mix(-0.75, -0.05, smoothstep(150.0, 600.0, dist));
	bool lontano = da_lontano(CAMERA_POSITION_WORLD);
#ifdef ASCIUTTO
	// piastrelle tutte sopra 1 m (TerrenoAlto): niente scarto, così il telefono può saltare i pixel coperti, mare sotto
	// compreso. Il limite cambia solo le quote sbagliate lette fuori dal triangolo
	h = max(h, 1.0);
#else
	if (h < sommersa && !(lontano && v_cielo_fermo.w > sommersa)) {
		discard;
	}
#endif
	float pix = max(length(fwidth(p)), 0.05);

	vec2 uv = (p - area.xy) / area.zw;
	vec3 col = da_foto(texture(albedo, uv).rgb);
	// erba alta e prati chiari (verde giallastro, poco blu): si riconoscono dalla tinta della mappa, prima di toccarla
	float paglia = smoothstep(0.14, 0.23, col.g) * smoothstep(0.76, 0.94, col.g / max(col.r, 0.001))
			* smoothstep(1.9, 2.8, col.g / max(col.b, 0.001));
	vec4 m = texture(maschere, uv);
	vec3 nb = texture(normali, uv_quote(p)).rgb;
	vec3 n = leggi_normale(nb.rg);
	// il rilievo si accentua un poco: da lontano, sotto la foschia, le pieghe si perderebbero
	n = normalize(n * vec3(1.45, 1.0, 1.45));
	vec4 r = texture(t_rumore, p / 233.0);
	// la stessa lettura dà chiome (ripetute ogni 110 m) e grana del terreno
	vec2 uv_det = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 110.0 + (r.ba - 0.5) * 0.016;
	vec3 det = texture(dettagli, uv_det).rgb;
	// chiazze di qualche decina di metri: senza, dai 50 ai 500 m di quota prati e savana sono una tinta sola
	vec4 r2 = vec4(0.5);
	if (pix < 14.0) {
		r2 = mix(texture(t_rumore, mat2(vec2(0.96, -0.28), vec2(0.28, 0.96)) * p / 47.0), r2, smoothstep(8.0, 14.0, pix));
	}
	// quanto il punto guarda il sole: la stessa trama letta un passo più in là, verso il sole. Dà corpo a chiome, zolle ed erba
	vec2 verso_sole = vec2(0.0);
	float da_vicino = 1.0 - smoothstep(2.5, 7.0, pix);
	if (da_vicino > 0.0) {
		vec2 passo_sole = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * sole_verso * max(1.6, pix * 1.2) / 110.0;
		verso_sole = (det.rg - texture(dettagli, uv_det + passo_sole).rg) * da_vicino * min(length(sole_dir.xz) * 1.2, 1.0) * (1.0 - buio);
	}

	float chiome = m.g;
	float coltura = m.b;
	float strada = (m.r - 0.5) * 32.0;                       // metri dentro la strada
	float pendenza = length(n.xz) / max(n.y, 0.2);

	// ---- variazione di tono su più scale: niente tinte piatte ----
	col *= mix(0.86, 1.16, r.g) * mix(1.0, 0.88 + 0.24 * r.a, smoothstep(30.0, 400.0, dist));
	// i verdi pieni della mappa sembrano plastica: l'erba e la canna vere sono più spente e più calde
	float acido = max(col.g - max(col.r, col.b), 0.0);
	col += vec3(0.10, -0.30, 0.06) * acido;

	// ---- chiome: cime chiare e buchi scuri; lontano la media resta il colore della mappa ----
	// la maschera ha un punto ogni 8-30 m: da sola dà un bordo sfocato. Il bordo lo fanno le chiome: dove il bosco è rado resta qualche
	// chioma isolata, dove è fitto qualche radura; lontano, dove le chiome non si distinguono, vale la media
	float rado = chiome + (r.r - 0.5) * 0.35 + (r2.g - 0.5) * 0.35;
	float bosco = mix(smoothstep(0.15, 0.85, chiome + (r.r - 0.5) * 0.5), smoothstep(-0.10, 0.10, rado - 0.5 + (det.r - 0.70) * 0.9), 1.0 - smoothstep(4.0, 12.0, pix));
	float cima = det.r - 0.36;
	col *= 1.0 + cima * 1.55 * bosco * (1.0 - smoothstep(2500.0, 9000.0, dist) * 0.55);
	col *= 1.0 + clamp(verso_sole.x * 1.6, -0.55, 0.75) * bosco;
	col = mix(col, col * vec3(1.12, 1.10, 0.80), bosco * smoothstep(0.55, 0.85, det.r) * smoothstep(0.45, 0.7, r.b));

	// ---- grana della terra e dell'erba ----
	float grana = det.g - 0.5;
	// sulle isole della Battaglia la stessa lettura vale più in là (si va a distanza, non a impronta: radente l'impronta è lunga
	// ma di traverso i ciuffi si vedono ancora, e la trama è filtrata in quel verso)
	float presso = battaglia ? 1.0 - smoothstep(90.0, 380.0, dist) : 0.0;
	vec3 fitto = vec3(0.72, 0.5, 0.5);
	if (pix < 0.7 || presso > 0.0) {                         // in pista e in atterraggio: i ciuffi d'erba, che a 110 m di trama non ci stanno
		fitto = texture(dettagli, p / 11.0).rgb;
		grana += (fitto.g - 0.5) * 0.9 * (1.0 - smoothstep(0.25, 0.7, pix));
	}
	float aperto = 1.0 - bosco;
	col *= 1.0 + (grana * 0.60 + clamp(verso_sole.y * 1.5, -0.4, 0.4)) * aperto * (1.0 - smoothstep(400.0, 3000.0, dist));
	// erba secca, ciuffi più scuri e, qua e là, la terra che affiora
	float secco = smoothstep(0.50, 0.72, r2.r * 0.6 + r.b * 0.4);
	float folto = smoothstep(0.52, 0.70, r2.b * 0.65 + det.g * 0.35);
	// (sul selciato grigio di città e piazzali non cresce niente: lì il colore della mappa è quasi senza tinta)
	float tinta = 1.0 - min(col.r, min(col.g, col.b)) / max(max(col.r, max(col.g, col.b)), 0.001);
	float incolto = aperto * (1.0 - smoothstep(0.15, 0.4, coltura)) * (1.0 - smoothstep(2500.0, 7000.0, dist) * 0.6) * smoothstep(0.22, 0.42, tinta);
	// da vicino i tetti dipinti lasciano il posto alle case vere (case_alte.gd): quello che resta in mezzo è terra battuta e selciato in ombra
	col *= mix(vec3(0.66, 0.61, 0.53), vec3(1.0), max(smoothstep(0.20, 0.36, tinta), smoothstep(500.0, 1300.0, dist)));
	col = mix(col, col * vec3(1.30, 1.10, 0.92), secco * incolto * 0.8);
	col *= 1.0 - 0.34 * folto * incolto;
	col = mix(col, mix(terra_strade, col, 0.35) * (0.75 + 0.5 * det.g), smoothstep(0.62, 0.86, r2.a * 0.8 + det.g * 0.2) * incolto * 0.45);
	// macchie di cespugli a gruppi, col bordo netto delle chiome: continuano dove gli alberi veri finiscono
	float macchia = smoothstep(-0.04, 0.05, r.b * 0.55 + r2.g * 0.50 + det.r * 0.22 - 0.86) * incolto;
	vec3 cespugli = vec3(0.052, 0.066, 0.022) * (0.55 + 1.0 * det.r) * (1.0 + clamp(verso_sole.x * 1.6, -0.5, 0.7));
	col = mix(col, cespugli, macchia * 0.82);
	// quei prati dall'alto erano una vernice sola: verde più spento a chiazze grandi, zolle e gruppi di cespugli
	float savana = paglia * aperto * (1.0 - smoothstep(0.15, 0.4, coltura));
	if (savana > 0.01) {
		float zona = smoothstep(0.38, 0.66, r.g * 0.55 + r.a * 0.45);      // letture già fatte: nessuna foto in più
		col *= mix(vec3(1.0), mix(vec3(0.52, 0.62, 0.50), vec3(0.83, 0.82, 0.77), zona), savana);
		col *= 1.0 + (r2.a - 0.5) * 0.6 * savana;
		float gruppi = smoothstep(-0.02, 0.06, r2.r * 0.55 + r.g * 0.30 + det.r * 0.30 - 0.78);
		col = mix(col, cespugli * 1.15, gruppi * savana * 0.7);
	}

	// ---- a pochi metri (Battaglia aperta): la mappa dei colori ha un punto ogni 8 m, spiaggia e prato sfumavano l'una nell'altro ----
	if (presso > 0.0) {
		float sab = smoothstep(0.78, 1.10, col.r / max(col.g, 0.001)) * smoothstep(0.07, 0.30, col.r);
		// il confine lo disegnano i ciuffi: lingue d'erba nella sabbia e chiazze di sabbia nell'erba
		float netta = smoothstep(0.42, 0.58, sab + ((fitto.r - 0.72) * 0.8 + (fitto.g - 0.5) * 0.7) * step(0.02, sab) * step(sab, 0.98));
		col = mix(col, netta > sab ? vec3(0.42, 0.32, 0.17) : vec3(0.055, 0.078, 0.020), abs(netta - sab) * 0.85 * presso);
		// sabbia calda con grana, sassolini e conchiglie
		float sassi = smoothstep(0.69, 0.78, fitto.g);
		float chiari = smoothstep(0.30, 0.22, fitto.g);
		vec3 rena = vec3(0.84, 0.76, 0.63) * (1.0 + (fitto.g - 0.5) * 0.55 + (r2.g - 0.5) * 0.35) * (1.0 - 0.38 * sassi + 0.22 * chiari);
		col *= mix(vec3(1.0), rena, netta * presso);
		// prato: ciuffi chiari in cima e scuri fra l'uno e l'altro
		col *= 1.0 + clamp((fitto.r - 0.70) * 1.1 + (fitto.g - 0.5) * 0.8, -0.55, 0.45) * (1.0 - netta) * presso * (1.0 - 0.6 * bosco);
	}

	// ---- file di ananas (terra rossa fra le file) e di canna ----
	if (coltura > 0.25 && pix < 9.0) {
		float a = floor(m.a * 36.0 + 0.5) / 36.0 * PI;
		vec2 traverso = vec2(-sin(a), cos(a));
		bool ananas = coltura < 0.75;
		float passo_file = ananas ? 3.2 : 2.2;
		float t = dot(p - area.xy, traverso) / passo_file + (r.r - 0.5) * 0.25;
		float fila = abs(fract(t) - 0.5) * 2.0;                  // 0 al centro della fila, 1 fra due file
		float netta = 1.0 - smoothstep(passo_file * 0.20, passo_file * 0.75, pix);
		float fra = smoothstep(0.35, 0.75, fila + grana * 0.8);
		float quanta = smoothstep(0.25, 0.4, coltura);
		if (ananas) {
			vec3 terra = vec3(0.165, 0.098, 0.055) * (0.85 + 0.3 * r.a);      // terra bruno-rossa: il rosso pieno faceva strisce accese
			vec3 foglie = col * vec3(0.82, 0.95, 0.90) * (0.85 + 0.5 * det.r);
			col = mix(col, mix(foglie, terra, fra), netta * quanta * 0.62);
			float blocco = abs(fract(t / 5.0) - 0.5) * 2.0;
			col = mix(col, terra, smoothstep(0.66, 0.92, blocco) * quanta * 0.30 * smoothstep(0.30, 0.70, r2.g)      // viottoli a tratti, non righe piene
					* (1.0 - smoothstep(3.0, 9.0, pix)) * (1.0 - netta * 0.7));
		} else {
			col *= 1.0 + (0.16 - 0.42 * fra) * netta * quanta;
		}
	}

	// ---- strade di terra rossa e viottoli fra i campi ----
	float w_strada = smoothstep(-0.6 - pix * 0.6, 0.6 + pix * 0.6, strada + grana * 2.0);
	vec3 rossa = terra_strade * (0.86 + 0.3 * r.a + grana * 0.3);
	col = mix(col, rossa, w_strada * (0.92 - 0.35 * smoothstep(1500.0, 7000.0, dist)));

	// in alto foresta di pioggia, più fonda: sotto dieci chilometri d'aria le montagne non devono parere di gesso
	col *= mix(vec3(1.0), tinta_monti, smoothstep(320.0, 650.0, h));

	// ---- pareti: righe di pietra lungo la massima pendenza, verde nelle pieghe ----
	// (sulle isole della Battaglia niente righe: roccia vulcanica bruna a macchie, con la grana uguale nei due versi)
	float parete = smoothstep(0.42, 0.95, pendenza + (r.g - 0.5) * 0.35);
	float roccia = 0.0;                      // quanto il pixel è fianco roccioso della Battaglia: lì il cielo non lo tinge d'azzurro
	if (parete > 0.01) {
		// una lettura per ciascuno dei due versi: le righe restano verticali su qualunque fianco
		vec2 scala_p = battaglia ? vec2(150.0) : vec2(210.0, 420.0);
		vec2 px = texture(dettagli, vec2(p.x, h + 30.0 * r.r) / scala_p).gb;
		vec2 pz = texture(dettagli, vec2(p.y, h + 30.0 * r.r) / scala_p + 0.37).gb;
		vec2 due = mix(pz, px, smoothstep(-0.25, 0.25, abs(n.z) - abs(n.x)));
		float piega = battaglia ? (due.x - 0.5) * 1.2 + 0.55 : due.y;
		float nuda = smoothstep(0.75, 1.35, pendenza + (piega - 0.5) * 0.7);
		vec3 pietra = mix(vec3(0.058, 0.043, 0.026), vec3(0.200, 0.150, 0.095), smoothstep(0.35, 0.75, piega));
		if (battaglia) {
			roccia = parete;
			pietra = mix(vec3(0.040, 0.022, 0.012), vec3(0.135, 0.074, 0.036), smoothstep(0.32, 0.72, piega * 0.55 + r2.b * 0.25 + r.r * 0.20));
		}
		col *= 1.0 + (piega - 0.55) * (battaglia ? 0.6 : 1.15) * parete;
		col = mix(col, pietra, nuda * (battaglia ? 0.85 : 0.62));
		if (battaglia) {
			// verde in basso e sulle cenge: cespugli aggrappati, sempre più radi salendo
			float basso = 1.0 - smoothstep(150.0, 450.0, h);
			col = mix(col, vec3(0.060, 0.098, 0.022) * (0.5 + det.r), smoothstep(0.50, 0.68, r.b * 0.40 + det.r * 0.30 + r2.g * 0.20
					+ due.x * 0.10 + basso * 0.14 - 0.06) * parete * (1.0 - smoothstep(280.0, 520.0, h)));
		}
	}

	// ---- fianchi di monti e vulcano da vicino (Battaglia aperta): fuori dalle aree fitte la mappa dei colori ha un punto ogni
	// 40 m. Massi con la cima chiara e l'ombra sotto, solchi che scendono e ciuffi d'erba, calcolati solo qui
	if (battaglia && dist < 800.0) {
		float nitido = (1.0 - smoothstep(420.0, 800.0, dist)) * smoothstep(0.22, 0.65, pendenza) * smoothstep(3.0, 12.0, h);
		if (nitido > 0.0) {
			vec3 q = vec3(p.x, h, p.y);
			// la griglia del rumore va girata, o sui fianchi si vedono file (la trama del rumore no: a un metro lo torcerebbe a vermi)
			vec3 g3 = mat3(vec3(0.80, 0.36, -0.48), vec3(-0.60, 0.48, -0.64), vec3(0.0, 0.80, 0.60)) * q;
			float masso = rumore3(g3 / 9.0);
			float sopra_masso = rumore3((g3 + vec3(-1.5, 1.2, -1.6)) / 9.0);   // 2,5 m più in alto, nella griglia girata
			float minuto = rumore3(g3 / 2.8);
			float solco = rumore3(q / vec3(6.0, 34.0, 6.0));
			float sporge = smoothstep(0.50, 0.58, masso + (minuto - 0.5) * 0.45);      // bordo netto: è ciò che toglie lo sfocato
			float rilievo = clamp((masso - sopra_masso) * 3.0, -0.7, 0.7);
			float addosso = 1.0 - smoothstep(90.0, 260.0, dist);
			// i solchi sono righe di livello del rumore: visti da addosso sembrerebbero vermi, lì si spengono
			float taglio = smoothstep(0.78, 0.96, 1.0 - abs(solco * 2.0 - 1.0 + (minuto - 0.5) * 0.3)) * (1.0 - addosso);
			col *= 1.0 + (max(rilievo, -0.4) * (0.35 + 0.65 * sporge) + (sporge - 0.45) * 0.40 + (minuto - 0.5) * 0.55 - taglio * 0.28) * nitido;
			// a poche decine di metri dal fianco anche quei massi sono larghi mezzo schermo: pietrame e zolle di un metro
			if (addosso > 0.0) {
				float sasso = rumore3(g3.zxy / 0.9);
				col *= 1.0 + ((smoothstep(0.34, 0.66, sasso) - 0.5) * 0.50 + smoothstep(0.68, 0.78, sasso) * 0.45) * addosso * nitido;
			}
			// ciuffi e cespi nelle tasche fra un masso e l'altro, via via più radi salendo
			float ciuffo = smoothstep(0.60, 0.66, minuto * 0.55 + (1.0 - masso) * 0.30 + det.g * 0.15) * (1.0 - smoothstep(320.0, 560.0, h));
			col = mix(col, vec3(0.066, 0.105, 0.024) * (0.55 + 0.9 * minuto), ciuffo * 0.65 * nitido);
		}
	}

	// ---- la riva: sabbia bagnata e, sotto il filo dell'acqua, il colore del bassofondo ----
	float bagnata = 1.0 - smoothstep(0.25, 1.1, h);
	col *= mix(vec3(1.0), vec3(0.68, 0.65, 0.58), bagnata);
	col = mix(col, vec3(0.13, 0.30, 0.27), smoothstep(0.0, 1.3, -h) * 0.8);
	float ruvido = mix(0.95, 0.35, bagnata * step(-0.2, h));
	// la battigia della Battaglia aperta: la lingua d'acqua sale e scende sulla sabbia, col suo filo di schiuma. Segue la quota
	// del terreno disegnato, quindi la costa vera anche dove la mappa del fondale (più rada) sbaglia di qualche metro
	if (battaglia && h < 0.9 && dist < 3000.0) {
		float qui_c = 1.0 - smoothstep(1400.0, 3000.0, dist);
		float sale = 0.5 + 0.5 * sin(tempo_mondo * 0.8 + r.g * 15.0 + r.a * 9.0);
		float filo = 0.07 + 0.27 * sale + (r2.g - 0.5) * 0.12;
		float morbido = clamp(largo_h, 0.025, 0.4);
		// dove è stata l'onda la sabbia è ancora scura
		col *= 1.0 - 0.18 * (1.0 - smoothstep(0.30, 0.50, h)) * qui_c;
		float velo = 1.0 - smoothstep(filo - morbido, filo + morbido, h);
		col = mix(col, mix(vec3(0.25, 0.30, 0.22), vec3(0.16, 0.37, 0.33), smoothstep(filo, -0.1, h)), velo * 0.78 * qui_c);
		float bordo = 1.0 - smoothstep(0.02, 0.035 + morbido, abs(h - filo));
		// a tratti, mai un cordone bianco continuo; da lontano basta la risacca del mare
		bordo *= smoothstep(0.34, 0.66, det.g * 0.4 + r2.b * 0.3 + fitto.g * 0.3);
		col = mix(col, vec3(0.74, 0.77, 0.76), bordo * 0.75 * (1.0 - smoothstep(110.0, 650.0, dist)) * (1.0 - smoothstep(0.12, 0.45, largo_h)));
		ruvido = mix(ruvido, 0.32, velo);
	}

	// ---- piste e piazzali del 1941: rettangoli netti ----
	if (p.x > attorno_piste.x && p.y > attorno_piste.y && p.x < attorno_piste.z && p.y < attorno_piste.w) {
		float s = -1000.0;
		vec2 u_migliore = vec2(0.0);
		vec3 misura = vec3(1.0);
		for (int i = piste_da; i < piste_a; i++) {
			vec2 rel = p - piste[i].xy;
			vec2 u = vec2(dot(rel, piste[i].zw), dot(rel, vec2(-piste[i].w, piste[i].z)));
			vec2 d = piste_misure[i].xy - abs(u);
			float q = min(d.x, d.y);
			// il cemento sta sopra il resto
			float peso = q + (piste_misure[i].z == CEMENTO && q > 0.0 ? 1000.0 : 0.0);
			if (peso > s) {
				s = peso;
				u_migliore = u;
				misura = piste_misure[i];
			}
		}
		s = s > 500.0 ? s - 1000.0 : s;
		if (s > -12.0) {
			float lungo = u_migliore.x;
			float largo = u_migliore.y;
			float tipo = floor(misura.z);
			float usura = fract(misura.z);           // quanto l'erba è consumata al centro dalle ruote (0 = prato intatto)
			float storto = tipo == ERBA ? (r.b - 0.5) * 9.0 : (det.g - 0.5) * 1.6;
			float dentro = smoothstep(-pix * 0.7 - 0.15, pix * 0.7 + 0.15, s + storto);
			vec3 c;
			float quanto = 1.0;
			if (tipo == ERBA) {
				// erba rasata a strisce, sentieri di ruote e terra rossa dove si è pestato
				c = mix(vec3(0.120, 0.138, 0.056), vec3(0.170, 0.166, 0.070), smoothstep(0.30, 0.75, r.r * 0.6 + r.b * 0.4));
				c = mix(c, vec3(0.235, 0.190, 0.094), smoothstep(0.40, 0.70, r2.r * 0.35 + r.a * 0.65) * 0.8);      // erba secca a chiazze larghe
				c *= 1.0 - 0.30 * smoothstep(0.50, 0.70, r2.b * 0.6 + det.g * 0.4);
				c = mix(c, mix(terra_strade, vec3(0.17, 0.14, 0.08), 0.6), smoothstep(0.54, 0.78, r2.a * 0.55 + r.g * 0.45) * 0.6);
				c *= (1.0 + grana * 0.50 + clamp(verso_sole.y * 1.3, -0.35, 0.35)) * (1.0 + 0.09 * (step(0.5, fract(largo / 22.0)) - 0.5) * (1.0 - smoothstep(5.0, 14.0, pix)));
				float ruote = riga(abs(largo - (r.a - 0.5) * 14.0) - 16.0, 0.7, 0.4 + pix) + 0.7 * riga(abs(largo + (r.r - 0.5) * 30.0) - 52.0, 0.6, 0.4 + pix);
				float tocco = smoothstep(misura.x - 450.0, misura.x - 150.0, abs(lungo)) * (1.0 - smoothstep(misura.y * 0.2, misura.y * 0.6, abs(largo)));
				c = mix(c, vec3(0.200, 0.140, 0.072), clamp(ruote * 0.45 + tocco * smoothstep(0.55, 0.85, r.g) * 0.45, 0.0, 0.55));
				float usata = 1.0 - smoothstep(misura.y * 0.20, misura.y * 0.62, abs(largo) + (r.a - 0.5) * misura.y * 0.7 + (r.g - 0.5) * 7.0);
				c = mix(c, vec3(0.270, 0.205, 0.120) * (0.86 + 0.28 * r.r) * (1.0 + grana * 0.3), usata * usura);
				quanto = 0.92;
			} else if (tipo == CEMENTO) {
				vec2 lastra = floor(vec2(lungo, largo) / 7.5);
				c = vec3(0.30, 0.275, 0.225) * (0.86 + 0.20 * caso(lastra)) * (0.82 + 0.34 * r.g) * (1.0 + grana * 0.25);
				vec2 giunti = abs(fract(vec2(lungo, largo) / 7.5) - 0.5) * 7.5;
				c *= 1.0 - 0.3 * (1.0 - smoothstep(0.04, 0.12 + pix, 3.75 - max(giunti.x, giunti.y))) * (1.0 - smoothstep(0.4, 1.6, pix));
				c = mix(c, vec3(0.060, 0.048, 0.035), smoothstep(0.55, 0.75, r.a * 0.5 + r.b * 0.5) * 0.6);
			} else if (tipo == ASFALTO) {
				c = vec3(0.165, 0.150, 0.122) * (0.88 + 0.22 * r.g) * (1.0 + grana * 0.3);
				float solchi = riga(abs(largo) - 2.2, 0.5, 0.3 + pix) + 0.6 * riga(abs(largo) - 7.0, 0.6, 0.3 + pix);
				c *= 1.0 - 0.25 * solchi;
				c = mix(c, vec3(0.27, 0.21, 0.13), smoothstep(misura.y - 9.0, misura.y, abs(largo) + (r.a - 0.5) * 8.0) * 0.7);
			} else {
				// corallo battuto e terra
				c = mix(vec3(0.40, 0.34, 0.22), vec3(0.28, 0.18, 0.10), smoothstep(0.4, 0.75, r.b * 0.6 + r.a * 0.4)) * (1.0 + grana * 0.4);
				float solchi = riga(abs(largo - (r.r - 0.5) * 6.0) - 2.0, 0.45, 0.3 + pix);
				c *= 1.0 - 0.22 * solchi;
			}
			// la terra pestata attorno
			col = mix(col, rossa * 1.05, smoothstep(-10.0, -1.0, s + (r.g - 0.5) * 8.0) * (tipo == ERBA ? 0.06 : 0.55) * (1.0 - dentro));
			col = mix(col, c, dentro * quanto);
			ruvido = mix(ruvido, 0.88, dentro);
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), dentro));
		}
	}

	// ---- ombre delle creste col sole del mattino ----
	float verso_cotto = smoothstep(0.75, 0.95, dot(sole_verso, orizzonte.xy)) * (1.0 - buio);
	float alto_sole = asin(clamp(sole_dir.y, -1.0, 1.0));
	float cresta = nb.b * orizzonte.z;
	// (le gole non sono pozzi neri: dalla parete di fronte e dalle foglie torna un po' di sole)
	ombra_monti = mix(1.0, smoothstep(cresta - 0.025, cresta + 0.035, alto_sole), verso_cotto * step(0.012, nb.b));
	// nel fondo delle gole arriva meno cielo
	float ao = 1.0 - 0.18 * (1.0 - ombra_monti);

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = al_motore(col);
	ROUGHNESS = ruvido;
	vec3 cielo = lontano ? v_cielo_fermo.rgb : v_cielo;
	// sulla roccia il cielo arriva quasi grigio e caldo: azzurro pieno, i fianchi in ombra uscivano grigio-azzurri
	cielo = mix(cielo, dot(cielo, vec3(0.33)) * vec3(1.12, 1.0, 0.84), 0.8 * roccia);
	vec3 riempie = col * (cielo * 1.25 + sole_colore * 0.020 + ombra_chiara(ombra_nubi, sole_colore, sole_dir.y)) * ao;
	if (battaglia) {
		// controluce: le sagome non sono nere. Dove il sole non arriva restano cielo e riverbero del mare, più su un fianco che
		// sull'altro, così creste e valloni si leggono; un fondo minimo schiarisce foresta e roccia scure
		float in_ombra = 1.0 - clamp(dot(n, sole_dir) * 3.0, 0.0, 1.0) * ombra_monti;
		float fianco = clamp(0.5 + dot(n.xz, vec2(-sole_verso.y, sole_verso.x) - sole_verso * 0.3) * 1.3, 0.0, 1.0);
		riempie += (col * 1.3 + mix(vec3(0.010, 0.013, 0.010), vec3(0.012, 0.009, 0.007), roccia)) * (cielo + sole_colore * 0.05)
				* in_ombra * mix(mix(0.75, 2.4, fianco), 1.4, 0.6 * roccia);
	}
#ifdef NEL_BROWSER
	v_riempie = riempie;
#else
	EMISSION = riempie;
	FOG = v_aria;
#endif
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float diffusa = clamp(nl * 0.86 + 0.14 * smoothstep(-0.05, 0.25, nl), 0.0, 1.0);
	float ombra = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		ombra = mix(OMBRA_SOLE_MINIMO, 1.0, clamp(ombra_nubi, 0.0, 1.0)) * mix(0.24, 1.0, ombra_monti);
	}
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
