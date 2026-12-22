shader_type spatial;
// Il vetro dei tettucci: quasi invisibile di fronte, riflette il cielo di taglio. Non getta ombra e non scrive la profondità.
render_mode cull_back, depth_draw_never, shadows_disabled, specular_schlick_ggx;

#include "res://comune/aria.gdshaderinc"

uniform vec3 tinta : source_color = vec3(0.52, 0.60, 0.62);
uniform float velo : hint_range(0.0, 1.0) = 0.05;

varying vec4 v_aria;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}

void fragment() {
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = tinta * 0.12;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	ALPHA = clamp(velo + 0.55 * taglio, 0.0, 0.85);
	FOG = v_aria;
}
