// I danni sulla pelle: fori, squarci, graffi, olio e bruciature, tutto in coordinate dell'aereo (niente UV nuove).
// I dati stanno in una tessitura RGBA a virgola mobile corta (interi esatti fino a 2048), una riga per aereo (la scrive danni_visibili.gd):
//   0..47   colpi, due punti l'uno: (posizione, raggio) e (normale, tipo + seme)
//   48..79  quali colpi toccano ciascuna delle 8x4 celle (x, z): maschere di 24 bit in tre pezzi da 8
//   80..81  quanto sarà bruciata ogni zona alla fine: motore, ala sx, ala dx, fusoliera | coda
//   82..83  quando ha cominciato, in giri di GIRO secondi     84..85  più questi secondi     86..87  da quanto partiva
#ifndef DANNI_INCLUSI
#define DANNI_INCLUSI

uniform sampler2D dati : filter_nearest, repeat_disable;
uniform vec4 zone = vec4(-1.3, 1.1, 4.0, 0.7);                    // z del motore, |x| delle ali, z della coda, z dove prende fuoco un'ala
const float BRUCIA_IN = 7.0;                                      // s, come in danni_visibili.gd
const float GIRO = 16.0;                                          // s, idem

struct Ferite {
	float buco;        // copertura del foro
	float metallo;     // lamiera nuda
	float fumo;        // alone di fuliggine
	float olio;
	vec3 dentro;       // colore visto dentro il foro
	vec3 piega;        // normale piegata
	float tono;        // chiaroscuro della lamiera nuda
};

void colpo(vec4 a, vec4 b, vec3 p, vec3 ng, vec3 vista, float passo, inout Ferite f) {
	vec3 d = p - a.xyz;
	float r = a.w;
	vec3 n = b.xyz;
	int tipo = int(b.w);
	float seme = fract(b.w) * 61.0;
	float h = dot(d, n);
	float lontano = tipo == 3 ? 0.22 + max(d.z, 0.0) * 0.16 : max(r * 1.3, 0.16);
	// solo la faccia colpita: non trapassa l'ala sottile
	if (abs(h) > lontano || dot(ng, n) < 0.12) { return; }
	vec3 t = d - n * h;
	float dist = length(t) / r;
	if (dist > (tipo == 3 ? 18.0 : 7.5)) { return; }
	vec3 flusso = normalize(vec3(0.0, 0.0, 1.0) - n * n.z + vec3(0.0, 1e-3, 0.0));   // l'aria scorre verso la coda
	vec3 u = normalize(cross(n, abs(n.z) < 0.8 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 w = cross(n, u);
	vec2 q = vec2(dot(t, u), dot(t, w)) / r;
	float aa = max(passo / r, 0.02);
	vec4 nz = textureLod(rumore, vec3(q * 0.12, seme * 0.137) + vec3(seme * 0.31, seme * 0.73, 0.0), lod_di(passo, 0.12 / r));
	float lungo = dot(t, flusso) / r;
	float largo = dot(t, cross(n, flusso)) / r;

	if (tipo <= 1) {
		bool grande = tipo == 1;
		vec2 e = q;
		if (grande) {   // lo squarcio è allungato in una direzione a caso
			float c = cos(seme), s = sin(seme);
			e = vec2(c * q.x + s * q.y, -s * q.x + c * q.y) / vec2(1.3, 0.82);
		}
		float rho = length(e);
		float quanti = grande ? 5.0 + floor(fract(seme * 0.37) * 3.0) : 5.0 + floor(fract(seme * 0.53) * 4.0);
		float petalo = atan(e.y, e.x) / 6.2831853 * quanti + (nz.g - 0.5) * 1.3 + seme;
		float num = mod(floor(petalo), quanti);
		float caso = fract(sin(num * 12.9898 + seme * 4.1414) * 4375.85);
		float dente = 1.0 - abs(fract(petalo) - 0.5) * 2.0;
		// l'orlo del buco: seghettato, con linguette di lamiera che sporgono dentro
		float orlo = 1.0 - dente * dente * caso * (grande ? 0.62 : 0.46) + (nz.b - 0.5) * (grande ? 0.6 : 0.42)
			+ (nz.r - 0.5) * (grande ? 0.7 : 0.35) + (nz.a - 0.5) * 0.18;
		float buco = 1.0 - smoothstep(orlo - aa, orlo + aa, rho);
		// corona di alluminio scoperto, di larghezza molto diseguale
		float corona = (grande ? 0.11 : 0.04) + (grande ? 0.26 : 0.4) * smoothstep(0.42, 0.76, nz.g) + dente * 0.09;
		float nudo = 1.0 - smoothstep(orlo + corona - aa, orlo + corona + aa, rho);
		// vernice saltata a scaglie tutto intorno
		float scaglie = smoothstep(0.0, 0.05, (nz.b * 0.6 + nz.a * 0.4) - (0.6 + (rho - 1.0) * 0.16)) * step(rho, 3.0);
		// crepe che partono dal bordo (solo il cannone): fessure scure e diritte, con un filo di metallo
		if (grande) {
			float ang = atan(e.y, e.x) / 6.2831853 * quanti + seme * 1.7 + (nz.a - 0.5) * 0.06;
			float quale = fract(sin(mod(floor(ang + 0.5), quanti) * 7.233 + seme) * 915.3);
			float via = abs(fract(ang + 0.5) - 0.5) * 6.2831853 / quanti * rho;   // distanza dalla crepa, in raggi
			float fine_ = 0.95 + quale * 0.65;
			float spesso = 0.042 * clamp((fine_ - rho) / max(fine_ - 1.0, 0.1), 0.0, 1.0) * step(0.62, quale);
			float crepa = (1.0 - smoothstep(spesso, spesso + aa, via)) * step(0.001, spesso) * step(0.5, rho);
			buco = max(buco, crepa);
			scaglie = max(scaglie, (1.0 - smoothstep(spesso, spesso + 0.04, via)) * step(0.001, spesso) * step(0.6, rho) * 0.3);
		}
		nudo = max(nudo, scaglie);
		f.metallo = max(f.metallo, nudo * (grande ? 1.0 : 0.95));
		if (nudo > 0.5) { f.tono = 0.45 + 0.9 * caso * (0.4 + dente * 0.6); }
		// lamiera piegata: ammaccatura attorno (il colpo spinge dentro) o petali che si alzano (scoppio)
		vec3 radiale = (u * q.x + w * q.y) / max(length(q), 0.05);
		float attorno = 1.0 - smoothstep(orlo * 0.9, grande ? 2.6 : 2.1, rho);
		float su = -0.75;
		if (grande) { su = caso > 0.42 ? 1.15 : -0.8; }
		float labbro = 1.0 - smoothstep(orlo, orlo + corona + 0.35, rho);
		f.piega += radiale * (-0.45 * attorno * (0.5 + nz.r) + su * labbro * (0.45 + dente * 0.7))
			+ (u * (nz.r - 0.5) + w * (nz.g - 0.5)) * attorno * 1.1;
		// fuliggine: alone irregolare, più una sbavatura portata indietro dal vento
		float alone = 1.0 - smoothstep(1.05, grande ? 3.6 : 2.7, rho / (0.6 + nz.r * 0.95) + (nz.b - 0.5) * 0.7);
		float striscia = 0.0;
		if (lungo > 0.0) {
			vec4 ns = textureLod(rumore, vec3(largo * 0.21 + seme, lungo * 0.012, seme * 0.2), lod_di(passo, 0.21 / r));
			striscia = (1.0 - smoothstep(0.35, 1.25, abs(largo) * (1.0 + lungo * 0.04))) * (1.0 - smoothstep(1.0, grande ? 7.0 : 5.5, lungo))
				* smoothstep(0.34, 0.68, ns.b * 0.6 + ns.g * 0.4);
		}
		f.fumo = max(f.fumo, max(alone * (grande ? 0.93 : 0.72), striscia * 0.75));
		if (buco > 0.001) {
			// dentro: si guarda oltre la lamiera (finta profondità), con ordinate e longheroni in ombra
			float vn = max(dot(vista, n), 0.28);
			float fondo = r * (grande ? 1.25 : 0.9);
			vec3 pi = p - vista * (fondo / vn);
			vec3 ti = (pi - a.xyz) - n * dot(pi - a.xyz, n);
			float dentro_rho = length(ti) / r;
			float ordinata = 1.0 - smoothstep(0.02, 0.02 + passo, abs(fract(pi.z / 0.46 + 0.2) - 0.5) * 0.46);
			float centina = 1.0 - smoothstep(0.011, 0.011 + passo, abs(fract(pi.x / 0.31) - 0.5) * 0.31);
			vec3 cavo = vec3(0.0022) + vec3(0.03, 0.028, 0.019) * max(ordinata * 0.85, centina * 0.45) * (0.4 + nz.b);
			// spessore: da un lato si vede la parete interna del bordo
			float parete = smoothstep(orlo * 0.85, orlo * 1.15, dentro_rho);
			vec3 c = mix(cavo, vec3(0.014, 0.013, 0.012) * (0.4 + 1.4 * nz.g) * (0.4 + 0.8 * smoothstep(0.9, 1.6, dentro_rho)), parete);
			if (buco > f.buco) { f.dentro = c; }
			f.buco = max(f.buco, buco);
		}
	} else if (tipo == 2) {
		// graffi: tre rigature quasi parallele, interrotte, lamiera viva
		float ang = (fract(seme * 0.71) - 0.5) * 1.1;
		vec2 dir = vec2(cos(ang), sin(ang));
		float s = lungo * dir.x + largo * dir.y;
		float c = -lungo * dir.y + largo * dir.x + (nz.r - 0.5) * 0.14;
		float riga_ = 0.0, orli = 0.0;
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float off = (fk - 1.0) * 0.62 + (fract(seme * (0.3 + fk)) - 0.5) * 0.3;
			float l = 5.5 - fk * 1.3;
			float x = (s - (fract(seme * (0.9 + fk)) - 0.5) * 2.0) / l;
			float spesso = (0.085 - fk * 0.018) * max(1.0 - x * x, 0.0) * (0.5 + nz.g);
			riga_ = max(riga_, (1.0 - smoothstep(spesso - aa, spesso + aa, abs(c - off))) * step(0.001, spesso));
			orli = max(orli, (1.0 - smoothstep(spesso, spesso + 0.16, abs(c - off))) * step(0.001, spesso));
		}
		f.metallo = max(f.metallo, riga_ * smoothstep(0.3, 0.62, nz.a * 0.6 + nz.b * 0.4) * 0.75);
		f.fumo = max(f.fumo, orli * 0.45);
		f.piega += w * (riga_ * 0.35);
	} else {
		// olio: chiazza all'origine e colate sottili tirate indietro dal vento
		float k = clamp(lungo / 14.0, 0.0, 1.0);
		vec4 ns = textureLod(rumore, vec3(largo * 0.085 + seme, lungo * 0.006, seme * 0.41), lod_di(passo, 0.085 / r));
		vec4 ns2 = textureLod(rumore, vec3(largo * 0.3, lungo * 0.022, seme * 0.17), lod_di(passo, 0.3 / r));
		float ampio = 1.0 + 1.9 * sqrt(k);
		float corpo = 1.0 - smoothstep(ampio * 0.35, ampio, abs(largo) + (ns.b - 0.5) * 2.4 + (ns2.g - 0.5) * 1.2 + max(-lungo, 0.0) * 0.8);
		float colate = smoothstep(0.46 + k * 0.17 - 0.09, 0.46 + k * 0.17 + 0.09, ns.a * 0.35 + ns.b * 0.4 + ns2.b * 0.25);
		float chiazza = 1.0 - smoothstep(1.0, 2.0, length(q) + (nz.g - 0.5) * 2.6 + (nz.a - 0.5) * 0.4);
		float o = corpo * max(colate, (1.0 - smoothstep(0.02, 0.3, k)) * 0.9) * (1.0 - smoothstep(0.6, 1.0, k + (ns.g - 0.5) * 0.5))
			* step(-1.6, lungo);
		f.olio = max(f.olio, max(o, chiazza));
	}
}

void danni(int riga_dati, vec3 p, vec3 ng, vec3 vista, float passo, float tempo, inout Pelle s) {
	Ferite f = Ferite(0.0, 0.0, 0.0, 0.0, vec3(0.0), vec3(0.0), 1.0);
	float cotto = 0.0;      // quanto è carbonizzato il punto
	int cx = clamp(int((p.x + 7.0) / 1.75), 0, 7);
	int cz = clamp(int((p.z + 3.5) / 3.0), 0, 3);
	uvec4 pezzi = uvec4(texelFetch(dati, ivec2(48 + cz * 8 + cx, riga_dati), 0) + 0.5);
	uint m = pezzi.r | (pezzi.g << 8u) | (pezzi.b << 16u);
	int i = 0;
	while (m != 0u) {
		if ((m & 1u) != 0u) {
			colpo(texelFetch(dati, ivec2(i * 2, riga_dati), 0), texelFetch(dati, ivec2(i * 2 + 1, riga_dati), 0),
				p, ng, vista, passo, f);
		}
		m >>= 1u;
		i++;
	}

	// --- bruciature a zone ---
	vec4 b1 = texelFetch(dati, ivec2(80, riga_dati), 0);
	vec4 b2 = texelFetch(dati, ivec2(81, riga_dati), 0);
	if (b1.x + b1.y + b1.z + b1.w + b2.x > 0.0) {
		vec4 q1 = texelFetch(dati, ivec2(82, riga_dati), 0) * GIRO + texelFetch(dati, ivec2(84, riga_dati), 0);
		vec4 q2 = texelFetch(dati, ivec2(83, riga_dati), 0) * GIRO + texelFetch(dati, ivec2(85, riga_dati), 0);
		// il fuoco si allarga da solo col tempo: il processore non riscrive niente
		b1 = mix(texelFetch(dati, ivec2(86, riga_dati), 0), b1, smoothstep(vec4(0.0), vec4(BRUCIA_IN), tempo - q1));
		b2 = mix(texelFetch(dati, ivec2(87, riga_dati), 0), b2, smoothstep(vec4(0.0), vec4(BRUCIA_IN), tempo - q2));
		float seme = float(riga_dati) * 0.193;
		vec4 g = textureLod(rumore, p * 0.19 + seme, lod_di(passo, 0.19));
		vec4 d = textureLod(rumore, p * 0.71 - seme, lod_di(passo, 0.71));
		vec4 sc = textureLod(rumore, p * vec3(0.95, 0.95, 0.11) + seme, lod_di(passo, 0.95));   // striature del vento
		float qm = smoothstep(zone.x + 0.8, zone.x - 0.3, p.z + (g.g - 0.5) * 1.2) * (1.0 - smoothstep(1.3, 2.0, abs(p.x)));
		float qc = smoothstep(zone.z - 0.7, zone.z + 0.3, p.z + (g.g - 0.5) * 1.2);
		float qs = smoothstep(zone.y - 0.5, zone.y + 0.7, -p.x + (g.g - 0.5) * 1.3) * (1.0 - qc);
		float qd = smoothstep(zone.y - 0.5, zone.y + 0.7, p.x + (g.g - 0.5) * 1.3) * (1.0 - qc);
		float qf = (1.0 - qm) * (1.0 - qc) * (1.0 - qs) * (1.0 - qd);
		// per ogni zona: il fuoco parte da un punto e si allarga (di più verso la coda)
		float campo = -1.0, quando = -1000.0;
		float amm[5] = { qm * b1.x, qs * b1.y, qd * b1.z, qf * b1.w, qc * b2.x };
		float ora[5] = { q1.x, q1.y, q1.z, q1.w, q2.x };
		vec3 fuoco_da[5] = { vec3(0.3, 0.3, zone.x - 0.4), vec3(-zone.y - 1.0, 0.0, zone.w), vec3(zone.y + 1.0, 0.0, zone.w),
			vec3(0.0, 0.4, zone.w + 0.6), vec3(0.0, 0.6, zone.z + 1.0) };
		for (int z = 0; z < 5; z++) {
			if (amm[z] <= 0.001) { continue; }
			vec3 v = p - fuoco_da[z];
			v.z *= v.z > 0.0 ? 0.45 : 1.3;
			float c = amm[z] * 1.5 - (g.r * 0.5 + g.g * 0.36 + d.g * 0.24 - 0.08 + min(length(v) * 0.22, 0.8));
			if (c > campo) { campo = c; quando = ora[z]; }
		}
		if (campo > -0.6) {
			float nero = smoothstep(-0.02, 0.2, campo + (d.b - 0.5) * 0.22);
			float fuligg = smoothstep(-0.42, 0.06, campo + (sc.b - 0.5) * 0.7 + (d.r - 0.5) * 0.25);
			float scotta = smoothstep(-0.2, -0.06, campo + (d.a - 0.5) * 0.06) * (1.0 - nero);
			vec3 sotto = s.alb;
			cotto = nero;
			s.alb = mix(s.alb, s.alb * 0.2 + vec3(0.008, 0.006, 0.0045), fuligg * (0.45 + 0.5 * sc.g));
			s.ruv = mix(s.ruv, 0.8, fuligg);
			s.met *= 1.0 - fuligg * 0.7;
			// vernice cotta: si fa bruna e opaca prima di annerire
			s.alb = mix(s.alb, vec3(0.11, 0.055, 0.022) * (0.35 + d.b) + sotto * 0.12, scotta * smoothstep(0.3, 0.7, d.g + (g.b - 0.5) * 0.4));
			// carbone: sotto si indovinano ancora pannelli e insegne, sopra chiazze di cenere
			vec4 k = textureLod(rumore, p * 1.25 + seme, lod_di(passo, 1.25));
			float cenere = smoothstep(0.5, 0.72, sc.g * 0.45 + d.r * 0.3 + k.g * 0.25);
			vec3 carbone = sotto * 0.045 + vec3(0.0075, 0.0068, 0.006) + vec3(0.05, 0.046, 0.042) * cenere * (0.5 + k.b);
			s.alb = mix(s.alb, carbone, nero * 0.97);
			s.ruv = mix(s.ruv, 0.72 + 0.25 * cenere, nero);
			s.met = mix(s.met, 0.15, nero);
			s.spec = mix(s.spec, 0.25, nero);
			// vernice saltata: poche scaglie di lamiera rinvenuta dal calore (bruno e blu), con il bordo frastagliato
			float scaglia = smoothstep(0.715, 0.735, g.b * 0.5 + k.r * 0.4 + d.a * 0.1) * smoothstep(0.0, 0.2, campo);
			s.alb = mix(s.alb, mix(vec3(0.11, 0.07, 0.048), vec3(0.052, 0.06, 0.085), smoothstep(0.35, 0.7, d.r)) * (0.7 + 0.6 * k.a), scaglia);
			s.met = mix(s.met, 0.85, scaglia);
			s.ruv = mix(s.ruv, 0.45 + 0.2 * k.g, scaglia);
			s.piega += (vec3(k.r, k.g, k.b) - 0.5) * 1.1 * max(nero, scotta * 0.6) * (1.0 - scaglia * 0.6);
			s.fn *= 1.0 - nero * 0.35;
			// brace: sul fronte che avanza e in poche crepe del carbone, finché il fuoco è recente
			float eta = tempo - quando;
			float accesa = 1.0 - smoothstep(BRUCIA_IN + 2.0, BRUCIA_IN + 9.0, eta);
			if (accesa > 0.0) {
				vec4 v = textureLod(rumore, p * 1.1 + vec3(0.0, -tempo * 0.21, -tempo * 0.47), lod_di(passo, 1.1));
				float fronte = (1.0 - smoothstep(0.01, 0.045, abs(campo - 0.04))) * smoothstep(0.52, 0.72, v.g) * smoothstep(0.35, 0.7, k.a);
				float crepe = (1.0 - smoothstep(0.006, 0.022 + passo * 0.6, abs(k.g - 0.5))) * nero * smoothstep(0.63, 0.76, v.r * 0.55 + d.r * 0.45)
					* smoothstep(0.42, 0.7, k.a);
				float caldo = max(fronte, crepe);
				s.emi += mix(vec3(0.7, 0.05, 0.0), vec3(1.0, 0.3, 0.018), smoothstep(0.5, 0.8, v.b)) * caldo * accesa * (0.35 + 0.8 * v.g);
			}
		}
	}

	// --- composizione, dal sotto al sopra ---
	if (f.olio > 0.0) {
		float o = clamp(f.olio, 0.0, 1.0);
		// velo sottile color ambra ai bordi, denso e quasi nero al centro, sempre lucido
		s.alb = mix(s.alb, s.alb * vec3(0.5, 0.3, 0.12) + vec3(0.022, 0.011, 0.002), smoothstep(0.0, 0.35, o));
		s.alb = mix(s.alb, vec3(0.016, 0.008, 0.002), smoothstep(0.4, 0.95, o) * 0.93);
		s.ruv = mix(s.ruv, 0.11, smoothstep(0.05, 0.5, o));
		s.met *= 1.0 - o;
		s.spec = mix(s.spec, 0.75, o);
		s.fn *= 1.0 - 0.5 * o;
	}
	s.alb = mix(s.alb, s.alb * 0.09 + vec3(0.003), f.fumo);
	s.ruv = mix(s.ruv, 0.85, f.fumo);
	s.met *= 1.0 - f.fumo * 0.85;
	if (f.metallo > 0.0) {
		vec4 gr = textureLod(rumore, p * 3.1, lod_di(passo, 3.1));
		float lm = f.metallo;
		s.alb = mix(s.alb, vec3(0.30, 0.31, 0.32) * f.tono * (0.45 + 0.95 * gr.b) * (1.0 - 0.6 * f.fumo * gr.g) * (1.0 - 0.7 * cotto), lm);
		s.met = mix(s.met, 0.85, lm);
		s.ruv = mix(s.ruv, 0.44 + 0.32 * gr.a, lm);
		s.spec = mix(s.spec, 0.5, lm);
		s.fn *= 1.0 - lm * 0.6;
	}
	s.piega += f.piega;
	if (f.buco > 0.0) {
		float c = f.buco;
		s.alb = mix(s.alb, f.dentro, c);
		s.met = mix(s.met, 0.0, c);
		s.ruv = mix(s.ruv, 1.0, c);
		s.spec = mix(s.spec, 0.0, c);
		s.ao = mix(s.ao, 0.35, c);
		s.emi *= 1.0 - c;
		s.piega *= 1.0 - c;
		s.fn *= 1.0 - c;
	}
}

#endif
