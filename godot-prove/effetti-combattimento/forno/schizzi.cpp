// Forno degli schizzi: colonna d'acqua, colpo al suolo e pezzi piccoli.
// Tutto nasce da qui con seme fisso: rifarlo dà lo stesso risultato. Nessuna libreria esterna.
//   schizzi minuti|acqua|terra <cartella_scarti> [prova]
// Scrive file grezzi (RAW a 8 bit) che schizzi_converti.py trasforma in .webp e .json.
//
// Come funziona (acqua e terra):
//   1. centinaia di migliaia di gocce e zolle volano in 3D: gravità, attrito dell'aria secondo la misura,
//      vortici (rumore a rotore), vento, spezzamento dei grumi;
//   2. a ogni fotogramma si depositano in una griglia 3D (quanto "tappa" ogni cubetto);
//   3. la griglia si illumina dalle sei parti (ombra lungo i sei assi) e si guarda dalla camera (+z);
//   4. i vettori di moto sono lo spostamento vero delle gocce fino al fotogramma dopo.

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <omp.h>

using std::vector;
static const float PI = 3.14159265358979f;

// ---------------------------------------------------------------- numeri a caso e rumore

struct Caso {
	uint64_t s;
	explicit Caso(uint64_t seme) : s(seme * 0x9E3779B97F4A7C15ull + 0x1234567) {}
	uint32_t u32() {
		s += 0x9E3779B97F4A7C15ull;
		uint64_t z = s;
		z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
		z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
		return (uint32_t)((z ^ (z >> 31)) >> 16);
	}
	float uno() { return (u32() >> 8) * (1.0f / 16777216.0f); }
	float tra(float a, float b) { return a + (b - a) * uno(); }
	float gauss() {
		float u = std::max(uno(), 1e-7f), v = uno();
		return std::sqrt(-2.0f * std::log(u)) * std::cos(2.0f * PI * v);
	}
};

static inline float taglia(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
static inline float liscia(float a, float b, float x) {
	float t = taglia((x - a) / (b - a), 0.f, 1.f);
	return t * t * (3.f - 2.f * t);
}
static inline float misto(float a, float b, float t) { return a + (b - a) * t; }

static inline float nodo(int x, int y, int z) {
	uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u + 0x5bd1e995u;
	h = (h ^ (h >> 13)) * 1274126177u;
	h ^= h >> 16;
	return (h & 0xffffff) * (1.0f / 16777215.0f);
}

static float rumore3(float x, float y, float z) {
	int ix = (int)std::floor(x), iy = (int)std::floor(y), iz = (int)std::floor(z);
	float fx = x - ix, fy = y - iy, fz = z - iz;
	fx = fx * fx * (3 - 2 * fx);
	fy = fy * fy * (3 - 2 * fy);
	fz = fz * fz * (3 - 2 * fz);
	float a = misto(misto(nodo(ix, iy, iz), nodo(ix + 1, iy, iz), fx), misto(nodo(ix, iy + 1, iz), nodo(ix + 1, iy + 1, iz), fx), fy);
	float b = misto(misto(nodo(ix, iy, iz + 1), nodo(ix + 1, iy, iz + 1), fx), misto(nodo(ix, iy + 1, iz + 1), nodo(ix + 1, iy + 1, iz + 1), fx), fy);
	return misto(a, b, fz);
}

static float frattale(float x, float y, float z, int ottave) {
	float s = 0, a = 0.5f, n = 0;
	for (int o = 0; o < ottave; o++) {
		s += a * rumore3(x, y, z);
		n += a;
		x = x * 2.03f + 17.1f;
		y = y * 2.03f + 3.7f;
		z = z * 2.03f + 9.3f;
		a *= 0.5f;
	}
	return s / n;
}

// Vortici: rotore di un rumore, calcolato una volta in una griglia che si ripete.
struct Vortici {
	static const int N = 64;
	vector<float> v;
	void crea() {
		vector<float> p((size_t)N * N * N * 3);
		Caso c(99);
		for (int k = 0; k < 3; k++) {
			// rumore periodico: griglia 8x8x8 interpolata con curva liscia
			const int M = 8;
			vector<float> g(M * M * M);
			for (auto &q : g) q = c.tra(-1, 1);
			auto G = [&](int x, int y, int z) { return g[((z & (M - 1)) * M + (y & (M - 1))) * M + (x & (M - 1))]; };
			for (int z = 0; z < N; z++)
				for (int y = 0; y < N; y++)
					for (int x = 0; x < N; x++) {
						float X = x * (float)M / N, Y = y * (float)M / N, Z = z * (float)M / N;
						int ix = (int)X, iy = (int)Y, iz = (int)Z;
						float fx = X - ix, fy = Y - iy, fz = Z - iz;
						fx = fx * fx * fx * (fx * (fx * 6 - 15) + 10);
						fy = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
						fz = fz * fz * fz * (fz * (fz * 6 - 15) + 10);
						float a = misto(misto(G(ix, iy, iz), G(ix + 1, iy, iz), fx), misto(G(ix, iy + 1, iz), G(ix + 1, iy + 1, iz), fx), fy);
						float b = misto(misto(G(ix, iy, iz + 1), G(ix + 1, iy, iz + 1), fx), misto(G(ix, iy + 1, iz + 1), G(ix + 1, iy + 1, iz + 1), fx), fy);
						p[(((size_t)z * N + y) * N + x) * 3 + k] = misto(a, b, fz);
					}
		}
		v.assign((size_t)N * N * N * 3, 0);
		auto P = [&](int x, int y, int z, int k) { return p[((((size_t)(z & 63)) * N + (y & 63)) * N + (x & 63)) * 3 + k]; };
		float somma = 0;
		for (int z = 0; z < N; z++)
			for (int y = 0; y < N; y++)
				for (int x = 0; x < N; x++) {
					float *o = &v[(((size_t)z * N + y) * N + x) * 3];
					o[0] = (P(x, y + 1, z, 2) - P(x, y - 1, z, 2)) - (P(x, y, z + 1, 1) - P(x, y, z - 1, 1));
					o[1] = (P(x, y, z + 1, 0) - P(x, y, z - 1, 0)) - (P(x + 1, y, z, 2) - P(x - 1, y, z, 2));
					o[2] = (P(x + 1, y, z, 1) - P(x - 1, y, z, 1)) - (P(x, y + 1, z, 0) - P(x, y - 1, z, 0));
					somma += o[0] * o[0] + o[1] * o[1] + o[2] * o[2];
				}
		float k = 1.0f / std::sqrt(somma / (N * N * N)); // media quadratica = 1
		for (auto &q : v) q *= k;
	}
	// x,y,z in "giri" della griglia: un vortice ogni 1/8 di giro
	inline void leggi(float x, float y, float z, float *out) const {
		x *= N;
		y *= N;
		z *= N;
		int ix = (int)std::floor(x), iy = (int)std::floor(y), iz = (int)std::floor(z);
		float fx = x - ix, fy = y - iy, fz = z - iz;
		out[0] = out[1] = out[2] = 0;
		for (int k = 0; k < 8; k++) {
			int a = (ix + (k & 1)) & 63, b = (iy + ((k >> 1) & 1)) & 63, c = (iz + (k >> 2)) & 63;
			float w = ((k & 1) ? fx : 1 - fx) * ((k & 2) ? fy : 1 - fy) * ((k & 4) ? fz : 1 - fz);
			const float *q = &v[(((size_t)c * N + b) * N + a) * 3];
			out[0] += q[0] * w;
			out[1] += q[1] * w;
			out[2] += q[2] * w;
		}
	}
};

// ---------------------------------------------------------------- particelle

enum Genere { GOCCIA = 0, NEBBIA = 1, ZOLLA = 2 };

struct Particella {
	float x, y, z, vx, vy, vz;
	float nasce;      // secondi
	float attrito;    // 1/metri (attrito quadratico)
	float spezza;     // quanto cresce l'attrito col tempo (il grumo si rompe)
	float sezione;    // m² che tappano la luce
	float raggio;     // m (solo zolle)
	float muore;      // secondi di vita dopo la nascita
	float resta;      // 1 = viva
	uint8_t genere;
};

struct Ambiente {
	float g;               // gravità (un po' più forte: l'animazione è accelerata)
	float vento_x;         // m/s
	float turbo;           // m/s dei vortici
	float spinta;          // corrente d'aria verso l'alto al centro, m/s
	float spinta_raggio, spinta_durata;
	bool polvere;          // la polvere di terra si agita meno dell'acqua nebulizzata
};

static void passo(vector<Particella> &P, const Vortici &V, const Ambiente &A, float t, float dt) {
	const long n = (long)P.size();
#pragma omp parallel for schedule(static, 4096)
	for (long i = 0; i < n; i++) {
		Particella &p = P[i];
		if (p.resta <= 0 || t < p.nasce) continue;
		float eta = t - p.nasce;
		if (eta > p.muore) {
			p.resta = 0;
			continue;
		}
		// aria: vento + vortici grandi e piccoli + corrente calda al centro
		float a[3], b[3];
		V.leggi(p.x * (1.f / 30) + 0.13f, (p.y - t * 2.0f) * (1.f / 30), p.z * (1.f / 30) + t * 0.02f, a);
		V.leggi(p.x * (1.f / 9) + 0.57f, (p.y - t * 1.2f) * (1.f / 9) + 0.31f, p.z * (1.f / 9), b);
		float turbo_qui = (A.polvere && p.genere == NEBBIA) ? A.turbo * 0.65f : A.turbo;
		float ux = A.vento_x * liscia(0.f, 6.f, p.y) + turbo_qui * (a[0] * 0.7f + b[0] * 0.55f);
		float uy = turbo_qui * (a[1] * 0.5f + b[1] * 0.45f);
		float uz = turbo_qui * (a[2] * 0.7f + b[2] * 0.55f);
		float r2 = p.x * p.x + p.z * p.z;
		uy += A.spinta * std::exp(-r2 / (A.spinta_raggio * A.spinta_raggio) - t / A.spinta_durata);
		if (p.genere == NEBBIA) uy *= 0.45f; // la nebbia striscia bassa, non fa batuffoli

		float rx = p.vx - ux, ry = p.vy - uy, rz = p.vz - uz;
		float c = p.attrito * (1.f + p.spezza * eta);
		float k = 1.f / (1.f + c * std::sqrt(rx * rx + ry * ry + rz * rz) * dt);
		// anche l'attrito lineare: le goccioline fini si fermano del tutto nell'aria
		if (p.genere == NEBBIA) k *= 1.f / (1.f + 2.2f * dt);
		p.vx = ux + rx * k;
		p.vy = uy + ry * k - (p.genere == NEBBIA ? A.g * 0.05f : A.g) * dt;
		p.vz = uz + rz * k;
		p.x += p.vx * dt;
		p.y += p.vy * dt;
		p.z += p.vz * dt;
		if (p.y < 0.f) {
			if (p.genere == NEBBIA) {
				p.y = 0.f;
				p.vy = std::fabs(p.vy) * 0.2f;
			} else if (p.vy < 0) {
				p.resta = 0; // tornata in mare o a terra
			}
		}
	}
}

// ---------------------------------------------------------------- emissione: acqua

static Particella nuova(float x, float y, float z, float vx, float vy, float vz, float nasce, float attrito, float sezione, int genere) {
	Particella p;
	p.x = x; p.y = y; p.z = z;
	p.vx = vx; p.vy = vy; p.vz = vz;
	p.nasce = nasce;
	p.attrito = attrito;
	p.spezza = 0.5f;
	p.sezione = sezione;
	p.raggio = 0;
	p.muore = 100;
	p.resta = 1;
	p.genere = (uint8_t)genere;
	return p;
}

// Un "dito" d'acqua: tante gocce con la stessa direzione e velocità diverse, così si stira in un filamento
// che si assottiglia in cima. I grumi (stessa spinta per qualche decina di gocce) diventano perle che si staccano.
struct Dito {
	float x, z;          // radice
	float dx, dy, dz;    // direzione
	float vmax, vmin;
	float larg;          // larghezza della radice (m)
	float nasce, durata;
	int gocce;
	float attrito;
	float sezione;
};

static void getta(vector<Particella> &P, Caso &c, const Dito &d, float nebbiosa) {
	int fatte = 0;
	float fase = c.uno() * 100;
	while (fatte < d.gocce) {
		int nel_grumo = 6 + (int)(c.uno() * c.uno() * 80);
		float u = c.uno();
		float q = std::pow(u, 0.62f); // più gocce verso la cima
		float v = misto(d.vmin, d.vmax, q);
		// il dito non è uniforme: nodi e strozzature lungo la sua lunghezza
		float nodi = rumore3(q * 14 + fase, 0.3f, 0.7f);
		if (c.uno() > 0.25f + 1.1f * nodi) continue;
		float sv = d.vmax * (0.004f + 0.022f * (1 - q) * (1 - q));
		float gx = c.gauss() * sv, gy = c.gauss() * sv, gz = c.gauss() * sv;
		float ox = c.gauss() * d.larg * (1.05f - 0.8f * q), oz = c.gauss() * d.larg * (1.05f - 0.8f * q);
		float t0 = d.nasce + d.durata * c.uno() * (1 - q * 0.8f);
		float attr = d.attrito * std::exp(c.gauss() * 0.45f);
		for (int i = 0; i < nel_grumo && fatte < d.gocce; i++, fatte++) {
			float sg = d.vmax * 0.0038f;
			float storto = d.vmax * 0.085f;
			float vx = d.dx * v + gx + c.gauss() * sg + storto * (rumore3(q * 4.5f + fase, 3.1f, 0.5f) - 0.5f) + storto * 0.5f * (rumore3(q * 13 + fase, 8.1f, 0.5f) - 0.5f);
			float vy = d.dy * v + gy + c.gauss() * sg;
			float vz = d.dz * v + gz + c.gauss() * sg + storto * (rumore3(q * 4.5f + fase, 9.7f, 0.5f) - 0.5f);
			// scarto della velocità lungo il dito: riempie fra un grumo e l'altro
			float lungo = 1.f + c.gauss() * 0.030f;
			Particella p = nuova(d.x + ox + c.gauss() * d.larg * 0.22f, c.uno() * 0.5f, d.z + oz + c.gauss() * d.larg * 0.22f,
					vx * lungo, vy * lungo, vz * lungo, t0 + c.uno() * 0.02f, attr * std::exp(c.gauss() * 0.3f),
					d.sezione * 0.75f * std::exp(c.gauss() * 0.8f), GOCCIA);
			p.spezza = 0.35f + c.uno() * 0.5f;
			p.muore = 3.2f + c.uno() * 1.6f;
			P.push_back(p);
			if (c.uno() < nebbiosa) {
				// una parte si polverizza in nebbia e resta indietro
				Particella n = p;
				n.genere = NEBBIA;
				float f = c.tra(0.35f, 0.9f);
				n.vx *= f; n.vy *= f; n.vz *= f;
				n.vx += c.gauss() * 1.5f; n.vy += c.gauss() * 1.5f; n.vz += c.gauss() * 1.5f;
				n.attrito = c.tra(0.10f, 0.30f);
				n.sezione = d.sezione * 1.5f;
				n.muore = c.tra(2.2f, 4.6f);
				P.push_back(n);
			}
		}
	}
}

static void emetti_acqua(vector<Particella> &P, float quanto) {
	Caso c(1942);
	auto N = [&](int n) { return (int)(n * quanto); };
	// 1. pennacchio centrale: dita alte e sottili
	for (int i = 0; i < 46; i++) {
		float inc = std::fabs(c.gauss()) * 0.075f, az = c.uno() * 2 * PI;
		float rr = std::sqrt(c.uno()) * 1.7f, ar = c.uno() * 2 * PI;
		Dito d;
		d.x = rr * std::cos(ar);
		d.z = rr * std::sin(ar);
		d.dx = std::sin(inc) * std::cos(az) + d.x * 0.012f;
		d.dy = std::cos(inc);
		d.dz = std::sin(inc) * std::sin(az) + d.z * 0.012f;
		float s = c.uno();
		d.vmax = 19 + 17 * s * s;
		if (i < 4) d.vmax = c.tra(34.f, 37.5f); // qualche dito che svetta
		d.vmin = 2;
		d.larg = c.tra(0.18f, 0.55f);
		d.nasce = c.tra(0.0f, 0.12f);
		d.durata = c.tra(0.08f, 0.35f);
		d.gocce = N((int)c.tra(2600, 6800));
		d.attrito = 0.009f;
		d.sezione = 0.0024f;
		getta(P, c, d, 0.035f);
	}
	// 2. corpo della colonna: base larga e piena, lingue corte
	for (int i = 0; i < 64; i++) {
		float inc = std::fabs(c.gauss()) * 0.15f, az = c.uno() * 2 * PI;
		float rr = std::sqrt(c.uno()) * 2.8f;
		Dito d;
		d.x = rr * std::cos(az);
		d.z = rr * std::sin(az);
		d.dx = std::sin(inc) * std::cos(az);
		d.dy = std::cos(inc);
		d.dz = std::sin(inc) * std::sin(az);
		d.vmax = c.tra(9, 23);
		d.vmin = 1;
		d.larg = c.tra(0.18f, 0.6f);
		d.nasce = c.tra(0.02f, 0.2f);
		d.durata = c.tra(0.1f, 0.5f);
		d.gocce = N((int)c.tra(1800, 3800));
		d.attrito = 0.013f;
		d.sezione = 0.0026f;
		getta(P, c, d, 0.07f);
	}
	// 2 bis. lingue grosse e storte: rompono la simmetria della colonna
	for (int i = 0; i < 13; i++) {
		float inc = c.tra(0.14f, 0.34f), az = c.tra(-0.7f, 0.7f) + (i % 3 == 0 ? PI : 0.f);
		Dito d;
		d.x = c.gauss() * 1.4f;
		d.z = c.gauss() * 1.4f;
		d.dx = std::sin(inc) * std::cos(az);
		d.dy = std::cos(inc);
		d.dz = std::sin(inc) * std::sin(az);
		d.vmax = c.tra(14, 24);
		d.vmin = 3;
		d.larg = c.tra(0.45f, 1.0f);
		d.nasce = c.tra(0.02f, 0.14f);
		d.durata = c.tra(0.08f, 0.22f);
		d.gocce = N((int)c.tra(1500, 3600));
		d.attrito = 0.012f;
		d.sezione = 0.0023f;
		getta(P, c, d, 0.05f);
	}
	// 3. corona: punte in fuori tutto intorno, con un velo fra l'una e l'altra
	for (int i = 0; i < 96; i++) {
		float az = (i + c.tra(-1.8f, 1.8f)) * 2 * PI / 96;
		float mazzo = rumore3(std::cos(az) * 3.1f + 12, std::sin(az) * 3.1f + 12, 4.5f);
		float inc = c.tra(0.28f, 1.05f);
		float rr = c.tra(2.2f, 3.6f);
		Dito d;
		d.x = rr * std::cos(az);
		d.z = rr * std::sin(az);
		d.dx = std::sin(inc) * std::cos(az);
		d.dy = std::cos(inc);
		d.dz = std::sin(inc) * std::sin(az);
		float lunga = c.uno();
		d.vmax = std::min(18.5f, (7.f + 12.f * lunga * lunga) * (0.55f + 0.9f * mazzo));
		d.vmin = 3.5f;
		d.larg = c.tra(0.25f, 0.85f);
		d.nasce = c.tra(0.0f, 0.06f);
		d.durata = c.tra(0.05f, 0.14f);
		d.gocce = N((int)c.tra(600, 2600));
		d.attrito = 0.022f;
		d.sezione = 0.0019f;
		getta(P, c, d, 0.025f);
	}
	for (int i = 0; i < N(100000); i++) { // velo continuo, a strappi
		float az = c.uno() * 2 * PI;
		float fest = rumore3(std::cos(az) * 7 + 30, std::sin(az) * 7 + 30, 2.5f);
		float q = c.uno();
		float inc = 0.55f + 0.25f * rumore3(std::cos(az) * 4, std::sin(az) * 4, 7) + c.gauss() * 0.025f;
		float v = (3.5f + 9.0f * fest) * std::sqrt(q) + 2.f;
		float buco = rumore3(std::cos(az) * 16 + 9, std::sin(az) * 16 + 9, q * 5);
		if (buco < 0.42f) continue;
		float rr = 2.8f + c.gauss() * 0.2f;
		Particella p = nuova(rr * std::cos(az), c.uno() * 0.3f, rr * std::sin(az),
				std::sin(inc) * std::cos(az) * v, std::cos(inc) * v, std::sin(inc) * std::sin(az) * v,
				c.tra(0.f, 0.08f), 0.03f * std::exp(c.gauss() * 0.3f), 0.0017f, GOCCIA);
		p.spezza = 1.0f;
		p.muore = 2.5f;
		P.push_back(p);
	}
	// 4. goccioline sparate in alto, che aprono la cima
	for (int i = 0; i < N(2600); i++) {
		float inc = std::fabs(c.gauss()) * 0.13f, az = c.uno() * 2 * PI;
		float v = c.tra(17, 36);
		float t0 = c.tra(0.0f, 0.18f);
		int quante = 3 + (int)(c.uno() * c.uno() * 22);
		float x0 = c.gauss() * 1.2f, z0 = c.gauss() * 1.2f;
		for (int k = 0; k < quante; k++) {
			float l = 1 + c.gauss() * 0.014f;
			Particella p = nuova(x0 + c.gauss() * 0.08f, 0.2f, z0 + c.gauss() * 0.08f,
					std::sin(inc) * std::cos(az) * v * l + c.gauss() * 0.12f, std::cos(inc) * v * l,
					std::sin(inc) * std::sin(az) * v * l + c.gauss() * 0.12f,
					t0, c.tra(0.010f, 0.030f), 0.0024f, GOCCIA);
			p.muore = 4.0f;
			P.push_back(p);
		}
	}
	// 5. spruzzi radenti alla base
	for (int i = 0; i < N(26000); i++) {
		float az = c.uno() * 2 * PI;
		float inc = c.tra(1.05f, 1.45f);
		float v = c.tra(5, 19) * (0.6f + 0.8f * rumore3(std::cos(az) * 5 + 4, std::sin(az) * 5 + 4, 1));
		Particella p = nuova(c.gauss() * 1.8f, 0.05f, c.gauss() * 1.8f, std::sin(inc) * std::cos(az) * v, std::cos(inc) * v,
				std::sin(inc) * std::sin(az) * v, c.tra(0.f, 0.15f), c.tra(0.05f, 0.14f), 0.0026f, c.uno() < 0.35f ? NEBBIA : GOCCIA);
		p.muore = c.tra(0.8f, 2.4f);
		P.push_back(p);
	}
	// 6. nebbia che si forma attorno alla base e alla colonna e viene portata via
	for (int i = 0; i < N(90000); i++) {
		float az = c.uno() * 2 * PI;
		float h = std::pow(c.uno(), 2.6f);
		float rr = std::sqrt(c.uno()) * (3.5f - 2.0f * h);
		float vr = c.tra(2.0f, 17.0f) * (1 - h);
		Particella p = nuova(rr * std::cos(az), 0.3f, rr * std::sin(az), vr * std::cos(az), c.tra(0.5f, 6) + 26 * h * c.uno(),
				vr * std::sin(az), c.tra(0.02f, 0.45f), c.tra(0.06f, 0.24f), 0.0021f, NEBBIA);
		p.muore = c.tra(2.5f, 5.0f);
		P.push_back(p);
	}
}

// ---------------------------------------------------------------- emissione: terra

static void zolla(vector<Particella> &P, Caso &c, float x, float z, float vx, float vy, float vz, float t0, float r, int scia) {
	Particella p = nuova(x, 0.2f, z, vx, vy, vz, t0, 0.0035f / (0.3f + r * 3), 0, ZOLLA);
	p.raggio = r;
	p.spezza = 0.05f;
	p.muore = 1.7f + 1.9f * c.uno() * c.uno() + r * 3;
	P.push_back(p);
	// la zolla si sbriciola: scia di terra che resta indietro lungo la traiettoria
	for (int k = 0; k < scia; k++) {
		float f = 1.f - c.uno() * c.uno() * 0.35f;
		float s = 0.35f;
		Particella q = nuova(x + c.gauss() * r, 0.2f, z + c.gauss() * r, vx * f + c.gauss() * s, vy * f + c.gauss() * s,
				vz * f + c.gauss() * s, t0 + c.uno() * 0.03f, c.tra(0.012f, 0.07f), 0.0016f, GOCCIA);
		q.spezza = 1.2f;
		q.muore = c.tra(1.0f, 2.6f);
		P.push_back(q);
	}
}

static void emetti_terra(vector<Particella> &P, float quanto) {
	Caso c(1943);
	auto N = [&](int n) { return (int)(n * quanto); };
	// 1. getti scuri a dita
	for (int i = 0; i < 58; i++) {
		float inc = std::pow(c.uno(), 0.8f) * 0.85f, az = c.uno() * 2 * PI;
		float rr = std::sqrt(c.uno()) * 1.2f;
		Dito d;
		d.x = rr * std::cos(az);
		d.z = rr * std::sin(az);
		d.dx = std::sin(inc) * std::cos(az);
		d.dy = std::cos(inc);
		d.dz = std::sin(inc) * std::sin(az);
		float s = c.uno();
		d.vmax = 9 + 20.f * s * (1.0f - inc * 0.6f);
		d.vmin = 1.5f;
		d.larg = c.tra(0.12f, 0.42f);
		d.nasce = c.tra(0.0f, 0.07f);
		d.durata = c.tra(0.04f, 0.18f);
		d.gocce = N((int)c.tra(1500, 4600));
		d.attrito = 0.02f;
		d.sezione = 0.0014f;
		getta(P, c, d, 0.05f);
		// in punta a ogni dito qualche zolla
		int nz = 1 + (int)(c.uno() * 4);
		for (int k = 0; k < nz; k++) {
			float v = d.vmax * c.tra(0.85f, 1.08f);
			zolla(P, c, d.x, d.z, d.dx * v + c.gauss() * 0.4f, d.dy * v, d.dz * v + c.gauss() * 0.4f, d.nasce,
					c.tra(0.08f, 0.20f), N(220));
		}
	}
	// 2. ventaglio di zolle sciolte e sassi
	for (int i = 0; i < N(2300); i++) {
		float inc = std::pow(c.uno(), 0.7f) * 1.15f, az = c.uno() * 2 * PI;
		float v = c.tra(5, 21) * (1.0f - inc * 0.2f);
		float r = 0.022f + 0.12f * std::pow(c.uno(), 4.0f);
		zolla(P, c, c.gauss() * 0.7f, c.gauss() * 0.7f, std::sin(inc) * std::cos(az) * v, std::cos(inc) * v,
				std::sin(inc) * std::sin(az) * v, c.tra(0.f, 0.09f), r, (c.uno() < 0.12f) ? 40 : 0);
	}
	// 3. cuore denso del colpo (subito dopo l'impatto): terra che sale compatta
	for (int i = 0; i < N(70000); i++) {
		float az = c.uno() * 2 * PI, rr = std::sqrt(c.uno()) * 1.6f;
		float inc = c.uno() * 0.55f;
		float v = c.tra(2, 17);
		float n = rumore3(std::cos(az) * 3 + 11, std::sin(az) * 3 + 11, inc * 5);
		v *= 0.2f + 1.6f * n * n * 1.4f;
		Particella p = nuova(rr * std::cos(az), c.uno() * 0.4f, rr * std::sin(az), std::sin(inc) * std::cos(az) * v,
				std::cos(inc) * v, std::sin(inc) * std::sin(az) * v, c.tra(0.f, 0.10f), c.tra(0.04f, 0.10f), 0.0020f, GOCCIA);
		p.spezza = 1.0f;
		p.muore = c.tra(1.0f, 2.2f);
		P.push_back(p);
	}
	// 4. polvere che resta: anello basso che si allarga e nuvola che sale piano
	for (int i = 0; i < N(75000); i++) { // anello radente
		float az = c.uno() * 2 * PI;
		float ondata = rumore3(std::cos(az) * 4 + 50, std::sin(az) * 4 + 50, 3);
		float v = c.tra(1, 24) * (0.05f + 3.0f * ondata * ondata * ondata * 2.0f);
		v = std::min(v, 27.f);
		float gobba = rumore3(std::cos(az) * 6 + 20, std::sin(az) * 6 + 20, 8);
		Particella p = nuova(std::cos(az) * c.tra(0.2f, 1.6f), c.uno() * 0.9f, std::sin(az) * c.tra(0.2f, 1.6f), std::cos(az) * v,
				c.tra(0.2f, 1.5f) + 16.f * gobba * gobba * gobba * c.uno(), std::sin(az) * v, c.tra(0.f, 0.22f), c.tra(0.10f, 0.28f), 0.0013f, NEBBIA);
		p.muore = c.tra(2.8f, 5.4f);
		P.push_back(p);
	}
	for (int b = 0; b < 70; b++) { // sbuffate
		float az = c.uno() * 2 * PI;
		float su = std::pow(c.uno(), 1.6f);
		float fuori = c.tra(2.f, 21.f) * (1.0f - 0.6f * su);
		float vx = std::cos(az) * fuori, vz = std::sin(az) * fuori, vy = 3.f + 26.f * su;
		float largo = c.tra(1.4f, 4.6f);
		float t0 = c.tra(0.f, 0.14f), attr = c.tra(0.08f, 0.20f);
		int quante = N((int)c.tra(600, 1900));
		for (int i = 0; i < quante; i++) {
			float ux = c.gauss(), uy = c.gauss(), uz = c.gauss();
			float m = std::sqrt(ux * ux + uy * uy + uz * uz) + 1e-3f;
			float e = largo * std::pow(c.uno(), 0.4f) / m;
			float lungo = c.tra(0.45f, 1.05f);
			Particella p = nuova(c.gauss() * 0.5f, c.uno() * 0.8f, c.gauss() * 0.5f, vx * lungo + ux * e, std::max(0.f, vy * lungo + uy * e),
					vz * lungo + uz * e, t0 + c.uno() * 0.05f, attr, 0.0018f, NEBBIA);
			p.muore = c.tra(2.8f, 5.4f);
			P.push_back(p);
		}
	}
}

// ---------------------------------------------------------------- griglia, luce, fotogrammi

static const int CELLA = 341, LATO = 2048, MOTO = 85, FOT = 36, COL = 6;

struct Scena {
	float lato;        // metri del lato della cella
	float perno_y;     // punto della cella (0..1, dall'alto) dove sta la superficie
	float fondo_z;     // metà profondità simulata, m
	float sigma;       // forza dell'attenuazione
	float nebbia;      // forza della nebbia
	float otturatore;  // secondi di scia sfocata
	float multiplo[3]; // pesi della diffusione multipla
	float alto;        // quanto conta lo spessore per la luce che viene dall'alto
	float fianco;      // e per quella di lato (più alto = lato in ombra più scuro)
	float guadagno_fianco, guadagno_alto; // il lato al sole deve arrivare quasi al bianco
	float scurezza;    // terra: quanto i grumi sono più scuri della polvere
	float kappa[3];    // quanto ciascuna parte si spegne
	float durata;
	bool terra;
};

struct Griglia {
	int nx, ny, nz;
	float dx, dy, dz, x0, y0, z0;
	vector<float> d;
	void crea(int X, int Y, int Z, const Scena &S) {
		nx = X; ny = Y; nz = Z;
		dx = S.lato / X;
		dy = S.lato / Y;
		dz = 2 * S.fondo_z / Z;
		x0 = -S.lato * 0.5f;
		y0 = -(1.f - S.perno_y) * S.lato;
		z0 = -S.fondo_z;
		d.assign((size_t)X * Y * Z, 0.f);
	}
	// riga 0 = alto; strato 0 = vicino alla camera
	inline void metti(float x, float y, float z, float q, vector<float> *scuro = nullptr) {
		float fx = (x - x0) / dx - 0.5f;
		float fy = (ny - 1) - ((y - y0) / dy - 0.5f);
		float fz = (nz - 1) - ((z - z0) / dz - 0.5f);
		int ix = (int)std::floor(fx), iy = (int)std::floor(fy), iz = (int)std::floor(fz);
		if (ix < 0 || iy < 0 || iz < 0 || ix >= nx - 1 || iy >= ny - 1 || iz >= nz - 1) return;
		float ax = fx - ix, ay = fy - iy, az = fz - iz;
		for (int k = 0; k < 8; k++) {
			float w = ((k & 1) ? ax : 1 - ax) * ((k & 2) ? ay : 1 - ay) * ((k & 4) ? az : 1 - az);
			size_t dove = (((size_t)(iz + (k >> 2))) * ny + iy + ((k >> 1) & 1)) * nx + ix + (k & 1);
			d[dove] += q * w;
			if (scuro) (*scuro)[dove] += q * w;
		}
	}
	// zolla: pallina piena con bordo morbido di un cubetto
	void palla(float x, float y, float z, float r, float kap, float seme, vector<float> *scuro) {
		float cx = (x - x0) / dx - 0.5f;
		float cy = (ny - 1) - ((y - y0) / dy - 0.5f);
		float cz = (nz - 1) - ((z - z0) / dz - 0.5f);
		float rx = 1.7f * r / dx + 1, ry = 1.7f * r / dy + 1, rz = 1.7f * r / dz + 1;
		int ax = std::max(0, (int)std::floor(cx - rx)), bx = std::min(nx - 1, (int)std::ceil(cx + rx));
		int ay = std::max(0, (int)std::floor(cy - ry)), by = std::min(ny - 1, (int)std::ceil(cy + ry));
		int az = std::max(0, (int)std::floor(cz - rz)), bz = std::min(nz - 1, (int)std::ceil(cz + rz));
		for (int k = az; k <= bz; k++)
			for (int j = ay; j <= by; j++)
				for (int i = ax; i <= bx; i++) {
					float X = (i - cx) * dx, Y = (j - cy) * dy, Z = (k - cz) * dz;
					float dist = std::sqrt(X * X + Y * Y + Z * Z);
					if (dist > 1.7f * r + dx) continue;
					float u = 1.6f / (dist + 1e-4f);
					float gobbe = rumore3(X * u + seme, Y * u + seme * 1.7f, Z * u);
					float q = taglia((r * (0.25f + 1.5f * gobbe) - dist) / dx + 0.5f, 0.f, 1.f);
					if (q <= 0) continue;
					size_t dove = ((size_t)k * ny + j) * nx + i;
					d[dove] += kap * q;
					if (scuro) (*scuro)[dove] += kap * q;
				}
	}
};

static const int NLUT = 4096;
static const float TAU_MAX = 24.f;
static float LUT[NLUT + 1];
static inline float luce_di(float tau) {
	float f = tau * (NLUT / TAU_MAX);
	if (f >= NLUT) return LUT[NLUT];
	int i = (int)f;
	return LUT[i] + (LUT[i + 1] - LUT[i]) * (f - i);
}

struct Foglio {
	vector<uint8_t> A, B, M; // A e B RGBA 2048x2048, M RGB 510x510
	float moto_max;
};

// Riduzione per aree da n a m pixel (m < n)
static void riduci(const vector<float> &in, int n, vector<float> &out, int m, int canali) {
	float passo_ = (float)n / m;
	vector<float> tmp((size_t)n * m * canali, 0.f);
	out.assign((size_t)m * m * canali, 0.f);
	for (int y = 0; y < n; y++)
		for (int x = 0; x < m; x++) {
			float a = x * passo_, b = a + passo_;
			for (int i = (int)a; i < n && i < b; i++) {
				float w = (std::min(b, i + 1.f) - std::max(a, (float)i)) / passo_;
				for (int c = 0; c < canali; c++) tmp[((size_t)y * m + x) * canali + c] += w * in[((size_t)y * n + i) * canali + c];
			}
		}
	for (int y = 0; y < m; y++) {
		float a = y * passo_, b = a + passo_;
		for (int j = (int)a; j < n && j < b; j++) {
			float w = (std::min(b, j + 1.f) - std::max(a, (float)j)) / passo_;
			for (int x = 0; x < m * canali; x++) out[(size_t)y * m * canali + x] += w * tmp[(size_t)j * m * canali + x];
		}
	}
}

static void cuoci(const Scena &S, vector<Particella> &P, const Ambiente &Amb, const Vortici &V, int NG, int NZ,
		const vector<float> &tempi, const std::string &dir, const std::string &nome) {
	Griglia fine, grossa;
	fine.crea(NG, NG, NZ, S);
	grossa.crea(NG / 3, NG / 3, NZ / 3, S);
	const size_t NV = fine.d.size();
	vector<float> sopra(NV);
	vector<float> scura(S.scurezza > 0 ? NV : 0);
	vector<float> *scuro = S.scurezza > 0 ? &scura : nullptr;

	for (int i = 0; i <= NLUT; i++) {
		float tau = TAU_MAX * i / NLUT;
		LUT[i] = S.multiplo[0] * std::exp(-S.kappa[0] * tau) + S.multiplo[1] * std::exp(-S.kappa[1] * tau) + S.multiplo[2] * std::exp(-S.kappa[2] * tau);
	}

	const long n = (long)P.size();
	vector<float> prima((size_t)n * 3), vita(n);
	// moti[f] = spostamento (frazioni di cella) dal fotogramma f al successivo, a 85x85
	vector<vector<float>> moti(FOT);
	Foglio F;
	F.A.assign((size_t)LATO * LATO * 4, 0);
	F.B.assign((size_t)LATO * LATO * 4, 0);

	vector<float> buf((size_t)NG * NG * 7), ridotta;
	vector<float> vis; // visibilità salvata per il moto
	float t = 0;
	const float dt = 1.f / 75;
	int massimo_alto = CELLA, massimo_lato = 0;

	for (int f = 0; f < FOT; f++) {
		// 1. porta la simulazione all'istante del fotogramma
		while (t < tempi[f] - 1e-5f) {
			float h = std::min(dt, tempi[f] - t);
			passo(P, V, Amb, t, h);
			t += h;
		}
		// 2. deposita
		std::memset(fine.d.data(), 0, fine.d.size() * sizeof(float));
		std::memset(grossa.d.data(), 0, grossa.d.size() * sizeof(float));
		if (scuro) std::memset(scura.data(), 0, scura.size() * sizeof(float));
		float fine_vita = 1.f - liscia(0.66f, 1.04f, t / S.durata); // svanisce verso la fine
		float nebbia_vita = (1.f - liscia(0.72f, 1.02f, t / S.durata)) * (1.f + 0.15f * liscia(0.35f, 0.7f, t / S.durata));
		const float V_f = fine.dx * fine.dy * fine.dz, V_g = grossa.dx * grossa.dy * grossa.dz;
		// in fila, su un solo filo: le somme si fanno sempre nello stesso ordine (file identici a ogni cottura)
		for (long i = 0; i < n; i++) {
			const Particella &p = P[i];
			vita[i] = 0;
			prima[i * 3] = p.x;
			prima[i * 3 + 1] = p.y;
			prima[i * 3 + 2] = p.z;
			if (p.resta <= 0 || t < p.nasce) continue;
			float eta = t - p.nasce;
			float q = liscia(0.f, 0.05f, eta + 0.02f) * (1.f - liscia(p.muore * 0.6f, p.muore, eta));
			q *= p.genere == NEBBIA ? nebbia_vita : fine_vita;
			// bordo basso: sfuma contro la superficie, un po' frastagliato
			float onda = rumore3(p.x * 1.3f, p.z * 1.3f, 5.f);
			q *= liscia(-0.05f, 0.15f + 1.5f * onda * onda, p.y);
			if (q <= 0.003f) continue;
			vita[i] = q;
			if (p.genere == ZOLLA) {
				float r = p.raggio;
				// scia corta per le zolle veloci
				for (int s = 0; s < 3; s++) {
					float u = S.otturatore * s / 2.f;
					fine.palla(p.x - p.vx * u, p.y - p.vy * u, p.z - p.vz * u, r * (1.f - 0.22f * s), S.sigma * 9.f * q * (s == 0 ? 1.f : 0.3f),
							(float)(i % 97) * 0.77f, scuro);
				}
			} else if (p.genere == NEBBIA) {
				// si allarga con l'età: più rada e più morbida
				float k = p.sezione * q * S.sigma * S.nebbia / V_g;
				if (S.terra) k *= 0.04f + 0.96f * liscia(0.05f, 0.85f, eta);
				grossa.metti(p.x, p.y, p.z, k);
			} else {
				float k = p.sezione * q * S.sigma / V_f / 5.f;
				for (int s = 0; s < 5; s++) {
					float u = S.otturatore * s / 4.f;
					fine.metti(p.x - p.vx * u, p.y - p.vy * u, p.z - p.vz * u, k, scuro);
				}
			}
		}
		// 3. la nebbia (griglia grossa) entra in quella fine, con un ricciolo che le dà filamenti
#pragma omp parallel for schedule(dynamic, 1)
		for (int z = 0; z < fine.nz; z++) {
			for (int y = 0; y < fine.ny; y++) {
				float gy = (y + 0.5f) * grossa.ny / fine.ny - 0.5f, gz = (z + 0.5f) * grossa.nz / fine.nz - 0.5f;
				int iy = std::max(0, std::min(grossa.ny - 2, (int)std::floor(gy)));
				int iz = std::max(0, std::min(grossa.nz - 2, (int)std::floor(gz)));
				float ay = taglia(gy - iy, 0, 1), az = taglia(gz - iz, 0, 1);
				float *out = &fine.d[((size_t)z * fine.ny + y) * fine.nx];
				const float *r00 = &grossa.d[((size_t)iz * grossa.ny + iy) * grossa.nx];
				const float *r10 = &grossa.d[((size_t)iz * grossa.ny + iy + 1) * grossa.nx];
				const float *r01 = &grossa.d[((size_t)(iz + 1) * grossa.ny + iy) * grossa.nx];
				const float *r11 = &grossa.d[((size_t)(iz + 1) * grossa.ny + iy + 1) * grossa.nx];
				for (int x = 0; x < fine.nx; x++) {
					float gx = (x + 0.5f) * grossa.nx / fine.nx - 0.5f;
					int ix = std::max(0, std::min(grossa.nx - 2, (int)std::floor(gx)));
					float ax = taglia(gx - ix, 0, 1);
					float a = misto(misto(r00[ix], r00[ix + 1], ax), misto(r10[ix], r10[ix + 1], ax), ay);
					float b = misto(misto(r01[ix], r01[ix + 1], ax), misto(r11[ix], r11[ix + 1], ax), ay);
					float v = misto(a, b, az);
					if (v > 1e-4f) {
						float wx = x * fine.dx, wy = (fine.ny - y) * fine.dy, wz = z * fine.dz;
						float r = frattale(wx * 0.9f, wy * 0.65f - t * 1.3f, wz * 0.9f + t * 0.3f, 3);
						r = liscia(0.30f, 0.72f, r);
						out[x] += v * (0.12f + 1.9f * r);
					}
				}
			}
		}
		// 4. somma dall'alto
#pragma omp parallel for
		for (int z = 0; z < fine.nz; z++) {
			vector<float> acc(fine.nx, 0.f);
			for (int y = 0; y < fine.ny; y++) {
				const float *r = &fine.d[((size_t)z * fine.ny + y) * fine.nx];
				float *s = &sopra[((size_t)z * fine.ny + y) * fine.nx];
				for (int x = 0; x < fine.nx; x++) {
					s[x] = acc[x];
					acc[x] += r[x];
				}
			}
		}
		// totali verso il basso
		vector<float> tot_y((size_t)fine.nx * fine.nz);
#pragma omp parallel for
		for (int z = 0; z < fine.nz; z++)
			for (int x = 0; x < fine.nx; x++)
				tot_y[(size_t)z * fine.nx + x] = sopra[((size_t)z * fine.ny + fine.ny - 1) * fine.nx + x] + fine.d[((size_t)z * fine.ny + fine.ny - 1) * fine.nx + x];
		// 5. guarda dalla camera e illumina. Canali: destra, sinistra, alto, basso, dietro, davanti, alfa
		std::memset(buf.data(), 0, buf.size() * sizeof(float));
#pragma omp parallel for schedule(dynamic, 4)
		for (int y = 0; y < fine.ny; y++) {
			const int nx = fine.nx;
			vector<float> tot_z(nx, 0.f), davanti(nx, 0.f), T(nx, 1.f);
			for (int z = 0; z < fine.nz; z++) {
				const float *r = &fine.d[((size_t)z * fine.ny + y) * nx];
				for (int x = 0; x < nx; x++) tot_z[x] += r[x];
			}
			for (int z = 0; z < fine.nz; z++) {
				float *r = &fine.d[((size_t)z * fine.ny + y) * nx];
				const float *s = &sopra[((size_t)z * fine.ny + y) * nx];
				float tot_x = 0;
				for (int x = 0; x < nx; x++) tot_x += r[x];
				float sx = 0;
				for (int x = 0; x < nx; x++) {
					float k = r[x];
					float vis_qui = T[x];
					if (k > 2e-4f) {
						float tvz = k * fine.dz;
						float passa = std::exp(-tvz);
						float peso = T[x] * (1.f - passa);
						float chiaro = 1.f; // quanta luce rimanda la materia di questo cubetto
						if (scuro) chiaro = 0.86f * (1.f - S.scurezza * taglia(scura[((size_t)z * fine.ny + y) * nx + x] / k, 0.f, 1.f));
						float *o = &buf[((size_t)y * nx + x) * 7];
						o[0] += peso * chiaro * luce_di((tot_x - sx - k * 0.5f) * fine.dx * S.fianco);
						o[1] += peso * chiaro * luce_di((sx + k * 0.5f) * fine.dx * S.fianco);
						o[2] += peso * chiaro * luce_di((s[x] + k * 0.5f) * fine.dy * S.alto);
						o[3] += peso * chiaro * luce_di((tot_y[(size_t)z * nx + x] - s[x] - k * 0.5f) * fine.dy);
						o[4] += peso * chiaro * luce_di((tot_z[x] - davanti[x] - k * 0.5f) * fine.dz);
						o[5] += peso * chiaro * luce_di((davanti[x] + k * 0.5f) * fine.dz);
						o[6] += peso;
						T[x] *= passa;
					}
					sx += k;
					davanti[x] += k;
					r[x] = vis_qui; // la griglia ora tiene la visibilità (serve al moto)
				}
			}
		}
		// 6. riduci alla cella e scrivi A e B (radice quadrata di luce·alfa)
		riduci(buf, NG, ridotta, CELLA, 7);
		int ox = (f % COL) * CELLA, oy = (f / COL) * CELLA;
		for (int y = 0; y < CELLA; y++)
			for (int x = 0; x < CELLA; x++) {
				const float *o = &ridotta[((size_t)y * CELLA + x) * 7];
				// bordo di sicurezza: 12 px vuoti, con sfumatura
				float bx = std::min(x, CELLA - 1 - x), by = std::min(y, CELLA - 1 - y);
				float m = liscia(12.f, 30.f, bx) * liscia(12.f, 26.f, (float)y);
				m *= liscia(11.f, 15.f, (float)(CELLA - 1 - y)); // sotto la superficie: vuoto
				float alfa = o[6] * m;
				if (alfa > 0.02f) {
					massimo_alto = std::min(massimo_alto, y);
					massimo_lato = std::max(massimo_lato, (int)std::fabs(x - CELLA / 2.f));
				}
				uint8_t *a = &F.A[((size_t)(oy + y) * LATO + ox + x) * 4];
				uint8_t *b = &F.B[((size_t)(oy + y) * LATO + ox + x) * 4];
				auto codifica = [&](float v) { return (uint8_t)(std::sqrt(taglia(v * m, 0, taglia(alfa, 0, 1))) * 255.f + 0.5f); };
				int q = (int)(taglia(alfa, 0, 1) * 255.f + 0.5f);
				if (q < 2) continue;
				a[0] = codifica(o[0] * S.guadagno_fianco);
				a[1] = codifica(o[1] * S.guadagno_fianco);
				a[2] = codifica(o[2] * S.guadagno_alto);
				a[3] = (uint8_t)q;
				b[0] = codifica(o[3]);
				b[1] = codifica(o[4]);
				b[2] = codifica(o[5]);
				b[3] = 0; // calore
			}
		// 7. vettori di moto: porta una copia delle gocce al fotogramma dopo e guarda dove finiscono
		vis.assign((size_t)MOTO * MOTO * 3, 0.f);
		{
			float t_dopo = (f + 1 < FOT) ? tempi[f + 1] : tempi[f] + (tempi[f] - tempi[f - 1]);
			vector<Particella> Q = P;
			float tq = t;
			while (tq < t_dopo - 1e-5f) {
				float h = std::min(dt * 1.6f, t_dopo - tq);
				passo(Q, V, Amb, tq, h);
				tq += h;
			}
			for (long i = 0; i < n; i++) {
				if (vita[i] <= 0) continue;
				const float x = prima[i * 3], y = prima[i * 3 + 1], z = prima[i * 3 + 2];
				float fx = (x - fine.x0) / fine.dx, fy = fine.ny - (y - fine.y0) / fine.dy, fz = fine.nz - (z - fine.z0) / fine.dz;
				int ix = (int)fx, iy = (int)fy, iz = (int)fz;
				if (ix < 0 || iy < 0 || iz < 0 || ix >= fine.nx || iy >= fine.ny || iz >= fine.nz) continue;
				float T = fine.d[((size_t)iz * fine.ny + iy) * fine.nx + ix];
				float peso = (P[i].genere == ZOLLA ? 40.f : 1.f) * vita[i] * (T * 0.97f + 0.03f);
				float ddx = (Q[i].x - x) / S.lato, ddy = -(Q[i].y - y) / S.lato;
				float mx = fx / fine.nx * MOTO - 0.5f, my = fy / fine.ny * MOTO - 0.5f;
				int jx = (int)std::floor(mx), jy = (int)std::floor(my);
				float ax = mx - jx, ay = my - jy;
				for (int k = 0; k < 4; k++) {
					int u = jx + (k & 1), v = jy + (k >> 1);
					if (u < 0 || v < 0 || u >= MOTO || v >= MOTO) continue;
					float w = peso * ((k & 1) ? ax : 1 - ax) * ((k >> 1) ? ay : 1 - ay);
					float *o = &vis[((size_t)v * MOTO + u) * 3];
					o[0] += w * ddx;
					o[1] += w * ddy;
					o[2] += w;
				}
			}
		}
		// dilata: dove non c'è niente si allargano i vicini, poi si liscia un poco
		{
			vector<float> m((size_t)MOTO * MOTO * 3, 0.f);
			for (int i = 0; i < MOTO * MOTO; i++)
				if (vis[i * 3 + 2] > 0.4f) {
					m[i * 3] = vis[i * 3] / vis[i * 3 + 2];
					m[i * 3 + 1] = vis[i * 3 + 1] / vis[i * 3 + 2];
					m[i * 3 + 2] = 1;
				}
			for (int giro = 0; giro < 90; giro++) {
				vector<float> c = m;
				bool vuoti = false;
				for (int y = 0; y < MOTO; y++)
					for (int x = 0; x < MOTO; x++) {
						int i = y * MOTO + x;
						if (c[i * 3 + 2] > 0) continue;
						float sx = 0, sy = 0, k = 0;
						for (int v = -1; v <= 1; v++)
							for (int u = -1; u <= 1; u++) {
								int X = x + u, Y = y + v;
								if (X < 0 || Y < 0 || X >= MOTO || Y >= MOTO || c[(Y * MOTO + X) * 3 + 2] <= 0) continue;
								sx += c[(Y * MOTO + X) * 3];
								sy += c[(Y * MOTO + X) * 3 + 1];
								k += 1;
							}
						if (k > 0) {
							m[i * 3] = sx / k;
							m[i * 3 + 1] = sy / k;
							m[i * 3 + 2] = 1;
						} else vuoti = true;
					}
				if (!vuoti) break;
			}
			for (int giro = 0; giro < 2; giro++) {
				vector<float> c = m;
				for (int y = 1; y < MOTO - 1; y++)
					for (int x = 1; x < MOTO - 1; x++)
						for (int k = 0; k < 2; k++) {
							int i = (y * MOTO + x) * 3 + k;
							m[i] = (c[i] * 4 + 2 * (c[i - 3] + c[i + 3] + c[i - 3 * MOTO] + c[i + 3 * MOTO]) + c[i - 3 * MOTO - 3] + c[i - 3 * MOTO + 3] + c[i + 3 * MOTO - 3] + c[i + 3 * MOTO + 3]) / 16.f;
						}
			}
			moti[f] = m;
		}
		std::fprintf(stderr, "%s fotogramma %2d  t=%.3f\n", nome.c_str(), f, t);
	}

	// moto_max: quasi tutto ci deve stare
	vector<float> val;
	for (auto &m : moti)
		for (int i = 0; i < MOTO * MOTO; i++) val.push_back(std::max(std::fabs(m[i * 3]), std::fabs(m[i * 3 + 1])));
	std::sort(val.begin(), val.end());
	float mm = std::max(0.01f, val[(size_t)(val.size() * 0.995)]);
	const int LM = MOTO * COL;
	F.M.assign((size_t)LM * LM * 3, 128);
	for (int f = 0; f < FOT; f++)
		for (int y = 0; y < MOTO; y++)
			for (int x = 0; x < MOTO; x++) {
				uint8_t *o = &F.M[((size_t)((f / COL) * MOTO + y) * LM + (f % COL) * MOTO + x) * 3];
				for (int k = 0; k < 2; k++) o[k] = (uint8_t)(taglia(0.5f + 0.5f * moti[f][(y * MOTO + x) * 3 + k] / mm, 0, 1) * 255.f + 0.5f);
				o[2] = 0;
			}

	auto scrivi = [&](const std::string &p, const vector<uint8_t> &v) {
		FILE *h = std::fopen(p.c_str(), "wb");
		if (!h) { std::perror(p.c_str()); std::exit(1); }
		std::fwrite(v.data(), 1, v.size(), h);
		std::fclose(h);
	};
	scrivi(dir + "/" + nome + "_A.raw", F.A);
	scrivi(dir + "/" + nome + "_B.raw", F.B);
	scrivi(dir + "/" + nome + "_M.raw", F.M);
	FILE *h = std::fopen((dir + "/" + nome + ".meta").c_str(), "w");
	std::fprintf(h, "{\"colonne\":6,\"righe\":6,\"moto_max\":%.5f,\"durata\":%.2f,\"raggio\":%.3f,\"perno\":[0.5,%.5f],\"ciclo\":false,\"tempi\":[", mm, S.durata, S.lato * 0.5f, S.perno_y);
	for (int f = 0; f < FOT; f++) std::fprintf(h, "%s%.3f", f ? "," : "", tempi[f]);
	std::fprintf(h, "]}\n");
	std::fclose(h);
	std::fprintf(stderr, "%s: particelle %ld, moto_max %.4f, cima a %d px dall'alto, mezzo ingombro %d px\n", nome.c_str(), n, mm, massimo_alto, massimo_lato);
}

#include "schizzi_minuti.inc"

int main(int argc, char **argv) {
	if (argc < 3) {
		std::fprintf(stderr, "uso: schizzi minuti|acqua|terra <cartella> [prova]\n");
		return 1;
	}
	std::string cosa = argv[1], dir = argv[2];
	bool prova = argc > 3;
	if (cosa == "minuti") {
		minuti(dir);
		return 0;
	}
	Vortici V;
	V.crea();
	vector<Particella> P;
	Scena S;
	Ambiente A;
	vector<float> tempi(FOT);
	S.perno_y = 1.f - 15.f / CELLA;
	if (cosa == "acqua") {
		S.lato = 49.f;
		S.alto = 0.34f;
		S.fianco = 1.7f;
		S.scurezza = 0.f;
		S.guadagno_fianco = 1.5f;
		S.guadagno_alto = 1.18f;
		S.fondo_z = 14.f;
		S.sigma = 1.2f;
		S.nebbia = 0.24f;
		S.otturatore = 0.034f;
		S.multiplo[0] = 0.60f; S.multiplo[1] = 0.25f; S.multiplo[2] = 0.15f;
		S.kappa[0] = 1.9f; S.kappa[1] = 0.30f; S.kappa[2] = 0.025f;
		S.durata = 4.0f;
		S.terra = false;
		A = {14.0f, 1.8f, 1.9f, 3.5f, 4.f, 0.8f, false};
		emetti_acqua(P, prova ? 0.5f : 1.7f);
	} else {
		S.lato = 26.f;
		S.alto = 0.8f;
		S.fianco = 1.4f;
		S.scurezza = 0.48f;
		S.guadagno_fianco = 1.45f;
		S.guadagno_alto = 1.15f;
		S.fondo_z = 11.f;
		S.sigma = 1.6f;
		S.nebbia = 0.68f;
		S.otturatore = 0.012f;
		S.multiplo[0] = 0.80f; S.multiplo[1] = 0.16f; S.multiplo[2] = 0.04f;
		S.kappa[0] = 1.1f; S.kappa[1] = 0.30f; S.kappa[2] = 0.06f;
		S.durata = 3.5f;
		S.terra = true;
		A = {14.0f, 1.0f, 1.25f, 2.0f, 4.f, 0.7f, true};
		emetti_terra(P, prova ? 0.35f : 1.0f);
	}
	if (prova) S.sigma *= 1.8f;
	for (int f = 0; f < FOT; f++) tempi[f] = 0.045f + (S.durata - 0.045f) * std::pow(f / 35.f, 1.45f);
	cuoci(S, P, A, V, prova ? 384 : 682, prova ? 144 : 224, tempi, dir, cosa);
	return 0;
}
