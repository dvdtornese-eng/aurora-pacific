shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;
// Il ponte della portaerei dietro a chi parla: una foto dei modelli del gioco già sfocata come in un ritratto (strumenti/personaggi/ponte.py),
// con la stessa pellicola del volto. Più scura del volto e più fredda: l'occhio va su chi parla e i testi si leggono.

#include "res://personaggi/palco/luce.gdshaderinc"

/** luce da 0 a 2 con la curva 2.2, letta così com'è nel file */
uniform sampler2D foto : filter_linear, repeat_disable;
const float PENOMBRA = 0.72;
uniform float forza : hint_range(0.0, 2.0) = 0.62;

void fragment() {
	// sullo schermo se ne vede un terzo, ingrandito: cinque letture vicine sciolgono i quadretti della compressione
	vec2 passo = 2.2 / vec2(textureSize(foto, 0));
	vec3 f = texture(foto, UV).rgb * 0.28;
	f += (texture(foto, UV + passo * vec2(0.9, 0.4)).rgb + texture(foto, UV + passo * vec2(-0.4, 0.9)).rgb
			+ texture(foto, UV + passo * vec2(-0.9, -0.4)).rgb + texture(foto, UV + passo * vec2(0.4, -0.9)).rgb) * 0.18;
	vec3 c = pow(f, vec3(2.2)) * 2.0;
	vec2 q = SCREEN_UV - vec2(0.5);
	float bordo = 1.0 - 0.55 * smoothstep(0.25, 0.85, length(q * vec2(1.05, 1.0)));
	// dove l'interfaccia scrive (in piedi in alto, di lato a sinistra) il ponte scende in penombra: scritte chiare su cielo chiaro non si leggono
	float testi = VIEWPORT_SIZE.x > VIEWPORT_SIZE.y ? 1.0 - smoothstep(0.30, 0.62, SCREEN_UV.x) : 1.0 - smoothstep(0.10, 0.34, SCREEN_UV.y);
	bordo *= 1.0 - PENOMBRA * testi;
	ALBEDO = sviluppa(c * forza * bordo * vec3(0.94, 0.99, 1.06), FRAGCOORD.xy);
}
