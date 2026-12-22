// Dentro una nuvola, sui telefoni: un velo chiaro su tutto lo schermo, fitto quanto la nuvola nel punto della camera.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform float quanto = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	ALBEDO = al_motore(sole_colore * mix(0.42, 0.15, tempesta) + luce_cielo(vec3(0.0, 0.3, 0.0)) * 0.85);
	// un poco più chiaro al centro, come guardando nella nebbia
	ALPHA = quanto * (0.93 - 0.08 * distance(SCREEN_UV, vec2(0.5)));
}
