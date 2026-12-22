shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Denti e interno della bocca. Stanno all'ombra delle labbra: ci arriva solo una parte della luce che viene da davanti, un po' di più se la bocca è aperta.

#include "res://personaggi/palco/luce.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/** quanta della luce davanti arriva fin lì */
uniform float passa : hint_range(0.0, 1.0) = 0.5;
uniform float bagnato : hint_range(0.0, 1.0) = 0.3;
/** quanto è aperta la bocca, da 0 a 1 */
uniform float aperta : hint_range(0.0, 1.0) = 0.0;
/** come è girata la testa nel mondo */
uniform mat3 testa = mat3(1.0);

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = dot(n, v) < 0.0 ? -n : n;
	float davanti = clamp(dot(testa[2], CHIAVE), 0.0, 1.0);
	vec3 luce = COLORE_CHIAVE * mix(davanti, max(dot(n, CHIAVE), 0.0), 0.6) + cielo(n) * 1.2;
	float entra = passa * mix(0.45, 1.0, aperta);
	vec3 c = da_foto(texture(colore, UV).rgb) * luce * entra;
	c += COLORE_CHIAVE * riflesso(n, v, CHIAVE, 0.32, 0.12, 0.04) * bagnato * entra;
	ALBEDO = sviluppa(c, FRAGCOORD.xy);
}
