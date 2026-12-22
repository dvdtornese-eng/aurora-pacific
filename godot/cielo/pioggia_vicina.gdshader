// La pioggia vicino alla camera: una sola chiamata, disegnata in 2D sopra la scena (così l'antialias temporale non la
// cancella e resta nitida anche quando il 3D è a risoluzione ridotta). Ogni goccia è una goccia vera nello spazio:
// il vertice la proietta con la matrice della camera e la tira nella direzione in cui si muove rispetto a chi guarda.
// La scatola di gocce è ferma nel mondo (`ancora`) e chi esce da un lato rientra dall'altro.
// Esperienza del gioco attuale (grafica/meteo.js, richieste di Davide del 27 e 30/11): deve CADERE; una riga che sullo
// schermo salirebbe si vede appena, e in volo veloce la pioggia cade più in fretta (lo decide pioggia.gd).
shader_type canvas_item;

uniform mat4 vista;                // proiezione per la rotazione della camera
uniform vec2 schermo;              // misura della finestra in pixel
uniform vec3 ancora;               // posizione della scatola, in scatole (0..1)
uniform vec3 davanti;              // centro della scatola rispetto alla camera
uniform vec3 scia;                 // tratto percorso in un attimo (dalla testa alla coda)
uniform float lato = 60.0;
uniform float quanta = 1.0;        // 0..1: quante gocce si accendono
uniform vec3 tinta : source_color = vec3(0.80, 0.84, 0.88);

varying float va;
varying vec2 vuv;

void vertex() {
	vec3 seme = vec3(VERTEX.x, VERTEX.y, fract(sin(dot(VERTEX, vec2(127.1, 311.7))) * 43758.5453));
	vec3 o = fract(seme - ancora) - 0.5;
	vec3 testa_rel = davanti + o * lato;
	float d = length(testa_rel);
	vec4 testa = vista * vec4(testa_rel, 1.0);
	vec4 coda = vista * vec4(testa_rel + scia, 1.0);
	vuv = UV;
	float numero = fract(seme.x * 7.31 + seme.y * 3.17 + seme.z * 5.53);
	va = step(numero, quanta) * (1.0 - smoothstep(0.30, 0.50, length(o))) * smoothstep(1.2, 4.0, d) * mix(1.0, 0.60, smoothstep(6.0, 32.0, d));
	if (testa.w < 0.4 || coda.w < 0.4 || va <= 0.0) {
		VERTEX = vec2(-10.0);
	} else {
		vec2 a = (vec2(testa.x, -testa.y) / testa.w * 0.5 + 0.5) * schermo;
		vec2 b = (vec2(coda.x, -coda.y) / coda.w * 0.5 + 0.5) * schermo;
		va *= mix(1.0, 0.2, smoothstep(0.0, schermo.y * 0.005, a.y - b.y));    // testa sopra la coda = sembra salire
		vec2 verso = normalize(b - a + vec2(0.0, 1e-3));
		float largo = max(1.0, schermo.y / 480.0) * mix(2.4, 1.0, smoothstep(3.0, 24.0, d));   // in pixel
		VERTEX = mix(a, b, UV.y) + vec2(-verso.y, verso.x) * UV.x * largo * 0.5;
	}
}

void fragment() {
	COLOR = vec4(tinta, va * 0.85 * (1.0 - vuv.y * 0.85) * (1.0 - vuv.x * vuv.x * 0.7));
}
