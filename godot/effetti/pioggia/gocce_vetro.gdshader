shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Aurora Pacific 3D: la pioggia sul vetro della cabina, vista da dentro (vedi gocce_vetro.gd). Si mette sopra il vetro del modello.
// Ogni goccia è una lente che capovolge ciò che sta dietro: chiara sotto (il cielo), scura sopra (il mare), con il bordo buio. Niente
// lettura dello schermo: i due colori vengono dal cielo. Le gocce piccole stanno ferme e tremano; quelle grosse corrono via col vento.
#include "res://comune/aria.gdshaderinc"

uniform float umido = 0.0;             // 0 asciutto, 1 sotto il rovescio
uniform float svelto = 0.6;            // 0 fermi, 1 in picchiata: più si corre più l'acqua si stira
uniform float corsa = 0.0;             // quanta strada hanno già fatto (si somma fuori: la velocità cambia)

varying vec3 posto;                    // sul modello, metri: prua verso -z
varying vec3 su;                       // colore di ciò che la goccia mostra in basso (il cielo) e in alto (il mare)
varying vec3 giu;

void vertex() {
	posto = VERTEX;
	su = cielo_colore(normalize(vec3(-VIEW_MATRIX[0].z, 0.45, -VIEW_MATRIX[2].z))) * 1.15 + sole_colore * 0.02;
	giu = su * vec3(0.34, 0.40, 0.44);
}

vec3 caso(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yxz + 33.33);
	return fract((a.xxy + a.yzz) * a.zyx);
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i).x, caso(i + vec2(1.0, 0.0)).x, f.x), mix(caso(i + vec2(0.0, 1.0)).x, caso(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// una goccia: ritorna (pendenza x, pendenza y, quanto copre). Mai un'ellisse perfetta: `storta` ne sposta l'orlo
vec3 goccia(vec2 q, float storta) {
	return vec3(q, 1.0 - smoothstep(0.62, 1.0, dot(q, q) + (storta - 0.5) * 0.9));
}

void fragment() {
	// il vetro steso: di traverso (l'arco attorno all'asse dell'aereo) e lungo la corrente
	vec2 u = vec2(atan(posto.x, max(posto.y - 0.35, 0.05)) * 0.42, posto.z);
	float storta = grana(u * 310.0) * 0.6 + grana(u * 120.0) * 0.4;
	vec3 g = vec3(0.0);
	// spruzzi fini: battono, tremano, il vento li stira e li porta via
	for (int i = 0; i < 2; i++) {
		vec2 lato = (i == 0 ? vec2(0.0085, 0.012) : vec2(0.017, 0.030)) * vec2(1.0, 1.0 + 1.6 * svelto);
		vec2 c = u / lato;
		c.y += caso(vec2(floor(c.x), float(i) * 31.0)).x * 9.0;      // le file sfalsate: niente griglia
		vec2 cella = floor(c);
		vec3 h = caso(cella + float(i) * 57.0);
		float giro = tempo_mondo * (0.35 + 0.9 * h.z) * (0.4 + 0.6 * svelto) + h.x * 9.0;
		vec3 h2 = caso(cella + floor(giro) * 13.7 + float(i) * 91.0);
		float eta = fract(giro);
		float r = (0.10 + 0.30 * h2.x * h2.x) * smoothstep(0.0, 0.04, eta) * (1.0 - smoothstep(0.55, 1.0, eta)) + 1e-4;
		vec2 centro = vec2(0.5) + (h2.xy - 0.5) * 0.5 + vec2(0.0, eta * eta * 0.30 * svelto);
		vec3 n = goccia((fract(c) - centro) / vec2(r, r * (1.0 + 0.5 * svelto)), storta);
		n.z *= step(h2.z, umido * (i == 0 ? 0.62 : 0.34)) * smoothstep(0.03, 0.08, r);
		g = n.z > g.z ? n : g;
	}
	// rivoli: gocce grosse che corrono all'indietro serpeggiando e lasciano la scia bagnata

	for (int i = 0; i < 2; i++) {
		vec2 passo = i == 0 ? vec2(0.028, 0.34) : vec2(0.043, 0.52);
		float cx = u.x / passo.x + float(i) * 0.37, colonna = floor(cx);
		vec3 h = caso(vec2(colonna, 7.0 + float(i) * 19.0));
		float y = (u.y - corsa * (0.55 + 0.9 * h.x)) / passo.y + h.y * 11.0;
		vec3 h3 = caso(vec2(colonna, floor(y) + float(i) * 3.0));
		float serpe = 0.5 + (h3.y - 0.5) * 0.35 + 0.13 * sin(u.y * 26.0 + h3.x * 40.0) + 0.07 * sin(u.y * 71.0 + h3.y * 30.0);
		float dietro = 1.0 - fract(y);                               // 0 = davanti alla testa, poi la scia verso prua
		float x = (fract(cx) - serpe) * passo.x, grossa = 0.0028 + 0.0026 * h3.x;
		float c_e = step(h3.z, umido * 0.85);
		vec3 testa = goccia(vec2(x / grossa, (dietro - 0.08) * passo.y / (grossa * (1.5 + 1.8 * svelto))), storta);
		testa.z *= c_e;
		g = testa.z > g.z ? testa : g;
		// la scia si assottiglia e si spezza in perle
		float largo = grossa * 0.62 * (1.0 - dietro) * (0.55 + 0.9 * storta);
		float scia = smoothstep(largo, largo * 0.35, abs(x)) * smoothstep(0.07, 0.10, dietro) * c_e * smoothstep(0.95, 0.45, dietro);
		scia *= mix(1.0, step(0.42, grana(vec2(colonna * 3.0, u.y * 95.0))), smoothstep(0.25, 0.7, dietro));
		if (scia > 0.0 && scia * 0.8 > g.z) {
			g = vec3(x / max(largo, 1e-4), -0.2, scia * 0.8);
		}
	}
	// la lente: capovolta sopra e sotto, buia sull'orlo, col puntino di luce
	float orlo = smoothstep(0.30, 1.0, dot(g.xy, g.xy));
	vec3 colore = mix(su, giu, smoothstep(-0.70, 0.80, -g.y)) * (1.0 - 0.45 * orlo);
	colore += su * 0.9 * (1.0 - smoothstep(0.0, 0.12, length(g.xy - vec2(-0.30, 0.38))));
	float copre = g.z * 0.66 + umido * 0.03;
	ALBEDO = al_motore(min(mix(su * 0.9, colore, step(0.01, g.z)), vec3(2.0)));
	ALPHA = clamp(copre, 0.0, 0.9);
}
