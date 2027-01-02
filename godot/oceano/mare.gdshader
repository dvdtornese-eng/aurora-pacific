shader_type spatial;
// Il mare di Aurora Pacific: opaco, senza letture dello schermo. La luce è calcolata qui (sole, cielo di
// comune/aria, fondo dalla mappa delle isole), così combacia con l'aria e costa poco sul telefono.
render_mode unshaded, world_vertex_coords, cull_back;

#include "res://comune/aria.gdshaderinc"
#include "res://oceano/onde.gdshaderinc"
#include "res://oceano/scie.gdshaderinc"
#include "res://oceano/impatti.gdshaderinc"
#include "res://oceano/piega.gdshaderinc"
#include "res://effetti/bagliori.gdshaderinc"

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
uniform bool leggero = false;         // telefono: meno letture di texture per pixel
// profondità a 24 bit (vedi Oceano.arretramento): di quanti passi il mare si tira indietro lungo lo sguardo. 0 = a 32 bit
uniform float passi_profondita = 0.0;
// metri dal ciglio della barriera (R × 510) e verso il largo (G, B): la calcola barriera.gd dal fondale
uniform sampler2D barriera_mappa : hint_default_white, repeat_disable, filter_linear;

// quanta luce toglie ogni metro d'acqua per canale (acqua oceanica limpida, come in grafica/mare.js)
const vec3 ASSORBE = vec3(0.34, 0.052, 0.032);
const vec3 SABBIA = vec3(0.50, 0.45, 0.30);
const vec3 SABBIA_FONDO = vec3(0.62, 0.60, 0.46);       // il fondo chiaro della laguna
const vec3 CORALLO = vec3(0.165, 0.150, 0.085);
// i colori dell'acqua per profondità, come appaiono a mezzogiorno (lineari)
const vec3 ACQUA_RIVA = vec3(0.300, 0.660, 0.560);      // acquamarina chiara sulla sabbia bianca, fino a 3-4 m
const vec3 TURCHESE = vec3(0.028, 0.386, 0.352);        // #2FA7A0, da 6 a 10 m
const vec3 ACQUA_FONDA = vec3(0.010, 0.170, 0.270);     // canali e buche
const vec3 ACQUA_PORTO = vec3(0.012, 0.085, 0.082);    // l'acqua ferma e torbida dei porti
// fra questi due valori dell'apertura (vedi cuoci/rumore.py) la riva passa da porto a mare aperto
const float APERTA_DA = 0.28;
const float APERTA_A = 0.42;
// sotto questi l'acqua è quella di un porto (il cuocitore vi scrive 0; le lagune strette stanno sopra 0,15)
const float PORTO_DA = 0.03;
const float PORTO_A = 0.15;
const vec3 BLU_PASSO = vec3(0.0033, 0.027, 0.069);      // #0B2E4A
const vec3 BLU_LARGO = vec3(0.0042, 0.030, 0.068);
const vec3 BLU_TEMPESTA = vec3(0.010, 0.036, 0.042);
const vec3 VERDE_CRESTA = vec3(0.0, 0.130, 0.105);
const vec3 BIANCO_SCHIUMA = vec3(0.80, 0.84, 0.86);
// sul basso fondale l'ombra di una nuvola toglie al più questa parte del sole (e quindi meno di tanto del colore)
const float OMBRA_SUL_BASSO = 0.38;
const vec2 AL_LARGO = vec2(15300.0, 20700.0);    // come SGOMBRO_DA e SGOMBRO_A di nuvole/meteo.gd
const float OMBRA_AL_LARGO = 0.45;
// il dettaglio di passaggio radente: si spegne quando un pixel copre da VICINO_DA a VICINO_A metri
const float VICINO_DA = 0.12;
const float VICINO_A = 0.55;
const float LATO_MINUTE = 5.3;
const float MINUTE_FORZA = 0.8;
const float LATO_SCHIUMETTE = 9.0;      // m coperti dalla trama che sfrangia la schiuma vista da vicino
// da questa impronta (in tessere della trama) il merletto è la sua media: la trama non si legge nemmeno
const float MERLETTO_MEDIO = 0.30;

// le isole inventate della Battaglia aperta si riconoscono dal riquadro del loro fondale (vedi oahu.gdshader): solo sulle
// loro rive l'ultimo palmo d'acqua ha il colore della battigia e le onde viste radenti non fanno trattini
const vec4 BATTAGLIA = vec4(-20480.0, -24576.0, 40960.0, 40960.0);

// quanto l'aria deve coprire almeno il mare a questa distanza: sull'orizzonte è il cielo
float mare_coperto(float dist) {
	return smoothstep(9000.0, 50000.0, dist);
}

varying vec2 v_piano;      // punto prima dello spostamento, nella scena (vicino allo zero: le derivate restano precise)
varying vec3 v_mondo;
varying vec2 v_amp;
varying float v_altezza;
varying flat vec3 v_luce;    // luce diffusa dal cielo: uguale per tutti i pixel, calcolata nei vertici
varying vec4 v_aria;         // solo sul telefono: l'aria calcolata nei vertici (cambia piano)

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
	v_amp = ampiezze(max(-leggi_fondale(vero).x, 0.0), dist);
	vec3 s = onda_totale(vero, dist, v_amp);
	VERTEX += s;
	v_altezza = s.y;
	v_mondo = VERTEX;
	v_luce = (cielo_colore(vec3(0.0, 1.0, 0.0)) + cielo_colore(normalize(vec3(0.3, 0.25, 0.3)))) * 0.5;
	if (leggero) {
		v_aria = aria_coperta(v_mondo, CAMERA_POSITION_WORLD, mare_coperto(length(v_mondo - CAMERA_POSITION_WORLD)));
	}
	if (!morfa) {
		// la gonna lontana sale lungo lo sguardo (stessa distanza in linea d'aria: davanti e dietro non cambia niente)
		vec3 da = VERTEX - CAMERA_POSITION_WORLD;
		float piano = length(da.xz);
		float quota = CAMERA_POSITION_WORLD.y;
		if (piano > MARE_PIEGA && quota > QUOTA_PIEGA) {
			vec2 piega = mare_piegato(quota);
			float giu = piega.x - (piega.x - atan(quota, piano)) * piega.y;
			VERTEX = CAMERA_POSITION_WORLD + vec3(da.x / piano * cos(giu), -sin(giu), da.z / piano * cos(giu)) * length(da);
		}
	}
	// Il mare arretra lungo lo sguardo (sullo schermo non si muove di un punto) per due motivi: con la profondità a 24 bit,
	// da quota, mare e terra bassa cadono nello stesso gradino e le isole vengono a righe (margine che cresce col quadrato
	// della distanza); e sulla gonna piegata i triangoli, lunghi chilometri, passano decine di metri sopra la curva vera e
	// coprirebbero le pianure. La terra sott'acqua lontana si scarta nel suo shader, così non ci guarda attraverso
	vec3 lungo = VERTEX - CAMERA_POSITION_WORLD;
	float z = length(lungo);
	float dietro = 0.0;
	if (passi_profondita > 0.0) {
		vec4 vicino_cam = INV_PROJECTION_MATRIX * vec4(0.0, 0.0, 1.0, 1.0);
		dietro = min(passi_profondita * z * z / (max(-vicino_cam.z / vicino_cam.w, 0.05) * 16777216.0), z * 0.02);
	}
	if (!morfa && CAMERA_POSITION_WORLD.y > QUOTA_PIEGA) {
		dietro = max(dietro, z * 0.02 * smoothstep(MARE_PIEGA * 0.6, MARE_PIEGA, z));
	}
	VERTEX += lungo * (dietro / max(z, 0.001));
}

// pendenza media (x, z), varianza nascosta dentro il pixel, schiuma di una cascata. Sono le letture più care del mare (7 decimi del
// suo costo nel browser): si fanno con texture() e mai con textureGrad(), che a parità di immagine costa quasi il doppio
vec4 leggi_pendenze(sampler2DArray t, vec2 uv, float periodo, float sc, float sa, float texel, float impronta) {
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
		vec4 a = mix(texture(t, vec3(uv, f.x + base)), texture(t, vec3(uv, f.y + base)), f.z);
		media += (a.xy * 255.0 - 128.0) / 127.0 * scala * peso;
		quadrato += a.z * 2.0 * scala * scala * peso;
		schiuma += a.w * peso;
	}
	float nascosta = max(quadrato - dot(media, media), 0.0) * smoothstep(0.7, 2.5, impronta / texel);
	return vec4(media, nascosta, schiuma);
}

// Il sole sull'acqua visto da lontano: scintille che si accendono e si spengono, grandi un paio di pixel, ferme
// sull'acqua (a celle numerate con un hash: non si ripetono e non costano letture). `quanti` = parte di celle accese;
// l'asse delle celle è quello del sole, così i trattini stanno di traverso alla striscia. Ogni scintilla sta in un
// posto a caso nella sua cella ed è tonda e stretta, e le celle seguono un poco le onde: non si vede nessuna griglia
float luccichio(vec2 p, vec2 dpx, vec2 dpy, vec2 asse, vec2 pendenza, float quanti) {
	vec2 di = vec2(-asse.y, asse.x);
	vec2 sulla = vec2(dot(p, asse), dot(p, di));
	vec2 impronta_cella = vec2(abs(dot(dpx, asse)) + abs(dot(dpy, asse)), abs(dot(dpx, di)) + abs(dot(dpy, di)));
	// lati a potenze di due (avvicinandosi non scorrono), con il passaggio da una misura all'altra sfumato per cella
	vec2 voluto = log2(max(impronta_cella * vec2(1.1, 1.9), vec2(0.3, 0.6)));
	vec2 lato = exp2(floor(voluto + 0.5));
	vec2 q = sulla / lato + vec2(dot(pendenza, asse), dot(pendenza, di)) * 5.0;
	// le file sono sfalsate
	q.y += fract(floor(q.x) * 0.618) * 1.0;
	uvec2 c = uvec2(ivec2(floor(q)));
	uint h = aria_hash(c.x * 1597u + c.y * 51749u);
	vec4 caso = vec4(float(h >> 24u), float((h >> 16u) & 255u), float((h >> 8u) & 255u), float(h & 255u)) / 255.0;
	float acceso = smoothstep(quanti + 0.05, quanti - 0.05, fract(caso.x + tempo_mondo * (0.3 + 0.9 * caso.y)));
	vec2 f = (fract(q) - 0.5 - (caso.zw - 0.5) * 0.55) / vec2(0.30, 0.36);
	return acceso * max(1.0 - dot(f, f), 0.0) * (0.45 + 1.1 * caso.y) * smoothstep(0.0, 0.03, quanti);
}

// Passando a pelo d'acqua: creste piccole che si rompono. Sono ciò che dà la velocità. `nata` è la schiuma delle onde medie (dal
// ripiegamento, nella cottura) e decide dove: un rumore a celle faceva trattini tutti in fila, come tegole. `filo` le sfrangia
float schiumette(float filo, float nata) {
	float copre = smoothstep(0.0, 0.5, nata);
	float ciuffo = smoothstep(0.90 - copre * 0.66, 1.45 - copre * 0.52, filo) * smoothstep(0.0, 0.3, copre);
	return ciuffo * ciuffo;
}

// merletto di schiuma: `quanta` è la parte di superficie coperta; da lontano resta la media
float merletto(vec2 uv, float quanta, float impronta_uv) {
	float m = quanta;
	if (impronta_uv < MERLETTO_MEDIO) {
		float t = textureLod(dettagli, uv, log2(max(1.0, impronta_uv * 512.0))).r;
		m = smoothstep(1.0 - quanta - 0.10, 1.0 - quanta + 0.14, t);
		m = mix(m, quanta, smoothstep(0.06, MERLETTO_MEDIO, impronta_uv));
	}
	return m * smoothstep(0.0, 0.06, quanta);
}

// schiuma marmorizzata dalla trama cotta: filamenti dove è poca, piena dove è tanta; da lontano resta la media. `m` sono metri.
// La trama si allarga con il pixel (due misure vicine sfumate fra loro): a misura fissa da 150 m di quota i filamenti
// sparivano nella media e restavano macchie dal bordo netto, come carta ritagliata
float velo_schiuma(vec2 m, vec2 dx, vec2 dy, float lato, float q, float pixel, float lontano) {
	float media = q * (0.20 + 0.55 * q);
	if (lontano >= 1.0) {
		return media;      // la trama non pesa più niente: le sue due letture si saltano
	}
	float misura = clamp(log2(pixel * 230.0 / lato), 0.0, 2.0);
	float a = lato * exp2(floor(misura));
	vec4 t = mix(textureGrad(schiuma_trama, m / a, dx / a, dy / a),
			textureGrad(schiuma_trama, m / (a * 2.0) + 0.37, dx / (a * 2.0), dy / (a * 2.0)), fract(misura));
	float filo = clamp((t.r * 0.72 + t.g * 0.28 - 0.5) * 1.25 + 0.5, 0.0, 1.0);
	// velo largo e trasparente, filamenti più bianchi sopra, piena solo dove l'onda si è appena rotta
	float velata = smoothstep(0.90 - q, 1.50 - q, filo) * mix(0.60, 0.95, q);
	float piena = smoothstep(0.70, 1.05, q) * (0.30 + 0.70 * filo);
	// al quadrato: la schiuma al sole è molto più chiara dell'acqua, e anche mezza trasparente uscirebbe bianca piatta
	float copre = max(velata, piena) * smoothstep(0.0, 0.2, q);
	return mix(copre * copre, media, lontano);
}

void fragment() {
	vec3 camera = CAMERA_POSITION_WORLD;
	vec3 punto = v_mondo;
	vec2 piano = v_piano;
	if (!morfa && camera.y > QUOTA_PIEGA) {
		// sulla gonna alzata il punto del mare piatto si ricava dallo sguardo (la piega al contrario)
		vec3 sguardo = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - camera);
		float giu = asin(clamp(-sguardo.y, -1.0, 1.0));
		vec2 piega = mare_piegato(camera.y);
		if (giu < piega.x) {
			giu = piega.x - (piega.x - giu) / piega.y;
			piano = camera.xz + normalize(sguardo.xz) * (camera.y / tan(max(giu, 1e-4)));
			punto = vec3(piano.x, 0.0, piano.y);
		}
	}
	vec3 V = camera - punto;
	float dist = length(V);
	V /= dist;
	vec2 p = piano + origine.xz;
	vec2 dpx = dFdx(piano);
	vec2 dpy = dFdy(piano);
	// metri coperti da un pixel: la media geometrica dei due lati (radente è molto allungato)
	float impronta = sqrt(length(dpx) * length(dpy)) + 0.001;
	vec2 vv = normalize(vento + vec2(1e-4));
	vec2 vt = vec2(-vv.y, vv.x);
	vec2 nel_vento = vec2(dot(p, vv), dot(p, vt));

	// chiazze di vento larghe (chilometri) e medie: il mare non è uguale dappertutto
	vec4 macro = texture(dettagli, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 4300.0);
	// sul telefono le chiazze medie si ricavano dalla stessa lettura
	vec4 medio = vec4(macro.g, macro.b, macro.a, macro.r);
	if (!leggero) {
		medio = texture(dettagli, mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p / 910.0 + 0.37);
	}
	float raffica = smoothstep(0.30, 0.70, macro.b * 0.6 + medio.b * 0.4);
	// le tessere delle onde si leggono in punti storti (onde.gdshaderinc): da quota non si ripetono a griglia
	vec2 p0 = storto0(p);
	vec2 p1 = storto1(p);

	vec4 s0 = leggi_pendenze(pend0, p0 / onde_lato.x, onde_periodo.x, smax_calmo.x, smax_agitato.x, onde_lato.x / 128.0, impronta);
	vec4 s1 = leggi_pendenze(pend1, p1 / onde_lato.y, onde_periodo.y, smax_calmo.y, smax_agitato.y, onde_lato.y / 128.0, impronta);
	// il fondo si rilegge in ogni pixel dentro la mappa (fuori non si legge niente): i vertici lontani sono troppo radi
	vec4 con_apertura = leggi_fondale_e_apertura(p);
	vec3 fondo = con_apertura.xyz;
	// 0 dentro porti e baie (niente risacca, acqua verde e torbida), 1 dove arriva l'onda dal mare
	float aperta = smoothstep(APERTA_DA, APERTA_A, con_apertura.w);
	float porto = 1.0 - smoothstep(PORTO_DA, PORTO_A, con_apertura.w);
	float prof = max(-fondo.x, 0.0);
	vec4 s2 = vec4(0.0, 0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), 0.0);
	if (tre_cascate && impronta < 0.9) {
		s2 = leggi_pendenze(pend2, p1 / onde_lato.z, onde_periodo.z, smax_calmo.z, smax_agitato.z, onde_lato.z / 128.0, impronta);
		s2 = mix(s2, vec4(0.0, 0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), 0.0), smoothstep(0.35, 0.9, impronta));
	} else if (!tre_cascate && impronta < 0.9 && prof > 7.0) {
		// profilo leggero: le increspature sono un solo fotogramma che scorre col vento (una lettura); sul basso si saltano
		vec2 uv = (p1 - vv * tempo_mondo * 0.9) / onde_lato.z;
		vec4 a = texture(pend2, vec3(uv, 0.0));
		vec2 media = (a.xy * 255.0 - 128.0) / 127.0 * mix(smax_calmo.z, smax_agitato.z, tempesta);
		float quanto = smoothstep(0.35, 0.9, impronta);
		s2 = vec4(media * (1.0 - quanto), mix(0.0, mix(m2_calmo.z, m2_agitato.z, tempesta), quanto), 0.0);
	}
	float riparo = smoothstep(0.3, 14.0, prof);
	float vivo = mix(0.75, 1.38, raffica) * mix(0.45, 1.0, riparo);
	float a0 = mix(0.35, 1.0, riparo) * mix(0.85, 1.1, macro.a);

	Scia scia = Scia(0.0, 0.0, 0.0, 0.5, vec2(0.0));
	if (n_scafi > 0) {
		scia = leggi_scie(p, dpx, dpy, impronta);
	}
	if (n_impatti > 0 && all(greaterThan(p, impatti_riquadro.xy)) && all(lessThan(p, impatti_riquadro.zw))) {
		leggi_impatti(scia, p, dpx, dpy, impronta);
	}
	float piatto = 1.0 - 0.5 * scia.liscio;
	vec2 g = s0.xy * a0 + (s1.xy + s2.xy) * vivo * piatto + scia.pendenza;
	float var = s0.z * a0 * a0 + (s1.z + s2.z) * vivo * vivo * piatto * piatto + 0.0008;

	// ---- da vicino: increspature di un palmo che si leggono e scorrono sotto l'aereo (una lettura in più) ----
	// valgono solo dove un pixel copre pochi decimetri: da quota non ci sono, quindi niente brulichio
	float presso_q = (1.0 - smoothstep(VICINO_DA, VICINO_A, impronta)) * smoothstep(2.0, 6.0, prof);
	vec4 minute = vec4(0.5, 0.5, 0.0, 0.0);
	if (presso_q > 0.0) {
		mat2 giro_m = mat2(vec2(0.78, 0.62), vec2(-0.62, 0.78));
		vec2 um = giro_m * (p1 - vv * tempo_mondo * 0.55) / LATO_MINUTE;
		minute = texture(pend2, vec3(um, 0.0));
		vec2 inc = transpose(giro_m) * ((minute.xy * 255.0 - 128.0) / 127.0) * mix(smax_calmo.z, smax_agitato.z, tempesta);
		g += inc * MINUTE_FORZA * presso_q * vivo * piatto * (1.0 - 0.7 * tempesta);
	}

	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float nv = dot(n, V);
	if (nv < 0.04) {   // le facce voltate (onde viste di spalle) non esistono: si ripiega la normale verso chi guarda
		n = normalize(n + V * (0.04 - nv));
		nv = 0.04;
	}
	float sv = sqrt(var);
	float nuvola = sole_tra_nuvole(punto);
	float giorno = 1.0 - smoothstep(0.55, 0.95, copertura);
	vec3 sole = sole_colore * nuvola;
	// sul basso fondale (laguna, sabbia bagnata) e sulla schiuma l'ombra di una nuvola è più mite: non annera
	vec3 sole_mite = sole_colore * mix(1.0 - OMBRA_SUL_BASSO, 1.0, nuvola);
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
	// l'acqua battuta è piena di bollicine: più chiara e verde-azzurra, e la striscia liscia si vede ancora dopo
	diffusa += vec3(0.010, 0.135, 0.130) * (sole * 0.7 + luce_diffusa) * scia.aria * 0.75;
	diffusa += vec3(0.008, 0.046, 0.060) * (sole + luce_diffusa) * scia.liscio;

	vec3 dentro = diffusa;
	if (prof < 45.0) {
		// il raggio rifratto: quanta acqua si attraversa e che punto del fondo si vede
		// (la normale si spiana, di più da lontano, o il fondo si torce come gelatina e fa righe)
		vec3 giu = refract(-V, normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.4 - 0.3 * smoothstep(100.0, 600.0, dist))), 0.75);
		float cammino = prof / max(-giu.y, 0.35);
		vec2 q = p + giu.xz * min(cammino, 40.0);
		// due scale girate in modo diverso e storte dalle chiazze larghe: macchie di 60-300 m, mai in fila
		vec2 torto = (vec2(macro.a, macro.b) - 0.5) * 520.0 + (vec2(medio.a, medio.b) - 0.5) * 110.0;
		vec4 largo = textureGrad(dettagli, (q + torto) / 1730.0, dpx / 1730.0, dpy / 1730.0);
		mat2 giro = mat2(vec2(0.54, 0.84), vec2(-0.84, 0.54));
		vec4 vicino = textureGrad(dettagli, giro * (q + torto * 0.35) / 617.0 + 0.53, giro * dpx / 617.0, giro * dpy / 617.0);
		float pf = prof * clamp(1.0 + (largo.b - 0.5) * 0.45 + (vicino.b - 0.5) * 0.30, 0.6, 1.5);
		cammino *= pf / max(prof, 0.01);
		// sabbia chiara che domina; macchie di corallo e prati, morbide
		float macchie = smoothstep(0.44, 0.80, largo.b * 0.50 + vicino.b * 0.50 + (vicino.a - 0.5) * 0.16 + (fondo.z - 0.35) * 0.40);
		vec3 suolo = SABBIA_FONDO * (0.90 + 0.20 * vicino.a);
		// da vicino (bassa quota) teste di corallo e increspature della sabbia
		float presso = 1.0 - smoothstep(0.12, 0.7, impronta);
		if (presso > 0.0 && !leggero) {
			mat2 giro2 = mat2(vec2(-0.42, 0.91), vec2(-0.91, -0.42));
			vec4 minuto = textureGrad(dettagli, giro2 * (q + torto * 0.04) / 37.0, giro2 * dpx / 37.0, giro2 * dpy / 37.0);
			macchie = clamp(macchie + (smoothstep(0.62, 0.82, minuto.b * 0.55 + minuto.a * 0.45) - 0.15) * presso * (0.25 + 0.55 * macchie), 0.0, 1.0);
			suolo *= 1.0 + (minuto.a - 0.5) * 0.16 * presso;
		}
		float scuro = macchie * mix(0.55, 0.85, fondo.z);
		suolo = mix(suolo, CORALLO * (0.8 + 0.4 * vicino.r), scuro);
		float sott_acqua = max(sole_dir.y, 0.35);
		// il colore che esce dalla laguna è quello dell'acqua, non quello del sole basso: la luce diretta qui perde quasi
		// tutto il giallo e al mattino si rialza un poco (come fa l'occhio), o il turchese diventa verde bosco
		vec3 sole_basso = mix(sole_mite, vec3(dot(sole_mite, vec3(0.30, 0.55, 0.15))), 0.75 * (1.0 - buio))
				* (1.0 + 0.75 * (1.0 - smoothstep(0.20, 0.75, sole_dir.y)) * (1.0 - buio));      // di notte la luna resta azzurra
		vec3 luce = sole_basso * sott_acqua * 0.60 + luce_diffusa * 0.60;
		float reti = 0.0;
		if (caustiche_accese && dist < 900.0 && pf < 12.0) {
			vec2 uc = q / 17.0 + g * 0.35 + (vec2(vicino.a, vicino.b) - 0.5) * 0.6;
			float c1 = textureGrad(dettagli, uc + vec2(tempo_mondo * 0.021, tempo_mondo * 0.013), dpx / 17.0, dpy / 17.0).g;
			if (!leggero) {
				c1 = min(c1, textureGrad(dettagli, uc * 0.77 - vec2(tempo_mondo * 0.017, -tempo_mondo * 0.019) + 0.41, dpx / 22.0, dpy / 22.0).g);
			}
			reti = pow(1.0 - c1, 8.0) * smoothstep(0.15, 1.2, pf) * (1.0 - smoothstep(4.0, 12.0, pf))
					* (1.0 - smoothstep(150.0, 900.0, dist)) * giorno * nuvola;
		}
		reti *= leggero ? 0.55 : 1.0;      // una lettura sola fa righe più regolari: più tenui
		suolo *= luce * (1.0 + reti * 1.3 - 0.08 * step(0.001, reti));
		vec3 passa = exp(-ASSORBE * (cammino * 0.7 + pf * 0.5 / sott_acqua));
		vec3 nel_velo = 1.0 - exp(-ASSORBE * (cammino + pf) * 0.9);
		// anche il colore dell'acqua stessa, sul basso, sente meno l'ombra delle nuvole
		vec3 acqua = diffusa + blu * (sole_mite - sole) * 0.45;
		dentro = suolo * passa + acqua * nel_velo;
		// il colore guida per profondità: acquamarina chiara fino a 3-4 m, turchese da 6 a 10, poi canali blu, senza gradini
		vec3 tinta = mix(ACQUA_RIVA, TURCHESE, smoothstep(3.0, 7.0, pf));
		tinta = mix(tinta, ACQUA_FONDA, smoothstep(9.5, 14.0, pf));
		tinta = mix(tinta, BLU_PASSO, smoothstep(14.0, 28.0, pf));
		// nei porti niente acquamarina da atollo: il fondo è fango
		tinta = mix(tinta, ACQUA_PORTO, porto * 0.8);
		dentro = mix(dentro, ACQUA_PORTO * (sole_basso * 0.4 + luce_diffusa * 0.55), porto * 0.75);
		// il fondo traspare: le macchie scuriscono poco, e sempre meno andando giù
		tinta *= 1.0 - 0.34 * scuro * exp(-pf / 13.0);
		tinta *= (sole_basso * (0.30 + 0.25 * max(sole_dir.y, 0.0)) + luce_diffusa * 0.55) * (1.0 + reti * 0.6);
		dentro = mix(dentro, tinta, 0.82 * smoothstep(0.3, 2.8, pf));
		dentro = mix(dentro, diffusa, smoothstep(26.0, 45.0, prof));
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
		if (spec > 0.004) {
			// le increspature spezzano il riflesso in scintille
			if (spec > 0.01 && impronta < 2.5) {
				float brilla = leggero ? clamp(0.5 + (s2.x + s2.y) * 2.2, 0.0, 1.0) : textureGrad(dettagli, p / 13.0 + 0.19, dpx / 13.0, dpy / 13.0).a;
				spec *= mix(1.0, 0.25 + 1.5 * smoothstep(0.35, 0.75, brilla), 1.0 - smoothstep(0.4, 2.5, impronta));
			}
			// dorato: il colore del sole (col sole basso un filo più giallo e meno blu), mai portato al bianco
			float basso = 1.0 - smoothstep(0.15, 0.45, sole_dir.y);
			vec3 oro = sole * mix(vec3(1.0), vec3(1.0, 1.08, 0.62), basso);
			// sotto, un bagliore compresso che non brucia; sopra, scintille separate: fitte in mezzo e rade ai bordi
			float fondo_luce = spec / (1.0 + spec * mix(1.0, 2.2, basso));
			float lont = smoothstep(0.25, 1.5, impronta);
			float luccica = luccichio(p, dpx, dpy, verso_sole, g, min(spec * 0.45, 0.6));
			col += oro * (fondo_luce + luccica * mix(0.5, 1.5, lont)) * giorno;
		}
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
	float quanta = 0.0;
	if (nata > 0.0 && schiuma_accesa) {
		quanta = clamp(nata * mix(0.8, 1.25, tempesta) * mix(mix(0.35, 0.8, tempesta), 1.25, raffica)
				* mix(porta_schiuma(p), 1.15, tempesta * 0.8), 0.0, 1.0);      // col temporale le creste rompono dappertutto
	}
	float grana = 0.5;      // chiaroscuro dentro la schiuma
	if (quanta > 0.001 && schiuma_accesa) {
		bianca = merletto(uv_sch, quanta, impronta_20) * 0.95;
		grana = fract(s1.w * 3.7 + s0.w * 2.3 + medio.a);
		bianca = max(bianca, smoothstep(0.38, 0.85, quanta) * (0.60 + 0.40 * grana));
	}
	// a pelo d'acqua il bianco pieno sembrerebbe carta: una lettura della trama (punti storti: non si ripete a griglia) lo buca
	if (presso_q > 0.0 && schiuma_accesa) {
		// i filamenti sono lunghi come la cresta (di traverso al vento). Larghi uguali, da 400 m con l'iPhone in piedi ogni ciuffo era un
		// puntino bianco duro
		mat2 cresta = mat2(vec2(vv.x, vt.x * 0.4), vec2(vv.y, vt.y * 0.4)) / LATO_SCHIUMETTE;
		vec4 t = texture(schiuma_trama, cresta * p1);
		float filo = t.r * 0.6 + t.b * 0.4;
		bianca *= mix(1.0, 0.25 + 0.75 * smoothstep(0.20, 0.70, filo), presso_q);
		// col temporale le creste le disegnano già quelle di sopra: qui restano appena
		float ventoso = smoothstep(4.0, 10.0, length(vento)) * 0.75 * (1.0 - 0.7 * tempesta);
		float m = schiumette(filo, s1.w) * ventoso * presso_q * riparo;
		if (m > bianca) {
			bianca = m;
			grana = 0.6;
		}
	}
	// strie di schiuma nel vento, col temporale
	if (tempesta > 0.3) {
		float stria = texture(dettagli, vec2(nel_vento.x / 620.0 - tempo_mondo * 0.02, nel_vento.y / 88.0)).a;
		float stria2 = texture(dettagli, vec2(nel_vento.x / 290.0 - tempo_mondo * 0.035, nel_vento.y / 34.0) + 0.5).a;
		float s = smoothstep(0.55, 0.78, stria * 0.55 + stria2 * 0.45) * smoothstep(0.3, 0.9, tempesta) * riparo;
		if (s > 0.0) {      // fuori dalle strie il merletto non si legge
			bianca = max(bianca, s * (0.20 + 0.45 * merletto(uv_sch * 1.7 + 0.3, 0.55, impronta_20 * 1.7)) * (0.6 + 0.4 * medio.b));
		}
		// dall'alto una cresta rotta non è una lastra bianca, che sembra ghiaccio: è un ciuffo di filamenti tirati nel vento, coi
		// buchi fra l'uno e l'altro, e fra le creste corrono righe lunghe e sottili (a pelo d'acqua bastano le onde e la trama vicina)
		if (camera.y > 90.0) {
			float dall_alto = smoothstep(90.0, 300.0, camera.y) * smoothstep(0.3, 0.7, tempesta) * riparo;
			vec2 storta = (medio.ba - 0.5) * 0.14;
			float ciuffi = texture(schiuma_trama, vec2(nel_vento.x / 105.0, nel_vento.y / 36.0) + storta).g;
			float righe = texture(schiuma_trama, vec2(nel_vento.x / 430.0 - tempo_mondo * 0.004, nel_vento.y / 120.0) + storta * 0.5).g;
			float tiene = smoothstep(0.82 - 0.55 * bianca, 1.16 - 0.55 * bianca, ciuffi);
			float riga = smoothstep(0.62, 0.98, righe) * (0.16 + 0.34 * smoothstep(0.40, 0.65, stria));
			bianca = mix(bianca, max(bianca * (0.12 + 0.88 * tiene), riga), dall_alto);
		}
		// spuma sottile sospesa: l'acqua agitata schiarisce a chiazze
		col = mix(col, (sole * 0.35 + luce_diffusa) * vec3(0.20, 0.33, 0.33), smoothstep(0.45, 0.9, stria) * 0.25 * tempesta * riparo);
	}
	if (!schiuma_accesa) {
		bianca = 0.0;
	}
	float lontano = smoothstep(5.0, 24.0, impronta);
	// barriera: le onde del largo si rompono sul ciglio e la schiuma corre sulla piattaforma, sfumando verso la laguna;
	// più dentro una seconda fila, rada. Tutte e due spezzate e storte, mai righe parallele
	vec3 rompe = vec3(1.0);      // grumi di decine di metri che spezzano frangenti e risacca (solo sulla barriera)
	if (prof < 9.0 && fondo.x < 1.2 && schiuma_accesa) {
		vec2 uv_b = (p - fondale_rettangolo.xy) / fondale_rettangolo.zw;
		vec4 b = textureLod(barriera_mappa, uv_b, 0.0);
		// fuori dalla carta il bordo si ripete e dice «ciglio» dappertutto: le isole attorno avevano la schiuma a macchie su tutto
		// il bassofondo (29/12). Lì basta la risacca lungo la riva
		float largo_m = all(greaterThan(uv_b, vec2(0.0))) && all(lessThan(uv_b, vec2(1.0))) ? b.r * 510.0 : 510.0;
		if (largo_m < 300.0) {
			float sfoca = smoothstep(9.0, 36.0, impronta);
			rompe = vec3(grumo(p / 53.0, sfoca), grumo(p / 67.0 + 19.0, sfoca), grumo(p / 27.0 + 7.0, sfoca));
			vec2 fuori = b.gb * 2.0 - 1.0;                       // verso il mare aperto
			float esposta = 0.60 + 0.40 * smoothstep(-0.7, 0.7, dot(fuori, -vv));
			float zona = esposta * smoothstep(9.0, 4.0, prof) * smoothstep(1.2, -0.4, fondo.x) * (1.0 + 0.4 * tempesta);
			// metri dal ciglio, storti dai grumi: le file serpeggiano
			float d = largo_m + (rompe.z - 0.5) * 30.0 + (medio.a - 0.5) * 22.0;
			// ogni tratto ha il suo tempo; due onde a mezzo periodo, così non c'è mai uno scatto
			float giro = tempo_mondo / 11.0 + medio.b * 2.3 + macro.r * 3.0;
			vec2 onde = fract(vec2(giro, giro + 0.5));
			vec2 nata = smoothstep(vec2(0.0), vec2(0.16), onde) * (1.0 - smoothstep(vec2(0.55), vec2(1.0), onde));
			vec2 corsa = exp(-vec2(max(d - 12.0, 0.0)) / (22.0 + 80.0 * onde)) * nata;
			float tratti = smoothstep(0.24, 0.56, medio.a * 0.55 + rompe.g * 0.45);
			float ciglio = smoothstep(-16.0, 6.0, d);
			float prima_fila = ciglio * max(corsa.x, corsa.y) * (0.22 + 0.78 * tratti) * (0.62 + 0.55 * rompe.r);
			// la seconda: a pezzi corti, più stretta
			float d2 = d + (rompe.g - 0.5) * 70.0 - 16.0 * onde.x;
			float seconda = smoothstep(96.0, 110.0, d2) * exp(-max(d2 - 110.0, 0.0) / 20.0)
					* smoothstep(0.56, 0.80, rompe.z * 0.5 + medio.g * 0.5) * 0.62;
			float q_r = clamp(zona * max(prima_fila * 1.45, seconda), 0.0, 0.96);
			// l'isola della base ovest entra nel riquadro dell'atollo: lì i frangenti finivano di colpo lungo il suo lato
			if (fondale_largo_rettangolo == BATTAGLIA) {
				q_r *= smoothstep(0.0, 700.0, p.x - fondale_rettangolo.x);
			}
			if (q_r > 0.001) {
				bianca = max(bianca, velo_schiuma(p + fuori * onde.x * 6.0, dpx, dpy, 29.0, q_r, impronta, lontano));
			}
		}
	}
	// risacca lungo la riva: l'onda arriva, si rompe, scorre e si ritira
	if (fondo.y < 70.0 && fondo.x > -7.0) {
		vec2 uv_atollo = (p - fondale_rettangolo.xy) / fondale_rettangolo.zw;
		bool battaglia = fondale_largo_rettangolo == BATTAGLIA
				&& (!(all(greaterThan(uv_atollo, vec2(0.0))) && all(lessThan(uv_atollo, vec2(1.0)))) || p.x < fondale_rettangolo.x + 700.0);
		float d = fondo.y + (medio.a - 0.5) * 11.0 + (medio.b - 0.5) * 9.0;
		float fase = fract(d / 27.0 + tempo_mondo / 8.0 + macro.r * 1.3);
		float fronte = pow(1.0 - fase, 3.0) * smoothstep(0.0, 0.05, fase);
		float presso = 1.0 - smoothstep(14.0, 66.0, d);
		float orlo = 1.0 - smoothstep(1.5, 9.0 + 4.0 * sin(tempo_mondo * 0.8 + medio.b * 20.0) + impronta * 1.4, d);
		// sulla barriera, attorno alle teste di corallo, la risacca è a pezzi: non anelli uno dentro l'altro
		float pezzi = smoothstep(0.15, 0.80, rompe.g + 0.20);
		// e mai un orlo continuo: a tratti di decine di metri, e solo dove arriva il mare
		float tratti_riva = smoothstep(0.28, 0.72, rumore2(p / 43.0 + 5.3).x + (medio.a - 0.5) * 0.5);
		pezzi *= aperta * mix(0.30, 1.0, tratti_riva);
		if (battaglia) {
			// viste quasi di taglio le file al largo si schiacciano in righette bianche dritte: restano quelle sulla riva
			fronte *= mix(1.0, mix(0.05, 1.0, smoothstep(0.03, 0.18, V.y)), smoothstep(5.0, 16.0, d));
		}
		float q_c = clamp(max(fronte * presso * 1.7, orlo) * smoothstep(-7.0, -2.5, fondo.x), 0.0, 1.0) * pezzi;
		if (q_c > 0.001 && schiuma_accesa) {
			bianca = max(bianca, velo_schiuma(p + vec2(0.0, fase * 2.5), dpx, dpy, 21.0, q_c, impronta, lontano));
		}
		// l'orlo dell'acqua resta una riga continua, sfrangiata
		bianca = max(bianca, (1.0 - smoothstep(0.5, 4.5 + impronta, d)) * smoothstep(-7.0, -2.5, fondo.x) * (0.45 + 0.35 * medio.a) * pezzi * float(schiuma_accesa));
		// l'ultimo palmo d'acqua lascia vedere la sabbia bagnata
		if (battaglia) {
			// lo stesso verde sabbia del velo che sale sulla spiaggia (oahu.gdshader): fra acqua e terra nessun gradino di colore
			col = mix(col, vec3(0.17, 0.42, 0.36) * (sole_mite * max(sole_dir.y, 0.35) + luce_diffusa), (1.0 - smoothstep(0.1, 2.2, prof)) * 0.72);
		} else {
			col = mix(col, SABBIA * 0.55 * (sole_mite * max(sole_dir.y, 0.2) + luce_diffusa), (1.0 - smoothstep(0.05, 0.9, prof)) * 0.6);
		}
	}
	// scie delle navi
	if (scia.schiuma > bianca) {
		bianca = scia.schiuma;
		grana = scia.grana;
	}

	bianca = clamp(bianca, 0.0, 0.97);
	// la schiuma prende la luce con meno colore di quella diretta: al tramonto è crema, non sabbia
	// (e resta bianca anche sotto una nuvola, o scie e frangenti in ombra diventano veli grigi)
	vec3 sole_bianco = mix(sole_mite, vec3(dot(sole_mite, vec3(0.3, 0.55, 0.15))), 0.45);
	vec3 luce_schiuma = sole_bianco * (0.34 + 0.45 * max(dot(n, sole_dir), 0.0)) * (0.35 + 0.65 * giorno) + luce_diffusa * 0.95;
	col = mix(col, BIANCO_SCHIUMA * luce_schiuma * (0.80 + 0.36 * grana) * (1.0 + 0.45 * tempesta), bianca);
	col += baglio_mare(punto, n, V, g, var, bianca);

	// le ombre delle nuvole al largo (nuvole.gd le segna nel verde): solo dove quelle nuvole si vedono, oltre il raggio
	// sgombro di meteo.gd (15,3-20,7 km). A filo d'acqua il mare è quasi tutto riflesso: si scurisce il colore intero
	if (dist > AL_LARGO.x) {
		vec2 a_terra = punto.xz + origine.xz - sole_dir.xz / max(sole_dir.y, 0.15) * punto.y;
		float passa = texture(nuvole_ombra, (a_terra - nuvole_ombra_rettangolo.xy) / nuvole_ombra_rettangolo.zw).g;
		col *= 1.0 - OMBRA_AL_LARGO * (1.0 - passa) * smoothstep(AL_LARGO.x, AL_LARGO.y, dist) * (1.0 - smoothstep(0.55, 0.9, copertura));
	}
	// in fondo il mare sfuma del tutto nel colore del cielo: l'orizzonte non ha righe
	vec4 aria = leggero ? v_aria : aria_coperta(punto, camera, mare_coperto(dist));
#ifdef NEL_BROWSER
	// l'aria si mette qui: la gradazione vuole il colore finito, se no fra mare e cielo resterebbe un bordo
	ALBEDO = al_motore(gradazione(mix(col, aria.rgb, aria.a)));
	FOG = vec4(0.0);
#else
	ALBEDO = al_motore(col);
	FOG = aria;
#endif
}
