shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Le funi della calotta sono più sottili di un punto dello schermo già a trenta metri, e disegnate così diventano tratteggiate.
// Qui non scendono mai sotto un punto: quello che guadagnano in larghezza lo perdono in opacità, e da lontano svaniscono piano.

uniform vec3 colore : source_color = vec3(0.83, 0.81, 0.75);
uniform float raggio = 0.012;      // m, come FILO in strumenti/personaggi/calotta.py: la normale di ogni punto va dal centro della fune in fuori

varying float opaca;

void vertex() {
	float w = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float punto = max(w, 0.05) / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));   // m, mezzo punto dello schermo a quella distanza
	float largo = max(raggio, punto * 1.3);
	VERTEX += NORMAL * (largo - raggio);
	opaca = raggio / largo;
}

void fragment() {
	ALBEDO = colore;
	ROUGHNESS = 0.9;
	ALPHA = opaca;
}
