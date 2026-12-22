// Solo per giudicare le isole quando il mare vero non c'è (opzione --acqua-finta): colore secondo il fondale.
shader_type spatial;
render_mode cull_back;

#include "res://comune/aria.gdshaderinc"

global uniform sampler2D fondale_mappa;
global uniform vec4 fondale_rettangolo;
global uniform vec2 fondale_quote;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (mondo.xz - fondale_rettangolo.xy) / fondale_rettangolo.zw;
	float q = mix(fondale_quote.x, fondale_quote.y, textureLod(fondale_mappa, uv, 0.0).r);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		q = fondale_quote.x;
	}
	float p = max(-q, 0.0);
	ALBEDO = mix(vec3(0.02, 0.32, 0.33), vec3(0.003, 0.03, 0.09), smoothstep(2.0, 30.0, p));
	ALPHA = clamp(0.18 + p * 0.16, 0.0, 0.97);
	ROUGHNESS = 0.15;
	FOG = aria_verso(mondo, CAMERA_POSITION_WORLD);
}
