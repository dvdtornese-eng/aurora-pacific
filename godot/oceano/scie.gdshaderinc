// Scie delle navi: baffo di prua, schiuma lungo i fianchi, V di Kelvin (aperta di 19,47°), acqua battuta dalle eliche e la
// lunga striscia liscia e più chiara che resta per centinaia di metri. Si disegnano da posizione, prua e velocità; in
// virata seguono la rotta dell'ultimo minuto (rotta.gd). La trama della schiuma è legata ai metri percorsi e al traverso,
// quindi resta ferma sull'acqua mentre la nave va avanti.
const int SCAFI_MAX = 8;
const int ROTTA_PUNTI = 16;
const float APERTURA_KELVIN = 0.3536;      // tan(19,47°)
const float FINE_SCIA = 2400.0;            // metri dietro la prua oltre i quali non resta niente
uniform int n_scafi = 0;
uniform vec4 scafo_posto[SCAFI_MAX];       // x, z, direzione della prua (x, z)
uniform vec4 scafo_misure[SCAFI_MAX];      // lunghezza, larghezza, velocità (m/s), metri percorsi
uniform vec4 scafo_scatola[SCAFI_MAX];     // x e z minime e massime della scia curva
uniform int scafo_punti[SCAFI_MAX];        // punti di rotta dietro la nave (0 = scia dritta)
uniform vec3 scafo_rotta[128];             // SCAFI_MAX × ROTTA_PUNTI: x, z, metri di rotta dal centro della nave

// filamenti marmorizzati (R), strie (G), grumi (B), grana (A): cuoci/cuoci_schiuma.py
uniform sampler2D schiuma_trama : filter_linear_mipmap_anisotropic, repeat_enable;

struct Scia {
	float schiuma;   // quanto il bianco copre il pixel
	float aria;      // bollicine sotto il pelo (acqua più chiara)
	float liscio;    // le onde piccole sono spianate
	float grana;     // chiaroscuro dentro la schiuma
	vec2 pendenza;   // onde della V
};

// grumi senza letture di texture (per bordi della scia, sbuffi, frangenti): valori 0..1 a celle di lato 1. `lontano`
// (0..1) li porta alla media quando la cella è più piccola del pixel, così non brulicano
float grumo(vec2 p, float lontano) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	uvec2 c = uvec2(ivec2(i));
	uint k = c.x * 1597u + c.y * 51749u;
	vec4 v = vec4(float(aria_hash(k) >> 8u), float(aria_hash(k + 1597u) >> 8u), float(aria_hash(k + 51749u) >> 8u),
			float(aria_hash(k + 53346u) >> 8u)) / 16777216.0;
	float n = mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
	return mix(clamp((n - 0.5) * 1.6 + 0.5, 0.0, 1.0), 0.5, lontano);
}

// metri dietro la prua (x), metri di traverso (y, positivo a dritta) e direzione della nave quando è passata di lì (zw)
vec4 nella_rotta(int i, vec2 p) {
	vec2 centro = scafo_posto[i].xy;
	vec2 dir = scafo_posto[i].zw;
	float mezzo = scafo_misure[i].x * 0.5;
	vec2 d = p - centro;
	float avanti = dot(d, dir);
	int n = scafo_punti[i];
	if (n == 0) {
		return vec4(mezzo - avanti, dot(d, vec2(-dir.y, dir.x)), dir);
	}
	// primo tratto: lo scafo, rigido, dal centro in avanti
	vec2 scarto = d - dir * max(avanti, 0.0);
	float vicina = dot(scarto, scarto);
	vec4 esce = vec4(mezzo - max(avanti, 0.0), dot(d, vec2(-dir.y, dir.x)), dir);
	vec2 a = centro;
	float sa = 0.0;
	for (int k = 0; k < n; k++) {
		vec3 b = scafo_rotta[i * ROTTA_PUNTI + k];
		vec2 tratto = b.xy - a;
		float lungo = max(length(tratto), 0.01);
		vec2 verso = -tratto / lungo;
		float t = dot(p - a, tratto) / (lungo * lungo);
		t = k < n - 1 ? clamp(t, 0.0, 1.0) : max(t, 0.0);      // l'ultimo tratto continua dritto
		scarto = p - a - tratto * t;
		float q = dot(scarto, scarto);
		if (q < vicina) {
			vicina = q;
			float fuori = dot(scarto, vec2(-verso.y, verso.x));
			esce = vec4(mezzo + sa + t * lungo, sqrt(q) * (fuori < 0.0 ? -1.0 : 1.0), verso);
		}
		a = b.xy;
		sa = b.z;
	}
	return esce;
}

Scia leggi_scie(vec2 p, vec2 dpx, vec2 dpy, float impronta) {
	Scia s = Scia(0.0, 0.0, 0.0, 0.5, vec2(0.0));
	for (int i = 0; i < n_scafi; i++) {
		if (scafo_punti[i] > 0 && (any(lessThan(p, scafo_scatola[i].xy)) || any(greaterThan(p, scafo_scatola[i].zw)))) {
			continue;
		}
		float lungo = scafo_misure[i].x;
		float largo = scafo_misure[i].y;
		float vel = scafo_misure[i].z;
		float forza = smoothstep(1.5, 11.0, vel);
		if (forza <= 0.0) {
			continue;
		}
		vec4 r = nella_rotta(i, p);
		float x = r.x;
		float al = abs(r.y);
		float dopo = max(x, 0.0);
		float braccio = largo * 0.15 + dopo * APERTURA_KELVIN;
		if (x < -8.0 || x > FINE_SCIA || al > braccio * 1.15 + largo + 14.0) {
			continue;
		}
		vec2 verso = r.zw;
		vec2 fianco = vec2(-verso.y, verso.x);
		// coordinate della trama: metri di strada (fermi sull'acqua) e traverso
		vec2 w = vec2(scafo_misure[i].w + lungo * 0.5 - x, r.y);
		vec2 dwx = vec2(dot(dpx, verso), dot(dpx, fianco));
		vec2 dwy = vec2(dot(dpy, verso), dot(dpy, fianco));
		vec4 grumi = textureGrad(schiuma_trama, w / vec2(113.0, 47.0), dwx / vec2(113.0, 47.0), dwy / vec2(113.0, 47.0));
		// i bordi si sfrangiano solo lungo la rotta (diversi a dritta e a sinistra): se cambiassero anche di traverso
		// lascerebbero isolette di schiuma in fila fuori dalla scia. Il rumore è quello della trama (grumi), non onde
		// regolari: niente denti di sega
		float lato_s = r.y < 0.0 ? 0.43 : 0.0;
		float sfr = (grumo(vec2(w.x / 31.0, lato_s * 40.0), smoothstep(8.0, 30.0, impronta)) - 0.5) * 0.46;
		// sbuffi di decine di metri lungo la scia: l'acqua battuta esce a grumi
		float puff = grumo(w / vec2(34.0, 23.0), smoothstep(6.0, 22.0, impronta));
		float sbuffo = smoothstep(0.22, 0.78, puff * 0.62 + grumi.b * 0.38);
		float q = 0.0;       // parte coperta dal merletto
		float densa = 0.0;   // schiuma piena

		// ---- baffo di prua e schiuma lungo i fianchi ----
		float t = clamp(x / lungo, 0.0, 1.0);
		float semi = largo * 0.5 * clamp(1.0 - pow(abs(2.0 * t - 1.0), 2.6), 0.0, 1.0);
		if (t > 0.5) {
			semi = largo * 0.5 * (1.0 - 0.22 * smoothstep(0.75, 1.0, t));
		}
		if (x < lungo * 1.05) {
			float nasce = smoothstep(-5.0, 1.0, x);
			float asse = semi + 0.8 + max(x - lungo * 0.06, 0.0) * 0.085;
			float spesso = 1.4 + 3.8 * min(lungo / 60.0, 1.0) * smoothstep(0.0, lungo * 0.22, x) + 0.4 * impronta;
			float dal = (al - asse + sfr * spesso * 1.7) / spesso;
			float baffo = exp(-dal * dal) * nasce;
			densa = baffo * (1.35 - 1.05 * smoothstep(lungo * 0.04, lungo * 0.38, x));
			q = baffo * (1.0 - 0.45 * smoothstep(lungo * 0.3, lungo, x));
			float orlo = exp(-max(al - semi, 0.0) / (1.8 + 3.0 * t + 4.0 * max(sfr, 0.0))) * smoothstep(-2.0, 4.0, x);
			densa = max(densa, exp(-max(al - semi, 0.0) / 1.3) * nasce * 0.75);
			q = max(q, orlo * (0.45 + 0.20 * t));
			// dietro la poppa sfuma nella scia: tagliata di netto lasciava una riga dritta sull'acqua attorno agli scafi piccoli
			float resta = 1.0 - smoothstep(0.88, 1.05, x / lungo);
			densa *= resta;
			q *= resta;
		}

		// ---- acqua battuta dalle eliche: piena a poppa, poi merletto, poi solo liscia e chiara ----
		float y = x - lungo * 0.9;
		float ampia = semi;      // mezza larghezza dell'acqua battuta: lì i bracci non si disegnano
		if (y > 0.0) {
			float nasce = smoothstep(0.0, lungo * 0.07, y);
			// stretta a poppa, poi si allarga sempre: a un chilometro è tre volte la nave
			float cuore = (largo * 0.34 + pow(y, 0.66) * 0.56) * (1.0 + sfr * 0.55);
			float larga = max(largo * 0.50 + min(y, 1500.0) * 0.095, cuore * 1.25);      // senza sfrangiature
			ampia = larga * (1.0 + sfr * 0.75);
			// i vortici spingono l'orlo dentro e fuori: bordo a grumi, non una lama
			float al_t = max(al + (puff - 0.5) * cuore * 0.55 + (grumi.b - 0.5) * cuore * 0.30, 0.0);
			float dentro_cuore = 1.0 - smoothstep(0.30, 1.40, al_t / cuore);
			float dentro = 1.0 - smoothstep(0.45, 1.25, al_t / ampia);
			densa = max(densa, dentro_cuore * nasce * 1.20 * exp(-y / (35.0 + vel * 5.5)) * (0.55 + 0.80 * sbuffo));
			float orli = (al / ampia - 0.82) * 4.0;
			float velo = dentro * (0.66 * exp(-y / 300.0) + 0.20 * exp(-y / 900.0))
					+ exp(-orli * orli) * 0.30 * exp(-y / 260.0)
					+ dentro_cuore * 0.30 * exp(-y / 320.0);
			q = max(q, velo * nasce * mix(1.0, 0.55 + 0.90 * sbuffo, smoothstep(10.0, 90.0, y)));
			s.aria = max(s.aria, forza * nasce * (dentro * 0.75 * exp(-y / 520.0) + dentro_cuore * 0.45 * exp(-y / 260.0)));
			s.liscio = max(s.liscio, forza * nasce * (1.0 - smoothstep(0.55, 1.70, al / larga)) * exp(-y / 1100.0));
			// subito a poppa l'acqua non è liscia: ribolle, a gobbe di pochi metri ferme sull'acqua
			float smossa = forza * nasce * dentro_cuore * exp(-y / 150.0) * (1.0 - smoothstep(1.0, 3.5, impronta));
			if (smossa > 0.01) {
				vec2 gobbe = vec2(grumo(w / vec2(6.0, 4.5), 0.0), grumo(w / vec2(4.5, 6.0) + 17.0, 0.0)) - 0.5;
				s.pendenza += gobbe * smossa * 0.75;
			}
		}

		// ---- i bracci della V: creste corte sfalsate, con un po' di schiuma solo vicino alla nave ----
		float onda_d = clamp(1.571 * vel * vel / 9.81, 9.0, 60.0);     // un quarto della lunghezza delle onde trasversali
		float dal_braccio = al - braccio + sfr * min(dopo * 0.07, 8.0);
		float spesso_b = 2.4 + dopo * 0.045 + 0.5 * impronta;
		float fase = 6.2832 / onda_d * (dopo * 0.574 + al * 0.819) + grumi.r * 3.5 + grumi.b * 2.0;
		float creste = smoothstep(0.0, 1.0, sin(fase));
		float cresta = exp(-pow(dal_braccio / spesso_b, 2.0)) * smoothstep(-5.0, 3.0, x);
		float fascia = exp(-pow(dal_braccio / (spesso_b + 3.0), 2.0)) * smoothstep(0.0, lungo * 0.2, x);
		// la schiuma dei bracci sta solo sulle creste, a tratti obliqui, e solo vicino alla nave
		float fuori_scia = smoothstep(ampia * 0.9, ampia * 1.7, al);
		float cime = fascia * smoothstep(0.45, 1.0, sin(fase)) * fuori_scia * exp(-dopo / (lungo * 0.55));
		q = max(q, cresta * (0.30 + 0.35 * creste) * exp(-dopo / (lungo * 1.3)));
		// l'onda del braccio non è uguale dappertutto: a tratti si spegne
		float spegne = exp(-dopo / 520.0) * forza * (1.0 - smoothstep(onda_d * 0.22, onda_d * 0.70, impronta))
				* (0.75 + 0.5 * grumi.g);
		vec2 k = -verso * 0.574 + fianco * (r.y < 0.0 ? -0.819 : 0.819);
		s.pendenza += k * cos(fase) * 0.16 * fascia * spegne;
		// da in alto i bracci si leggono come due righe d'acqua mossa, più chiara, che durano centinaia di metri
		s.aria = max(s.aria, cresta * (0.35 + 0.65 * creste) * fuori_scia * 0.34 * exp(-dopo / (lungo * 2.2)) * forza);
		// le onde trasversali dentro la V, appena accennate
		float dentro_v = (1.0 - smoothstep(braccio * 0.55, braccio, al)) * smoothstep(lungo, lungo * 1.6, x);
		float onda_t = onda_d * 4.0;
		s.pendenza -= verso * cos(6.2832 / onda_t * dopo + grumi.r * 3.0) * 0.022 * dentro_v * exp(-dopo / 600.0) * forza;

		q = clamp(q * forza, 0.0, 1.0);
		densa = clamp(densa * forza, 0.0, 1.3);
		if (q < 0.004 && densa < 0.004 && cime < 0.004) {
			continue;
		}
		// ---- merletto: filamenti lunghi nel verso della scia, sfrangiati ----
		// a chiazze anche viste da lontano: la scia non è una striscia di vernice
		float chiazze = smoothstep(0.18, 0.82, grumi.b * 0.65 + grumi.r * 0.35);
		q = clamp(q * (0.55 + 0.90 * chiazze), 0.0, 1.0);
		vec2 torto = vec2(grumi.r - 0.5, grumi.b - 0.5);
		const vec2 LARGA = vec2(109.0, 53.0);
		const vec2 STRETTA = vec2(43.0, 29.0);
		const mat2 STORTA = mat2(vec2(0.86, 0.51), vec2(-0.51, 0.86));     // girata: non si ripete lungo la rotta
		// derivate un po' strette: i filamenti restano leggibili anche quando il pixel è grande
		vec4 trama = textureGrad(schiuma_trama, w / LARGA + torto * vec2(0.16, 0.22), dwx * 0.6 / LARGA, dwy * 0.6 / LARGA);
		vec4 fine = textureGrad(schiuma_trama, STORTA * w / STRETTA + torto * 0.6, STORTA * dwx * 0.7 / STRETTA, STORTA * dwy * 0.7 / STRETTA);
		// filamenti lunghi (strie) e merletto fine, sovrapposti senza fare la media: la media li chiude in macchie
		float soglia = 0.90 - q + (fine.a - 0.5) * 0.22;      // la grana sfrangia i bordi
		float lunghi = smoothstep(soglia - 0.10, soglia + 0.58, trama.g * 0.8 + trama.r * 0.2);
		float fini = smoothstep(soglia - 0.10, soglia + 0.58, fine.r);
		float velata = 1.0 - (1.0 - lunghi * 0.66) * (1.0 - fini * 0.70);
		velata = clamp(velata * mix(0.55, 1.0, q) + q * 0.16, 0.0, 0.93) * smoothstep(0.0, 0.18, q);
		float marmo = trama.r * 0.45 + fine.r * 0.40 + fine.a * 0.15;
		float piena = clamp(densa * (0.24 + 1.15 * marmo) + max(densa - 0.95, 0.0) * 1.0 - 0.07, 0.0, 1.0);
		// vista di striscio la trama si perde nella media: restano gli sbuffi, o diventa una fascia di vernice
		float media = max(q * (0.18 + 0.45 * q), min(densa, 1.0) * (0.30 + 0.62 * sbuffo));
		float copre = mix(max(velata, piena), media, smoothstep(5.0, 18.0, impronta));
		copre = max(copre, clamp(cime * forza * (0.05 + 1.0 * chiazze) * smoothstep(0.1, 0.9, fine.r) * 0.95, 0.0, 0.7));
		if (copre > s.schiuma) {
			s.schiuma = copre;
			s.grana = mix(marmo, sbuffo, 0.3);
		}
	}
	return s;
}
