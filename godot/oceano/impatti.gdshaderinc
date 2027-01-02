// Dove qualcosa colpisce il mare (colpi, bombe, siluri, chi ci cade dentro, navi che vanno giù): un anello che si allarga e
// increspa la superficie, acqua smossa e chiara che resta qualche secondo, schiuma che si apre e si sfrangia. Entra nella stessa
// struttura delle scie (Scia), quindi prende la luce del mare. Lo riempie Oceano.evento. Va incluso dopo scie.gdshaderinc.
const int IMPATTI_MAX = 32;
uniform int n_impatti = 0;
uniform vec4 impatti[IMPATTI_MAX];     // x, z (coordinate vere), ora del colpo, raggio in metri (negativo = il mare che ribolle su una nave che affonda)
uniform vec4 impatti_riquadro;         // x e z minime e massime di tutto ciò che possono coprire: fuori non si fa nessun conto

// quanto dura, in secondi: gemella di Oceano.durata_impatto
float durata_impatto(float raggio) {
	return raggio < 0.0 ? 80.0 : 3.5 + raggio * 0.3;
}

void leggi_impatti(inout Scia s, vec2 p, vec2 dpx, vec2 dpy, float impronta) {
	for (int i = 0; i < n_impatti; i++) {
		vec4 c = impatti[i];
		vec2 d = p - c.xy;
		float q = dot(d, d);
		float eta = tempo_mondo - c.z;
		float dura = durata_impatto(c.w);
		if (eta < 0.0 || eta >= dura) {
			continue;
		}
		bool ribolle = c.w < 0.0;
		float R = abs(c.w);
		float f = eta / dura;
		float rr = R * (0.35 + 0.75 * sqrt(eta));      // il fronte dell'anello
		float w = R * 0.08 + 0.6 + 0.6 * impronta;
		float fin_dove = ribolle ? R * 1.9 : max(rr + 2.5 * w, R * 1.8);
		if (q > fin_dove * fin_dove) {
			continue;
		}
		float r = sqrt(q);
		vec2 verso = d / max(r, 0.01);
		float seme = fract(c.x * 0.0731 + c.y * 0.0417 + c.z * 0.173);
		// il bordo non è un cerchio: a lingue lungo il giro, più frastagliato mentre si apre
		float lingue = grumo(verso * 3.5 + seme * 40.0, 0.0) * 0.65 + grumo(verso * 9.0 + seme * 71.0, smoothstep(R * 0.1, R * 0.4, impronta)) * 0.35;

		float disco;
		float quanta;
		float acqua;
		float passo;      // metri coperti dalla trama della schiuma
		if (ribolle) {
			float nasce = smoothstep(0.0, 4.0, eta);
			float resta = 1.0 - smoothstep(0.55, 1.0, f);
			float largo = R * (0.75 + 0.55 * smoothstep(0.0, 30.0, eta)) * (0.65 + 0.70 * lingue);
			disco = (1.0 - smoothstep(0.35, 1.0, r / largo)) * nasce * resta;
			// bolle che salgono a ciuffi e scoppiano: due rumori che scorrono in versi opposti
			float lontano = smoothstep(2.0, 6.0, impronta);
			float a = grumo(d / 7.0 + vec2(eta * 0.55, -eta * 0.31), lontano);
			float b = grumo(d / 11.0 - vec2(eta * 0.23, -eta * 0.42) + 13.0, lontano);
			float bolle = smoothstep(0.38, 0.75, a * 0.5 + b * 0.5);
			quanta = disco * (0.50 + 0.80 * bolle) * (1.0 - 0.30 * f);
			acqua = disco;
			passo = 22.0;
			s.pendenza += (vec2(a, b) - 0.5) * disco * 0.55 * (1.0 - lontano);
		} else {
			float nasce = smoothstep(0.0, 0.25, eta);
			// ---- l'anello: due creste, la seconda più bassa; si vede come cambia il riflesso ----
			// mai un cerchio disegnato col compasso: il fronte va avanti e indietro lungo il giro
			float storto = rr * (1.0 + (lingue - 0.5) * 0.20);
			float x = (r - storto) / w;
			float x2 = (r - storto * 0.6) / w;
			float cresta = exp(-x * x);
			float cresta2 = exp(-x2 * x2);
			float alta = nasce * (1.0 - f) * (1.0 - f) * (1.0 - smoothstep(w * 0.8, w * 2.5, impronta));
			s.pendenza -= verso * (x * cresta + 0.55 * x2 * cresta2) * 0.80 * alta;
			float sul_fronte = cresta * nasce * (1.0 - f);
			s.aria = max(s.aria, sul_fronte * (0.28 + 0.62 * lingue));
			// un filo di schiuma sul fronte appena partito, a brandelli di pochi metri
			float filo_fronte = cresta * cresta * (1.0 - smoothstep(0.03, 0.30, f)) * nasce;
			if (filo_fronte > 0.01) {
				float brandelli = grumo(d / (1.2 + R * 0.09) + seme * 19.0, smoothstep(R * 0.04, R * 0.2, impronta));
				filo_fronte *= smoothstep(0.35, 0.85, brandelli * 0.6 + lingue * 0.4) * 0.60;
				if (filo_fronte > s.schiuma) {
					s.schiuma = filo_fronte;
					s.grana = brandelli;
				}
			}
			// ---- in mezzo: l'acqua smossa ----
			float largo = R * (0.50 + 0.45 * (1.0 - exp(-eta * 1.4)) + 0.25 * f) * (0.55 + 0.90 * lingue);
			float rn = r / largo;
			disco = 1.0 - smoothstep(0.45, 1.05, rn);
			// all'inizio piena, poi si apre dal centro e si sfrangia
			float aperta = mix(1.0, smoothstep(0.05, 0.75, rn), smoothstep(0.12, 0.55, f));
			quanta = disco * aperta * nasce * mix(1.0, 0.45, smoothstep(0.0, 0.45, f)) * (1.0 - smoothstep(0.35, 0.90, f));
			acqua = disco * nasce * (1.0 - smoothstep(0.40, 1.0, f));
			passo = clamp(R * 1.3, 9.0, 47.0);
		}
		s.aria = max(s.aria, acqua * 0.95);
		s.liscio = max(s.liscio, acqua * 0.8);
		if (quanta > 0.003) {
			vec2 giro = vec2(cos(seme * 6.283), sin(seme * 6.283));
			mat2 m = mat2(giro, vec2(-giro.y, giro.x));
			vec4 t = textureGrad(schiuma_trama, m * d / passo + seme * 5.0, m * dpx / passo, m * dpy / passo);
			float filo = clamp((t.r * 0.65 + t.g * 0.35 - 0.5) * 1.35 + 0.5, 0.0, 1.0);
			float copre = smoothstep(0.98 - quanta, 1.45 - quanta * 0.80, filo + 0.10) * smoothstep(0.0, 0.2, quanta);
			copre = max(copre, smoothstep(0.60, 1.0, quanta) * (0.45 + 0.50 * filo));
			copre = mix(copre, quanta * (0.30 + 0.50 * quanta), smoothstep(passo * 0.12, passo * 0.45, impronta)) * 0.94;
			if (copre > s.schiuma) {
				s.schiuma = copre;
				s.grana = filo;
			}
		}
	}
}
