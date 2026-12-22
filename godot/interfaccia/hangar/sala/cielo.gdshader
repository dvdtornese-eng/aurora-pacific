shader_type sky;
// Fuori: il mattino sul Pacifico (cielo, cumuli, mare). Nei riflessi (cubemap): l'interno del capannone, con il portone
// chiaro e le lampade, così le vernici riflettono quello che hanno attorno.

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 sole_verso = vec3(0.35, 0.36, 0.86);

float nuvole(vec2 p) {
	return texture(rumore, p * 0.11).r * 0.55 + texture(rumore, p * 0.29 + vec2(0.3, 0.7)).r * 0.3
		+ texture(rumore, p * 0.83).r * 0.15;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sole_verso);
	if (AT_CUBEMAP_PASS) {
		vec3 c = d.y > 0.0 ? mix(vec3(0.17, 0.15, 0.12), vec3(0.035, 0.038, 0.05), smoothstep(0.0, 0.8, d.y))
			: mix(vec3(0.14, 0.12, 0.10), vec3(0.06, 0.055, 0.05), smoothstep(0.0, -0.8, d.y));
		float porta = smoothstep(0.45, 0.7, d.z) * smoothstep(0.7, 0.3, abs(d.x)) * smoothstep(0.55, 0.05, d.y) * smoothstep(-0.12, 0.02, d.y);
		c += mix(vec3(1.0, 0.82, 0.58), vec3(0.62, 0.76, 1.0), smoothstep(0.0, 0.35, d.y)) * porta * 1.3;
		float lampada = pow(max(d.y, 0.0), 12.0) * smoothstep(0.35, 0.9, 0.5 + 0.5 * sin(d.x * 11.0) * sin(d.z * 11.0));
		c += vec3(1.0, 0.82, 0.55) * lampada * 3.0;
		// una fila di finestre alte sui fianchi: la riga di luce che corre sulle fusoliere
		c += vec3(0.55, 0.66, 0.85) * smoothstep(0.82, 0.95, abs(d.x)) * smoothstep(0.03, 0.008, abs(d.y - 0.22)) * 2.0;
		COLOR = c;
	} else {
		float h = d.y;
		vec3 orizzonte = vec3(0.93, 0.72, 0.50);
		vec3 c = mix(orizzonte, vec3(0.45, 0.62, 0.80), smoothstep(0.0, 0.16, h));
		c = mix(c, vec3(0.13, 0.27, 0.49), smoothstep(0.14, 0.75, h));
		float verso_sole = max(dot(d, s), 0.0);
		c += vec3(1.0, 0.72, 0.40) * (pow(verso_sole, 8.0) * 0.35 + pow(verso_sole, 600.0) * 4.0);
		if (h > 0.0) {
			vec2 uv = d.xz / (h + 0.16);
			float n = nuvole(uv);
			float corpo = smoothstep(0.52, 0.70, n) * smoothstep(0.0, 0.07, h);
			float cima = smoothstep(0.52, 0.70, nuvole(uv * 0.93));
			vec3 chiaro = mix(vec3(1.0, 0.82, 0.62), vec3(0.98, 0.95, 0.92), smoothstep(0.05, 0.4, h));
			c = mix(c, mix(vec3(0.46, 0.50, 0.62), chiaro, clamp(1.0 - (n - 0.55) * 3.0 + (cima - corpo), 0.0, 1.0)), corpo * 0.95);
		} else {
			// il mare, con lo scintillio verso il sole
			vec2 uv = d.xz / (-h + 0.015);
			float onde = texture(rumore, uv * 0.05).r * texture(rumore, uv * 0.017 + vec2(0.5)).r;
			vec3 mare = mix(vec3(0.34, 0.42, 0.50), vec3(0.035, 0.11, 0.17), smoothstep(0.0, -0.12, h));
			float scia = pow(max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(s.x, 0.0, s.z))), 0.0), 40.0);
			mare += vec3(1.0, 0.74, 0.44) * scia * smoothstep(0.17, 0.34, onde) * smoothstep(-0.3, 0.0, h) * 0.9;
			c = mix(c, mare, smoothstep(0.0, -0.004, h));
		}
		// un filo sotto il pieno giorno: l'aereo e le scritte restano davanti
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		COLOR = c * 0.7;
#else
		// la curva filmica di Forward+ e Mobile sbiadisce i colori chiari: li si tiene più pieni
		COLOR = pow(c, vec3(1.45)) * 0.72;
#endif
	}
}
