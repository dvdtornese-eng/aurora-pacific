shader_type spatial;
render_mode cull_back;
// Il pilota visto da lontano: 290 triangoli, niente ossa. La testa (seconda mappa UV, x = 1) e il busto li gira questo shader con
// quattro numeri per ogni aereo, così 27 piloti restano 27 disegni e nessun calcolo di scheletro. Assi e centro come il modello
// vicino: x destra, y alto, -z avanti, zero al centro della testa.

uniform sampler2D colore : source_color, filter_linear_mipmap;
// radianti: testa a sinistra, testa in alto, busto in avanti, busto verso destra
instance uniform vec4 posa = vec4(0.0);

const vec3 COLLO = vec3(0.0, -0.146, 0.0);
const vec3 FIANCHI = vec3(0.0, -0.6, 0.0);
// come in pilota_in_cabina.gd: oltre 55 gradi il busto accompagna la testa
const float GIRA_IL_BUSTO = 0.96;

const float INCLINA = 0.1;

mat3 giro(vec3 a) {
	vec3 c = cos(a);
	vec3 s = sin(a);
	mat3 x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
	mat3 y = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y));
	mat3 z = mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
	return y * x * z;
}

void vertex() {
	float busto_giro = clamp(sign(posa.x) * max(0.0, abs(posa.x) - GIRA_IL_BUSTO) * 0.6, -0.8, 0.8);
	mat3 busto = giro(vec3(-posa.z, busto_giro, posa.w));
	if (UV2.x > 0.5) {
		mat3 testa = giro(vec3(posa.y, posa.x, (busto_giro - posa.x) * INCLINA));
		VERTEX = FIANCHI + busto * (COLLO - FIANCHI) + testa * (VERTEX - COLLO);
		NORMAL = testa * NORMAL;
	} else {
		VERTEX = FIANCHI + busto * (VERTEX - FIANCHI);
		NORMAL = busto * NORMAL;
	}
}

void fragment() {
	ALBEDO = texture(colore, UV).rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
