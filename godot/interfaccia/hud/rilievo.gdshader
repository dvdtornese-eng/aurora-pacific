// La carta di volo: il terreno della mappa visto dall'alto, muso in su. Ogni punto del tondo guarda la quota che ha sotto
// (la stessa che usano il disegno e gli urti): mare, fondali chiari e scogliere, spiaggia, verde, monti e il filo della costa.
shader_type canvas_item;
render_mode unshaded;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define NEL_BROWSER
#endif
#include "res://isole/quote.gdshaderinc"

uniform sampler2D quote : filter_linear, repeat_disable;
uniform vec4 area;                      // x0, z0, largo, lungo della mappa (metri)
uniform vec2 scala;                     // quota minima ed escursione
// le isole attorno alla mappa (la Battaglia aperta); lato zero = nessuna
uniform sampler2D quote2 : filter_linear, repeat_disable;
uniform vec4 area2;
uniform vec2 scala2;
uniform vec2 qui;                       // chi gioca (x, z)
uniform vec2 avanti = vec2(0.0, -1.0);  // dove ha il muso
uniform float raggio = 4000.0;          // metri dal centro al bordo del tondo
// la mappa a tutto schermo: metà del rettangolo in metri (zero = il tondo della carta) e il cerchio (x, z, raggio) oltre cui non si vola
uniform vec2 mezzo = vec2(0.0);
uniform vec3 confine = vec3(0.0);

float quota_m(vec2 w) {
	vec2 uv = (w - area.xy) / area.zw;
	float h = scala.x;
	if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0) {
		h += quota_di(quote, uv) * scala.y;
	}
	if (area2.z > 0.0) {
		uv = (w - area2.xy) / area2.zw;
		if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0) {
			h = max(h, scala2.x + quota_di(quote2, uv) * scala2.y);
		}
	}
	return h;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	vec2 destra = vec2(-avanti.y, avanti.x);
	bool intera = mezzo.x > 0.0;
	vec2 metri = intera ? mezzo : vec2(raggio);
	vec2 w = qui + destra * p.x * metri.x - avanti * p.y * metri.y;
	float h = quota_m(w);
	// il mare: dal blu scuro al turchese dei bassi fondali
	vec3 c = mix(vec3(0.055, 0.13, 0.19), vec3(0.09, 0.25, 0.31), smoothstep(-30.0, -10.0, h));
	c = mix(c, vec3(0.17, 0.42, 0.43), smoothstep(-8.0, -0.8, h));
	// la terra: sabbia, verde, più su il monte; chiaroscuro col sole da nord-ovest
	float passo = raggio * 0.025;
	float pendio = clamp(1.0 + (h - quota_m(w - vec2(passo))) / (passo * 0.45), 0.72, 1.3);
	vec3 terra = mix(vec3(0.56, 0.52, 0.36), vec3(0.28, 0.38, 0.23), smoothstep(2.5, 6.0, h));
	terra = mix(terra, vec3(0.36, 0.35, 0.22), smoothstep(150.0, 450.0, h));
	terra = mix(terra, vec3(0.47, 0.43, 0.37), smoothstep(700.0, 1600.0, h));
	c = mix(c, terra * pendio, smoothstep(-0.2, 0.5, h));
	// il filo della costa, largo quanto un punto: le isole si riconoscono anche piccole
	float largo = max(fwidth(h), 0.001);
	c = mix(c, vec3(0.80, 0.76, 0.56), 0.75 * (1.0 - clamp(abs(h - 0.4) / largo - 0.4, 0.0, 1.0)));
	float orlo = clamp((1.0 - d) / max(fwidth(d), 0.0001), 0.0, 1.0);
	if (intera) {
		float oltre = distance(w, confine.xy) - confine.z;
		c *= mix(1.0, 0.42, clamp(oltre / max(fwidth(oltre), 0.001), 0.0, 1.0));
		COLOR = vec4(c, 1.0);
	} else {
		COLOR = vec4(c, 0.93 * orlo);
	}
}
