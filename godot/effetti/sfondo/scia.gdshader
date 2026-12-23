shader_type spatial;
// La scia di una nave di sfondo: un quadrato steso sull'acqua dalla prua in poi, con la schiuma che si apre a V e il ribollire
// dell'elica in mezzo. UV.y va da 0 (prua) a 1 (coda). Le scie vere delle navi in battaglia le fa l'oceano, che ne regge poche.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

varying vec4 v_aria;
varying float v_lungo;      // metri dalla prua
varying float v_seme;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_lungo = UV.y * length(MODEL_MATRIX[2].xyz);
	v_seme = INSTANCE_CUSTOM.x;
}

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float apertura = 0.14 + 0.86 * UV.y;
	float bordo = exp(-pow((x - apertura * 0.8) * 7.0, 2.0));
	float mezzo = exp(-pow(x / (0.10 + 0.20 * UV.y), 2.0));
	// la schiuma sta ferma sull'acqua: il disegno scorre indietro alla velocità della nave
	float grana = rumore(vec2(UV.x * 9.0 + v_seme, (v_lungo - tempo_mondo * 12.0) * 0.09));
	float fine = rumore(vec2(UV.x * 27.0, (v_lungo - tempo_mondo * 12.0) * 0.31 + v_seme));
	float schiuma = (bordo * 0.6 + mezzo * 0.95) * smoothstep(0.18, 0.75, grana * 0.65 + fine * 0.35);
	float a = schiuma * (1.0 - smoothstep(0.45, 1.0, UV.y)) * smoothstep(0.0, 0.05, UV.y) * 0.85;
	vec3 colore = vec3(0.62, 0.70, 0.74) * mix(1.0, 0.10, buio) * mix(1.0, 0.65, tempesta);
	ALBEDO = mix(colore, v_aria.rgb, v_aria.a);
	ALPHA = a * (1.0 - v_aria.a * 0.6);
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_aria.rgb * 0.12);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
