shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
// Aurora Pacific 3D: le scie dritte sull'acqua, le bolle di un siluro e il taglio di un periscopio (vedi scie_mare.gd).
// Una scia = un'istanza: una striscia lunga che lo shader stende fra la testa e la coda a partire dal solo `tempo_mondo`.
// Galleggia sulle stesse onde del mare e legge la stessa trama di schiuma.
//   colonna 0 = da dove a dove corre: verso (x, z) e velocità in m/s    colonna 1 = (ritardo delle bolle, larga alla nascita, larga alla fine)
//   colonna 2 = (secondi che resta, quanto è bianca, seme)              colonna 3 = dove comincia, in coordinate VERE
//   CUSTOM = (partita a, finita a), due numeri per ora: vedi sedici_bit.gdshaderinc
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"
#include "res://effetti/sedici_bit.gdshaderinc"
#include "res://oceano/onde.gdshaderinc"

uniform sampler2D schiuma_trama : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool onde = false;               // falso finché il mare non c'è: la scia sta piatta a quota zero
uniform float tratti = 192.0;            // suddivisioni della maglia nel verso della corsa

const vec3 BIANCO = vec3(0.80, 0.84, 0.86);     // come BIANCO_SCHIUMA del mare

varying vec2 v_piano;        // punto prima dello spostamento, nella scena
varying vec3 v_lungo;        // di lato -1..1, età 0..1, metri dalla testa
varying flat vec3 v_dati;    // quanto è bianca, seme, quanto resta se è più sottile di un pixel
varying flat vec3 v_cielo;
varying vec3 v_sole;
varying vec4 v_aria;

void vertex() {
	vec2 verso = MODEL_MATRIX[0].xy;
	float v = MODEL_MATRIX[0].z, ritardo = MODEL_MATRIX[1].x, resta = MODEL_MATRIX[2].x;
	float partita = ora_di(INSTANCE_CUSTOM.xy);
	float passati = min(tempo_mondo - ritardo, ora_di(INSTANCE_CUSTOM.zw)) - partita;
	float testa = v * passati;
	float coda = max(v * (tempo_mondo - ritardo - resta - partita), 0.0);
	if (v <= 0.0 || testa <= coda) {
		VERTEX = vec3(0.0, -1.0e6, 0.0);
	} else {
		// i vertici stanno fermi sull'acqua e si aggiungono in testa: se scorressero, la striscia tremerebbe sulle onde
		float passo = v * resta / (tratti - 1.0);
		float i = floor(UV.y * tratti + 0.5);
		float s = i < 0.5 ? testa : clamp((ceil(testa / passo) - i) * passo, coda, testa);
		float eta = clamp((tempo_mondo - ritardo - partita - s / v) / resta, 0.0, 1.0);
		float lato = UV.x * 2.0 - 1.0;
		vec2 fianco = vec2(-verso.y, verso.x);
		float seme = MODEL_MATRIX[2].z;
		// dritta, non tirata con la riga
		float storta = (sin(s * 0.061 + seme * 40.0) + 0.6 * sin(s * 0.023 + seme * 17.0)) * 0.22 * MODEL_MATRIX[1].y;
		vec2 asse = MODEL_MATRIX[3].xz + verso * s + fianco * storta + vento * 0.012 * eta * resta;
		vec3 occhio = CAMERA_POSITION_WORLD;
		float dist = length(asse - origine.xz - occhio.xz);
		float larga = mix(MODEL_MATRIX[1].y, MODEL_MATRIX[1].z, pow(eta, 0.45)) * 0.5 * smoothstep(0.0, MODEL_MATRIX[1].y * 3.0, testa - s + 0.3);
		// mai più sottile di due pixel (il bordo sfuma, quindi se ne disegnano quattro): da lontano resta un filo, più tenue
		float px = 2.0 * length(vec2(dist, occhio.y)) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		// (guardata di taglio una striscia di traverso si schiaccia: conta quanto è alta sullo schermo, non sull'acqua)
		vec2 sguardo = (asse - origine.xz - occhio.xz) / max(dist, 1e-3);
		float punta = dot(fianco, sguardo), radente = occhio.y / max(length(vec2(dist, occhio.y)), 1e-3);
		float schiaccia = sqrt(max(1.0 - punta * punta, 0.0) + punta * punta * radente * radente);
		float disegnata = max(larga, min(px * 2.1 / max(schiaccia, 0.02), larga * 8.0 + px * 2.1));
		vec2 vero = asse + fianco * lato * disegnata;
		v_piano = vero - origine.xz;
		vec3 su = vec3(0.0);
		if (onde) {
			su = onda_totale(vero, dist, ampiezze(max(-leggi_fondale(vero).x, 0.0), dist));
		}
		vec3 p = vec3(v_piano.x, 0.0, v_piano.y) + su;
		vec3 n = occhio - p;
		VERTEX = p + n * clamp(0.004 + 0.35 / max(length(n), 1.0), 0.0, 0.08);
		v_lungo = vec3(lato, eta, testa - s);
		v_dati = vec3(MODEL_MATRIX[2].y, seme, 1.0);
		v_dati.z = clamp(larga / disegnata * 2.4, 0.62, 1.0);
	}
	v_cielo = (cielo_colore(vec3(0.0, 1.0, 0.0)) + cielo_colore(normalize(vec3(0.3, 0.25, 0.3)))) * 0.5;
	v_sole = sole_colore * mix(0.62, 1.0, sole_tra_nuvole(VERTEX));      // come nel mare: all'ombra di una nuvola la schiuma resta bianca
	v_aria = aria_verso(VERTEX, CAMERA_POSITION_WORLD);
}

void fragment() {
	float x = abs(v_lungo.x), f = v_lungo.y;
	vec2 p = v_piano + origine.xz;
	vec2 dx = dFdx(v_piano), dy = dFdy(v_piano);
	float impronta = sqrt(length(dx) * length(dy)) + 0.001;
	vec4 larga = textureGrad(schiuma_trama, p / 31.0 + v_dati.y, dx / 31.0, dy / 31.0);
	vec4 fine = textureGrad(schiuma_trama, p / 7.0, dx / 7.0, dy / 7.0);
	// il bordo lo mangia la trama; invecchiando la striscia si apre in chiazze e poi in filamenti
	float dentro = 1.0 - smoothstep(0.25, 1.0, x + (larga.r - 0.5) * 0.7);
	float quanta = dentro * v_dati.x * mix(1.0, 0.62, smoothstep(0.0, 0.5, f)) * (1.0 - smoothstep(0.45, 1.0, f));
	float filo = clamp((fine.r * 0.60 + fine.g * 0.22 + larga.g * 0.18 - 0.5) * 1.5 + 0.5, 0.0, 1.0);
	float bianca = smoothstep(0.98 - quanta, 1.48 - quanta * 0.75, filo + 0.10) * smoothstep(0.0, 0.25, quanta);
	bianca = max(bianca, smoothstep(0.40, 0.90, quanta) * (0.45 + 0.55 * filo));
	bianca = mix(bianca, quanta * (0.42 + 0.55 * quanta), smoothstep(1.0, 6.0, impronta)) * 0.92;
	// sotto, l'acqua piena di bolle: un chiarore verde azzurro che dura più della schiuma
	float bolle = dentro * v_dati.x * (1.0 - smoothstep(0.30, 1.0, f)) * 0.55 * (0.7 + 0.6 * larga.r);
	float giorno = 1.0 - smoothstep(0.55, 0.95, copertura);
	vec3 sole_bianco = mix(v_sole, vec3(dot(v_sole, vec3(0.3, 0.55, 0.15))), 0.45);
	vec3 schiuma = BIANCO * (sole_bianco * (0.34 + 0.45 * max(sole_dir.y, 0.0)) * (0.35 + 0.65 * giorno) + v_cielo * 0.95) * (0.80 + 0.36 * filo);
	vec3 sotto = vec3(0.060, 0.265, 0.285) * (v_sole * (0.25 + 0.35 * max(sole_dir.y, 0.0)) + v_cielo * 0.8);
	float a = bianca + bolle * (1.0 - bianca);
	ALBEDO = mix(sotto, schiuma, bianca / max(a, 1e-4));
	ALPHA = a * v_dati.z;
	FOG = v_aria;
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_cielo * 0.12);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
