// Il bordo strappato e l'interno dei pezzi, uguali per il pezzo che vola (rottami) e per l'aereo che resta (monco): così combaciano.
// CUSTOM1.xyz = per ogni lato del triangolo 16·(pezzo di là + 1) + 4 + metri da quel lato; 0 = nessun taglio (strumenti/effetti/frantuma.gd)
#ifndef STRAPPO_INCLUSO
#define STRAPPO_INCLUSO

// metri dallo strappo più vicino. `insieme` = i pezzi ancora attaccati a questo: verso di loro la lamiera è intera
float strappo_bordo(vec3 lati, int insieme) {
	float vicino = 8.0;
	for (int c = 0; c < 3; c++) {
		float v = c == 0 ? lati.x : (c == 1 ? lati.y : lati.z);
		int altro = int(floor(v / 16.0)) - 1;
		if (altro >= 0 && ((insieme >> altro) & 1) == 0) {
			vicino = min(vicino, v - 16.0 * float(altro + 1) - 4.0);
		}
	}
	return vicino;
}

// `cotto` 0 = strappato dall'aria, 1 = uscito da uno scoppio. Restituisce false dove la lamiera manca
bool strappo(inout Pelle s, float bordo, vec3 p, float seme, float cotto, float eta, bool davanti, float passo) {
	vec3 q = p + seme * 7.0;
	vec4 n1 = textureLod(rumore, q * 0.21, lod_di(passo, 0.21));
	vec4 n2 = textureLod(rumore, q * 0.83, lod_di(passo, 0.83));
	vec4 n3 = textureLod(rumore, q * 2.1, lod_di(passo, 2.1));
	if (bordo < 0.14 && bordo < (n3.g - 0.36) * 0.26 + (n2.b - 0.45) * 0.1) { return false; }
	float brace = (1.0 - smoothstep(0.7, 3.2, eta)) * cotto;
	float tremolio = 0.6 + 0.8 * textureLod(rumore, q * 1.3 + vec3(0.0, -eta * 0.4, -eta * 0.9), lod_di(passo, 1.3)).b;

	// annerito dallo scoppio: chiazze di fuliggine morbide, più fitte vicino al bordo
	float macchie = n1.r * 0.65 + n2.g * 0.35;
	float fumo = max(smoothstep(0.62 - 0.26 * cotto, 0.86 - 0.18 * cotto, macchie + (1.0 - smoothstep(0.0, 0.8, bordo)) * 0.14),
		smoothstep(0.42, 0.7, macchie + (1.0 - smoothstep(0.0, 0.45, bordo)) * 0.3 - 0.12) * (1.0 - smoothstep(0.2, 0.7, bordo)));
	s.alb = mix(s.alb, s.alb * 0.14 + vec3(0.004), fumo * 0.88);
	s.ruv = mix(s.ruv, 0.82, fumo);
	s.met *= 1.0 - fumo * 0.75;

	// bordo: carbone dove ha bruciato, un filo di lamiera nuda, poca brace
	float d = bordo + (n2.b - 0.5) * 0.22 + (n3.b - 0.5) * 0.08;
	float carbone = (1.0 - smoothstep(0.08, 0.3, d)) * mix(0.35, 1.0, cotto);
	s.alb = mix(s.alb, vec3(0.008, 0.007, 0.006), carbone * 0.88);
	s.ruv = mix(s.ruv, 0.85, carbone);
	s.met *= 1.0 - carbone;
	float labbro = (1.0 - smoothstep(0.09, 0.14, d)) * smoothstep(0.46, 0.66, n2.a * 0.6 + n3.r * 0.4 + (1.0 - cotto) * 0.1);
	s.alb = mix(s.alb, vec3(0.28, 0.29, 0.3) * (0.5 + n3.a), labbro);
	s.met = mix(s.met, 0.85, labbro);
	s.ruv = mix(s.ruv, 0.45, labbro);
	float accese = (1.0 - smoothstep(0.1, 0.27, d)) * smoothstep(0.5, 0.66, n2.r * 0.45 + n3.g * 0.55) * (1.0 - labbro);
	s.emi += mix(vec3(0.6, 0.035, 0.0), vec3(1.0, 0.24, 0.012), smoothstep(0.35, 0.75, n3.r)) * accese * brace * tremolio * 1.9;

	if (!davanti) {
		// dentro: buio, ordinate e correntini appena accennati, brace
		float ordinate = 1.0 - smoothstep(0.022, 0.045 + passo, abs(fract(p.z / 0.52) - 0.5) * 0.52);
		float correntini = 1.0 - smoothstep(0.008, 0.024 + passo, abs(fract((p.x + p.y * 0.7) / 0.37) - 0.5) * 0.37);
		float telaio = max(ordinate, correntini * 0.5);
		vec3 pulito = vec3(0.075, 0.08, 0.05);      // il fondo verdastro dato in fabbrica
		s.alb = mix(vec3(0.006, 0.0055, 0.005) + vec3(0.012, 0.011, 0.009) * n2.g, mix(pulito, vec3(0.04, 0.037, 0.026), cotto), telaio * (0.3 + n2.r));
		s.met = 0.2 * telaio;
		s.ruv = 0.75;
		s.spec = 0.1;
		s.ao = 0.45 + 0.35 * telaio;
		s.fn = 0.0;
		s.piega = vec3(0.0);
		float fuoco = (1.0 - smoothstep(0.02, 0.4, d)) * smoothstep(0.62, 0.8, n2.r * 0.5 + n3.b * 0.5);
		s.emi = vec3(0.9, 0.12, 0.006) * fuoco * brace * tremolio * 1.6;
	}
	return true;
}

#endif
