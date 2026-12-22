shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Granelli nella luce: posizioni fisse in un cubo di lato 2, il moto lento lo fa lo shader.

uniform float fermo = 0.0;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz + mat3(MODEL_MATRIX) * INSTANCE_CUSTOM.xyz;
	float t = TIME * (1.0 - fermo) * 0.11 + INSTANCE_CUSTOM.w * 40.0;
	centro += vec3(sin(t * 0.7 + INSTANCE_CUSTOM.w * 9.0), sin(t * 0.5), cos(t * 0.6)) * 0.5;
	vec3 destra = INV_VIEW_MATRIX[0].xyz;
	vec3 su = INV_VIEW_MATRIX[1].xyz;
	vec3 p = centro + (destra * VERTEX.x + su * VERTEX.y) * (0.5 + INSTANCE_CUSTOM.w);
	// vicino all'obiettivo sparisce, altrimenti sembra neve
	COLOR.a = smoothstep(5.0, 11.0, distance(p, INV_VIEW_MATRIX[3].xyz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0, 0.86, 0.60) * 0.20 * max(0.0, 1.0 - d) * COLOR.a;
}
