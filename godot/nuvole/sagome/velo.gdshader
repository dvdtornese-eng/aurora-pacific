// Coperto basso del maltempo per i telefoni: un solo piano attorno alla camera, con due letture di rumore.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float strato = 0.0;

varying vec3 punto;

void vertex() {
	punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = punto.xz + origine.xz - vento * tempo_mondo;
	float n = texture(rumore, p / 7300.0).r * 0.65 + texture(rumore, p.yx / 2300.0).r * 0.35;
	float d = smoothstep(0.7 - strato * 0.68, 0.95 - strato * 0.55, n);
	float alfa = d * (1.0 - smoothstep(20000.0, 29000.0, distance(punto.xz, CAMERA_POSITION_WORLD.xz)));
	bool sotto = CAMERA_POSITION_WORLD.y < punto.y;
	vec3 cielo = luce_cielo(vec3(0.0, sotto ? -1.0 : 1.0, 0.0));
	// da sotto il ventre scuro, con le parti spesse più nere; da sopra il mare di nuvole al sole
	vec3 col = sotto ? cielo * mix(1.0, 0.35, n * strato) : cielo * 0.8 + sole_colore * (0.35 + 0.6 * n);
	vec4 a = aria_verso(punto, CAMERA_POSITION_WORLD);
	col = mix(col, a.rgb, a.a);
	ALBEDO = col * alfa;
	ALPHA = alfa;
}
