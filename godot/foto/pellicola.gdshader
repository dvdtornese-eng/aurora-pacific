shader_type canvas_item;
// La pellicola del cinegiornale, sopra tutto ciò che è già disegnato: bianco e nero duro, grana, righe, polvere, luce che trema, bordi scuri.
render_mode unshaded, blend_disabled;

uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear;
uniform float proporzione = 1.0; // larghezza / altezza
uniform float trema = 1.0;       // 0 = ferma (chi ha chiesto meno movimento)

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float quadro = floor(TIME * 16.0) * trema;          // sedici fotogrammi al secondo: tutto cambia a scatti, come al cinema di allora
	vec2 balla = (vec2(caso(vec2(quadro, 1.0)), caso(vec2(quadro, 2.0))) - 0.5) * vec2(0.0012, 0.0035) * trema;
	vec3 c = texture(schermo, SCREEN_UV + balla).rgb;
	float l = (dot(c, vec3(0.299, 0.587, 0.114)) - 0.5) * 1.35 + 0.49;
	l += (caso(floor(FRAGCOORD.xy / 2.0) + quadro * 7.0) - 0.5) * 0.15;
	l *= 1.0 + (caso(vec2(quadro, 3.0)) - 0.5) * 0.09 * trema;
	for (int i = 0; i < 3; i++) {                       // righe verticali che restano qualche fotogramma
		float n = floor(quadro / (5.0 + float(i) * 4.0));
		float x = caso(vec2(n, 10.0 + float(i)));
		float forte = step(0.45, caso(vec2(n, 20.0 + float(i))));
		l += forte * 0.22 * smoothstep(0.0011, 0.0, abs(SCREEN_UV.x - x - sin(SCREEN_UV.y * 9.0) * 0.0008));
	}
	for (int i = 0; i < 4; i++) {                       // polvere: un fotogramma e via
		vec2 p = vec2(caso(vec2(quadro, 30.0 + float(i))), caso(vec2(quadro, 40.0 + float(i))));
		vec2 d = (SCREEN_UV - p) * vec2(proporzione, 1.0);
		float r = 0.002 + 0.007 * pow(caso(vec2(quadro, 50.0 + float(i))), 4.0);
		l = mix(l, i < 2 ? 0.05 : 0.95, smoothstep(r, r * 0.5, length(d)) * step(0.5, caso(vec2(quadro, 60.0 + float(i)))) * trema * 0.8);
	}
	vec2 centro = (SCREEN_UV - 0.5) * 2.0;
	l *= 1.0 - 0.75 * smoothstep(0.55, 1.35, length(centro * vec2(0.9, 0.95)));
	COLOR = vec4(clamp(vec3(l * 1.03, l, l * 0.93), 0.0, 1.0), 1.0);
}
