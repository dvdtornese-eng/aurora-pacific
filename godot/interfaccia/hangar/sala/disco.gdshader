shader_type spatial;
// Le pale mosse, dentro l'hangar: quello del volo (mezzi/materiali/elica_disco) è un velo scuro contro il cielo, e qui davanti alla
// parete in ombra non si vedrebbe. Questo prende la luce dell'alba di taglio, con due lampi che restano fermi mentre le pale girano.
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded, fog_disabled;

uniform float raggio = 2.0;             // m
uniform float mozzo = 0.32;             // m
uniform float pale = 3.0;
instance uniform float forza : hint_range(0.0, 1.0) = 0.0;
instance uniform float fase = 0.0;

varying vec2 v_posto;

void vertex() {
	v_posto = VERTEX.xy;
}

void fragment() {
	float r = length(v_posto);
	float bordo = fwidth(r) + 0.012;
	float dentro = smoothstep(raggio, raggio - bordo * 2.0, r) * smoothstep(mozzo * 0.8, mozzo * 1.6, r);
	float giro = atan(v_posto.y, v_posto.x);
	float strisce = 0.62 + 0.38 * cos((giro - fase + r * 0.12) * pale);
	float lampo = pow(abs(cos(giro - 0.55)), 7.0);
	float punta = smoothstep(raggio - 0.13, raggio - 0.09, r);
	vec3 colore = mix(vec3(0.10, 0.075, 0.055), vec3(1.0, 0.66, 0.36), 0.16 * strisce + 0.55 * lampo);
	colore = mix(colore, vec3(1.0, 0.70, 0.16), punta * 0.75);
	ALBEDO = colore;
	ALPHA = clamp((0.16 + 0.16 * strisce + 0.20 * lampo + 0.34 * punta) * dentro * forza, 0.0, 0.85);
}
