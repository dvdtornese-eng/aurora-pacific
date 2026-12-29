shader_type canvas_item;
// La carta illustrata dal taglio inclinato ad angoli tagliati: la figura riempie il riquadro senza deformarsi e si muove piano, il fondo si
// scurisce sotto le scritte, un filo di luce sul bordo alto; cornice d'ambra e alone quando è in primo piano, scelta o sotto il dito.

uniform vec2 misura = vec2(150.0, 100.0);   // la carta, in unità dell'interfaccia
uniform float margine = 0.0;                // quanto il disegno esce dalla carta, per alone e ombra
uniform float pendenza = 0.1;               // come StyleBoxFlat.skew.x: positivo = «/»
uniform float taglio = 10.0;                // l'angolo tagliato
uniform float spesso = 1.5;                 // la cornice
uniform float fuoco_y = 0.5;                // quale altezza della figura resta se il riquadro è più basso
uniform float soggetto = -1.0;              // se non negativo: l'altezza del soggetto nella figura, da portare a `mira`
uniform float mira = 0.3;                   // a che altezza della carta deve stare il soggetto
uniform float velo_da = 0.40;               // da che altezza si scurisce
uniform float velo : hint_range(0.0, 1.0) = 0.92;
uniform float acceso : hint_range(0.0, 1.0) = 0.0;   // sotto il dito o il puntatore
uniform float scelta : hint_range(0.0, 1.0) = 0.0;   // in primo piano o scelta
uniform float fase = 0.0;                   // secondi di vita della figura: zoom e scorrimento lentissimi

const vec3 NOTTE = vec3(0.039, 0.071, 0.086);
const vec3 CARTA = vec3(0.914, 0.902, 0.827);
const vec3 AMBRA = vec3(1.0, 0.71, 0.24);

void fragment() {
	vec2 pos = UV * (misura + vec2(2.0 * margine)) - vec2(margine);
	vec2 meta = misura * 0.5;
	vec2 q = abs(vec2(pos.x + pendenza * (pos.y - meta.y), pos.y) - meta) - meta;
	float d = max(max(q.x, q.y), (q.x + q.y + taglio) * 0.7071);
	float sfuma = max(fwidth(d), 1e-4);
	float dentro = 1.0 - smoothstep(-sfuma * 0.7, sfuma * 0.7, d);

	float largo = misura.x + abs(pendenza) * misura.y;
	vec2 grande = vec2(textureSize(TEXTURE, 0));
	float zoom = 1.07 - 0.06 * cos(fase * 0.33) + 0.05 * acceso;
	float s = max(largo / grande.x, misura.y / grande.y) * zoom;
	if (soggetto >= 0.0) {
		// se la figura finisce prima che il soggetto arrivi dove deve, la si ingrandisce un poco (mai oltre un terzo)
		float alta = min((1.0 - soggetto) / (1.0 - mira), soggetto / mira);
		s = max(s, min(misura.y / (grande.y * alta), s * 1.35));
	}
	vec2 finestra = vec2(largo, misura.y) / (grande * s);
	vec2 centro = vec2(0.5, mix(finestra.y * 0.5, 1.0 - finestra.y * 0.5, fuoco_y));
	if (soggetto >= 0.0) {
		centro.y = soggetto + (0.5 - mira) * finestra.y;
	}
	centro += vec2(sin(fase * 0.21), sin(fase * 0.15)) * 0.014;
	centro = clamp(centro, finestra * 0.5, vec2(1.0) - finestra * 0.5);
	vec2 uv = centro + (pos - meta) / (grande * s);
	vec3 c = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999))).rgb;

	float viva = max(scelta, acceso);
	float chiaro = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(chiaro), c, 1.22);                       // un filo di colore e di contrasto in più: la figura deve saltare fuori
	c = (c - 0.5) * 1.10 + 0.48;
	c *= mix(0.97, 1.12, acceso);
	c = mix(c, NOTTE, smoothstep(velo_da, 1.0, pos.y / misura.y) * velo);
	// una luce calda dal basso quando è viva
	c += AMBRA * viva * 0.10 * smoothstep(0.72, 1.0, pos.y / misura.y);
	// filo di luce sul bordo alto
	c += vec3(0.42, 0.40, 0.36) * (1.0 - smoothstep(spesso, spesso * 3.0, pos.y));
	float bordo = smoothstep(-spesso - sfuma, -spesso + sfuma, d);
	c = mix(c, mix(CARTA, AMBRA, viva), bordo * mix(0.34, 1.0, viva));

	float fuori = max(d, 0.0) / max(margine, 1.0);
	float alone = 0.60 * exp(-fuori * fuori * 4.5);
	float ombra = 0.40 * exp(-fuori * fuori * 2.5);
	vec3 colore_fuori = mix(vec3(0.0), AMBRA, viva);
	float alfa_fuori = margine > 0.0 ? mix(ombra, alone, viva) : 0.0;
	COLOR = vec4(mix(colore_fuori, c, dentro), mix(alfa_fuori, 1.0, dentro) * COLOR.a);
}
