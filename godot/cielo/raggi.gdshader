// Raggi crepuscolari e striscia anamorfica: due quadrati (MultiMesh, un solo disegno) sommati al cielo.
// Il secondo è la striscia dell'obiettivo da cinema: una riga di luce azzurrina centrata sul sole, sempre orizzontale SULLO
// SCHERMO, che si spegne verso il bordo e sparisce col sole fuori inquadratura.
// Il primo sono i raggi: la luce del sole che passa fra le nuvole lontane, resa visibile dalla foschia. Sono strisce che escono dal sole, come in prospettiva si vedono i raggi
// veri; dove stanno lo dicono le nuvole (cielo/raggi.gd riempie `luce`, uno spicchio ogni 5,6 gradi attorno al sole).
// Nessuna texture e nessuna lettura di schermo. Sta a 15 km, davanti alle sole nuvole lontane (che si disegnano dopo e lo
// coprono): aerei, navi e mare vicino lo nascondono con la profondità.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

#define SPICCHI 64
uniform float luce[SPICCHI];      // 0..1 per spicchio, da «sopra il sole» in senso orario
uniform float forza = 0.0;        // ora, coperto e tempesta: quanto si vedono
uniform float apertura = 0.5;     // tangente del raggio dell'effetto attorno al sole
uniform float sopra = 0.2;        // fin dove sale il quadrato oltre il sole, in parte dell'apertura
uniform float striscia = 0.0;     // quanto si somma la striscia: ora, coperto e tempesta, anche senza nuvole
const float DISTANZA = 15000.0;
const vec2 MEZZA = vec2(0.5, 0.030);      // mezza larghezza e mezza altezza in coordinate dello schermo (-1..1)
const vec3 FREDDO = vec3(0.50, 0.70, 1.0);

varying vec2 p;                   // nel piano davanti al sole: 1 = il bordo dell'effetto
varying float alto;               // altezza dello sguardo (seno)
varying flat int parte;           // 0 i raggi, 1 la striscia
varying float velata;             // quanto la striscia si vede: meno verso il bordo dello schermo

void vertex() {
	parte = INSTANCE_ID;
	// un quadrato spento finisce fuori dallo schermo e non costa niente
	vec4 fuori = vec4(2.0, 2.0, 2.0, 1.0);
	if (parte == 1) {
		vec3 nella_vista = mat3(VIEW_MATRIX) * sole_dir;
		vec4 c = PROJECTION_MATRIX * vec4(nella_vista * DISTANZA, 1.0);
		vec2 dove = c.xy / max(c.w, 1e-3);
		velata = nella_vista.z < 0.0 ? 1.0 - smoothstep(0.65, 1.0, max(abs(dove.x), abs(dove.y))) : 0.0;
		p = VERTEX.xy;
		POSITION = velata * striscia > 0.0 ? vec4((dove + VERTEX.xy * MEZZA) * c.w, c.zw) : fuori;
	} else {
		vec3 destra = normalize(cross(sole_dir, vec3(0.0, 1.0, 0.0)) + vec3(1e-5, 0.0, 0.0));
		vec3 su = cross(destra, sole_dir);
		p = vec2(VERTEX.x, VERTEX.y > 0.0 ? sopra : -1.0);
		vec3 verso = sole_dir + (destra * p.x + su * p.y) * apertura;
		alto = normalize(verso).y;
		POSITION = forza > 0.0 ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + verso * DISTANZA, 1.0) : fuori;
	}
}

float raggi() {
	float r = length(p);
	float a = atan(p.x, p.y);
	float s = a / TAU * float(SPICCHI) + float(SPICCHI);
	int i = int(s);
	float v = mix(luce[i % SPICCHI], luce[(i + 1) % SPICCHI], smoothstep(0.0, 1.0, fract(s)));
	// un respiro lentissimo dentro ogni fascio, con venature più sottili
	v *= 0.72 + 0.28 * sin(a * 23.0 + tempo_mondo * 0.05) * sin(a * 11.0 - tempo_mondo * 0.031);
	// nascono un poco fuori dal disco, si spengono al bordo e appena sotto l'orizzonte
	v *= smoothstep(0.06, 0.50, r) * (1.0 - smoothstep(0.62, 1.0, r)) * smoothstep(-0.030, 0.008, alto)
			* (1.0 - smoothstep(sopra * 0.4, sopra, p.y));
	return v * forza;
}

void fragment() {
	vec3 tinta = sole_colore / max(max(sole_colore.r, sole_colore.g), max(sole_colore.b, 1e-3));
	float q;
	if (parte == 1) {
		// sfumata in altezza (un filo al centro, un alone attorno) e verso i due estremi
		float lungo = 1.0 - p.x * p.x;
		q = striscia * velata * lungo * lungo * exp(-p.y * p.y * 9.0) * (1.0 - p.y * p.y);
		tinta = mix(FREDDO, tinta, 0.2);       // fredda, appena mescolata col sole
	} else {
		q = raggi();
	}
#ifndef NEL_BROWSER
	q *= q;             // i renderer in luce lineare sommano prima della curva dello schermo
#endif
	ALBEDO = al_motore(tinta) * q;
}
