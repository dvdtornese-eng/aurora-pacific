// Il sole guardato in faccia: quadrati in coordinate dello schermo (MultiMesh, un solo disegno) sommati a tutto il mondo, sotto
// l'interfaccia. Il primo è il sole nell'obiettivo: bagliore, velo caldo e raggi lunghi e irregolari che vengono verso chi guarda,
// più lunghi e aperti quando il sole è al centro. Gli altri sono i riflessi delle lenti, lungo la linea fra il sole e il centro.
// Nessuna texture e nessuna lettura di schermo o di profondità: se il sole è coperto lo dice cielo/abbaglio.gd (`forza`).
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform float forza = 0.0;      // ora, tempo, coperto e quanto è in vista
uniform float centrato = 0.0;   // 1 = lo si guarda dritto
uniform float riflessi = 0.0;   // quanto si vedono i riflessi: solo col sole inquadrato o quasi

varying vec2 p;                 // dal centro del quadrato: in mezze altezze di schermo (sole) o -1..1 (riflessi)
varying flat int parte;
varying flat float peso;
varying flat float sporge;     // 0 = sole inquadrato, 1 = un poco fuori

void vertex() {
	parte = INSTANCE_ID;
	vec3 v = mat3(VIEW_MATRIX) * sole_dir;
	float scala = abs(PROJECTION_MATRIX[1][1]);
	float largo = scala / PROJECTION_MATRIX[0][0];
	// il sole sullo schermo, in mezze altezze; fuori dal bordo resta poco oltre, così velo e raggi entrano (gemella di Abbaglio.posa)
	vec2 d = normalize(v.xy + vec2(1e-6, 0.0));
	float bordo = min(largo / max(abs(d.x), 1e-4), 1.0 / max(abs(d.y), 1e-4));
	float angolo = acos(clamp(-v.z, -1.0, 1.0));
	float fuori = degrees(angolo - atan(bordo / scala));
	vec2 sole = d * (fuori > 0.0 ? bordo + 0.18 * min(fuori / 25.0, 1.0) : tan(angolo) * scala);
	vec2 dove = sole;
	sporge = smoothstep(0.0, 6.0, fuori);
	float mezzo = mix(1.5, 1.9, centrato);
	peso = 1.0;
	if (parte > 0) {
		// lungo la linea sole-centro: di qua e di là dal centro
		const float LUNGO[5] = {0.58, 0.27, -0.22, -0.52, -0.92};
		const float GRANDE[5] = {0.055, 0.115, 0.045, 0.165, 0.250};
		dove = sole * LUNGO[parte - 1];
		mezzo = GRANDE[parte - 1];
		// col sole in mezzo i riflessi gli starebbero addosso
		peso = riflessi * smoothstep(0.08, 0.55, length(sole));
	}
	p = VERTEX.xy * (parte == 0 ? mezzo : 1.0);
	vec2 punto = dove + VERTEX.xy * mezzo;
	POSITION = forza * peso > 0.0 ? vec4(punto.x / largo, punto.y * sign(PROJECTION_MATRIX[1][1]), 0.5, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	vec3 sole = sole_colore / max(max(sole_colore.r, sole_colore.g), max(sole_colore.b, 1e-3));
	vec3 tinta;
	float q;                    // quanto si somma, sul colore dello schermo
	if (parte == 0) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float t = tempo_mondo;
		// col sole fuori raggi e velo si allargano e si rinforzano, per entrare nell'inquadratura
		float lungo = mix(mix(0.60, 1.55, centrato), 1.45, sporge);
		// fasci larghi di lunghezze diverse, con un respiro lentissimo, e filamenti più fitti e corti
		float fascio = max(sin(a * 7.0 + 1.3 + 0.35 * sin(t * 0.11)) * 0.55 + sin(a * 12.0 - 2.1 - t * 0.019) * 0.45, 0.0);
		float fino = max(sin(a * 31.0 + t * 0.043) * sin(a * 17.0 + 0.7 - t * 0.027), 0.0);
		float fin_dove = lungo * (0.68 + 0.32 * sin(a * 3.0 + 4.0 + t * 0.07) * sin(a * 5.0 + 1.0));
		float coda = max(1.0 - r / fin_dove, 0.0);
		float corta = max(1.0 - r / (fin_dove * 0.62), 0.0);
		float raggi = (fascio * coda * coda * mix(mix(0.36, 0.34, centrato), 0.46, sporge) + fino * fino * corta * 0.22) * smoothstep(0.015, 0.11, r);
		float cuore = exp(-r * 17.0) * 0.70 + exp(-r * 5.0) * 0.16;
		float velo = exp(-r * r * mix(1.6, 1.5, centrato)) * mix(mix(0.085, 0.095, centrato), 0.16, sporge);
		float orlo = 1.0 - smoothstep(0.75, 1.0, r / mix(1.5, 1.9, centrato));
		tinta = mix(sole, vec3(1.0, 0.93, 0.80), 0.55);
		q = (cuore + velo + raggi) * orlo;
	} else {
		const vec3 TINTE[5] = {vec3(1.0, 0.72, 0.42), vec3(0.45, 0.85, 0.70), vec3(0.95, 0.90, 0.70), vec3(0.55, 0.62, 1.0),
				vec3(0.90, 0.55, 0.75)};
		const float FORZE[5] = {0.130, 0.085, 0.150, 0.085, 0.065};
		// tondi ed esagoni (le lamelle del diaframma), morbidi e con l'orlo appena più chiaro
		vec2 h = abs(p);
		float r = parte == 2 || parte == 4 ? max(h.x * 0.866 + h.y * 0.5, h.y) / 0.92 : length(p);
		float corpo = (1.0 - smoothstep(0.72, 1.0, r)) * (0.55 + 0.45 * smoothstep(0.25, 0.85, r));
		tinta = TINTE[parte - 1];
		q = corpo * FORZE[parte - 1];
	}
	q *= forza * peso;
#ifndef NEL_BROWSER
	q *= q;             // i renderer in luce lineare sommano prima della curva dello schermo
#endif
	ALBEDO = al_motore(tinta) * q;
}
