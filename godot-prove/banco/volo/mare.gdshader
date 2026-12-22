shader_type spatial;
// Mare semplice del banco: solo onde di luce sulla superficie, per misurare. Il mare del gioco è un altro lavoro.
uniform vec3 fondo : source_color = vec3(0.004, 0.05, 0.09);
uniform vec3 riflesso : source_color = vec3(0.03, 0.17, 0.25);
varying vec3 posto;

void vertex() {
	posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// un'onda più stretta di pochi punti dello schermo si spegne, altrimenti in lontananza fa righe finte
vec2 onda(vec2 p, vec2 verso, float lunga, float veloce, float passo) {
	float f = dot(p, verso) * TAU / lunga + TIME * veloce;
	return verso * cos(f) * smoothstep(0.5, 0.12, passo / lunga);
}

void fragment() {
	vec2 p = posto.xz;
	float passo = max(length(dFdx(p)), length(dFdy(p)));
	vec2 g = onda(p, vec2(0.8, 0.6), 41.0, 1.1, passo) + onda(p, vec2(-0.6, 0.8), 23.0, 1.5, passo) * 0.8
		+ onda(p, vec2(0.28, 0.96), 11.3, 2.1, passo) * 0.6 + onda(p, vec2(0.98, -0.2), 5.3, 2.9, passo) * 0.4
		+ onda(p, vec2(-0.86, -0.5), 2.9, 3.7, passo) * 0.3;
	g *= 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(fondo, riflesso, taglio);
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
}
