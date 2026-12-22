shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// L'elica che gira: tre pale sfocate dal moto, bordo giallo in punta. Un effetto per le foto di prova.
global uniform float tempo_mondo;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	float pale = 0.5 + 0.5 * cos(3.0 * (a + tempo_mondo * 11.0));
	float disco = smoothstep(1.0, 0.985, r) * smoothstep(0.10, 0.16, r);
	ALBEDO = mix(vec3(0.03), vec3(0.75, 0.52, 0.05), smoothstep(0.93, 0.95, r));
	ROUGHNESS = 0.6;
	ALPHA = disco * (0.07 + 0.22 * pow(pale, 3.0));
}
