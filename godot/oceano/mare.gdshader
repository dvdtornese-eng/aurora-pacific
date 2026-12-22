shader_type spatial;
// Il mare di Aurora Pacific: opaco, senza letture dello schermo. La luce è calcolata qui (sole, cielo di
// comune/aria, fondo dalla mappa delle isole), così combacia con l'aria e costa poco sul telefono.
render_mode unshaded, world_vertex_coords, cull_back;

#include "res://comune/aria.gdshaderinc"
#include "res://oceano/onde.gdshaderinc"
#include "res://oceano/scie.gdshaderinc"

uniform sampler2DArray pend0 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray pend1 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray pend2 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dettagli : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 smax_calmo;
uniform vec3 smax_agitato;
uniform vec3 m2_calmo;
uniform vec3 m2_agitato;
uniform vec2 altezza_significativa = vec2(1.0, 6.0);
uniform bool morfa = true;            // falso per la gonna piatta fino all'orizzonte
uniform bool tre_cascate = true;
uniform bool caustiche_accese = true;
uniform bool schiuma_accesa = true;

// quanta luce toglie ogni metro d'acqua per canale (acqua oceanica limpida, come in grafica/mare.js)
const vec3 ASSORBE = vec3(0.34, 0.052, 0.032);
const vec3 SABBIA = vec3(0.50, 0.45, 0.30);
const vec3 BLU_LARGO = vec3(0.0042, 0.030, 0.068);
const vec3 BLU_TEMPESTA = vec3(0.010, 0.036, 0.042);
const vec3 VERDE_CRESTA = vec3(0.0, 0.130, 0.105);
const vec3 BIANCO_SCHIUMA = vec3(0.80, 0.84, 0.86);

varying vec2 v_piano;      // punto prima dello spostamento, nella scena (vicino allo zero: le derivate restano precise)
varying vec3 v_mondo;
varying vec3 v_fondo;      // quota, distanza dalla costa, corallo
varying vec2 v_amp;
varying float v_altezza;
varying flat vec3 v_luce;    // luce diffusa dal cielo: uguale per tutti i pixel, calcolata nei vertici

void vertex() {
	float cella = length(MODEL_MATRIX[0].xyz);
	vec2 camera = CAMERA_POSITION_WORLD.xz;
	if (morfa) {
		// verso il bordo dell'anello i vertici dispari scivolano sui pari: niente fessure con l'anello più rado
		vec2 d = abs(VERTEX.xz - camera);
		float m = smoothstep(maglia_m * 0.69, maglia_m - 2.0, max(d.x, d.y) / cella);
		vec2 dispari = step(vec2(0.5), fract(VERTEX.xz / (2.0 * cella) + 0.25));
		VERTEX.xz -= dispari * cella * m;
	}
	v_piano = VERTEX.xz;
	vec2 vero = v_piano + origine.xz;       // onde, fondale e chiazze si leggono nel punto vero: allo scatto dell'origine niente salta
	float dist = length(VERTEX.xz - camera);
	v_fondo = leggi_fondale(vero);
	v_amp = ampiezze(max(-v_fondo.x, 0.0), dist);
	vec3 s = onda_totale(vero, dist, v_amp);
	VERTEX += s;
	v_altezza = s.y;
	v_mondo = VERTEX;
	v_luce = (cielo_colore(vec3(0.0, 1.0, 0.0)) + cielo_colore(normalize(vec3(0.3, 0.25, 0.3)))) * 0.5;
}

// pendenza media (x, z), varianza nascosta dentro il pixel, schiuma di una cascata
vec4 leggi_pendenze(sampler2DArray t, vec2 uv, vec2 dx, vec2 dy, float periodo, float sc, float sa, float texel, float impronta) {
	vec3 f = fotogramma(periodo);
	vec2 media = vec2(0.0);
	float quadrato = 0.0;
	float schiuma = 0.0;
	for (int stato = 0; stato < 2; stato++) {
		float peso = stato == 0 ? 1.0 - tempesta : tempesta;
		if (peso < 0.001) {
			continue;
		}
		float scala = stato == 0 ? sc : sa;
		float base = float(stato) * FOTOGRAMMI;
		vec4 a = mix(textureGrad(t, vec3(uv, f.x + base), dx, dy), textureGrad(t, vec3(uv, f.y + base), dx, dy), f.z);
		media += (a.xy * 255.0 - 128.0) / 127.0 * scala * peso;
		quadrato += a.z * 2.0 * scala * scala * peso;
		schiuma += a.w * peso;
	}
	float nascosta = max(quadrato - dot(media, media), 0.0) * smoothstep(0.7, 2.5, impronta / texel);
	return vec4(media, nascosta, schiuma);
}

// merletto di schiuma: `quanta` è la parte di superficie coperta; da lontano resta la media
float merletto(vec2 uv, float quanta, float impronta_uv) {
	float t = texture(dettagli, uv).r;
	float m = smoothstep(1.0 - quanta - 0.10, 1.0 - quanta + 0.14, t);
	return mix(m, quanta, smoothstep(0.06, 0.30, impronta_uv)) * smoothstep(0.0, 0.06, quanta);
}

void fragment() {
	vec3 camera = CAMERA_POSITION_WORLD;
	vec3 V = camera - v_mondo;
	float dist = length(V);
	V /= dist;
	vec2 p = v_piano + origine.xz;
	vec2 dpx = dFdx(v_piano);
	vec2 dpy = dFdy(v_piano);
	// metri coperti da un pixel: la media geometrica dei due lati (radente è molto allungato)
	float impronta = sqrt(length(dpx) * length(dpy)) + 0.001;
	vec2 vv = normalize(vento + vec2(1e-4));
	vec2 vt = vec2(-vv.y, vv.x);
	vec2 nel_vento = vec2(dot(p, vv), dot(p, vt));

	// chiazze di vento larghe (chilometri) e medie: il mare non è uguale dappertutto
	vec4 macro = texture(dettagli, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 4300.0);
	vec4 medio = texture(dettagli, mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p / 910.0 + 0.37);
	float raffica = smoothstep(0.30, 0.70, macro.b * 0.6 + medio.b * 0.4);
	// da lontano la tessera lunga si storce su queste chiazze, così non si ripete a file
	vec2 storto = p + (vec2(macro.a, medio.b) - 0.5) * 150.0 * smoothstep(250.0, 900.0, dist);

	vec4 s0 = leggi_pendenze(pend0, storto / onde_lato.x, dpx / onde_lato.x, dpy / onde_lato.x, onde_periodo.x, smax_calmo.x, smax_agitato.x, onde_lato.x / 128.0, impronta);
	vec4 s1 = leggi_pendenze(pend1, p / onde_lato.y, dpx / onde_lato.y, dpy / onde_lato.y, onde_periodo.y, smax_calmo.y, smax_agitato.y, onde_lato.y / 128.0, impronta);
	vec4 s2 = vec4(0.0, 0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), 0.0);
	if (tre_cascate && impronta < 0.9) {
		s2 = leggi_pendenze(pend2, p / onde_lato.z, dpx / onde_lato.z, dpy / onde_lato.z, onde_periodo.z, smax_calmo.z, smax_agitato.z, onde_lato.z / 128.0, impronta);
		s2 = mix(s2, vec4(0.0, 0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), 0.0), smoothstep(0.35, 0.9, impronta));
	} else if (!tre_cascate && impronta < 0.9) {
		// profilo leggero: le increspature sono un solo fotogramma che scorre col vento (una lettura)
		vec2 uv = (p - vv * tempo_mondo * 0.9) / onde_lato.z;
		vec4 a = textureGrad(pend2, vec3(uv, 0.0), dpx / onde_lato.z, dpy / onde_lato.z);
		vec2 media = (a.xy * 255.0 - 128.0) / 127.0 * mix(smax_calmo.z, smax_agitato.z, tempesta);
		float quanto = smoothstep(0.35, 0.9, impronta);
		s2 = vec4(media * (1.0 - quanto), mix(0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), quanto), 0.0);
	}
	float prof_vertice = max(-v_fondo.x, 0.0);
	// ogni pixel rilegge il fondo dove si vede poco profondo (il vertice è troppo rado per la riva)
	vec3 fondo = v_fondo;
	if (v_fondo.x > -70.0) {
		fondo = leggi_fondale(p);
		prof_vertice = max(-fondo.x, 0.0);
	}
	float riparo = smoothstep(0.3, 14.0, prof_vertice);
	float vivo = mix(0.75, 1.38, raffica) * mix(0.45, 1.0, riparo);
	float a0 = mix(0.35, 1.0, riparo) * mix(0.85, 1.1, macro.a);

	Scia scia = Scia(0.0, 0.0, 0.0, vec2(0.0));
	vec4 grana = texture(dettagli, p / 61.0);
	vec4 grana_fine = texture(dettagli, p / 13.0 + 0.19);
	if (n_scafi > 0) {
		scia = leggi_scie(p, grana.b, grana_fine.r, impronta);
	}
	float piatto = 1.0 - 0.75 * scia.liscio;
	vec2 g = s0.xy * a0 + (s1.xy + s2.xy) * vivo * piatto + scia.pendenza;
	float var = s0.z * a0 * a0 + (s1.z + s2.z) * vivo * vivo * piatto * piatto + 0.0008;

	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float nv = dot(n, V);
	if (nv < 0.04) {   // le facce voltate (onde viste di spalle) non esistono: si ripiega la normale verso chi guarda
		n = normalize(n + V * (0.04 - nv));
		nv = 0.04;
	}
	float sv = sqrt(var);
	float nuvola = sole_tra_nuvole(v_mondo);
	float giorno = 1.0 - smoothstep(0.55, 0.95, copertura);
	vec3 sole = sole_colore * nuvola;
	vec3 luce_diffusa = v_luce;

	// ---- riflesso del cielo: Fresnel medio sulle onde nascoste nel pixel ----
	float fres = 0.02 + 0.98 * pow(1.0 - nv, 5.0 * exp(-2.69 * sv)) / (1.0 + 4.0 * var);
	vec3 r = reflect(-V, n);
	float ombra_onda = mix(1.0, smoothstep(-0.30, 0.22 + 0.15 * tempesta, r.y), mix(0.55, 0.85, tempesta) * (1.0 - smoothstep(600.0, 3000.0, dist)));
	r.y = max(abs(r.y), sv * 0.75);
	vec3 riflesso = cielo_colore(normalize(r)) * ombra_onda;

	// ---- dentro l'acqua ----
	float alt = v_altezza / mix(altezza_significativa.x, altezza_significativa.y, tempesta);
	vec3 blu = mix(BLU_LARGO, BLU_TEMPESTA, tempesta);
	// il colore del mare cambia piano da zona a zona (plancton, correnti)
	blu *= mix(vec3(0.85, 0.82, 0.90), vec3(1.10, 1.22, 1.08), smoothstep(0.3, 0.7, macro.a * 0.5 + medio.a * 0.2 + macro.b * 0.3));
	vec3 diffusa = blu * (sole * (0.30 + 0.45 * max(dot(n, sole_dir), 0.0)) + luce_diffusa * 1.25);
	// luce che attraversa le creste: verde acqua contro sole
	vec2 verso_sole = normalize(sole_dir.xz + vec2(1e-4));
	float contro = max(dot(normalize(-V.xz + vec2(1e-5)), verso_sole), 0.0);
	float cresta = smoothstep(-0.05, 0.75, alt) * (0.35 + 0.65 * smoothstep(0.02, 0.35, 1.0 - n.y + max(dot(n.xz, -verso_sole), 0.0)));
	diffusa += VERDE_CRESTA * sole * cresta * (0.12 + 0.9 * contro * contro) * (1.0 - smoothstep(400.0, 2500.0, dist));
	diffusa += vec3(0.010, 0.135, 0.130) * (sole * 0.7 + luce_diffusa) * scia.aria * 0.7;

	vec3 dentro = diffusa;
	float prof = max(-fondo.x, 0.0);
	if (prof < 45.0) {
		// il raggio rifratto: quanta acqua si attraversa e che punto del fondo si vede
		// (la normale si spiana a metà, o il fondo si torce come gelatina)
		vec3 giu = refract(-V, normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.4)), 0.75);
		float cammino = prof / max(-giu.y, 0.35);
		vec2 q = p + giu.xz * min(cammino, 40.0);
		// ogni scala è girata a modo suo e tutte sono storte dalle chiazze larghe: dall'alto niente griglie
		vec2 qs = q + (vec2(medio.a, medio.b) - 0.5) * 130.0 + (vec2(macro.a, macro.b) - 0.5) * 420.0;
		vec4 largo = texture(dettagli, qs / 263.0);
		vec4 piccolo = texture(dettagli, mat2(vec2(0.54, 0.84), vec2(-0.84, 0.54)) * qs / 53.0 + 0.53);
		vec4 minuto = texture(dettagli, mat2(vec2(-0.42, 0.91), vec2(-0.91, -0.42)) * q / 11.0 + 0.11);
		// bordi frastagliati: il rumore sposta la profondità dove è bassa
		float pf = prof * clamp(1.0 + (piccolo.b - 0.5) * 0.55 + (largo.b - 0.5) * 0.6, 0.4, 1.7);
		cammino *= pf / max(prof, 0.01);
		vec3 sabbia = SABBIA * (0.78 + 0.44 * largo.b) * (0.90 + 0.20 * minuto.a);
		// praterie scure e teste di corallo
		float prato = smoothstep(0.52, 0.68, largo.a * 0.45 + largo.b * 0.55) * smoothstep(1.2, 3.0, pf);
		sabbia = mix(sabbia, vec3(0.11, 0.15, 0.075), prato * 0.80);
		float teste = smoothstep(0.62, 0.80, piccolo.b * 0.50 + minuto.a * 0.34 + fondo.z * 0.42 - 0.14);
		teste = mix(teste, fondo.z * 0.6, smoothstep(1.0, 5.0, impronta));
		vec3 corallo = mix(vec3(0.085, 0.058, 0.036), vec3(0.20, 0.16, 0.07), minuto.a);
		vec3 suolo = mix(sabbia, corallo, teste * smoothstep(0.20, 0.65, fondo.z + largo.b * 0.12));
		float sott_acqua = max(sole_dir.y, 0.35);
		vec3 luce = sole * sott_acqua * 0.78 + luce_diffusa * 0.75;
		float reti = 0.0;
		if (caustiche_accese && dist < 1400.0 && pf < 14.0) {
			vec2 uc = q / 17.0 + g * 0.35;
			float c1 = texture(dettagli, uc + vec2(tempo_mondo * 0.021, tempo_mondo * 0.013)).g;
			float c2 = texture(dettagli, uc * 0.77 - vec2(tempo_mondo * 0.017, -tempo_mondo * 0.019) + 0.41).g;
			reti = pow(1.0 - min(c1, c2), 8.0) * smoothstep(0.15, 1.2, pf) * (1.0 - smoothstep(5.0, 14.0, pf))
					* (1.0 - smoothstep(200.0, 1400.0, dist)) * giorno * nuvola;
		}
		suolo *= luce * (1.0 + reti * 1.5 - 0.10 * step(0.001, reti));
		vec3 passa = exp(-ASSORBE * (cammino + pf * 0.75 / sott_acqua));
		vec3 nel_velo = 1.0 - exp(-ASSORBE * (cammino + pf) * 0.9);
		dentro = suolo * passa + diffusa * nel_velo;
		// l'acqua chiara sopra la sabbia rimanda un po' di turchese suo
		dentro += vec3(0.0, 0.036, 0.033) * (1.0 - exp(-pf * 0.35)) * exp(-pf * 0.09) * (sole + luce_diffusa);
		dentro = mix(dentro, diffusa, smoothstep(30.0, 45.0, prof));
	}

	vec3 col = mix(dentro, riflesso, fres);

	// col temporale i cavi sono bui e le creste prendono un po' di luce: il mare si legge a montagne
	col *= mix(1.0, mix(0.35, 1.65, smoothstep(-0.50, 0.60, alt)), tempesta * riparo * (1.0 - smoothstep(900.0, 4000.0, dist)));
	col += vec3(0.006, 0.040, 0.034) * (sole + luce_diffusa) * smoothstep(0.20, 0.85, alt) * tempesta * riparo * (1.0 - smoothstep(600.0, 2500.0, dist));

	// ---- il sole sull'acqua: GGX-Beckmann con la ruvidità delle onde che il pixel non mostra ----
	if (sole_dir.y > 0.0) {
		vec3 h = normalize(sole_dir + V);
		vec2 serve = -h.xz / max(h.y, 0.05);        // la pendenza che specchierebbe il sole
		vec2 scarto = serve - g;
		float sig = var * 1.1 + 0.0016 + 0.012 * (1.0 - smoothstep(0.1, 0.45, sole_dir.y));   // sole basso: scia larga
		float hy2 = h.y * h.y;
		float d = exp(-dot(scarto, scarto) / sig) / (3.14159 * sig * hy2 * hy2);
		float fh = 0.02 + 0.98 * pow(1.0 - clamp(dot(V, h), 0.0, 1.0), 5.0);
		float spec = min(d * fh / (4.0 * max(nv, 0.12)), 3.2);
		// le increspature spezzano il riflesso in scintille
		spec *= mix(1.0, 0.25 + 1.5 * smoothstep(0.35, 0.75, grana_fine.a), 1.0 - smoothstep(0.4, 2.5, impronta));
		col += sole * spec * giorno;
	}

	// ---- schiuma ----
	float bianca = 0.0;
	float impronta_20 = impronta / 23.0;
	// creste che si rompono (nascono nella cottura dal ripiegamento, restano e sbiadiscono)
	vec2 uv_sch = vec2(nel_vento.x / mix(23.0, 57.0, tempesta), nel_vento.y / 21.0) + (medio.ba - 0.5) * 0.9;
	float nata = max(s0.w * v_amp.x, s1.w * mix(0.6, 0.55, tempesta) * riparo);
	// col temporale la schiuma sta sulle creste e nelle loro scie, non dappertutto: i cavi restano neri
	nata *= mix(1.0, mix(0.25, 1.25, smoothstep(-0.20, 0.45, alt)), tempesta * v_amp.x);
	nata = max(nata, max(s0.w, s1.w * 0.7) * riparo * smoothstep(200.0, 700.0, dist));
	float quanta = clamp(nata * mix(0.8, 1.25, tempesta) * mix(mix(0.35, 0.8, tempesta), 1.25, raffica), 0.0, 1.0);
	bianca = merletto(uv_sch, quanta, impronta_20) * 0.95;
	bianca = max(bianca, smoothstep(0.38, 0.85, quanta) * (0.60 + 0.40 * grana_fine.r));
	// strie di schiuma nel vento, col temporale
	if (tempesta > 0.3) {
		float stria = texture(dettagli, vec2(nel_vento.x / 620.0 - tempo_mondo * 0.02, nel_vento.y / 88.0)).a;
		float stria2 = texture(dettagli, vec2(nel_vento.x / 290.0 - tempo_mondo * 0.035, nel_vento.y / 34.0) + 0.5).a;
		float s = smoothstep(0.55, 0.78, stria * 0.55 + stria2 * 0.45) * smoothstep(0.3, 0.9, tempesta) * riparo;
		bianca = max(bianca, s * (0.20 + 0.45 * merletto(uv_sch * 1.7 + 0.3, 0.55, impronta_20 * 1.7)) * (0.6 + 0.4 * medio.b));
		// spuma sottile sospesa: l'acqua agitata schiarisce a chiazze
		col = mix(col, (sole * 0.35 + luce_diffusa) * vec3(0.20, 0.33, 0.33), smoothstep(0.45, 0.9, stria) * 0.25 * tempesta * riparo);
	}
	if (!schiuma_accesa) {
		bianca = 0.0;
	}
	// barriera: dove il basso fondale incontra quello profondo le onde si rompono a righe che avanzano
	if (prof < 3.6 && fondo.x < 0.6 && v_fondo.x > -65.0) {
		float passo_r = 150.0;
		float qa = leggi_fondale(p + vec2(passo_r, 0.0)).x;
		float qb = leggi_fondale(p - vec2(passo_r, 0.0)).x;
		float qc = leggi_fondale(p + vec2(0.0, passo_r)).x;
		float qd = leggi_fondale(p - vec2(0.0, passo_r)).x;
		float fuori = -min(min(qa, qb), min(qc, qd));                 // quanto è fondo lì accanto
		float barriera = smoothstep(12.0, 21.0, fuori) * smoothstep(3.6, 1.2, prof);
		if (barriera > 0.0) {
			vec2 largo_dir = normalize(vec2(qb - qa, qd - qc) + vec2(1e-4));   // verso il mare aperto
			float esposta = 0.55 + 0.45 * smoothstep(-0.6, 0.8, dot(largo_dir, -vv));
			float fase = fract(prof * 0.34 + tempo_mondo / 7.5 + medio.b * 2.6 + grana.b * 0.35);
			float fronte = smoothstep(0.55, 0.96, fase) + (1.0 - smoothstep(0.0, 0.30, fase)) * 0.8;
			float tratti = 0.25 + 0.75 * smoothstep(0.32, 0.62, medio.a * 0.4 + grana.b * 0.6);
			float q_r = clamp(barriera * esposta * tratti * (0.30 + 0.85 * fronte) * (1.0 + 0.4 * tempesta), 0.0, 1.0);
			bianca = max(bianca, max(merletto(p / 19.0 + largo_dir * tempo_mondo * 0.05, q_r, impronta / 19.0), smoothstep(0.75, 1.0, q_r) * 0.9));
		}
	}
	// risacca lungo la riva: l'onda arriva, si rompe, scorre e si ritira
	if (fondo.y < 118.0 && fondo.x > -9.0) {
		float d = fondo.y + (grana.b - 0.5) * 9.0;
		float fase = fract(d / 34.0 + tempo_mondo / 8.0 + medio.a * 1.7);
		float fronte = pow(1.0 - fase, 2.0) * smoothstep(0.0, 0.06, fase);        // bordo netto, coda che sfuma
		float vicino = 1.0 - smoothstep(20.0, 115.0, d);
		// da lontano il bordo si allarga, così la riga bianca della riva non sparisce
		float orlo = 1.0 - smoothstep(3.0, 16.0 + 6.0 * sin(tempo_mondo * 0.8 + medio.b * 20.0) + impronta * 1.5, d);
		float q_c = clamp(max(fronte * vicino * 1.35, orlo * 0.95) * smoothstep(-9.0, -3.0, fondo.x), 0.0, 1.0);
		float tratti = 0.55 + 0.45 * smoothstep(0.3, 0.65, grana.b);
		bianca = max(bianca, max(merletto(p / 11.0, q_c * tratti, impronta / 11.0), smoothstep(0.7, 1.0, q_c * tratti) * 0.85));
		// l'ultimo palmo d'acqua lascia vedere la sabbia bagnata
		col = mix(col, SABBIA * 0.55 * (sole * max(sole_dir.y, 0.2) + luce_diffusa), (1.0 - smoothstep(0.05, 0.9, prof)) * 0.6);
	}
	// scie delle navi
	if (scia.schiuma > 0.01) {
		float q_s = clamp(scia.schiuma, 0.0, 1.0);
		float trama = merletto(vec2(nel_vento.x, nel_vento.y) / 17.0, q_s, impronta / 17.0);
		bianca = max(bianca, max(trama * (0.45 + 0.55 * q_s), smoothstep(0.55, 1.0, q_s) * (0.6 + 0.4 * grana_fine.r)));
	}

	bianca = clamp(bianca, 0.0, 0.97);
	vec3 luce_schiuma = sole * (0.36 + 0.45 * max(dot(n, sole_dir), 0.0)) * (0.35 + 0.65 * giorno) + luce_diffusa * 0.85;
	col = mix(col, BIANCO_SCHIUMA * luce_schiuma * (0.86 + 0.28 * grana_fine.a) * (1.0 + 0.45 * tempesta), bianca);

	ALBEDO = col;
	vec4 aria = aria_verso(v_mondo, camera);
	// in fondo il mare sfuma del tutto nel colore del cielo: l'orizzonte non ha righe
	aria.a = max(aria.a, smoothstep(9000.0, 46000.0, dist));
	FOG = aria;
}
