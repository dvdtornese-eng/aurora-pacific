shader_type sky;
// Fuori: il mattino presto sul Pacifico, con le nuvole e il mare del gioco fotografati in una striscia (strumenti/interfaccia/alba). Le nuvole
// scorrono piano e il mare luccica verso il sole. Nei riflessi (cubemap): l'interno del capannone, con il portone acceso e le
// lampade, così le vernici riflettono quello che hanno attorno.

uniform sampler2D alba : source_color, filter_linear, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 sole_verso = vec3(0.0, 0.15, 0.98);
uniform float acceso = 1.0;              // da 0 a 1: all'apertura la luce sale

#include "res://interfaccia/hangar/sala/alba.gdshaderinc"

vec3 stendi(vec3 d, float scorre) {
	vec3 c = texture(alba, alba_uv(d, sole_verso) + vec2(scorre, 0.0)).rgb;
	float e = degrees(asin(clamp(d.y, -1.0, 1.0))) * ALBA_STRINGE;
	return mix(c, vec3(0.040, 0.130, 0.320), smoothstep(ALBA_ALTO - 9.0, ALBA_ALTO + 6.0, e));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sole_verso);
	if (AT_CUBEMAP_PASS) {
		vec3 c = d.y > 0.0 ? mix(vec3(0.12, 0.13, 0.145), vec3(0.030, 0.040, 0.062), smoothstep(0.0, 0.8, d.y))
			: mix(vec3(0.12, 0.125, 0.135), vec3(0.048, 0.052, 0.058), smoothstep(0.0, -0.8, d.y));
		// il portone: una lama chiara all'orizzonte che sale nell'azzurro. È lei a disegnare il bordo dell'aereo
		float porta = smoothstep(0.30, 0.62, d.z) * smoothstep(0.86, 0.55, abs(d.x)) * smoothstep(0.62, 0.10, d.y) * smoothstep(-0.10, 0.02, d.y);
		c += mix(mix(vec3(1.0, 0.92, 0.74), vec3(0.66, 0.77, 0.90), smoothstep(0.02, 0.2, d.y)), vec3(0.24, 0.45, 0.82), smoothstep(0.16, 0.5, d.y)) * porta * 2.1;
		float lampada = pow(max(d.y, 0.0), 12.0) * smoothstep(0.35, 0.9, 0.5 + 0.5 * sin(d.x * 11.0) * sin(d.z * 11.0));
		c += vec3(1.0, 0.92, 0.76) * lampada * 3.0;
		// una fila di finestre alte sui fianchi: la riga di luce che corre sulle fusoliere
		c += vec3(0.42, 0.52, 0.80) * smoothstep(0.82, 0.95, abs(d.x)) * smoothstep(0.03, 0.008, abs(d.y - 0.22)) * 2.0;
		COLOR = c;
	} else {
		vec3 c = stendi(d, sin(TIME * 0.006) * 0.012 * smoothstep(0.02, 0.2, d.y));
		vec2 piano = normalize(d.xz);
		float verso = max(dot(piano, normalize(s.xz)), 0.0);
		// un alone chiaro dove sta il sole, dietro le nuvole basse
		c += vec3(1.0, 0.86, 0.60) * pow(max(dot(d, normalize(vec3(s.x, 0.05, s.z))), 0.0), 90.0) * 0.30;
		if (d.y < 0.0) {
			// lo scintillio del mare: puntini che si accendono e si spengono lungo la scia del sole
			vec2 uv = d.xz / (-d.y + 0.012);
			float onde = texture(rumore, uv * 0.021 + vec2(TIME * 0.004, 0.0)).r * texture(rumore, uv * 0.047 - vec2(0.0, TIME * 0.006)).r;
			c += vec3(1.0, 0.93, 0.78) * pow(verso, 90.0) * smoothstep(0.30, 0.46, onde) * 0.9;
		}
		// la curva dello schermo schiarisce i mezzi toni: qui si tolgono, così il cielo resta quello della fotografia
		COLOR = pow(c, vec3(1.32)) * mix(0.25, 0.92, acceso);
	}
}
