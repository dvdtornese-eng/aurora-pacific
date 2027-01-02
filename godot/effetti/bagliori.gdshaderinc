// La luce calda di scoppi e fuochi su ciò che sta vicino, senza luci vere (vedi effetti/bagliori.gd). Solo aritmetica, al più quattro
// fonti; un posto vuoto costa un confronto. Va incluso dopo comune/aria.gdshaderinc (tempo_mondo, buio, sole_dir, origine).
#ifndef BAGLIORI_INCLUSO
#define BAGLIORI_INCLUSO
global uniform mat4 baglio_dove;    // per colonna: posizione vera, raggio
global uniform mat4 baglio_dati;    // forza, ora di nascita, durata del lampo (negativa: fuoco), seme
global uniform mat4 baglio_moto;    // velocità, ora in cui il fuoco finisce

const vec3 BAGLIO_COLORE = vec3(1.0, 0.43, 0.12);     // l'alone caldo degli scoppi, lineare

float baglio_rumore(float x) {
	vec2 h = fract((floor(x) + vec2(0.0, 1.0)) * 0.1031);
	h *= h + 33.33;
	h = fract(h * (h + h));
	float f = fract(x);
	return mix(h.x, h.y, f * f * (3.0 - 2.0 * f));
}

// quanto vale adesso la fonte i. Di giorno pieno il sole la copre quasi tutta: si vede al tramonto e di notte
float baglio_forza(int i) {
	vec4 d = baglio_dati[i];
	if (d.x <= 0.0) {
		return 0.0;
	}
	float t = tempo_mondo - d.y;
	if (t < 0.0) {
		return 0.0;
	}
	float k;
	if (d.z > 0.0) {
		// il lampo secco, poi il chiarore della palla di fuoco che si spegne
		float a = max(1.0 - t / d.z, 0.0), b = max(1.0 - t / (d.z * 5.0), 0.0);
		k = a * a + 0.4 * b * b;
	} else {
		k = smoothstep(0.0, 0.6, t) * clamp(baglio_moto[i].w - tempo_mondo, 0.0, 1.0)
				* (0.50 + 0.70 * baglio_rumore(tempo_mondo * 6.0 + d.w) + 0.30 * baglio_rumore(tempo_mondo * 15.0 + d.w * 3.0));
	}
	return d.x * k * mix(0.12, 1.0, max(buio, 1.0 - smoothstep(0.12, 0.60, sole_dir.y)));
}

vec3 baglio_posto(int i) {
	return baglio_dove[i].xyz + (baglio_dati[i].z > 0.0 ? vec3(0.0) : baglio_moto[i].xyz * (tempo_mondo - baglio_dati[i].y));
}

float baglio_calo(float dist, float raggio) {
	float r = dist * dist / (raggio * raggio);
	float orlo = max(1.0 - r, 0.0);
	return orlo * orlo / (1.0 + 8.0 * r);
}

// la luce che arriva in un punto vero con quella normale; `avvolge` fa girare la luce oltre il profilo (0 = niente)
vec3 baglio_su(vec3 punto, vec3 n, float avvolge) {
	float somma = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = baglio_forza(i);
		if (k <= 0.0) {
			continue;
		}
		vec3 d = baglio_posto(i) - punto;
		float dist = max(length(d), 0.1);
		somma += k * baglio_calo(dist, baglio_dove[i].w) * clamp((dot(n, d) / dist + avvolge) / (1.0 + avvolge), 0.0, 1.0);
	}
	return BAGLIO_COLORE * (somma / (1.0 + 0.3 * somma));      // piegata: molte fonti insieme non bruciano
}

// sul mare: il riflesso caldo spezzato dalle onde (la stessa pendenza `g` e varianza `var` del sole) e la macchia sotto lo scoppio
vec3 baglio_mare(vec3 scena, vec3 n, vec3 v, vec2 g, float var, float bianca) {
	vec3 punto = scena + vec3(origine.x, 0.0, origine.z);
	float somma = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = baglio_forza(i);
		if (k <= 0.0) {
			continue;
		}
		vec3 d = baglio_posto(i) - punto;
		d.y = max(d.y, 3.0);
		float dist = length(d), raggio = baglio_dove[i].w;
		vec3 l = d / dist;
		vec3 h = normalize(l + v);
		vec2 scarto = -h.xz / max(h.y, 0.05) - g;
		float specchio = exp(-dot(scarto, scarto) / (var * 1.5 + 0.025)) * (0.06 + pow(1.0 - clamp(dot(v, h), 0.0, 1.0), 5.0));
		float macchia = baglio_calo(dist, raggio) * (0.5 + 0.5 * max(dot(n, l), 0.0));
		somma += k * (macchia * (0.055 + 0.45 * bianca) + baglio_calo(dist, raggio * 2.2) * specchio * 2.2 * (1.0 - bianca));
	}
	return BAGLIO_COLORE * (somma / (1.0 + 2.5 * somma));
}
#endif
