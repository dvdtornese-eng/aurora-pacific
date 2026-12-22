shader_type spatial;
// Un tracciante: rettangolo allungato lungo la velocità (asse Y dell'istanza), girato attorno a quell'asse verso la camera.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

void vertex() {
	vec3 centro = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 asse = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float lungo = length(asse);
	asse /= lungo;
	vec3 fianco = normalize(cross(asse, normalize(-centro)));
	// largo almeno quanto serve a non sparire da lontano
	float largo = max(0.16, -centro.z * 0.0014);
	VERTEX = centro + asse * VERTEX.y * lungo + fianco * VERTEX.x * largo * 2.0;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float attraverso = 1.0 - abs(UV.x * 2.0 - 1.0);
	float testa = 1.0 - UV.y;            // 1 in punta, 0 in coda
	float forza = pow(attraverso, 1.6) * smoothstep(0.0, 0.7, testa) * (1.0 - smoothstep(0.93, 1.0, testa));
	ALBEDO = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.88, 0.55), pow(attraverso, 4.0) * testa);
	ALPHA = clamp(forza * 1.25, 0.0, 1.0);
}
