shader_type spatial;
// La polvere dietro a un carro di sfondo: un quadrato steso a terra dalla coda del mezzo in poi, che si allarga e svanisce.
// UV.y va da 0 (il mezzo) a 1 (la coda della nuvola).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

varying vec4 v_aria;
varying float v_seme;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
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
	float largo = 0.3 + 0.7 * UV.y;
	float grana = rumore(vec2(UV.x * 5.0 + v_seme, UV.y * 9.0 - tempo_mondo * 1.6));
	float a = (1.0 - smoothstep(largo * 0.4, largo, x)) * (1.0 - smoothstep(0.2, 1.0, UV.y)) * smoothstep(0.0, 0.08, UV.y)
			* smoothstep(0.15, 0.8, grana) * 0.8;
	vec3 colore = vec3(0.80, 0.72, 0.56) * mix(1.0, 0.10, buio) * mix(1.0, 0.7, tempesta);
	ALBEDO = mix(colore, v_aria.rgb, v_aria.a);
	ALPHA = a * (1.0 - v_aria.a * 0.6);
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_aria.rgb * 0.12);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
