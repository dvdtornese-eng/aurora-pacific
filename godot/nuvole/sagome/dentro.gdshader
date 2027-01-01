// Dentro una nuvola, sui telefoni e nel browser: la nebbia sta su quattro fogli a distanze diverse, fitta quanto la nuvola nel
// punto della camera. Il primo copre tutto ma poco: il proprio aereo, che sta prima del secondo foglio, resta sempre leggibile
// (con un velo solo, uguale ovunque, spariva e lo schermo sembrava rotto). Una chiamata sola, niente lettura della profondità.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform float quanto = 0.0;
uniform float vicino = 52.0;               // metri: il proprio aereo sta tutto entro qui (sagome.gd)
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;

// quanto copre la nebbia in tutto dopo ogni foglio, e a quante volte `vicino` sta il foglio
const float COPRE[5] = {0.0, 0.22, 0.52, 0.76, 0.93};
const float LONTANO[4] = {0.0, 1.0, 1.9, 3.5};

varying flat vec3 tinta;
varying flat vec2 coperto;                 // fino al foglio di prima, e con questo
varying flat float ultimo;
varying vec2 bioccoli;

void vertex() {
	int k = int(VERTEX.z + 0.5);
	vec4 foglio = PROJECTION_MATRIX * vec4(0.0, 0.0, -vicino * max(LONTANO[k], 0.05), 1.0);
	POSITION = vec4(VERTEX.xy, k == 0 ? 1.0 : foglio.z / foglio.w, 1.0);
	coperto = vec2(COPRE[k], COPRE[k + 1]) * quanto;
	ultimo = k == 3 ? 1.0 : 0.0;
	tinta = sole_colore * mix(0.42, 0.15, tempesta) + luce_cielo(vec3(0.0, 0.3, 0.0)) * 0.85;
	// il punto del foglio nel mondo: volando ci si passa attraverso, e la nebbia scorre invece di stare ferma sullo schermo
	vec3 v = vec3(VERTEX.xy / vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]), -1.0) * vicino * LONTANO[k];
	vec3 p = (INV_VIEW_MATRIX * vec4(v, 1.0)).xyz + origine - vec3(vento.x, 0.0, vento.y) * tempo_mondo;
	bioccoli = (p.xz + p.y * vec2(0.8, -0.6)) / 900.0 + float(k) * 0.31;
}

void fragment() {
	float n = texture(rumore, bioccoli).r - 0.5;
	// un poco più chiaro al centro, come guardando nella nebbia
	float fin_qui = coperto.y - quanto * ultimo * 0.08 * distance(SCREEN_UV, vec2(0.5));
	ALBEDO = al_motore(gradazione(tinta * (1.0 + n * 0.5)));
	ALPHA = clamp((fin_qui - coperto.x) / (1.0 - coperto.x), 0.0, 1.0);
}
