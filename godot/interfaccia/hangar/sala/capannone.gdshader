shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Il capannone illuminato «a mano»: la luce non dipende dalle normali (il modello è alleggerito, con facce storte), così
// spigoli frastagliati e schegge restano in ombra e l'occhio va sull'aereo. Stesso risultato con ogni renderer.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 lampada_1;
uniform vec3 lampada_2;
uniform vec3 lampada_3;
uniform float alto = 15.0;       // altezza della sala
uniform float porta_z = 30.0;    // dove si apre il portone
uniform float lungo = 54.0;      // profondità della sala
uniform float largo = 25.0;      // mezza larghezza
uniform float acceso = 1.0;      // le lampade, da spente a piene

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float pozza(vec3 lampada) {
	vec3 d = pos - lampada;
	d.y *= 0.65;
	return 1.0 / (1.0 + dot(d, d) * 0.045);
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	float g = dot(base, vec3(0.299, 0.587, 0.114));
	// lamiera grigio navale, appena un filo di colore del modello (scaffali, casse)
	base = mix(vec3(g), base, 0.25) * vec3(0.90, 0.96, 1.0);
	float h = clamp(pos.y / alto, 0.0, 1.0);
	float giorno = smoothstep(porta_z - lungo * 0.85, porta_z, pos.z);
	vec3 luce = mix(vec3(0.27, 0.29, 0.31), vec3(0.036, 0.046, 0.062), smoothstep(0.05, 0.85, h));
	luce += vec3(0.60, 0.63, 0.66) * giorno * giorno * (1.0 - h * 0.75);
	luce += vec3(1.0, 0.90, 0.72) * (pozza(lampada_1) + pozza(lampada_2) + pozza(lampada_3)) * 0.85 * acceso;
	// ombra negli angoli a terra e lungo le pareti
	luce *= mix(0.55, 1.0, smoothstep(0.0, 0.14, h));
	luce *= mix(1.0, 0.7, smoothstep(largo * 0.75, largo, abs(pos.x)) * (1.0 - giorno));
	// un minimo di rilievo dalle facce, senza far brillare le schegge
	vec3 n = normalize(cross(dFdx(pos), dFdy(pos)));
	luce *= 0.9 + 0.14 * abs(n.x) - 0.06 * abs(n.y);
	vec3 colore = base * luce * 0.34;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// lì ciò che non è illuminato esce così com'è, senza la curva dello schermo: la si mette a mano
	colore = pow(colore, vec3(1.0 / 2.2));
#endif
	ALBEDO = colore;
}
