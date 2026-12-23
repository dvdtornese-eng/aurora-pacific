shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Un fascio di luce dal portone: un pannello inclinato e sfumato, mai davanti all'obiettivo.

uniform float forza = 0.05;

varying float vicino;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vicino = smoothstep(4.0, 14.0, distance(p, INV_VIEW_MATRIX[3].xyz));
}

void fragment() {
	float lato = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float lungo = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float taglio = smoothstep(0.02, 0.35, abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = vec3(0.92, 0.94, 0.90) * forza * lato * lungo * taglio * vicino;
}
