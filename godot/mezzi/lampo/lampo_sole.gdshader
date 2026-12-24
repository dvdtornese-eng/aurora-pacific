shader_type spatial;
// Il lampo di sole negli occhi: un punto bianco, un alone tenue e due raggi sottili. Grande sempre uguale sullo schermo.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float forza = 0.0;       // 0 spento, 1 pieno
uniform float mezza = 0.08;     // mezzo lato del quadrato, in altezze di schermo

varying vec2 q;

void vertex() {
	q = VERTEX.xy * 2.0;
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	c.xyz *= 1.0 - min(1.2 / max(length(c.xyz), 1.3), 0.5);        // un metro davanti alla lamiera, se no l'ala taglia l'alone
	POSITION = PROJECTION_MATRIX * c;
	POSITION.xy += q * mezza * 2.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * POSITION.w;
}

void fragment() {
	float r = length(q);
	float nucleo = exp(-r * r * 45.0);
	float alone = exp(-r * r * 8.0) * 0.45;
	float raggi = (exp(-abs(q.y) * 40.0) + exp(-abs(q.x) * 40.0)) * pow(max(1.0 - r, 0.0), 2.0) * 0.6;
	ALBEDO = vec3(1.0, 0.95, 0.84) * (nucleo + alone + raggi) * (1.0 - smoothstep(0.8, 1.0, r)) * forza;
}
