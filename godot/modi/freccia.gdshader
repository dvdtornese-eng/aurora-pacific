shader_type spatial;
// La punta di freccia della scuola di volo, disegnata su un foglio: faccia piena, bordo smussato con la luce dall'alto e un'ombra attorno
// che la stacca dal cielo chiaro. `VERTEX.xy` va da -1.2 a 1.2, la punta guarda in su.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 colore : source_color = vec3(1.0);
varying vec2 qui;

const vec2 FIANCO = vec2(0.691, 0.723);      // la normale del braccio destro; il sinistro è il suo specchio
const float ORLO = 0.085;
const float OMBRA = 0.17;

void vertex() {
	qui = VERTEX.xy;
}

void fragment() {
	vec2 p = vec2(abs(qui.x), qui.y);
	float sopra = dot(p - vec2(0.0, 0.72), FIANCO);
	float sotto = dot(vec2(0.0, 0.14) - p, FIANCO);
	float testa = p.x - 0.9;
	float d = max(testa, max(sopra, sotto));
	float filo = max(fwidth(d), 0.001);
	float luce = d == sopra ? 0.82 : d == sotto ? 0.42 : 0.6;
	float faccia = smoothstep(filo, -filo, d + ORLO);
	float dentro = smoothstep(filo, -filo, d);
	ALBEDO = colore * mix(luce, 1.0, faccia) * dentro;
	ALPHA = max(dentro, 0.45 * smoothstep(OMBRA, 0.0, d));
}
