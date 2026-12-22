shader_type canvas_item;
// I filtri del modo foto sull'immagine già finita: gli stessi aspetti del gioco di prima. Il filtro che si vede è quello che si salva.
render_mode unshaded, blend_disabled;

uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_nearest;
uniform int filtro = 0;          // l'ordine è quello di ModoFoto.FILTRI
uniform float proporzione = 1.0; // larghezza / altezza

float grana(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z) - 0.5;
}

void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float sporco = grana(floor(FRAGCOORD.xy / 2.0));
	vec2 dal_centro = (SCREEN_UV - 0.5) * vec2(min(proporzione, 1.0 / proporzione) * 0.6 + 0.8, 1.2);
	float bordo = smoothstep(0.35, 0.95, length(dal_centro));
	if (filtro == 1) {           // colori pieni
		c = (l + (c - l) * 1.5 - 0.5) * 1.1 + 0.5;
	} else if (filtro == 2) {    // Kodachrome: rossi e gialli pieni, ombre dense, un velo caldo
		c = vec3((l + (c.r - l) * 1.5) * 1.04, l + (c.g - l) * 1.45, (l + (c.b - l) * 1.4) * 0.92);
		c = (c - 0.5) * 1.15 + 0.51 + sporco * 0.04;
	} else if (filtro == 3) {    // seppia
		vec3 s = vec3(dot(c, vec3(0.393, 0.769, 0.189)), dot(c, vec3(0.349, 0.686, 0.168)), dot(c, vec3(0.272, 0.534, 0.131)));
		c = ((mix(c, s, 0.85) - 0.5) * 1.08 + 0.5) * 0.97;
	} else if (filtro == 4) {    // bianco e nero
		c = vec3((l - 0.5) * 1.18 + 0.5);
	} else if (filtro == 5) {    // cinegiornale: bianco e nero duro, grana grossa, bordi scuri
		float v = (l - 0.5) * 1.4 + 0.486 + sporco * 0.14;
		c = vec3(v * 1.02, v, v * 0.96) * (1.0 - bordo * 0.8);
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
