// I sedici pezzi piccoli di minuti.webp: celle ferme da 256 px, colore già moltiplicato per l'alfa.
// Ogni pezzo è una funzione "che colore c'è qui" campionata 3x3 volte per pixel.

static const int PZ = 256;

struct Colore {
	float r = 0, g = 0, b = 0, a = 0; // premoltiplicato
};
static inline Colore tinta(float r, float g, float b, float a) {
	a = taglia(a, 0, 1);
	return {r * a, g * a, b * a, a};
}
static inline void sopra_a(Colore &fondo, const Colore &c) {
	float k = 1 - c.a;
	fondo.r = c.r + fondo.r * k;
	fondo.g = c.g + fondo.g * k;
	fondo.b = c.b + fondo.b * k;
	fondo.a = c.a + fondo.a * k;
}

// colore del fuoco secondo l'intensità: bordo arancio, poi giallo, cuore quasi bianco
static inline Colore fuoco(float i) {
	i = taglia(i, 0, 1);
	float g = misto(0.30f, 0.66f, liscia(0.12f, 0.62f, i));
	g = misto(g, 0.96f, liscia(0.66f, 1.0f, i));
	float b = misto(0.04f, 0.18f, liscia(0.25f, 0.72f, i));
	b = misto(b, 0.86f, liscia(0.74f, 1.02f, i));
	float forza = std::pow(i, 0.8f);
	Colore c;
	c.r = forza;
	c.g = g * forza;
	c.b = b * forza;
	c.a = std::pow(i, 1.25f) * 0.96f; // il resto somma luce
	return c;
}

static inline float rum2(float x, float y, float s) { return frattale(x, y, s, 5); }

// distanze di Worley: la prima e la seconda (per i merletti di schiuma)
static void celle(float x, float y, int seme, float &f1, float &f2) {
	int ix = (int)std::floor(x), iy = (int)std::floor(y);
	f1 = f2 = 9;
	for (int j = -1; j <= 1; j++)
		for (int i = -1; i <= 1; i++) {
			float px = ix + i + nodo(ix + i, iy + j, seme), py = iy + j + nodo(ix + i, iy + j, seme + 7);
			float d = std::hypot(x - px, y - py);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) f2 = d;
		}
}

static float segmento(float x, float y, float ax, float ay, float bx, float by, float &t) {
	float dx = bx - ax, dy = by - ay;
	t = taglia(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-6f), 0, 1);
	return std::hypot(x - ax - dx * t, y - ay - dy * t);
}

struct Goccia2 {
	float x, y, dx, dy, lung, r, a;
};

static vector<Goccia2> gocce_sparse(int quale) {
	Caso c(700 + quale);
	vector<Goccia2> g;
	if (quale == 0) { // a raggiera dal centro
		for (int gruppo = 0; gruppo < 46; gruppo++) {
			float ang = c.uno() * 2 * PI, d = c.tra(14, 96), sparso = c.tra(3, 12);
			int quante = 2 + (int)(c.uno() * 11);
			for (int k = 0; k < quante; k++) {
				float a2 = ang + c.gauss() * 0.07f, d2 = taglia(d + c.gauss() * sparso, 4, 104);
				float r = 0.7f + 3.3f * std::pow(c.uno(), 3.5f) * (1.15f - d2 / 130);
				g.push_back({std::cos(a2) * d2, std::sin(a2) * d2, std::cos(a2), std::sin(a2), r * c.tra(0.3f, 3.5f), r, c.tra(0.45f, 1.0f)});
			}
		}
	} else { // getto verso l'alto a fili, che ricade
		for (int filo = 0; filo < 17; filo++) {
			float vx = c.gauss() * 34, vy = -c.tra(110, 215), x0 = c.gauss() * 7;
			float tmax = c.tra(0.35f, 1.0f);
			int quante = 6 + (int)(c.uno() * 22);
			for (int k = 0; k < quante; k++) {
				float t = tmax * std::sqrt(c.uno());
				float x = x0 + vx * t + c.gauss() * (1 + 4 * t);
				float y = 92 + vy * t + 105 * t * t + c.gauss() * (1 + 4 * t);
				float ux = vx, uy = vy + 210 * t, m = std::hypot(ux, uy) + 1e-3f;
				float r = 0.6f + 2.6f * std::pow(c.uno(), 3.0f);
				if (std::fabs(x) > 108 || std::fabs(y) > 108) continue;
				g.push_back({x, y, ux / m, uy / m, r * c.tra(0.5f, 4.0f), r, c.tra(0.45f, 1.0f)});
			}
		}
	}
	return g;
}

// scaglie di lamiera: poligoni piatti (con una piega) ruotati nello spazio
struct Scaglia {
	vector<float> x, y; // contorno proiettato
	float cx, cy, z;
	float luce1, luce2;  // le due facce della piega
	float nx, ny;        // retta della piega (normale)
	float seme;
	bool rovescio;
};

static vector<Scaglia> scaglie(int quale) {
	Caso c(1400 + quale * 31);
	vector<Scaglia> out;
	int quante = quale == 0 ? 6 : 7;
	float base = c.uno() * 2 * PI;
	for (int i = 0; i < quante; i++) {
		Scaglia s;
		float ang = base + i * 2 * PI / (quante - 1) + c.tra(-0.35f, 0.35f);
		float d = (i == quante - 1) ? c.tra(0, 10) : c.tra(62, 80);
		s.cx = std::cos(ang) * d;
		s.cy = std::sin(ang) * d;
		float R = (i == quante - 1) ? c.tra(42, 47) : c.tra(24, 36);
		int lati = 4 + (int)(c.uno() * 4);
		vector<float> px(lati), py(lati);
		float stira = c.tra(0.55f, 1.0f);
		for (int k = 0; k < lati; k++) {
			float a = (k + c.tra(-0.35f, 0.35f)) * 2 * PI / lati;
			float r = R * c.tra(0.55f, 1.15f);
			px[k] = std::cos(a) * r;
			py[k] = std::sin(a) * r * stira;
		}
		// rotazione nello spazio
		float a = c.tra(-0.95f, 0.95f), b = c.tra(-0.95f, 0.95f), g = c.uno() * 2 * PI;
		auto ruota = [&](float x, float y, float z, float *o) {
			float x1 = x * std::cos(g) - y * std::sin(g), y1 = x * std::sin(g) + y * std::cos(g);
			float y2 = y1 * std::cos(a) - z * std::sin(a), z2 = y1 * std::sin(a) + z * std::cos(a);
			float x3 = x1 * std::cos(b) + z2 * std::sin(b), z3 = -x1 * std::sin(b) + z2 * std::cos(b);
			o[0] = x3;
			o[1] = y2;
			o[2] = z3;
		};
		for (int k = 0; k < lati; k++) {
			// il contorno è un po' strappato: un punto in più a metà di ogni lato
			int j = (k + 1) % lati;
			float o[3];
			ruota(px[k], py[k], 0, o);
			s.x.push_back(s.cx + o[0]);
			s.y.push_back(s.cy + o[1]);
			float mx = (px[k] + px[j]) * 0.5f * c.tra(0.82f, 1.14f), my = (py[k] + py[j]) * 0.5f * c.tra(0.82f, 1.14f);
			ruota(mx, my, 0, o);
			s.x.push_back(s.cx + o[0]);
			s.y.push_back(s.cy + o[1]);
		}
		auto luce_faccia = [&](float piega) {
			float n[3];
			ruota(std::sin(piega), 0, std::cos(piega), n);
			if (n[2] < 0) { n[0] = -n[0]; n[1] = -n[1]; n[2] = -n[2]; }
			// sole da destra in alto (y dello schermo verso il basso)
			float ndl = std::max(0.f, n[0] * 0.52f - n[1] * 0.62f + n[2] * 0.59f);
			float riflesso = std::pow(ndl, 14.f);
			return 0.24f + 0.52f * ndl + 0.30f * riflesso;
		};
		float piega = c.tra(0.25f, 0.7f) * (c.uno() < 0.5f ? -1 : 1);
		s.luce1 = luce_faccia(piega);
		s.luce2 = luce_faccia(-piega);
		float o[3];
		ruota(1, 0, 0, o);
		float m = std::hypot(o[0], o[1]) + 1e-4f;
		s.nx = o[0] / m;
		s.ny = o[1] / m;
		s.seme = c.tra(0, 100);
		s.rovescio = c.uno() < 0.3f;
		s.z = i == quante - 1 ? 1.f : c.uno();
		out.push_back(s);
	}
	std::sort(out.begin(), out.end(), [](const Scaglia &a, const Scaglia &b) { return a.z < b.z; });
	return out;
}

static bool dentro(const Scaglia &s, float x, float y, float &dist) {
	bool in = false;
	dist = 1e9f;
	int n = (int)s.x.size();
	for (int i = 0, j = n - 1; i < n; j = i++) {
		if (((s.y[i] > y) != (s.y[j] > y)) && (x < (s.x[j] - s.x[i]) * (y - s.y[i]) / (s.y[j] - s.y[i]) + s.x[i])) in = !in;
		float t;
		dist = std::min(dist, segmento(x, y, s.x[i], s.y[i], s.x[j], s.y[j], t));
	}
	return in;
}

// x, y in pixel dal centro della cella, y verso il basso
static Colore pezzo(int n, float x, float y, const vector<Goccia2> &g9, const vector<Goccia2> &g10, const vector<Scaglia> &s14, const vector<Scaglia> &s15) {
	float r = std::hypot(x, y), ang = std::atan2(y, x);
	float cx = std::cos(ang), cy = std::sin(ang);
	Colore out;
	switch (n) {
		case 0: { // punto luminoso morbido
			float i = 0.88f * std::exp(-std::pow(r / 30.f, 2.f)) + 0.24f * std::exp(-std::pow(r / 62.f, 2.f));
			return tinta(1, 1, 1, i * (1 - liscia(80, 112, r)));
		}
		case 1: { // scintilla: testa in alto, coda sfumata in basso
			float t;
			float d = segmento(x, y, 0, -78, 0, 104, t);
			float largo = misto(6.5f, 1.2f, std::pow(t, 0.7f));
			float forza = std::pow(1 - t, 1.25f);
			float nucleo = (1 - liscia(largo * 0.55f, largo * 1.15f, d)) * (0.12f + 0.88f * forza);
			float alone = 0.42f * std::exp(-std::pow(d / (largo * 3.2f), 2.f)) * forza;
			return tinta(1, 1, 1, nucleo + alone * (1 - nucleo));
		}
		case 2:
		case 3:
		case 4: { // lampi di scoppio: lobi corti e larghi, frastagliati
			float s = n * 13.7f;
			float wx = x + (rum2(x / 26 + s, y / 26, 1) - 0.5f) * 46, wy = y + (rum2(x / 26, y / 26 + s, 2) - 0.5f) * 46;
			float rr = std::hypot(wx, wy), aa = std::atan2(wy, wx);
			float ax = std::cos(aa), ay = std::sin(aa);
			float freq = n == 2 ? 2.6f : (n == 3 ? 1.7f : 3.4f);
			float lobi = rum2(ax * freq + s, ay * freq + s, 3);
			float R = 30 + 145 * std::max(0.f, lobi - 0.28f);
			if (n == 3) { // sbilanciato da un lato
				R *= 0.78f + 0.42f * std::max(0.f, std::cos(aa + 0.7f));
			}
			R = std::min(R, 92.f);
			float dentro_ = 1 - rr / R;
			float grana = rum2(x / 11 + s, y / 11, 4);
			float fine_g = rum2(x / 4.5f, y / 4.5f + s, 5);
			float i = liscia(-0.04f, 0.70f, dentro_ + (grana - 0.5f) * 0.95f + (fine_g - 0.5f) * 0.35f);
			float cuore = std::exp(-std::pow(rr / (R * 0.40f + 8), 2.f));
			i = taglia(i * (0.45f + 1.05f * (grana - 0.2f)) + cuore * (0.45f + 0.9f * fine_g), 0, 1);
			if (n == 4) { // lacerato: buchi e fiocchi staccati
				i *= 0.25f + 0.75f * liscia(0.36f, 0.56f, rum2(x / 19, y / 19, 8) + cuore * 0.35f);
				float fiocchi = liscia(0.66f, 0.76f, rum2(x / 9 + 5, y / 9, 9)) * liscia(34, 55, r) * (1 - liscia(78, 100, r));
				i = std::max(i, fiocchi * 0.62f);
			}
			i *= 1 - liscia(96, 114, r);
			return fuoco(i);
		}
		case 5: { // vampa di bocca di lato: parte in basso al centro e sale
			float u = (108 - y) / 214.f; // 0 alla bocca, 1 in punta
			if (u < 0 || u > 1) return out;
			float w = x + (rum2(x / 17, (y) / 34, 11) - 0.5f) * 30 * liscia(0.05f, 0.5f, u);
			float largo = 44 * std::pow(std::sin(PI * std::pow(taglia(u * 0.92f + 0.04f, 0, 1), 0.55f)), 0.9f);
			largo *= (0.72f + 0.62f * rum2(y / 15, x / 46, 12)) * (0.20f + 0.80f * liscia(0.0f, 0.24f, u));
			float d = std::fabs(w) / (largo + 1);
			float grana = rum2(x / 6.5f, y / 17, 13);
			float i = liscia(0.0f, 0.75f, 1 - d + (grana - 0.5f) * 1.0f);
			i *= 1 - liscia(0.45f, 1.0f, u + (grana - 0.5f) * 0.5f);
			float cuore = std::exp(-std::pow(w / (3.f + 40.f * std::min(u, 0.2f)), 2.f) - std::pow((u - 0.13f) / 0.17f, 2.f));
			float nodi = std::exp(-std::pow(w / 8.f, 2.f) - std::pow((u - 0.40f) / 0.07f, 2.f)) * 0.55f;
			i = taglia(i * 0.85f + cuore + nodi, 0, 1) * liscia(0.0f, 0.04f, u);
			return fuoco(i);
		}
		case 6: { // vampa di bocca di fronte: petali larghi e disuguali
			float wx = x + (rum2(x / 21, y / 21, 21) - 0.5f) * 30, wy = y + (rum2(x / 21, y / 21, 22) - 0.5f) * 30;
			float rr = std::hypot(wx, wy), aa = std::atan2(wy, wx);
			static const float dir[5] = {-1.62f, -0.30f, 0.98f, 2.25f, 3.52f};
			static const float lung[5] = {84, 62, 76, 66, 88};
			float R = 27;
			for (int k = 0; k < 5; k++) {
				float da = std::remainder(aa - dir[k], 2 * PI);
				R = std::max(R, 27 + (lung[k] - 27) * std::exp(-std::pow(da / 0.36f, 2.f)));
			}
			float grana = rum2(x / 8.5f, y / 8.5f, 23);
			float i = liscia(-0.05f, 0.65f, 1 - rr / R + (grana - 0.5f) * 0.85f);
			i = taglia(i * (0.55f + 0.65f * grana) + std::exp(-std::pow(rr / 25.f, 2.f)), 0, 1);
			return fuoco(i * (1 - liscia(100, 114, r)));
		}
		case 7: { // anello d'urto sottile e irregolare
			float R = 98 + (rum2(cx * 2.2f + 3, cy * 2.2f, 31) - 0.5f) * 13 + (rum2(cx * 9, cy * 9, 32) - 0.5f) * 4;
			float sp = 1.3f + 5.0f * std::pow(rum2(cx * 4 + 7, cy * 4, 33), 2.f);
			float forza = 0.25f + 1.2f * liscia(0.32f, 0.70f, rum2(cx * 3, cy * 3 + 9, 34));
			float i = std::exp(-std::pow((r - R) / sp, 2.f)) * forza;
			i += 0.22f * forza * std::exp(-std::pow((r - R + 9) / 9.f, 2.f)) * liscia(0.3f, 0.7f, rum2(x / 6, y / 6, 35));
			return tinta(1, 1, 1, i * (1 - liscia(108, 115, r)));
		}
		case 8: { // bagliore largo
			float i = std::exp(-std::pow(r / 54.f, 2.f));
			float fondo_ = std::exp(-std::pow(112 / 54.f, 2.f));
			return tinta(1, 1, 1, std::max(0.f, (i - fondo_) / (1 - fondo_)) * 0.96f);
		}
		case 9:
		case 10: { // goccioline sparse
			const vector<Goccia2> &g = n == 9 ? g9 : g10;
			for (const Goccia2 &q : g) {
				if (std::fabs(x - q.x) > 22 || std::fabs(y - q.y) > 22) continue;
				float t;
				float d = segmento(x, y, q.x - q.dx * q.lung, q.y - q.dy * q.lung, q.x, q.y, t);
				float largo = q.r * (0.45f + 0.55f * t);
				float i = (1 - liscia(largo - 0.7f, largo + 0.7f, d)) * q.a * (0.35f + 0.65f * t);
				if (i <= 0) continue;
				float ombra = 0.80f + 0.20f * taglia(((x - q.x) - (y - q.y)) / (q.r + 0.5f) * 0.6f + 0.5f, 0, 1);
				sopra_a(out, tinta(ombra * 0.96f, ombra * 0.98f, ombra, i));
			}
			if (n == 10) { // un velo leggero alla base del getto
				float v = std::exp(-std::pow(x / 30.f, 2.f) - std::pow((y - 76) / 30.f, 2.f)) * liscia(0.35f, 0.75f, rum2(x / 9, y / 13, 41)) * 0.7f;
				sopra_a(out, tinta(0.9f, 0.93f, 0.96f, v * (1 - liscia(96, 114, y))));
			}
			return out;
		}
		case 11:
		case 12: { // schiuma dall'alto: chiazza e anello traforati
			float s = n * 5.3f;
			float wx = x + (rum2(x / 24 + s, y / 24, 51) - 0.5f) * 40, wy = y + (rum2(x / 24, y / 24 + s, 52) - 0.5f) * 40;
			float rr = std::hypot(wx, wy);
			float corpo;
			if (n == 11) {
				float R = 86 + (rum2(cx * 2 + s, cy * 2, 53) - 0.5f) * 40;
				corpo = 1 - liscia(R * 0.45f, R, rr);
			} else {
				float aa = std::atan2(wy, wx);
				float R = 80 + (rum2(std::cos(aa) * 2 + s, std::sin(aa) * 2, 53) - 0.5f) * 20;
				float sp = 10 + 16 * rum2(std::cos(aa) * 4, std::sin(aa) * 4 + s, 54);
				corpo = std::exp(-std::pow((rr - R) / sp, 2.f));
				corpo = std::max(corpo, 0.30f * std::exp(-std::pow((rr - R + 22) / 16.f, 2.f)));
			}
			float f1, f2, h1, h2;
			celle(wx / 17, wy / 17, 61 + n, f1, f2);
			celle(wx / 6.5f, wy / 6.5f, 77 + n, h1, h2);
			float maglia = 1 - liscia(0.04f, 0.34f, f2 - f1);
			float minuta = 1 - liscia(0.05f, 0.45f, h2 - h1);
			float grumi = rum2(x / 13 + s, y / 13, 55);
			// al centro la schiuma è piena, ai bordi resta solo il merletto
			float pieno = liscia(0.55f, 1.0f, corpo + (grumi - 0.5f) * 0.9f);
			float merletto = std::max(maglia, minuta * 0.65f);
			float i = liscia(0.02f, 0.35f, corpo) * (merletto * (0.35f + 0.65f * liscia(0.25f, 0.65f, grumi + corpo * 0.25f)) + pieno * 0.75f);
			float bolle = liscia(0.70f, 0.82f, rum2(x / 3.2f, y / 3.2f, 56)) * corpo * 0.55f;
			// trafori: buchi tondi di due misure
			float k1, k2, q1, q2;
			celle(wx / 12.5f, wy / 12.5f, 91 + n, k1, k2);
			celle(wx / 6.0f, wy / 6.0f, 95 + n, q1, q2);
			float buco = liscia(0.30f + 0.22f * nodo((int)std::floor(wx / 12.5f), (int)std::floor(wy / 12.5f), 5), 0.62f, k1);
			i *= 0.22f + 0.78f * buco;
			i *= 0.50f + 0.50f * liscia(0.20f, 0.44f, q1);
			i = taglia(i * 1.75f + bolle, 0, 1) * (0.55f + 0.45f * liscia(0.0f, 0.6f, corpo));
			float chiaro = 0.86f + 0.14f * liscia(0.3f, 0.7f, rum2(x / 7, y / 7, 57));
			return tinta(chiaro, chiaro * 1.01f, chiaro * 1.02f, i * (1 - liscia(104, 115, r)));
		}
		case 13: { // bruciatura a terra
			float wx = x + (rum2(x / 27, y / 27, 71) - 0.5f) * 44, wy = y + (rum2(x / 27, y / 27, 72) - 0.5f) * 44;
			float rr = std::hypot(wx, wy), aa = std::atan2(wy, wx);
			float ax = std::cos(aa), ay = std::sin(aa);
			float raggi = rum2(ax * 7, ay * 7, 73);
			float R = 54 + 90 * std::max(0.f, raggi - 0.33f);
			R = std::min(R, 104.f);
			float grana = rum2(x / 8, y / 8, 74), sabbia = rum2(x / 2.6f, y / 2.6f, 75);
			float i = 1 - liscia(R * 0.35f, R, rr + (grana - 0.5f) * 34);
			i = taglia(i * (0.72f + 0.6f * grana) + (sabbia - 0.5f) * 0.35f * i, 0, 0.93f);
			float schizzi = liscia(0.70f, 0.79f, rum2(x / 5.5f, y / 5.5f, 76)) * liscia(45, 70, r) * (1 - liscia(84, 110, r));
			i = std::max(i, schizzi * 0.7f);
			float cratere = std::exp(-std::pow(rr / 30.f, 2.f));
			float orlo = std::exp(-std::pow((rr - 33) / 8.f, 2.f)) * liscia(0.35f, 0.7f, grana);
			float cr = 0.085f - 0.06f * cratere + 0.09f * orlo + (sabbia - 0.5f) * 0.05f;
			return tinta(cr, cr * 0.82f, cr * 0.66f, i * (1 - liscia(104, 115, r)));
		}
		default: { // 14, 15: scaglie di lamiera
			const vector<Scaglia> &v = n == 14 ? s14 : s15;
			for (const Scaglia &s : v) {
				float d;
				if (std::fabs(x - s.cx) > 60 || std::fabs(y - s.cy) > 60) continue;
				if (!dentro(s, x, y, d)) continue;
				float lato = (x - s.cx) * s.nx + (y - s.cy) * s.ny + (rum2((x - s.cx) / 14, (y - s.cy) / 14, s.seme) - 0.5f) * 5;
				float l = lato > 0 ? s.luce1 : s.luce2;
				float spazzola = rum2((x * s.nx + y * s.ny) / 3.0f, (x * s.ny - y * s.nx) / 22.0f, s.seme + 1);
				float macchie = rum2(x / 9, y / 9, s.seme + 2);
				l *= 0.86f + 0.28f * spazzola;
				l *= 1 - 0.55f * liscia(0.60f, 0.74f, macchie); // annerito
				float scrostato = liscia(0.67f, 0.72f, rum2(x / 4.5f, y / 4.5f, s.seme + 3));
				l = misto(l, 0.75f, scrostato * 0.5f);
				float cr = l * 0.98f, cg = l * 1.0f, cb = l * 1.04f;
				if (s.rovescio) { cr = l * 0.70f; cg = l * 0.73f; cb = l * 0.70f; } // l'interno: grigio più spento, appena verde di fondo
				// spigolo: chiaro dalla parte del sole, scuro dall'altra; riga chiara sulla piega
				float bordo = 1 - liscia(0.8f, 2.6f, d);
				float verso = ((x - s.cx) * 0.64f - (y - s.cy) * 0.77f) > 0 ? 1.f : 0.f;
				cr = misto(cr, verso > 0 ? std::min(1.f, l * 1.7f + 0.18f) : l * 0.42f, bordo);
				cg = misto(cg, verso > 0 ? std::min(1.f, l * 1.7f + 0.18f) : l * 0.42f, bordo);
				cb = misto(cb, verso > 0 ? std::min(1.f, l * 1.7f + 0.19f) : l * 0.45f, bordo);
				float riga = std::exp(-std::pow(lato / 1.2f, 2.f)) * 0.22f;
				sopra_a(out, tinta(taglia(cr + riga, 0, 1), taglia(cg + riga, 0, 1), taglia(cb + riga, 0, 1), 1));
			}
			return out;
		}
	}
	return out;
}

static void minuti(const std::string &dir) {
	const int L = PZ * 4;
	vector<uint8_t> img((size_t)L * L * 4, 0);
	vector<Goccia2> g9 = gocce_sparse(0), g10 = gocce_sparse(1);
	vector<Scaglia> s14 = scaglie(0), s15 = scaglie(1);
#pragma omp parallel for schedule(dynamic, 1) collapse(2)
	for (int n = 0; n < 16; n++)
		for (int py = 0; py < PZ; py++) {
			for (int px = 0; px < PZ; px++) {
				float bordo = std::min(std::min(px, PZ - 1 - px), std::min(py, PZ - 1 - py));
				if (bordo < 12) continue;
				Colore s;
				for (int j = 0; j < 3; j++)
					for (int i = 0; i < 3; i++) {
						Colore c = pezzo(n, px + (i + 0.5f) / 3 - PZ / 2, py + (j + 0.5f) / 3 - PZ / 2, g9, g10, s14, s15);
						s.r += c.r; s.g += c.g; s.b += c.b; s.a += c.a;
					}
				float m = liscia(12.f, 18.f, bordo) / 9.f;
				uint8_t *o = &img[((size_t)((n / 4) * PZ + py) * L + (n % 4) * PZ + px) * 4];
				o[0] = (uint8_t)(taglia(s.r * m, 0, 1) * 255 + 0.5f);
				o[1] = (uint8_t)(taglia(s.g * m, 0, 1) * 255 + 0.5f);
				o[2] = (uint8_t)(taglia(s.b * m, 0, 1) * 255 + 0.5f);
				o[3] = (uint8_t)(taglia(s.a * m, 0, 1) * 255 + 0.5f);
			}
		}
	FILE *h = std::fopen((dir + "/minuti.raw").c_str(), "wb");
	if (!h) { std::perror("minuti.raw"); std::exit(1); }
	std::fwrite(img.data(), 1, img.size(), h);
	std::fclose(h);
}
