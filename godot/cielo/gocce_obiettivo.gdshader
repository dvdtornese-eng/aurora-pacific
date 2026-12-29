// Le goccioline sulla visuale quando piove (richiesta di Davide del 23/12): in cabina e fuori. Una chiamata con pochi quadratini
// piccoli, niente lettura dello schermo: ogni goccia batte, resta un momento, poi (le grosse) scivola lasciando il filo.
// Tutto dipende da `tempo` (quello del mondo: in pausa le gocce stanno ferme) e dal seme in `VERTEX`; `UV` = angolo.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 schermo = vec2(844.0, 390.0);
uniform float tempo = 0.0;
uniform float quanta : hint_range(0.0, 1.0) = 1.0;     // parte delle gocce presenti: quanto piove
uniform float fuga = 0.0;                              // 0..1: in volo veloce l'acqua scappa verso i lati e in basso
uniform vec3 tinta = vec3(0.75, 0.79, 0.84);

varying vec2 p;                  // coordinate in raggi: x di traverso, y lungo la discesa (la coda sta sopra, negativa)
varying flat float vita;
varying flat float coda;         // lunghezza del filo, in raggi
varying flat vec2 forma;         // quanto è allungata e da che parte è storta: nessuna goccia è un cerchio perfetto

float caso(float a) {
	return fract(sin(a * 12.9898) * 43758.5453);
}

void vertex() {
	float n = VERTEX.x * 97.0 + VERTEX.y * 13.0;
	float giri = tempo / mix(2.4, 5.6, caso(n + 1.0)) + caso(n + 2.0);
	float ciclo = mod(floor(giri), 613.0);
	float f = fract(giri);
	float lato = min(schermo.x, schermo.y);
	vec2 dove = vec2(caso(n + ciclo * 7.13), caso(n + 3.0 + ciclo * 3.71)) * schermo;
	float misura = caso(n + 5.0 + ciclo * 1.31);
	float r = lato * mix(0.009, 0.024, misura * misura);
	float s = max(f - mix(0.45, 0.2, caso(n + 9.0)), 0.0);
	float corsa = step(0.55, misura) * s * s * lato * 0.8 + fuga * f * lato * 0.22;
	vec2 lungo = normalize(vec2((dove.x / schermo.x - 0.5) * (0.3 + 1.4 * fuga), 1.0));
	coda = min(corsa / r, 7.0);
	forma = vec2(mix(0.68, 1.0, caso(n + 7.0 + ciclo)), caso(n + 8.0 + ciclo * 2.3) * 6.28);
	vita = caso(n + 4.0) < quanta ? smoothstep(0.0, 0.03, f) * (1.0 - smoothstep(0.78, 1.0, f)) : 0.0;
	p = vec2(UV.x * 1.2, mix(1.3, -(1.3 + coda), UV.y));
	vec2 largo = vec2(lungo.y, -lungo.x);
	VERTEX = vita > 0.0 ? dove + lungo * corsa + (largo * p.x + lungo * p.y) * r : vec2(-10.0);
}

void fragment() {
	vec2 q = vec2(p.x, p.y * forma.x);
	float giro = atan(q.y, q.x + 0.0001);
	float d = length(q) * (1.0 + 0.09 * sin(2.0 * giro + forma.y) + 0.05 * sin(3.0 * giro - forma.y * 1.7));
	float corpo = 1.0 - smoothstep(0.86, 1.0, d);
	// l'acqua capovolge quello che ha dietro: orlo scuro in alto, chiaro in basso, e un punto di luce
	float orlo = smoothstep(0.5, 0.95, d) * corpo;
	float basso = smoothstep(-0.3, 0.7, q.y);
	float luccica = 1.0 - smoothstep(0.05, 0.24, length(q - vec2(-0.32, -0.4)));
	vec3 colore = mix(tinta * 0.9, tinta * 0.3, orlo * (1.0 - basso));
	colore = mix(colore, vec3(1.0), clamp(orlo * basso * 0.75 + luccica, 0.0, 1.0));
	float alfa = corpo * clamp(0.13 + 0.55 * orlo + 0.55 * luccica, 0.0, 0.85);
	float lunga = clamp((-p.y - 0.8) / (coda + 0.5), 0.0, 1.0);
	float filo = step(p.y, -0.8) * step(0.2, coda) * (1.0 - smoothstep(0.08, 0.4, abs(p.x) * (1.0 + lunga))) * (1.0 - lunga) * 0.45;
	if (filo > alfa) {
		colore = mix(tinta, vec3(1.0), 0.35);
		alfa = filo;
	}
	COLOR = vec4(colore, alfa * vita);
}
