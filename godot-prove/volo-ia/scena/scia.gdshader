shader_type spatial;
// Scia di condensa alle estremità: nastro rivolto alla camera (codice di base dalla documentazione di Trail3D),
// morbido sui bordi e un po' sfilacciato verso la coda.
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, skip_vertex_transform, shadows_disabled;

void vertex() {
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0) {
		vec3 p = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		p = VERTEX - p;
		vec3 binormal = normalize(cross(p, CUSTOM0.xyz));
		VERTEX += CUSTOM0.w * binormal;
	}
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float attraverso = 1.0 - abs(UV.y * 2.0 - 1.0);
	float filo = 0.8 + 0.2 * sin(UV.x * 1.7) * sin(UV.x * 0.63 + 1.3);
	// vicinissima alla camera svanisce: non deve diventare una sbarra bianca davanti all'obiettivo
	float vicino = smoothstep(6.0, 28.0, -VERTEX.z);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * smoothstep(0.0, 0.9, attraverso) * filo * vicino;
}
