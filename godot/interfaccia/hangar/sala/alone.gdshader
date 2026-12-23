shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// L'alone del sole basso dietro il portone. Nel browser il bagliore vero è spento (costa troppo): questo è un pannello solo,
// rivolto alla camera, e resta dietro l'aereo perché rispetta la profondità.

uniform vec3 colore : source_color = vec3(1.0, 0.88, 0.64);
uniform float forza = 0.32;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d * vec2(1.0, 2.4));                 // schiacciato sull'orizzonte
	float cuore = exp(-r * r * 9.0) * 0.9 + exp(-r * r * 1.6) * 0.45;
	ALBEDO = colore * cuore * forza * smoothstep(1.0, 0.7, length(d));
}
