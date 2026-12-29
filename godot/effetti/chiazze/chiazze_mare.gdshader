shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
// Aurora Pacific 3D: ciò che resta sull'acqua dopo uno scoppio o un tuffo, schiuma o carburante (vedi chiazze.gd).
// La maglia si muove con le stesse onde del mare e legge la stessa trama di schiuma, quindi galleggia e ha lo stesso bianco.
// La colonna 3 dell'istanza è il centro in coordinate VERE, la 0 il raggio; CUSTOM = (nata in due numeri, durata, quanto olio).
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"
#include "res://effetti/sedici_bit.gdshaderinc"
#include "res://oceano/onde.gdshaderinc"

uniform sampler2D schiuma_trama : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool onde = false;               // falso finché il mare non c'è: la chiazza sta piatta a quota zero

const vec3 BIANCO = vec3(0.80, 0.84, 0.86);     // come BIANCO_SCHIUMA del mare

varying vec2 v_lato;     // -1..1 nella chiazza
varying vec2 v_piano;    // punto prima dello spostamento, nella scena
varying flat vec4 v_dati;  // età della schiuma 0..1, olio, seme, età del carburante 0..1
varying flat vec3 v_cielo;
varying vec3 v_sole;
varying vec4 v_aria;

void vertex() {
	float eta = tempo_mondo - ora_di(INSTANCE_CUSTOM.xy);
	float f = eta / max(INSTANCE_CUSTOM.z, 0.01);
	vec3 centro = MODEL_MATRIX[3].xyz;
	float seme = fract(dot(centro.xz, vec2(0.0137, 0.0291)));      // il caso viene dal posto: nel replay la chiazza è la stessa
	float pieno = length(MODEL_MATRIX[0].xyz);
	v_lato = UV * 2.0 - 1.0;
	if (f < 0.0 || f >= 1.0 || pieno <= 0.0) {
		VERTEX = vec3(0.0, -1.0e6, 0.0);
	} else {
		// si allarga in fretta, poi piano, e va un po' col vento
		float r = pieno * (0.35 + 0.65 * (1.0 - exp(-eta * 0.9)) + 0.22 * f);
		vec2 vero = centro.xz + v_lato * r + vento * 0.012 * eta;
		vec3 occhio = CAMERA_POSITION_WORLD;
		v_piano = vero - origine.xz;
		vec3 s = vec3(0.0);
		if (onde) {
			float dist = length(v_piano - occhio.xz);
			s = onda_totale(vero, dist, ampiezze(max(-leggi_fondale(vero).x, 0.0), dist));
		}
		vec3 p = vec3(v_piano.x, 0.0, v_piano.y) + s;
		// un filo più vicina all'occhio lungo lo sguardo: sullo schermo non si sposta, ma sta sempre sopra il mare
		vec3 verso = occhio - p;
		VERTEX = p + verso * clamp(0.004 + 0.35 / max(length(verso), 1.0), 0.0, 0.08);
	}
	// il carburante resta minuti, la schiuma no
	v_dati = vec4(clamp(eta / min(max(INSTANCE_CUSTOM.z, 0.01), 45.0), 0.0, 1.0), INSTANCE_CUSTOM.w, seme, clamp(f, 0.0, 1.0));
	v_cielo = (cielo_colore(vec3(0.0, 1.0, 0.0)) + cielo_colore(normalize(vec3(0.3, 0.25, 0.3)))) * 0.5;
	v_sole = sole_colore * mix(0.62, 1.0, sole_tra_nuvole(VERTEX));      // come nel mare: all'ombra di una nuvola la schiuma resta bianca
	v_aria = aria_verso(VERTEX, CAMERA_POSITION_WORLD);
}

void fragment() {
	float f = v_dati.x, seme = v_dati.z;
	float r = length(v_lato);
	mat2 giro = mat2(vec2(cos(seme * 6.283), sin(seme * 6.283)), vec2(-sin(seme * 6.283), cos(seme * 6.283)));
	vec2 p = giro * (v_piano + origine.xz);
	vec2 dx = giro * dFdx(v_piano), dy = giro * dFdy(v_piano);
	float impronta = sqrt(length(dx) * length(dy)) + 0.001;
	vec4 larga = textureGrad(schiuma_trama, p / 47.0 + seme, dx / 47.0, dy / 47.0);
	vec4 fine = textureGrad(schiuma_trama, p / 11.0, dx / 11.0, dy / 11.0);
	// il bordo non è mai un cerchio: la trama larga lo mangia
	float dentro = r + (larga.r - 0.5) * 0.45;
	float disco = 1.0 - smoothstep(0.30, 0.95, dentro);
	// all'inizio è densa in mezzo; poi si apre dal centro, resta un anello rado e infine qualche filamento
	float aperta = mix(1.0, smoothstep(-0.10, 0.70, dentro), smoothstep(0.08, 0.50, f));
	float quanta = disco * aperta * mix(0.96, 0.50, smoothstep(0.0, 0.35, f)) * (1.0 - smoothstep(0.25, 1.0, f));
	// filamenti: la trama si vede sempre, anche dove la schiuma è tanta; mai lastre bianche con il bordo netto
	float filo = clamp((fine.r * 0.60 + fine.g * 0.22 + larga.g * 0.18 - 0.5) * 1.5 + 0.5, 0.0, 1.0);
	float bianca = smoothstep(0.98 - quanta, 1.48 - quanta * 0.75, filo + 0.10) * smoothstep(0.0, 0.25, quanta);
	bianca = max(bianca, smoothstep(0.62, 1.0, quanta) * (0.35 + 0.55 * filo));
	bianca = mix(bianca, quanta * (0.15 + 0.45 * quanta), smoothstep(4.0, 18.0, impronta)) * 0.92;
	// sotto la schiuma l'acqua è piena di bolle: un chiarore verde azzurro, morbido, che dura di più
	float bolle = disco * (1.0 - smoothstep(0.35, 1.0, f)) * 0.50 * (0.75 + 0.5 * larga.r) * (1.0 - 0.8 * v_dati.y);
	float giorno = 1.0 - smoothstep(0.55, 0.95, copertura);
	vec3 sole_bianco = mix(v_sole, vec3(dot(v_sole, vec3(0.3, 0.55, 0.15))), 0.80);      // la schiuma resta bianca anche all'alba: con metà della tinta del sole diventava viola
	vec3 schiuma = BIANCO * (sole_bianco * (0.22 + 0.24 * max(sole_dir.y, 0.0)) * (0.35 + 0.65 * giorno) + mix(v_cielo, vec3(dot(v_cielo, vec3(0.3, 0.55, 0.15))), 0.5) * 1.15) * (0.62 + 0.60 * filo);
	// il carburante: una pellicola scura che spegne le onde piccole, con un'ombra di colori sul bordo
	float olio = v_dati.y * disco * (1.0 - smoothstep(0.75, 1.0, v_dati.w)) * smoothstep(0.0, 0.10, v_dati.w) * 0.62;
	vec3 nero = vec3(0.010, 0.012, 0.012) * (v_sole + v_cielo) + v_cielo * (0.05 + 0.05 * cos(vec3(0.0, 2.1, 4.2) + dentro * 21.0 + larga.g * 9.0));
	vec3 sotto = mix(vec3(0.045, 0.235, 0.260) * (v_sole * (0.25 + 0.35 * max(sole_dir.y, 0.0)) + v_cielo * 0.8), nero, clamp(olio / max(olio + bolle, 1e-4), 0.0, 1.0));
	float velo = max(bolle, olio);
	float a = bianca + velo * (1.0 - bianca);
	ALBEDO = mix(sotto, schiuma, bianca / max(a, 1e-4));
	ALPHA = a;
	FOG = v_aria;
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_cielo * 0.12);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
