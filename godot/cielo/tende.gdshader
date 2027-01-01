// Le tende di pioggia lontane sotto le nubi scure: pochi teli verticali sempre rivolti alla camera, con righe che
// scendono e i bordi sfumati (idea e forme dal gioco attuale, grafica/meteo.js). Un disegno solo, niente texture.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://comune/aria.gdshaderinc"

uniform vec4 base[12];             // x, z, mezza larghezza, acceso (0..1)
uniform float alto = 1150.0;

varying vec3 vq;                   // x -1..1 di traverso, y 0..1 in altezza, z seme
varying float va;
varying vec3 vtinta;               // cielo e aria cambiano piano: si calcolano ai punti del telo, non a ogni punto dello schermo

// verso il mare il telo si allarga e si sfrangia, dove il rovescio batte e si perde in spruzzi
float larghezza(float v) {
	return mix(1.0, 0.62, smoothstep(0.0, 0.8, v));
}

void vertex() {
	int i = int(VERTEX.z + 0.5);
	vec4 b = base[i];
	vec2 verso = b.xy - CAMERA_POSITION_WORLD.xz;
	float d = max(length(verso), 1.0);
	vec2 lato = vec2(-verso.y, verso.x) / d;
	// il telo segue la forma del rovescio: niente angoli vuoti da ridisegnare (il filo in più: fra due file il lato è dritto)
	float u = VERTEX.x * min(larghezza(VERTEX.y) + 0.01, 1.0);
	float x = u * b.z;
	va = b.w * smoothstep(500.0, 1400.0, d) * (1.0 - smoothstep(4600.0, 5900.0, d));
	vec3 w = vec3(b.x + lato.x * x, VERTEX.y * alto, b.y + lato.y * x);
	vq = vec3(u, VERTEX.y, float(i) * 7.13);
	vec4 aria = aria_verso(w, CAMERA_POSITION_WORLD);
	vec3 c = cielo_colore(normalize(vec3(w.x - CAMERA_POSITION_WORLD.x, 120.0, w.z - CAMERA_POSITION_WORLD.z))) * 0.30;
	vtinta = mix(c, aria.rgb, aria.a * 0.45);
	// i teli spenti o fuori portata si riducono a un punto
	POSITION = va > 0.0 ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0) : vec4(0.0, 0.0, 0.0, 1.0);
}

float caso(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

float onda(float x) {
	float i = floor(x), f = fract(x);
	return mix(caso(i), caso(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float u = vq.x, v = vq.y, seme = vq.z;
	// il telo si inclina col vento: in alto è spostato
	float x = u * 0.5 + 0.5 + v * 0.22 + 0.05 * onda(v * 3.0 + seme);
	float fili = onda(x * 17.0 + seme) * 0.55 + onda(x * 43.0 + seme * 3.0 + v * 2.0) * 0.30 + onda(x * 97.0 + seme) * 0.15;
	float scende = onda(v * 3.0 + tempo_mondo * 0.45 + onda(x * 30.0 + seme) * 7.0);
	float massa = 0.45 + 0.75 * onda(x * 5.0 + seme + tempo_mondo * 0.03) * (0.6 + 0.4 * onda(v * 2.5 - tempo_mondo * 0.09 + x * 3.0));
	float bordo = smoothstep(1.0, 0.20, abs(u) / larghezza(v)) * smoothstep(0.0, 0.03, v) * (1.0 - smoothstep(0.50, 1.0, v));
	float a = massa * (0.80 + 0.50 * fili * (0.5 + scende)) * bordo * va;
	ALBEDO = al_motore(gradazione(vtinta * (0.92 + 0.16 * fili * scende)));
	ALPHA = clamp(a * 0.88, 0.0, 0.85);
}
