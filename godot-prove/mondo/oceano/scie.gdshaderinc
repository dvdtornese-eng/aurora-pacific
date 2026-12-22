// Scie delle navi, disegnate a partire da posizione, rotta e velocità (nessuno stato accumulato): baffo di prua,
// schiuma lungo i fianchi, V di Kelvin (aperta di 19,47°) e scia turbolenta di poppa.
const int SCAFI_MAX = 8;
const float APERTURA_KELVIN = 0.3536;      // tan(19,47°)
uniform int n_scafi = 0;
uniform vec4 scafo_posto[SCAFI_MAX];       // x, z, direzione della prua (x, z)
uniform vec4 scafo_misure[SCAFI_MAX];      // lunghezza, larghezza, velocità (m/s), 0

struct Scia {
	float schiuma;   // quanta superficie è bianca
	float aria;      // bollicine sotto il pelo (acqua verde-azzurra)
	float liscio;    // le onde piccole sono spianate
	vec2 pendenza;   // onde della V
};

Scia leggi_scie(vec2 p, float rumore_largo, float rumore_fine, float impronta) {
	Scia s = Scia(0.0, 0.0, 0.0, vec2(0.0));
	for (int i = 0; i < n_scafi; i++) {
		vec2 dir = scafo_posto[i].zw;
		vec2 fianco = vec2(-dir.y, dir.x);
		vec2 d = p - scafo_posto[i].xy;
		float avanti = dot(d, dir);
		float lato = dot(d, fianco);
		float lungo = scafo_misure[i].x;
		float largo = scafo_misure[i].y;
		float vel = scafo_misure[i].z;
		float x = lungo * 0.5 - avanti;                        // metri dalla prua verso poppa
		float al = abs(lato);
		if (x < -6.0 || x > 2200.0 || al > largo * 2.0 + max(x, 0.0) * 0.42 + 8.0) {
			continue;
		}
		float forza = smoothstep(1.0, 9.0, vel);
		float t = clamp(x / lungo, 0.0, 1.0);
		float semi = largo * 0.5 * clamp(1.0 - pow(abs(2.0 * t - 1.0), 2.6), 0.0, 1.0);
		if (t > 0.5) {
			semi = largo * 0.5 * (1.0 - 0.25 * smoothstep(0.75, 1.0, t));
		}
		// fianchi: un orlo di schiuma che cresce verso poppa
		if (x < lungo * 1.02) {
			float fuori = max(al - semi, 0.0);
			float orlo = exp(-fuori / (1.0 + 3.5 * t + 3.0 * rumore_fine)) * smoothstep(-3.0, 3.0, x);
			s.schiuma = max(s.schiuma, orlo * forza * (0.55 + 0.45 * t));
		}
		float dopo = max(x, 0.0);
		// baffo di prua e braccia della V
		float braccio = largo * 0.12 + dopo * APERTURA_KELVIN;
		float dal_braccio = al - braccio + (rumore_largo - 0.5) * min(dopo * 0.05, 9.0);
		float spesso = 1.3 + dopo * 0.05 + 0.6 * impronta;
		float cresta = exp(-pow(dal_braccio / spesso, 2.0)) * smoothstep(-5.0, 4.0, x);
		// verso la coda il braccio si sfrangia in ciuffi obliqui
		float ciuffi = mix(1.0, 0.35 + 1.3 * smoothstep(0.2, 0.9, sin(dopo * 0.21 + al * 0.33 + rumore_largo * 7.0) * 0.5 + 0.5), smoothstep(10.0, 90.0, dopo));
		s.schiuma = max(s.schiuma, cresta * forza * exp(-dopo / (lungo * 1.1)) * (0.45 + 0.5 * rumore_fine) * ciuffi);
		s.aria = max(s.aria, cresta * forza * exp(-dopo / (lungo * 2.0)) * 0.45);
		// onde della V: divergenti (creste a 55° dalla rotta) lungo i bracci, trasversali dentro
		float dentro = smoothstep(braccio * 1.12 + 3.0, braccio * 0.85, al) * smoothstep(0.0, lungo * 0.3, x);
		if (dentro > 0.0) {
			float onda_t = 6.2832 * vel * vel / 9.81;
			float onda_d = max(onda_t * 0.33, 6.0);
			float vicino_braccio = smoothstep(0.35, 0.95, al / (braccio + 2.0));
			float spegne = exp(-dopo / 900.0) * forza * (1.0 - smoothstep(onda_d * 0.2, onda_d * 0.6, impronta));
			vec2 k = normalize(-dir * 0.574 + fianco * sign(lato) * 0.819);
			float fase = 6.2832 / onda_d * (dopo * 0.574 + al * 0.819) + rumore_largo * 2.0;
			s.pendenza += k * cos(fase) * 0.16 * vicino_braccio * dentro * spegne;
			s.pendenza += -dir * cos(6.2832 / onda_t * dopo) * 0.035 * (1.0 - vicino_braccio) * dentro * spegne;
			s.schiuma = max(s.schiuma, pow(max(sin(fase), 0.0), 6.0) * vicino_braccio * dentro * forza * exp(-dopo / (lungo * 0.9)) * rumore_fine * 0.8);
		}
		// scia turbolenta: parte sotto la poppa, si allarga e sbiadisce in centinaia di metri
		float poppa = x - lungo * 0.9;
		if (poppa > 0.0) {
			float mezza = largo * 0.5 + pow(poppa, 0.8) * 0.2 + (rumore_largo - 0.5) * min(poppa * 0.08, 10.0);
			float q = al / max(mezza, 1.0);
			float nucleo = 1.0 - smoothstep(0.55, 1.15, q);
			float bordi = exp(-pow((q - 0.85) * 3.5, 2.0));
			float nasce = smoothstep(0.0, lungo * 0.12, poppa);
			float grumi = smoothstep(0.25, 0.75, rumore_largo * 0.55 + rumore_fine * 0.45);
			float bianca = (nucleo * exp(-poppa / 230.0) + bordi * 0.45 * exp(-poppa / 420.0)) * (0.35 + 0.95 * grumi);
			s.schiuma = max(s.schiuma, clamp(bianca * nasce * forza * 1.15, 0.0, 1.0));
			s.aria = max(s.aria, nucleo * nasce * forza * exp(-poppa / 520.0));
			s.liscio = max(s.liscio, (1.0 - smoothstep(0.8, 1.5, q)) * nasce * forza * exp(-poppa / 1100.0));
		}
	}
	return s;
}
