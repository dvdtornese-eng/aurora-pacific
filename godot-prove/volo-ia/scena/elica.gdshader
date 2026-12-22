shader_type spatial;
// Disco sfocato dell'elica: un velo tondo con le ombre larghe delle pale che girano e il bordo giallo delle punte.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float giri : hint_range(0.0, 1.0) = 0.7;
uniform float pale = 3.0;
uniform float verso = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0 || r < 0.12) {
		discard;
	}
	float angolo = atan(p.y, p.x) - verso * TIME * (7.0 + giri * 9.0);
	float ombra = pow(0.5 + 0.5 * cos(angolo * pale), 3.0);
	float punta = smoothstep(0.90, 0.93, r) * (1.0 - smoothstep(0.965, 0.99, r));
	ALBEDO = mix(vec3(0.10, 0.10, 0.11), vec3(0.85, 0.66, 0.20), punta);
	ALPHA = (0.055 + 0.22 * ombra * (1.0 - 0.4 * r) + punta * 0.07) * (1.0 - smoothstep(0.97, 1.0, r));
}
