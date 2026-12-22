shader_type spatial;
// Il vetro dei tettucci: quasi invisibile di fronte, riflette il cielo di taglio e lancia il lampo del sole. Non getta ombra e non
// scrive la profondità. Alfa premoltiplicata: la trasparenza spegne la tinta del vetro ma non i riflessi.
render_mode cull_back, depth_draw_never, shadows_disabled, specular_schlick_ggx, blend_premul_alpha;

#include "res://comune/aria.gdshaderinc"

uniform vec3 tinta : source_color = vec3(0.52, 0.60, 0.62);
uniform float velo : hint_range(0.0, 1.0) = 0.07;

varying vec4 v_aria;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}

void fragment() {
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = tinta * 0.12;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	ALPHA = clamp(velo + 0.45 * taglio, 0.0, 0.8);
	PREMUL_ALPHA_FACTOR = ALPHA;
	// l'aria si somma solo dove il vetro copre: davanti a un aereo lontano non deve fare da nebbia due volte
	FOG = vec4(v_aria.rgb * ALPHA, v_aria.a);
}
