// Forno dei fluidi: simula in 3D fuoco e fumo e disegna i fotogrammi dei fogli animati.
// Tutto nasce da qui, con seme fisso: niente foto, niente risorse di altri.
//
//   fluidi <scena> <cartella d'uscita> [chiave=valore ...]      scene: scoppio fumo flak fiamma
//
// Come funziona, in breve
//   - griglia grossa (N celle per lato): velocità sfalsata sulle facce, pressione col metodo a più griglie;
//   - griglia fine (2N): fuliggine, temperatura e combustibile, che sono ciò che si vede. Si spostano con la
//     velocità grossa più riccioli piccoli, forti dove il fluido gira in fretta;
//   - il combustibile brucia dove è esposto all'aria: scalda, fa fuliggine e GONFIA il gas (divergenza positiva);
//   - il calore si perde per irraggiamento (T alla quarta), di più dove la nube è esposta: così nasce la crosta scura;
//   - disegno: vista frontale senza prospettiva, sei luci (trasmittanza lungo i sei assi), alfa, calore e moto.
// Esce un file grezzo di float (fluidi_fogli.py lo mette nel formato dei fogli). Unità: lato della griglia = 1, secondi.

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <string>
#include <vector>
#include <omp.h>

using std::max; using std::min; using std::vector; using std::string;
typedef float F;

struct V3 { F x, y, z; };
static inline V3 operator+(V3 a, V3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static inline V3 operator-(V3 a, V3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static inline V3 operator*(V3 a, F s) { return {a.x * s, a.y * s, a.z * s}; }
static inline F lung(V3 a) { return std::sqrt(a.x * a.x + a.y * a.y + a.z * a.z); }
static inline V3 vers(V3 a) { F l = lung(a) + 1e-9f; return a * (1.f / l); }
static inline F taglia(F x, F a, F b) { return x < a ? a : (x > b ? b : x); }
static inline F rampa(F a, F b, F x) { F t = taglia((x - a) / (b - a), 0.f, 1.f); return t * t * (3 - 2 * t); }

// ---------------------------------------------------------------- caso con seme fisso
struct Caso {
	uint64_t s;
	explicit Caso(uint64_t seme) : s(seme * 0x9E3779B97F4A7C15ull + 0x1234567ull) { for (int i = 0; i < 4; i++) passo(); }
	uint64_t passo() { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s; }
	F u() { return (F)((passo() >> 40) / 16777216.0); }
	F tra(F a, F b) { return a + (b - a) * u(); }
	V3 verso() { F z = tra(-1, 1), a = tra(0, 6.2831853f), r = std::sqrt(max(0.f, 1 - z * z)); return {r * std::cos(a), r * std::sin(a), z}; }
};

static inline uint32_t trita(int x, int y, int z, uint32_t s) {
	uint32_t h = s * 374761393u + (uint32_t)x * 668265263u + (uint32_t)y * 2246822519u + (uint32_t)z * 3266489917u;
	h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16; h *= 2654435761u; return h ^ (h >> 15);
}
static inline F grad(uint32_t h, F x, F y, F z) {
	h &= 15; F u = h < 8 ? x : y, v = h < 4 ? y : (h == 12 || h == 14 ? x : z);
	return ((h & 1) ? -u : u) + ((h & 2) ? -v : v);
}
// rumore a gradiente, circa -1..1; periodo > 0 = si ripete ogni `periodo` celle
static F rumore(F x, F y, F z, uint32_t s, int periodo = 0) {
	F fx = std::floor(x), fy = std::floor(y), fz = std::floor(z);
	int i = (int)fx, j = (int)fy, k = (int)fz; x -= fx; y -= fy; z -= fz;
	F u = x * x * x * (x * (x * 6 - 15) + 10), v = y * y * y * (y * (y * 6 - 15) + 10), w = z * z * z * (z * (z * 6 - 15) + 10);
	F r[2][2][2];
	for (int c = 0; c < 2; c++) for (int b = 0; b < 2; b++) for (int a = 0; a < 2; a++) {
		int I = i + a, J = j + b, K = k + c;
		if (periodo > 0) { I = ((I % periodo) + periodo) % periodo; J = ((J % periodo) + periodo) % periodo; K = ((K % periodo) + periodo) % periodo; }
		r[c][b][a] = grad(trita(I, J, K, s), x - a, y - b, z - c);
	}
	auto L = [](F a, F b, F t) { return a + (b - a) * t; };
	return L(L(L(r[0][0][0], r[0][0][1], u), L(r[0][1][0], r[0][1][1], u), v), L(L(r[1][0][0], r[1][0][1], u), L(r[1][1][0], r[1][1][1], u), v), w);
}
static F strati(V3 p, uint32_t s, int n) { F a = 0, f = 1, g = 1, t = 0; for (int i = 0; i < n; i++) { a += g * rumore(p.x * f, p.y * f, p.z * f, s + i * 17); t += g; f *= 2.03f; g *= 0.55f; } return a / t; }
// a bolle: creste strette e pance tonde, come un cavolfiore
static F bolle(V3 p, uint32_t s, int n) { F a = 0, f = 1, g = 1, t = 0; for (int i = 0; i < n; i++) { a += g * (1 - 2.2f * std::fabs(rumore(p.x * f, p.y * f, p.z * f, s + i * 17))); t += g; f *= 2.07f; g *= 0.5f; } return a / t; }

// ---------------------------------------------------------------- parametri (tutti si cambiano da riga di comando)
static std::map<string, double> P;
static F par(const char *k) { auto i = P.find(k); if (i == P.end()) { fprintf(stderr, "parametro ignoto: %s\n", k); exit(2); } return (F)i->second; }

// ---------------------------------------------------------------- griglie
static int NX, NY, NZ, SX, SXY;           // celle grosse; le facce hanno una riga in più per lato
static int FX, FY, FZ; static size_t FXY;  // celle fini
static F H;                                // lato di una cella grossa
typedef vector<F> Campo;
static Campo U[3], U2[3], Ut[3];           // velocità
static Campo Dv, Tc, Sc, Bc, Esp;          // grosse: divergenza voluta, temperatura, fuliggine, spinta, esposizione all'aria
static Campo Wx, Wy, Wz, Wm;               // rotazione
static Campo Sp[2][4];                     // spostamento indietro/avanti per la griglia fine + forza dei riccioli
static Campo Acc[2];                       // spostamento sommato tra due fotogrammi (per i vettori di moto)
static Campo S, T, C, S1, T1, C1, S2, T2, C2;   // fini: fuliggine, temperatura, combustibile
static int bx0, bx1, by0, by1, bz0, bz1;   // zona attiva della griglia fine
static inline size_t iv(int i, int j, int k) { return (size_t)k * SXY + (size_t)j * SX + i; }
static inline size_t ic(int i, int j, int k) { return ((size_t)k * NY + j) * NX + i; }
static inline size_t ifi(int i, int j, int k) { return (size_t)k * FXY + (size_t)j * FX + i; }

static inline F tri(const F *__restrict a, int sx, int sxy, F x, F y, F z) {
	int i = (int)x, j = (int)y, k = (int)z; F u = x - i, v = y - j, w = z - k;
	int o = k * sxy + j * sx + i;
	F a0 = a[o] + (a[o + 1] - a[o]) * u, a1 = a[o + sx] + (a[o + sx + 1] - a[o + sx]) * u;
	F b0 = a[o + sxy] + (a[o + sxy + 1] - a[o + sxy]) * u, b1 = a[o + sxy + sx] + (a[o + sxy + sx + 1] - a[o + sxy + sx]) * u;
	F c0 = a0 + (a1 - a0) * v, c1 = b0 + (b1 - b0) * v;
	return c0 + (c1 - c0) * w;
}
static inline F cl(F x, F m) { x = x < 0.f ? 0.f : x; return x > m ? m : x; }
// componente della velocità in un punto (coordinate in celle)
static inline F velx(const F *a, F x, F y, F z) { return tri(a, SX, SXY, cl(x, NX - .001f), cl(y - .5f, NY - 1.001f), cl(z - .5f, NZ - 1.001f)); }
static inline F vely(const F *a, F x, F y, F z) { return tri(a, SX, SXY, cl(x - .5f, NX - 1.001f), cl(y, NY - .001f), cl(z - .5f, NZ - 1.001f)); }
static inline F velz(const F *a, F x, F y, F z) { return tri(a, SX, SXY, cl(x - .5f, NX - 1.001f), cl(y - .5f, NY - 1.001f), cl(z, NZ - .001f)); }

// ---------------------------------------------------------------- riccioli: rumore senza divergenza, a piastrella
static const int PT = 128;
static vector<F> Ric[2];  // [0] per la griglia grossa (spinte), [1] per la griglia fine (dettaglio): 3 componenti di fila
static void faiRiccioli(vector<F> &R, const vector<F> &lunghezze, F pendenza, uint32_t seme) {
	// somma di onde piane in direzioni a caso (nessun asse preferito: niente forme squadrate), ognuna di traverso alla
	// sua direzione, quindi senza divergenza; numeri d'onda interi, quindi la piastrella si ripete senza giunte
	size_t n = (size_t)PT * PT * PT; R.assign(n * 3, 0); const int ONDE = 72;
	struct Onda { int k[3]; F a[3], f; }; vector<Onda> W; Caso c(seme);
	for (F l : lunghezze) for (int o = 0; o < ONDE; o++) {
		Onda w; V3 d = c.verso(); F m = PT / l * c.tra(.75f, 1.3f); w.k[0] = (int)std::lround(d.x * m); w.k[1] = (int)std::lround(d.y * m); w.k[2] = (int)std::lround(d.z * m);
		V3 k = {(F)w.k[0], (F)w.k[1], (F)w.k[2]}; if (lung(k) < 1) { o--; continue; } k = vers(k); V3 q = c.verso(); F s = q.x * k.x + q.y * k.y + q.z * k.z; q = vers(q - k * s) * std::pow(l / lunghezze[0], pendenza);
		w.a[0] = q.x; w.a[1] = q.y; w.a[2] = q.z; w.f = c.tra(0, 6.2831853f); W.push_back(w);
	}
	const F g = 6.2831853f / PT;
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < PT; k++) {
		vector<F> co(PT), si(PT);
		for (const Onda &w : W) {
			for (int i = 0; i < PT; i++) { co[i] = std::cos(g * ((w.k[0] * i) & (PT - 1))); si[i] = std::sin(g * ((w.k[0] * i) & (PT - 1))); }
			for (int j = 0; j < PT; j++) {
				F b = g * ((w.k[1] * j + w.k[2] * k) & (PT - 1)) + w.f, cb = std::cos(b), sb = std::sin(b); size_t o = ((size_t)k * PT + j) * PT;
				for (int q = 0; q < 3; q++) { F *r = &R[o + n * q]; F x = w.a[q] * cb, y = w.a[q] * sb; for (int i = 0; i < PT; i++) r[i] += x * co[i] - y * si[i]; }
			}
		}
	}
	double q = 0; for (F x : R) q += x * x;
	F s = (F)(1.0 / std::sqrt(q / (3.0 * n))); for (F &x : R) x *= s;
}
static inline const F *rigaRic(const vector<F> &R, int c, int j, int k) { return &R[(size_t)PT * PT * PT * c + ((size_t)(k & (PT - 1)) * PT + (j & (PT - 1))) * PT]; }

// ---------------------------------------------------------------- pressione: metodo a più griglie
struct Livello { int nx, ny, nz; Campo q, b, r; };
static vector<Livello> Lv;
// fuori dalla griglia la pressione è zero sulla faccia del bordo: la cella finta vale l'opposto di quella vicina
static void bordi(Livello &L) {
	int nx = L.nx, ny = L.ny, nz = L.nz; ptrdiff_t sx = nx + 2, sxy = sx * (ny + 2); F *q = L.q.data();
	#pragma omp parallel for schedule(static) if (nx > 48)
	for (int k = 1; k <= nz; k++) {
		F *r = q + k * sxy;
		for (int j = 1; j <= ny; j++) { r[j * sx] = -r[j * sx + 1]; r[j * sx + nx + 1] = -r[j * sx + nx]; }
		for (int i = 0; i < nx + 2; i++) { r[i] = -r[sx + i]; r[(ny + 1) * sx + i] = -r[ny * sx + i]; }
	}
	for (ptrdiff_t i = 0; i < sxy; i++) { q[i] = -q[sxy + i]; q[(nz + 1) * sxy + i] = -q[nz * sxy + i]; }
}
static void liscia(Livello &L, int volte) {
	int nx = L.nx, ny = L.ny, nz = L.nz, sx = nx + 2, sxy = sx * (ny + 2); F *q = L.q.data(); const F *b = L.b.data();
	for (int v = 0; v < volte * 2; v++) {
		bordi(L);
		#pragma omp parallel for schedule(static) if (nx > 48)
		for (int k = 1; k <= nz; k++) for (int j = 1; j <= ny; j++) {
			F *r = q + (size_t)k * sxy + j * sx; const F *d = b + (size_t)k * sxy + j * sx; int par0 = (j + k + v) & 1;
			#pragma omp simd
			for (int i = 1; i <= nx; i++) {
				F n = (r[i - 1] + r[i + 1] + r[i - sx] + r[i + sx] + r[i - sxy] + r[i + sxy] - d[i]) * (1.f / 6.f);
				r[i] = ((i + par0) & 1) ? n : r[i];
			}
		}
	}
}
static void ciclo(size_t l) {
	Livello &L = Lv[l]; if (l + 1 == Lv.size()) { liscia(L, 24); return; }
	liscia(L, 2); bordi(L);
	Livello &G = Lv[l + 1]; int sx = L.nx + 2, sxy = sx * (L.ny + 2), gx = G.nx + 2, gxy = gx * (G.ny + 2);
	F *q = L.q.data(), *r = L.r.data(); const F *b = L.b.data();
	#pragma omp parallel for schedule(static) if (L.nx > 48)
	for (int k = 1; k <= L.nz; k++) for (int j = 1; j <= L.ny; j++) {
		size_t o = (size_t)k * sxy + j * sx;
		#pragma omp simd
		for (int i = 1; i <= L.nx; i++) { size_t p = o + i; r[p] = b[p] - (q[p - 1] + q[p + 1] + q[p - sx] + q[p + sx] + q[p - sxy] + q[p + sxy] - 6 * q[p]); }
	}
	std::fill(G.q.begin(), G.q.end(), 0.f);
	#pragma omp parallel for schedule(static) if (L.nx > 48)
	for (int k = 1; k <= G.nz; k++) for (int j = 1; j <= G.ny; j++) for (int i = 1; i <= G.nx; i++) {
		size_t p = (size_t)(2 * k - 1) * sxy + (2 * j - 1) * sx + (2 * i - 1);
		G.b[(size_t)k * gxy + j * gx + i] = 0.5f * (r[p] + r[p + 1] + r[p + sx] + r[p + sx + 1] + r[p + sxy] + r[p + sxy + 1] + r[p + sxy + sx] + r[p + sxy + sx + 1]);
	}
	ciclo(l + 1); bordi(G);
	const F *g = G.q.data();
	#pragma omp parallel for schedule(static) if (L.nx > 48)
	for (int k = 1; k <= L.nz; k++) for (int j = 1; j <= L.ny; j++) {
		int K = (k + 1) / 2, J = (j + 1) / 2, dk = (k & 1) ? -gxy : gxy, dj = (j & 1) ? -gx : gx; size_t o = (size_t)k * sxy + j * sx, O = (size_t)K * gxy + J * gx;
		for (int i = 1; i <= L.nx; i++) {
			size_t p = O + (i + 1) / 2; int di = (i & 1) ? -1 : 1;
			q[o + i] += (27 * g[p] + 9 * (g[p + di] + g[p + dj] + g[p + dk]) + 3 * (g[p + di + dj] + g[p + di + dk] + g[p + dj + dk]) + g[p + di + dj + dk]) * (1.f / 64.f);
		}
	}
	liscia(L, 2);
}
static void proietta(int cicli) {
	Livello &L = Lv[0]; int sx = NX + 2, sxy = sx * (NY + 2); F *q = L.q.data(), *b = L.b.data();
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) {
		size_t o = iv(0, j, k), g = ic(0, j, k), p = (size_t)(k + 1) * sxy + (j + 1) * sx + 1;
		#pragma omp simd
		for (int i = 0; i < NX; i++) b[p + i] = U[0][o + i + 1] - U[0][o + i] + U[1][o + i + SX] - U[1][o + i] + U[2][o + i + SXY] - U[2][o + i] - Dv[g + i] * H;
	}
	for (int c = 0; c < cicli; c++) ciclo(0);
	bordi(L);
	#pragma omp parallel for schedule(static)
	for (int k = 0; k <= NZ; k++) for (int j = 0; j <= NY; j++) {
		size_t o = iv(0, j, k), p = (size_t)(k + 1) * sxy + (j + 1) * sx + 1;
		if (k < NZ && j < NY) for (int i = 0; i <= NX; i++) U[0][o + i] -= q[p + i] - q[p + i - 1];
		if (k < NZ) for (int i = 0; i < NX; i++) U[1][o + i] -= q[p + i] - q[p + i - sx];
		if (j < NY) for (int i = 0; i < NX; i++) U[2][o + i] -= q[p + i] - q[p + i - sxy];
	}
}

// ---------------------------------------------------------------- spostamento della velocità (MacCormack)
static void spostaVelocita(F dt) {
	F d = dt / H; const F *u = U[0].data(), *v = U[1].data(), *w = U[2].data();
	auto campione = [](int c, const F *a, F x, F y, F z) { return c == 0 ? velx(a, x, y, z) : c == 1 ? vely(a, x, y, z) : velz(a, x, y, z); };
	auto giro = [&](auto cc) {
		constexpr int c = decltype(cc)::value;
		const F ox = c == 0 ? 0.f : .5f, oy = c == 1 ? 0.f : .5f, oz = c == 2 ? 0.f : .5f;
		const F *a = U[c].data(); F *t = Ut[c].data(), *n = U2[c].data();
		#pragma omp parallel for schedule(static)
		for (int k = 0; k <= NZ; k++) for (int j = 0; j <= NY; j++) {
			F *r = t + iv(0, j, k); F y = j + oy, z = k + oz;
			#pragma omp simd
			for (int i = 0; i <= NX; i++) {
				F x = i + ox, a1 = velx(u, x, y, z), b1 = vely(v, x, y, z), c1 = velz(w, x, y, z);
				F xm = x - .5f * d * a1, ym = y - .5f * d * b1, zm = z - .5f * d * c1;
				r[i] = c == 0 ? velx(a, x - d * velx(u, xm, ym, zm), y - d * vely(v, xm, ym, zm), z - d * velz(w, xm, ym, zm))
				     : c == 1 ? vely(a, x - d * velx(u, xm, ym, zm), y - d * vely(v, xm, ym, zm), z - d * velz(w, xm, ym, zm))
				              : velz(a, x - d * velx(u, xm, ym, zm), y - d * vely(v, xm, ym, zm), z - d * velz(w, xm, ym, zm));
			}
		}
		#pragma omp parallel for schedule(static)
		for (int k = 0; k <= NZ; k++) for (int j = 0; j <= NY; j++) {
			size_t o = iv(0, j, k); F y = j + oy, z = k + oz;
			#pragma omp simd
			for (int i = 0; i <= NX; i++) {
				F x = i + ox, a1 = velx(u, x, y, z), b1 = vely(v, x, y, z), c1 = velz(w, x, y, z);
				F xf = x + d * a1, yf = y + d * b1, zf = z + d * c1;
				F rit = c == 0 ? velx(t, xf, yf, zf) : c == 1 ? vely(t, xf, yf, zf) : velz(t, xf, yf, zf);
				// limite: il valore resta tra gli otto vicini del punto di partenza
				F xb = cl(x - d * a1 - ox, NX - 1.001f), yb = cl(y - d * b1 - oy, NY - 1.001f), zb = cl(z - d * c1 - oz, NZ - 1.001f);
				int q = (int)zb * SXY + (int)yb * SX + (int)xb;
				F e0 = a[q], e1 = a[q + 1], e2 = a[q + SX], e3 = a[q + SX + 1], e4 = a[q + SXY], e5 = a[q + SXY + 1], e6 = a[q + SXY + SX], e7 = a[q + SXY + SX + 1];
				F lo = min(min(min(e0, e1), min(e2, e3)), min(min(e4, e5), min(e6, e7))), hi = max(max(max(e0, e1), max(e2, e3)), max(max(e4, e5), max(e6, e7)));
				F val = t[o + i] + .5f * (a[o + i] - rit);
				n[o + i] = min(max(val, min(lo, t[o + i])), max(hi, t[o + i]));
			}
		}
	};
	(void)campione;
	giro(std::integral_constant<int, 0>()); giro(std::integral_constant<int, 1>()); giro(std::integral_constant<int, 2>());
	for (int c = 0; c < 3; c++) U[c].swap(U2[c]);
}

// ---------------------------------------------------------------- spostamento di fuliggine, calore e combustibile sulla griglia fine
static void preparaSpostamento(F dt, F kr) {
	F d = dt / H; const F *u = U[0].data(), *v = U[1].data(), *w = U[2].data();
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) {
		size_t o = ic(0, j, k); F y = j + .5f, z = k + .5f;
		#pragma omp simd
		for (int i = 0; i < NX; i++) {
			F x = i + .5f, a = velx(u, x, y, z), b = vely(v, x, y, z), c = velz(w, x, y, z);
			F xm = x - .5f * d * a, ym = y - .5f * d * b, zm = z - .5f * d * c;
			Sp[0][0][o + i] = -d * velx(u, xm, ym, zm); Sp[0][1][o + i] = -d * vely(v, xm, ym, zm); Sp[0][2][o + i] = -d * velz(w, xm, ym, zm);
			xm = x + .5f * d * a; ym = y + .5f * d * b; zm = z + .5f * d * c;
			Sp[1][0][o + i] = d * velx(u, xm, ym, zm); Sp[1][1][o + i] = d * vely(v, xm, ym, zm); Sp[1][2][o + i] = d * velz(w, xm, ym, zm);
			F am = min(kr * Wm[o + i] * dt, 1.2f);   // riccioli: in celle grosse, proporzionali a quanto gira il fluido
			Sp[0][3][o + i] = -am; Sp[1][3][o + i] = am;
			Acc[0][o + i] += d * a / NX; Acc[1][o + i] += d * b / NX;
		}
	}
}
// porta una riga della griglia grossa (valori ai centri) sulla griglia fine
static inline void rigaFine(const F *a, int jf, int kf, F *tmp, F *out) {
	F y = cl((jf + .5f) * .5f - .5f, NY - 1.001f), z = cl((kf + .5f) * .5f - .5f, NZ - 1.001f); int j = (int)y, k = (int)z; F v = y - j, w = z - k;
	const F *p0 = a + ic(0, j, k), *p1 = a + ic(0, j + 1, k), *p2 = a + ic(0, j, k + 1), *p3 = a + ic(0, j + 1, k + 1);
	F c0 = (1 - v) * (1 - w), c1 = v * (1 - w), c2 = (1 - v) * w, c3 = v * w;
	#pragma omp simd
	for (int i = 0; i < NX; i++) tmp[i + 1] = p0[i] * c0 + p1[i] * c1 + p2[i] * c2 + p3[i] * c3;
	tmp[0] = tmp[1]; tmp[NX + 1] = tmp[NX];
	#pragma omp simd
	for (int i = 0; i < NX; i++) { out[2 * i] = .75f * tmp[i + 1] + .25f * tmp[i]; out[2 * i + 1] = .75f * tmp[i + 1] + .25f * tmp[i + 2]; }
}
static double fase = 0;  // i riccioli piccoli cambiano col tempo
static void spostaFini() {
	const F ca = (F)std::cos(fase), sa = (F)std::sin(fase), lim = par("limite");
	auto giro = [&](int verso) {
		#pragma omp parallel
		{
			vector<F> tmp(NX + 2), r[4]; for (auto &x : r) x.resize(FX + 16);
			#pragma omp for schedule(dynamic, 2)
			for (int k = bz0; k < bz1; k++) for (int j = by0; j < by1; j++) {
				for (int c = 0; c < 4; c++) rigaFine(Sp[verso][c].data(), j, k, tmp.data(), r[c].data());
				const F *n0 = rigaRic(Ric[1], 0, j, k), *n1 = rigaRic(Ric[1], 1, j, k), *n2 = rigaRic(Ric[1], 2, j, k);
				const F *m0 = rigaRic(Ric[1], 0, j + 37, k + 71), *m1 = rigaRic(Ric[1], 1, j + 37, k + 71), *m2 = rigaRic(Ric[1], 2, j + 37, k + 71);
				const F *rx = r[0].data(), *ry = r[1].data(), *rz = r[2].data(), *ra = r[3].data();
				size_t o = ifi(0, j, k); const int sx = FX, sxy = (int)FXY;
				const F *s = S.data(), *t = T.data(), *f = C.data(); F *s1 = S1.data(), *t1 = T1.data(), *f1 = C1.data(), *s2 = S2.data(), *t2 = T2.data(), *f2 = C2.data();
				if (verso == 0) {
					#pragma omp simd
					for (int i = bx0; i < bx1; i++) {
						int g = i & (PT - 1), h = (i + 53) & (PT - 1);
						F x = cl(i + 2 * (rx[i] + ra[i] * (ca * n0[g] + sa * m0[h])), FX - 1.001f), y = cl(j + 2 * (ry[i] + ra[i] * (ca * n1[g] + sa * m1[h])), FY - 1.001f), z = cl(k + 2 * (rz[i] + ra[i] * (ca * n2[g] + sa * m2[h])), FZ - 1.001f);
						s1[o + i] = tri(s, sx, sxy, x, y, z); t1[o + i] = tri(t, sx, sxy, x, y, z); f1[o + i] = tri(f, sx, sxy, x, y, z);
					}
				} else {
					#pragma omp simd
					for (int i = bx0; i < bx1; i++) {
						int g = i & (PT - 1), h = (i + 53) & (PT - 1);
						F dx = 2 * (rx[i] + ra[i] * (ca * n0[g] + sa * m0[h])), dy = 2 * (ry[i] + ra[i] * (ca * n1[g] + sa * m1[h])), dz = 2 * (rz[i] + ra[i] * (ca * n2[g] + sa * m2[h]));
						F x = cl(i + dx, FX - 1.001f), y = cl(j + dy, FY - 1.001f), z = cl(k + dz, FZ - 1.001f);
						int q = (int)cl(k - dz, FZ - 1.001f) * sxy + (int)cl(j - dy, FY - 1.001f) * sx + (int)cl(i - dx, FX - 1.001f);
						auto corr = [&](const F *a, const F *a1) {
							F e0 = a[q], e1 = a[q + 1], e2 = a[q + sx], e3 = a[q + sx + 1], e4 = a[q + sxy], e5 = a[q + sxy + 1], e6 = a[q + sxy + sx], e7 = a[q + sxy + sx + 1];
							F lo = min(min(min(e0, e1), min(e2, e3)), min(min(e4, e5), min(e6, e7))), hi = max(max(max(e0, e1), max(e2, e3)), max(max(e4, e5), max(e6, e7)));
							F c = a1[o + i], val = c + .5f * (a[o + i] - tri(a1, sx, sxy, x, y, z));
							// dove la correzione esce dai limiti si torna al valore semplice: tagliarla lascerebbe righe lungo la griglia
							F tag = min(max(val, lo), hi); return tag == val ? val : c + lim * (tag - c);
						};
						s2[o + i] = corr(s, s1); t2[o + i] = corr(t, t1); f2[o + i] = corr(f, f1);
					}
				}
			}
		}
	};
	giro(0); giro(1);
	S.swap(S2); T.swap(T2); C.swap(C2);
}

// ---------------------------------------------------------------- zona attiva
static void aggiornaZona(F margine) {
	int x0 = FX, x1 = 0, y0 = FY, y1 = 0, z0 = FZ, z1 = 0;
	#pragma omp parallel for schedule(static) reduction(min:x0,y0,z0) reduction(max:x1,y1,z1)
	for (int k = 0; k < FZ; k++) for (int j = 0; j < FY; j++) {
		size_t o = ifi(0, j, k); int a = FX, b = -1;
		for (int i = 0; i < FX; i++) if (S[o + i] + T[o + i] + C[o + i] > 1e-3f) { a = min(a, i); b = i; }
		if (b >= 0) { x0 = min(x0, a); x1 = max(x1, b + 1); y0 = min(y0, j); y1 = max(y1, j + 1); z0 = min(z0, k); z1 = max(z1, k + 1); }
	}
	if (x1 <= x0) return;
	int m = (int)std::ceil(margine) + 3;
	bx0 = min(bx0, max(0, x0 - m)); bx1 = max(bx1, min(FX, x1 + m)); by0 = min(by0, max(0, y0 - m)); by1 = max(by1, min(FY, y1 + m)); bz0 = min(bz0, max(0, z0 - m)); bz1 = max(bz1, min(FZ, z1 + m));
}

// ---------------------------------------------------------------- sorgenti
struct Bolla { V3 p; F r; F fuel, sool, temp; V3 vel; F frastaglio, scala; uint32_t seme; bool aBolle; };
static F forma(const Bolla &b, V3 x) {
	V3 d = x - b.p; F l = lung(d) / b.r; if (l > 1.9f) return 0;
	V3 q = x * (b.scala / b.r); F n = b.aBolle ? bolle(q, b.seme, 4) - .35f : strati(q, b.seme, 4) * 1.4f;
	return 1 - rampa(.86f, 1.02f, l - b.frastaglio * n);
}
static void metti(const Bolla &b, F mescola = 1) {
	const F mac = par("macchie");
	F R = b.r * 1.95f; auto lim = [&](F c, F n) { return std::pair<int, int>(max(1, (int)((c - R) * n)), min((int)n - 1, (int)((c + R) * n) + 1)); };
	auto lx = lim(b.p.x, FX), ly = lim(b.p.y * FX / FY, FY), lz = lim(b.p.z * FX / FZ, FZ);
	ly = {max(1, (int)((b.p.y - R) * FX)), min(FY - 1, (int)((b.p.y + R) * FX) + 1)}; lz = {max(1, (int)((b.p.z - R) * FX)), min(FZ - 1, (int)((b.p.z + R) * FX) + 1)};
	#pragma omp parallel for schedule(dynamic, 2)
	for (int k = lz.first; k < lz.second; k++) for (int j = ly.first; j < ly.second; j++) for (int i = lx.first; i < lx.second; i++) {
		F m = forma(b, {(i + .5f) / FX, (j + .5f) / FX, (k + .5f) / FX}) * mescola; if (m <= 0) continue;
		F q = strati({(i + .5f) / FX * 22, (j + .5f) / FX * 22, (k + .5f) / FX * 22}, b.seme + 900, 3) * mac * 2; F v = max(.15f, 1 + q), w = max(.15f, 1 - q);
		size_t o = ifi(i, j, k); S[o] = max(S[o], b.sool * m); T[o] = max(T[o], b.temp * m * v); C[o] = max(C[o], b.fuel * m * w);
	}
	if (lung(b.vel) > 0) {
		F v[3] = {b.vel.x, b.vel.y, b.vel.z}; F r = b.r * 1.15f;
		for (int c = 0; c < 3; c++) {
			#pragma omp parallel for schedule(static)
			for (int k = max(0, (int)((b.p.z - r) * NX) - 1); k < min(NZ, (int)((b.p.z + r) * NX) + 2); k++)
			for (int j = max(0, (int)((b.p.y - r) * NX) - 1); j < min(NY, (int)((b.p.y + r) * NX) + 2); j++)
			for (int i = max(0, (int)((b.p.x - r) * NX) - 1); i < min(NX, (int)((b.p.x + r) * NX) + 2); i++) {
				V3 x = {(i + (c == 0 ? 0 : .5f)) * H, (j + (c == 1 ? 0 : .5f)) * H, (k + (c == 2 ? 0 : .5f)) * H};
				F m = (1 - rampa(.6f, 1.15f, lung(x - b.p) / b.r)) * mescola; size_t o = iv(i, j, k); U[c][o] += (v[c] - U[c][o]) * m;
			}
		}
	}
}
// un getto: una palla di roba lanciata che frena e lascia la sua scia (lingue e dita)
struct Getto { F t0, vita; V3 p, v; F r0, r1, freno; F fuel, sool, temp, forza; uint32_t seme; };
static vector<Getto> Getti;
struct Ritardo { F t0; Bolla b; F durata; };
static vector<Ritardo> Bolle;

static void sorgenti(F t, F dt) {
	for (auto &r : Bolle) if (t >= r.t0 - 1e-6f && t < r.t0 + max(r.durata, 1e-6f)) metti(r.b); else if (r.durata <= 0 && r.t0 >= t && r.t0 < t + dt) metti(r.b);
	for (auto &g : Getti) {
		if (t + dt < g.t0 || t > g.t0 + g.vita) continue;
		F e = (t - g.t0) / g.vita; e = taglia(e, 0, 1); F r = g.r0 + (g.r1 - g.r0) * e; V3 q = g.p + g.v * dt; F l = lung(g.v) * dt; int n = max(1, (int)std::ceil(l / (r * .5f)));
		F m = 1 - rampa(.6f, 1.f, e);
		for (int i = 1; i <= n; i++) { Bolla b = {g.p + (q - g.p) * ((F)i / n), r, g.fuel * m, g.sool * m, g.temp * m, g.v * g.forza, .55f, 1.6f, g.seme, false}; metti(b); }
		g.p = q; F f = std::exp(-g.freno * dt); g.v = g.v * f;
	}
}

// ---------------------------------------------------------------- combustione, raffreddamento, medie sulla griglia grossa
static void brucia(F t_, F dt) {
	F kb = par("brucia"), b0 = par("brucia_dentro"), cal = par("calore"), ful = par("fuliggine"), esp = par("espansione"), cr = par("raffredda"), cl_ = par("raffredda_lin"), cb = par("raffredda_dentro"), dil = par("diluisce");
	F net = par("nitidezza") * (1 + (par("nitidezza_fine") - 1) * rampa(.25f, .8f, t_ / par("durata"))) * 6 * dt, net0 = par("nitidezza_soglia"), dis = par("dissolve") * dt, sot = (par("erode") + par("sfilaccia") * rampa(.45f, 1.f, t_ / par("durata"))) * dt, acc0 = par("accende"), sp0 = par("spegni"), spf = par("spegni_forza");
	// vicino alle pareti della griglia fumo e calore si diradano in fretta, lungo un cubo dagli angoli tondi: un ciuffo che ci
	// arriva sfuma, non resta tagliato dritto
	F mar = par("margine"), km = mar > 0 ? 26 * dt : 0, im = mar > 0 ? 1 / mar : 0; vector<F> q4(FX); for (int i = 0; i < FX; i++) { F d = std::fabs((i + .5f) / FX - .5f) * 2; q4[i] = d * d * d * d; }
	#pragma omp parallel
	{
		vector<F> tmp(NX + 2), e(FX + 16), q(FX + 16), ts(FX + 16), ss(FX + 16), dd(FX + 16);
		#pragma omp for schedule(dynamic, 1)
		for (int K = 0; K < NZ; K++) for (int J = 0; J < NY; J++) {
			size_t g = ic(0, J, K);
			std::fill(q.begin(), q.end(), 0.f); std::fill(ts.begin(), ts.end(), 0.f); std::fill(ss.begin(), ss.end(), 0.f);
			for (int k = 2 * K; k < 2 * K + 2; k++) for (int j = 2 * J; j < 2 * J + 2; j++) {
				if (k < bz0 || k >= bz1 || j < by0 || j >= by1) continue;
				rigaFine(Esp.data(), j, k, tmp.data(), e.data()); rigaFine(Dv.data(), j, k, tmp.data(), dd.data());
				size_t o = ifi(0, j, k); F *s = &S[o], *t = &T[o], *f = &C[o];
				// solo per la lingua di fiamma: salendo si raffredda e si dirada sempre più in fretta, così finisce a punta e non al soffitto
				F su = spf > 0 ? spf * rampa(sp0, 1.f, (j + .5f) / FX) : 0.f, clq = min((cl_ + su) * dt, .9f), disq = min(dis + su * dt, .9f), r4 = q4[j] + q4[k * FX / FZ]; const F *qx = q4.data();
				#pragma omp simd
				for (int i = bx0; i < bx1; i++) {
					F a = (t[i] - acc0) * 8.f; a = a < 0 ? 0 : a > 1 ? 1 : a;
					F v = kb * (b0 + (1 - b0) * e[i]) * a * dt; v = v > .9f ? .9f : v; F df = f[i] * v;
					F D = std::exp(-dil * dd[i] * dt);
					f[i] = (f[i] - df) * D; F tt = t[i] + cal * df; tt = tt > 1.6f ? 1.6f : tt;
					F c = cr * (cb + (1 - cb) * e[i]) * dt; tt = tt * (1 - clq); tt = tt < 0 ? 0 : tt; tt = tt / std::cbrt(1 + 3 * c * tt * tt * tt);
					F mg = (std::sqrt(std::sqrt(r4 + qx[i])) * .5f - .488f) * im + 1; mg = mg < 0 ? 1 : 1 - km * mg * mg; mg = mg < .1f ? .1f : mg;
					t[i] = tt * mg * mg; F n = (s[i] + ful * df) * D * (1 - disq) * mg - sot; n = n < 0 ? 0 : n;
					// bordi netti: il fumo denso resta denso, il velo sottile sparisce (come fa l'aria vera, che mescola solo sul bordo)
					F u = n < 1 ? n : 1; n += net * u * (1 - u) * (u - net0); s[i] = n < 0 ? 0 : n;
					q[i] += df; ts[i] += tt; ss[i] += s[i];
				}
			}
			for (int i = 0; i < NX; i++) {
				F b = (q[2 * i] + q[2 * i + 1]) * .125f; Bc[g + i] = b; Tc[g + i] = (ts[2 * i] + ts[2 * i + 1]) * .125f; Sc[g + i] = (ss[2 * i] + ss[2 * i + 1]) * .125f;
			}
		}
		#pragma omp for schedule(static)
		for (int K = 0; K < NZ; K++) for (int J = 0; J < NY; J++) { size_t g = ic(0, J, K); for (int i = 0; i < NX; i++) Dv[g + i] = min(esp * Bc[g + i] / dt, 40.f); }
	}
}
// quanto ogni cella vede l'aria: media della trasmittanza nelle sei direzioni
static void esposizione() {
	F k = par("esposizione") * H; const F *s = Sc.data();
	#pragma omp parallel for schedule(static)
	for (int K = 0; K < NZ; K++) {
		vector<F> a(NX);
		for (int J = 0; J < NY; J++) {
			size_t g = ic(0, J, K); F c = 0; for (int i = 0; i < NX; i++) { c += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] = std::exp(-k * c); }
			c = 0; for (int i = NX - 1; i >= 0; i--) { c += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] += std::exp(-k * c); }
		}
		std::fill(a.begin(), a.end(), 0.f);
		for (int J = 0; J < NY; J++) { size_t g = ic(0, J, K); for (int i = 0; i < NX; i++) { a[i] += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] += std::exp(-k * a[i]); } }
		std::fill(a.begin(), a.end(), 0.f);
		for (int J = NY - 1; J >= 0; J--) { size_t g = ic(0, J, K); for (int i = 0; i < NX; i++) { a[i] += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] += std::exp(-k * a[i]); } }
	}
	#pragma omp parallel for schedule(static)
	for (int J = 0; J < NY; J++) {
		vector<F> a(NX, 0.f);
		for (int K = 0; K < NZ; K++) { size_t g = ic(0, J, K); for (int i = 0; i < NX; i++) { a[i] += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] += std::exp(-k * a[i]); } }
		std::fill(a.begin(), a.end(), 0.f);
		for (int K = NZ - 1; K >= 0; K--) { size_t g = ic(0, J, K); for (int i = 0; i < NX; i++) { a[i] += s[g + i] + C[ifi(2 * i, 2 * J, 2 * K)]; Esp[g + i] = (Esp[g + i] + std::exp(-k * a[i])) * (1.f / 6.f); } }
	}
}

// ---------------------------------------------------------------- forze: spinta, confinamento dei vortici, turbolenza, freno
static void rotazione() {
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) for (int i = 0; i < NX; i++) {
		size_t g = ic(i, j, k);
		if (i < 1 || j < 1 || k < 1 || i > NX - 2 || j > NY - 2 || k > NZ - 2) { Wx[g] = Wy[g] = Wz[g] = Wm[g] = 0; continue; }
		size_t o = iv(i, j, k); const F *u = U[0].data(), *v = U[1].data(), *w = U[2].data(); F q = .25f / H;
		Wx[g] = q * ((w[o + SX] + w[o + SX + SXY] - w[o - SX] - w[o - SX + SXY]) - (v[o + SXY] + v[o + SXY + SX] - v[o - SXY] - v[o - SXY + SX]));
		Wy[g] = q * ((u[o + SXY] + u[o + SXY + 1] - u[o - SXY] - u[o - SXY + 1]) - (w[o + 1] + w[o + 1 + SXY] - w[o - 1] - w[o - 1 + SXY]));
		Wz[g] = q * ((v[o + 1] + v[o + 1 + SX] - v[o - 1] - v[o - 1 + SX]) - (u[o + SX] + u[o + SX + 1] - u[o - SX] - u[o - SX + 1]));
		Wm[g] = std::sqrt(Wx[g] * Wx[g] + Wy[g] * Wy[g] + Wz[g] * Wz[g]);
	}
}
static void forze(F t, F dt) {
	F eps = par("vortici") * dt, su = par("spinta") * dt, peso = par("peso") * dt, tur = par("turbolenza") * (1 + (par("turb_inizio") - 1) * std::exp(-t * 4 / par("durata"))) * dt, fr = std::exp(-par("freno") * dt), fr2 = par("freno2");
	rotazione(); F a0 = std::cos(t * par("cambio")), a1 = std::sin(t * par("cambio"));
	static Campo Fz[3]; for (auto &f : Fz) f.resize(Wm.size());
	const F spx = PT * (1 - par("cx")), spy = PT * (1 - par("cy")), spz = PT * (1 - par("cz"));  // se si sposta il centro, il vortice lo segue
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) {
		size_t g = ic(0, j, k);
		if (k < 2 || j < 2 || k > NZ - 3 || j > NY - 3) { for (auto &f : Fz) std::fill(&f[g], &f[g] + NX, 0.f); continue; }
		// la turbolenza grande copre la griglia una volta sola: la forma generale è la stessa a ogni risoluzione
		const F pas = (F)PT / NX; const size_t PC = (size_t)PT * PT * PT;
		auto ric = [&](int c, F x, F y, F z) {
			int i0 = (int)x, j0 = (int)y, k0 = (int)z; F u = x - i0, v = y - j0, w = z - k0; const F *R = Ric[0].data() + PC * c; F a = 0;
			for (int q = 0; q < 8; q++) a += R[(((size_t)((k0 + (q >> 2)) & (PT - 1))) * PT + ((j0 + ((q >> 1) & 1)) & (PT - 1))) * PT + ((i0 + (q & 1)) & (PT - 1))] * ((q & 1) ? u : 1 - u) * ((q & 2) ? v : 1 - v) * ((q & 4) ? w : 1 - w);
			return a;
		};
		for (int i = 0; i < NX; i++) {
			if (i < 2 || i > NX - 3) { Fz[0][g + i] = Fz[1][g + i] = Fz[2][g + i] = 0; continue; }
			size_t o = g + i; F gx = Wm[o + 1] - Wm[o - 1], gy = Wm[o + NX] - Wm[o - NX], gz = Wm[o + (size_t)NX * NY] - Wm[o - (size_t)NX * NY];
			F l = 1.f / (std::sqrt(gx * gx + gy * gy + gz * gz) + 1e-3f); gx *= l; gy *= l; gz *= l;
			F c = eps * H * 64;   // stessa forza a ogni risoluzione
			F massa = Tc[o] * .7f + Sc[o]; massa = massa > 1 ? 1 : massa; F q = tur * massa; F t0 = 0, t1 = 0, t2 = 0;
			if (q > 1e-5f) { F x = i * pas + spx, y = j * pas + spy, z = k * pas + spz; t0 = q * (a0 * ric(0, x, y, z) + a1 * ric(0, x + 29, y + 41, z + 67)); t1 = q * (a0 * ric(1, x, y, z) + a1 * ric(1, x + 29, y + 41, z + 67)); t2 = q * (a0 * ric(2, x, y, z) + a1 * ric(2, x + 29, y + 41, z + 67)); }
			Fz[0][o] = c * (gy * Wz[o] - gz * Wy[o]) * .25f + t0;
			Fz[1][o] = c * (gz * Wx[o] - gx * Wz[o]) * .25f + t1 + su * Tc[o] - peso * Sc[o];
			Fz[2][o] = c * (gx * Wy[o] - gy * Wx[o]) * .25f + t2;
		}
	}
	// la fascia vicino al bordo è spugnosa: lì l'aria si ferma e nulla rimbalza
	#pragma omp parallel for schedule(static)
	for (int k = 0; k <= NZ; k++) for (int j = 0; j <= NY; j++) for (int i = 0; i <= NX; i++) {
		size_t o = iv(i, j, k), g = ic(min(i, NX - 1), min(j, NY - 1), min(k, NZ - 1)); if (!i || !j || !k || i == NX || j == NY || k == NZ) { U[0][o] *= .8f; U[1][o] *= .8f; U[2][o] *= .8f; continue; } int b = min(min(min(i, j), k), min(min(NX - i, NY - j), NZ - k)); F sp = b < 6 ? .8f + .2f * b / 6 : 1;
		F v = std::fabs(U[0][o]) + std::fabs(U[1][o]) + std::fabs(U[2][o]); F f = fr * sp / (1 + fr2 * v * dt);
		U[0][o] = (U[0][o] + .5f * (Fz[0][g] + Fz[0][g - 1])) * f; U[1][o] = (U[1][o] + .5f * (Fz[1][g] + Fz[1][g - NX])) * f; U[2][o] = (U[2][o] + .5f * (Fz[2][g] + Fz[2][g - (size_t)NX * NY])) * f;
	}
}
static F velMax() {
	F m = 0;
	#pragma omp parallel for schedule(static) reduction(max:m)
	for (size_t i = 0; i < U[0].size(); i++) m = max(m, max(std::fabs(U[0][i]), max(std::fabs(U[1][i]), std::fabs(U[2][i]))));
	return m;
}

// ---------------------------------------------------------------- disegno
static vector<F> Immagine;   // FY x FX x 8: destra, sinistra, alto, alfa, basso, dietro, davanti, luce del fuoco
static Campo Peso2, Bagl;
static void disegna() {
	F K = par("densita") / FX, s0 = par("soglia0"), s1 = par("soglia1"), kf = par("densita_fuoco") / FX, et = par("esp_fuoco"), tmin = par("fuoco_min"), mmin = par("fuoco_misto");
	F a1 = par("ottava_a"), b1 = par("ottava_b"), alb = par("albedo"), nor = par("norma"), bag = par("bagliore");
	size_t n = (size_t)FX * FY; Immagine.assign(n * 8, 0.f); std::fill(Peso2.begin(), Peso2.end(), 0.f);
	// A) quanto è fitta ogni cella (in S1) e quanta luce fa (in T1); B) fumo tra ogni cella e le quattro luci di lato:
	//    destra S2, sinistra T2, alto C1, basso C2. Attraversando il fumo la luce si allarga un poco: così niente righe d'ombra.
	Campo totZ(n, 0.f); const F lar = par("allarga") * .5f;
	#pragma omp parallel
	{
		vector<F> a(max(FX, FY) + 2), b(max(FX, FY) + 2), D(n), L1(n), L2(n);
		auto spazza = [&](int N, int M, const F *d, F *out, bool avanti) {  // righe lunghe N, M righe, dalla prima (avanti) o dall'ultima
			std::fill(a.begin(), a.end(), 0.f);
			for (int q = 0; q < M; q++) {
				int j = avanti ? q : M - 1 - q; const F *g = d + (size_t)j * N; F *y = out + (size_t)j * N;
				#pragma omp simd
				for (int i = 0; i < N; i++) { y[i] = a[i + 1] + .5f * g[i]; b[i + 1] = a[i + 1] + g[i]; }
				b[0] = b[1]; b[N + 1] = b[N];
				#pragma omp simd
				for (int i = 1; i <= N; i++) a[i] = b[i] + lar * (b[i - 1] + b[i + 1] - 2 * b[i]);
				a[0] = a[1]; a[N + 1] = a[N];
			}
		};
		#pragma omp for schedule(dynamic, 2)
		for (int k = 0; k < FZ; k++) {
			size_t o0 = ifi(0, 0, k); F som = 0;
			for (int j = 0; j < FY; j++) {
				size_t o = ifi(0, j, k); F *g = &S1[o], *e = &T1[o]; const F *s = &S[o], *t = &T[o], *f = &C[o];
				#pragma omp simd reduction(+:som)
				for (int i = 0; i < FX; i++) {
					F q = (s[i] - s0) / (s1 - s0); q = q < 0 ? 0 : q > 1 ? 1 : q; q = q * q * (3 - 2 * q);
					// sul bordo una cella contiene fumo caldo e aria: la temperatura del fumo è più alta della media
					F m = (s[i] + f[i]) * 1.25f; m = m < mmin ? mmin : m > 1 ? 1 : m; F c = (t[i] / m - tmin) / (1 - tmin); c = c < 0 ? 0 : c > 1.7f ? 1.7f : c; F c2 = (t[i] - tmin) / (1 - tmin); F fu = c2 < 0 ? 0 : c2;
					fu = fu > .35f ? 1.f : fu * (1.f / .35f);
					F d = K * s[i] * q + kf * fu; g[i] = d; e[i] = std::pow(c + 1e-6f, et); som += d;
				}
			}
			if (som <= 0) { for (Campo *c : {&S2, &T2, &C1, &C2}) std::fill(&(*c)[o0], &(*c)[o0] + n, 0.f); continue; }
			spazza(FX, FY, &S1[o0], &C1[o0], false); spazza(FX, FY, &S1[o0], &C2[o0], true);
			for (int J = 0; J < FY; J += 16) for (int I = 0; I < FX; I += 16) for (int j = J; j < min(FY, J + 16); j++) for (int i = I; i < min(FX, I + 16); i++) D[(size_t)i * FY + j] = S1[o0 + (size_t)j * FX + i];
			spazza(FY, FX, D.data(), L1.data(), false); spazza(FY, FX, D.data(), L2.data(), true);
			for (int J = 0; J < FY; J += 16) for (int I = 0; I < FX; I += 16) for (int j = J; j < min(FY, J + 16); j++) for (int i = I; i < min(FX, I + 16); i++) { size_t q = o0 + (size_t)j * FX + i; S2[q] = L1[(size_t)i * FY + j]; T2[q] = L2[(size_t)i * FY + j]; }
		}
	}
	#pragma omp parallel for schedule(static)
	for (int j = 0; j < FY; j++) for (int k = 0; k < FZ; k++) { const F *g = &S1[ifi(0, j, k)]; F *z = &totZ[(size_t)j * FX]; for (int i = 0; i < FX; i++) z[i] += g[i]; }
	// luce del fuoco che rimbalza nel fumo vicino: media sfocata sulla griglia grossa
	if (bag > 0) {
		static Campo B2; Bagl.resize(Tc.size()); B2.resize(Tc.size());
		#pragma omp parallel for schedule(static)
		for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) for (int i = 0; i < NX; i++) {
			F a = 0; for (int c = 0; c < 2; c++) for (int b = 0; b < 2; b++) for (int d = 0; d < 2; d++) { size_t o = ifi(2 * i + d, 2 * j + b, 2 * k + c); a += T1[o] * (1 - std::exp(-S1[o])); }
			Bagl[ic(i, j, k)] = a * .125f;
		}
		int R = max(1, NX / 40);
		for (int volta = 0; volta < 2; volta++) for (int asse = 0; asse < 3; asse++) {
			int st = asse == 0 ? 1 : asse == 1 ? NX : NX * NY, L = asse == 0 ? NX : asse == 1 ? NY : NZ;
			#pragma omp parallel for schedule(static)
			for (int k = 0; k < NZ; k++) for (int j = 0; j < NY; j++) for (int i = 0; i < NX; i++) {
				int c = asse == 0 ? i : asse == 1 ? j : k; size_t o = ic(i, j, k); F a = 0; for (int d = -R; d <= R; d++) if (c + d >= 0 && c + d < L) a += Bagl[o + (ptrdiff_t)d * st]; B2[o] = a / (2 * R + 1);
			}
			Bagl.swap(B2);
		}
	}
	#pragma omp parallel for schedule(dynamic, 1)
	for (int J = 0; J < NY; J++) {
		vector<F> tr(FX), av(FX), bl(FX + 16, 0.f), tmp(NX + 2);
		for (int j = 2 * J; j < 2 * J + 2; j++) {
			std::fill(tr.begin(), tr.end(), 1.f); std::fill(av.begin(), av.end(), 0.f); F *im = &Immagine[(size_t)j * FX * 8];
			vector<F> ac[8]; for (auto &x : ac) x.assign(FX, 0.f);
			for (int k = FZ - 1; k >= 0; k--) {
				size_t o = ifi(0, j, k); const F *g = &S1[o], *e = &T1[o], *lde = &S2[o], *lsi = &T2[o], *lal = &C1[o], *lba = &C2[o], *tz = &totZ[(size_t)j * FX];
				F tot = 0; for (int i = 0; i < FX; i++) tot += g[i]; if (tot <= 1e-6f) continue;
				if (bag > 0) rigaFine(Bagl.data(), j, k, tmp.data(), bl.data());
				F *w = &Peso2[ic(0, J, k / 2)];
				#pragma omp simd
				for (int i = 0; i < FX; i++) {
					F d = g[i], pas = 1 - std::exp(-d), q = tr[i] * pas;
					F sin_ = lsi[i], des = lde[i], alt = lal[i], bas = lba[i], dav = av[i] + .5f * d, die = tz[i] - dav;
					auto lu = [&](F x) { F u = std::exp(-x); F v = std::exp(-b1 * x), z = std::exp(-b1 * b1 * x); return u + a1 * v + a1 * a1 * z; };
					ac[0][i] += q * lu(des); ac[1][i] += q * lu(sin_); ac[2][i] += q * lu(alt); ac[3][i] += q; ac[4][i] += q * lu(bas); ac[5][i] += q * lu(die); ac[6][i] += q * lu(dav);
					ac[7][i] += q * (e[i] + bag * bl[i]); tr[i] *= 1 - pas; av[i] += d;
				}
				for (int i = 0; i < NX; i++) w[i] += tr[2 * i] * (1 - std::exp(-g[2 * i])) + tr[2 * i + 1] * (1 - std::exp(-g[2 * i + 1]));
			}
			for (int i = 0; i < FX; i++) for (int c = 0; c < 8; c++) im[i * 8 + c] = ac[c][i] * (c == 3 || c == 7 ? 1.f : alb * nor);
		}
	}
}
// il disegno usa come appoggio le griglie di lavoro: fuori dalla zona attiva devono tornare a zero
static void pulisciAppoggi() {
	#pragma omp parallel for schedule(static)
	for (int k = 0; k < FZ; k++) for (Campo *c : {&S1, &T1, &C1, &S2, &T2, &C2}) std::fill(c->begin() + (size_t)k * FXY, c->begin() + (size_t)(k + 1) * FXY, 0.f);
}
// vettori di moto: spostamento medio visto dalla camera, in lati della griglia (x a destra, y in ALTO) + peso
static void moto(vector<F> &out) {
	out.assign((size_t)NX * NY * 3, 0.f);
	#pragma omp parallel for schedule(static)
	for (int j = 0; j < NY; j++) for (int k = 0; k < NZ; k++) for (int i = 0; i < NX; i++) {
		size_t o = ic(i, j, k); F w = Peso2[o]; if (w <= 0) continue; F *m = &out[((size_t)j * NX + i) * 3]; m[0] += w * Acc[0][o]; m[1] += w * Acc[1][o]; m[2] += w;
	}
}

// ---------------------------------------------------------------- scene
static uint32_t SEME = 7;
static void base() {
	P = {{"n", 144}, {"nz", 0}, {"durata", 2.5}, {"fotogrammi", 36}, {"coda", 0}, {"prima", 0}, {"tempo_exp", 1.5}, {"t_inizio", .03}, {"cicli", 2}, {"cfl", 2.6}, {"dtmax", .02}, {"seme", 7},
		{"brucia", 7}, {"brucia_dentro", .25}, {"calore", 1.4}, {"fuliggine", 1.}, {"espansione", 2.}, {"raffredda", 4}, {"raffredda_dentro", .12}, {"raffredda_lin", .25}, {"diluisce", .3}, {"accende", .12}, {"dissolve", .0}, {"erode", .0}, {"spegni", .4}, {"spegni_forza", 0}, {"margine", .09}, {"base_t", .75}, {"nitidezza", 1.}, {"nitidezza_soglia", .35}, {"nitidezza_fine", .35},
		{"esposizione", 40}, {"spinta", 1.2}, {"peso", .15}, {"vortici", .35}, {"turbolenza", 1.}, {"cambio", 3}, {"freno", .4}, {"freno2", 0}, {"riccioli", .15}, {"riccioli_fine", .4}, {"limite", 0}, {"lung", 1}, {"pendenza", .33}, {"turb_inizio", 1},
		{"densita", 90}, {"soglia0", .05}, {"soglia1", .3}, {"densita_fuoco", 30}, {"esp_fuoco", 3}, {"fuoco_misto", .3}, {"fuoco_min", .12}, {"ottava_a", .4}, {"ottava_b", .25}, {"albedo", .92}, {"norma", .8}, {"bagliore", .15}, {"allarga", .3}, {"macchie", .5}, {"sfilaccia", 0}, {"cx", 0}, {"cy", 0}, {"cz", 0}};
}
static void scena(const string &chi) {
	Caso c(SEME);
	// direzioni sparse bene su tutta la sfera (spirale), girate e mosse a caso: niente ciuffi tutti da una parte
	V3 e1 = c.verso(), e2 = c.verso(); e2 = vers(e2 - e1 * (e1.x * e2.x + e1.y * e2.y + e1.z * e2.z)); V3 e3 = {e1.y * e2.z - e1.z * e2.y, e1.z * e2.x - e1.x * e2.z, e1.x * e2.y - e1.y * e2.x};
	auto sparse = [&](int i, int n, F mosso) { F z = 1 - 2 * (i + .5f) / n, a = 2.3999632f * i, r = std::sqrt(1 - z * z); return vers(e1 * (r * std::cos(a)) + e2 * (r * std::sin(a)) + e3 * z + c.verso() * mosso); };
	if (chi == "scoppio") {
		// serbatoi che scoppiano uno dopo l'altro, sparsi attorno al centro e spinti in fuori; più qualche lingua lanciata lontano
		V3 o = {.5f + par("cx"), .455f + par("cy"), .5f + par("cz")}; int n = (int)par("bolle");
		for (int i = 0; i < n; i++) {
			V3 d = c.verso(); d.z *= .65f; F q = i == 0 ? 0 : c.tra(.045f, .10f); F r = i == 0 ? .085f : c.tra(.045f, .075f);
			Bolla b = {o + d * q, r * par("grande"), c.tra(.8f, 1.2f), .25f, i == 0 ? 1.2f : .9f, d * (i == 0 ? 0 : c.tra(.5f, 1.3f) * par("lancio")), .5f, 1.3f, SEME * 31 + (uint32_t)i, true};
			Bolle.push_back({i < 3 ? 0.f : c.tra(.0f, .16f), b, 0});
		}
		int m = (int)par("getti");
		for (int i = 0; i < m; i++) {
			V3 d = c.verso(); d.z *= .45f; d = vers(d); F v = c.tra(1.f, 1.9f) * par("lancio");
			Getti.push_back({c.tra(0, .05f), c.tra(.10f, .24f), o + d * .06f, d * v, c.tra(.024f, .045f), c.tra(.010f, .018f), c.tra(6.f, 10.f), c.tra(.35f, .7f), .4f, .9f, .7f, SEME * 77 + (uint32_t)i});
		}
	} else if (chi == "flak") {
		V3 o = {.5f + par("cx"), .5f + par("cy"), .5f + par("cz")}; int n = (int)par("bolle");
		for (int i = 0; i < n; i++) {
			V3 d = sparse(i, n, .4f); F q = i == 0 ? 0 : c.tra(.03f, .07f); F r = i == 0 ? .075f : c.tra(.035f, .06f);
			Bolla b = {o + d * q, r * par("grande"), c.tra(.9f, 1.2f), .3f, i == 0 ? 1.5f : 1.1f, d * (c.tra(1.f, 2.4f) * par("lancio")), .55f, 1.5f, SEME * 31 + (uint32_t)i, true};
			Bolle.push_back({0.f, b, 0});
		}
		int m = (int)par("getti");
		for (int i = 0; i < m; i++) {
			V3 d = sparse(i, m, .45f); d.z *= .8f; F v = c.tra(1.3f, 4.2f) * par("lancio");
			Getti.push_back({c.tra(.008f, .03f), c.tra(.10f, .22f), o + d * .05f, d * v, c.tra(.022f, .04f), c.tra(.008f, .016f), c.tra(9.f, 13.f), .15f, 1.f, .25f, .8f, SEME * 77 + (uint32_t)i});
		}
	} else if (chi == "fumo") {
		V3 o = {.5f + par("cx"), .44f + par("cy"), .5f + par("cz")}; int n = (int)par("bolle");
		for (int i = 0; i < n; i++) {
			V3 d = sparse(i, n, .5f); F q = i == 0 ? 0 : c.tra(.07f, .13f); F r = i == 0 ? .13f : c.tra(.06f, .1f);
			Bolla b = {o + d * q, r * par("grande"), par("gonfia"), c.tra(.8f, 1.1f), .35f, d * (c.tra(.1f, .5f) * par("lancio")) + V3{0, .12f, 0}, .5f, 1.4f, SEME * 31 + (uint32_t)i, true};
			Bolle.push_back({0.f, b, 0});
		}
	} else if (chi == "fiamma") {
		// niente da mettere qui: la fiamma è alimentata di continuo (vedi fuocoContinuo)
	} else { fprintf(stderr, "scena ignota: %s\n", chi.c_str()); exit(2); }
}
static void parametriScena(const string &chi) {
	auto m = [](std::initializer_list<std::pair<const char *, double>> l) { for (auto &x : l) P[x.first] = x.second; };
	if (chi == "scoppio") m({{"bolle", 9}, {"getti", 12}, {"grande", .9}, {"lancio", 1.}, {"seme", 9}, {"cx", .01}, {"cy", .03}, {"cz", .045}, {"n", 160}, {"spinta", .3}, {"freno", 2.6}, {"espansione", 1.7}, {"riccioli", .3}, {"vortici", .2}, {"turb_inizio", 5}, {"pendenza", 0}, {"lung", .85}, {"sfilaccia", .08}, {"nitidezza_soglia", .3}, {"raffredda_lin", .45}, {"raffredda", 1.8}, {"brucia", 12}, {"fuoco_min", .3}, {"densita", 130}, {"bagliore", .06}, {"ottava_a", .2}, {"norma", 1.05}});
	if (chi == "flak") m({{"bolle", 8}, {"getti", 18}, {"grande", .92}, {"lancio", .95}, {"seme", 14}, {"cx", -.045}, {"n", 144}, {"durata", 3}, {"tempo_exp", 1.6}, {"t_inizio", .014}, {"freno", 5.5}, {"spinta", .1}, {"peso", .02}, {"raffredda", 42}, {"raffredda_dentro", .6}, {"raffredda_lin", 15}, {"brucia", 22}, {"brucia_dentro", 1}, {"espansione", 2.2}, {"diluisce", .1},
		{"riccioli", .3}, {"riccioli_fine", .3}, {"vortici", .2}, {"turb_inizio", 6}, {"pendenza", 0}, {"lung", .85}, {"sfilaccia", .2}, {"nitidezza_soglia", .33}, {"fuoco_min", .3}, {"densita", 130}, {"bagliore", .1}, {"ottava_a", .2}, {"norma", 1.05}});
	if (chi == "fumo") m({{"bolle", 10}, {"gonfia", 1.}, {"grande", 1.05}, {"lancio", .8}, {"seme", 5}, {"cx", -.07}, {"cz", .095}, {"durata", 5}, {"tempo_exp", 1.}, {"t_inizio", .35}, {"n", 144}, {"accende", -1}, {"brucia", .5}, {"brucia_dentro", 1}, {"calore", 0}, {"fuliggine", 0}, {"espansione", 1.2}, {"raffredda", 0}, {"raffredda_lin", .5}, {"diluisce", .6},
		{"spinta", .16}, {"peso", 0}, {"freno", .8}, {"dtmax", .04}, {"riccioli", .06}, {"riccioli_fine", .3}, {"vortici", .15}, {"turbolenza", .16}, {"turb_inizio", 4}, {"pendenza", .1}, {"lung", 1.15}, {"cambio", 1.2}, {"sfilaccia", .022}, {"nitidezza", .5}, {"nitidezza_soglia", .3}, {"nitidezza_fine", .7},
		{"soglia0", .0}, {"soglia1", .2}, {"densita", 50}, {"densita_fuoco", 0}, {"bagliore", 0}, {"fuoco_min", .99}, {"dissolve", .12}});
	if (chi == "fiamma") m({{"n", 128}, {"seme", 7}, {"durata", 1.2}, {"tempo_exp", 1.}, {"t_inizio", 1.4}, {"coda", 12}, {"base_y", .12}, {"base_r", .14}, {"base_t", 1.35}, {"soffio", 1.2}, {"getto", 1.}, {"spegni", .35}, {"spegni_forza", 20}, {"margine", 0},
		{"brucia", 6}, {"brucia_dentro", 1}, {"esposizione", 15}, {"espansione", .4}, {"fuliggine", .3}, {"dissolve", 4}, {"raffredda", 9}, {"raffredda_lin", 2}, {"spinta", 5.5}, {"freno", .2}, {"vortici", .3}, {"turbolenza", 5}, {"turb_inizio", 1}, {"lung", .8}, {"nitidezza_fine", 1}, {"riccioli_fine", 1},
		{"densita", 25}, {"densita_fuoco", 36}, {"esp_fuoco", 3}, {"fuoco_misto", .5}, {"fuoco_min", .12}});
}
static void fuocoContinuo(F t) {
	// letto di combustibile in basso: la forma cambia di continuo e torna uguale dopo ogni giro
	F D = par("durata"), r = par("base_r"), y0 = par("base_y"), a = 6.2831853f * t / D; V3 o = {.5f, y0, .5f}; F so = par("soffio"), ge = par("getto"), bt = par("base_t");
	V3 gi = {std::cos(a) * .9f, 0, std::sin(a) * .9f};
	#pragma omp parallel for schedule(static)
	for (int k = max(0, (int)((o.z - r * 1.6f) * FX)); k < min(FZ, (int)((o.z + r * 1.6f) * FX)); k++) for (int j = max(1, (int)((o.y - r * .8f) * FX)); j < (int)((o.y + r * .8f) * FX); j++) for (int i = (int)((o.x - r * 1.6f) * FX); i < (int)((o.x + r * 1.6f) * FX); i++) {
		V3 x = {(i + .5f) / FX, (j + .5f) / FX, (k + .5f) / FX}, d = x - o; F l = std::sqrt(d.x * d.x + d.z * d.z + 2.5f * d.y * d.y) / r;
		F n = strati({x.x * 14 + gi.x, x.y * 14, x.z * 14 + gi.z}, SEME * 5, 3); F m = 1 - rampa(.7f, 1.f, l - .7f * n); if (m <= 0) continue;
		size_t o_ = ifi(i, j, k); C[o_] = max(C[o_], ge * m); T[o_] = max(T[o_], bt * m); S[o_] = max(S[o_], .12f * m);
	}
	#pragma omp parallel for schedule(static)
	for (int k = 1; k < NZ - 1; k++) for (int j = max(1, (int)((o.y - r * .5f) * NX)); j < (int)((o.y + r * .5f) * NX); j++) for (int i = 1; i < NX - 1; i++) {
		F dx = (i + .5f) * H - o.x, dz = (k + .5f) * H - o.z; F m = 1 - rampa(.5f, 1.1f, std::sqrt(dx * dx + dz * dz) / r); if (m > 0) { size_t q = iv(i, j, k); U[1][q] += (so * (1 + .35f * std::sin(a * 3 + dx * 20)) - U[1][q]) * m * .5f; }
	}
}

int main(int argc, char **argv) {
	if (argc < 3) { fprintf(stderr, "uso: fluidi <scena> <cartella> [chiave=valore ...]\n"); return 2; }
	string chi = argv[1], dir = argv[2]; base(); parametriScena(chi);
	for (int i = 3; i < argc; i++) { string a = argv[i]; size_t e = a.find('='); if (e == string::npos || !P.count(a.substr(0, e))) { fprintf(stderr, "opzione ignota: %s\n", a.c_str()); return 2; } P[a.substr(0, e)] = atof(a.c_str() + e + 1); }
	SEME = (uint32_t)par("seme"); int n = (int)par("n") / 16 * 16, nz = par("nz") > 0 ? (int)par("nz") / 16 * 16 : n;
	NX = NY = n; NZ = nz; SX = NX + 1; SXY = SX * (NY + 1); FX = 2 * NX; FY = 2 * NY; FZ = 2 * NZ; FXY = (size_t)FX * FY; H = 1.f / NX;
	size_t nv = (size_t)SXY * (NZ + 1), nc = (size_t)NX * NY * NZ, nf = FXY * FZ;
	for (int c = 0; c < 3; c++) { U[c].assign(nv, 0); U2[c].assign(nv, 0); Ut[c].assign(nv, 0); }
	for (Campo *c : {&Dv, &Tc, &Sc, &Bc, &Esp, &Wx, &Wy, &Wz, &Wm, &Acc[0], &Acc[1], &Peso2}) c->assign(nc, 0);
	for (auto &a : Sp) for (auto &b : a) b.assign(nc, 0);
	for (Campo *c : {&S, &T, &C, &S1, &T1, &C1, &S2, &T2, &C2}) c->assign(nf, 0);
	for (int x = NX, y = NY, z = NZ;;) { Livello L; L.nx = x; L.ny = y; L.nz = z; size_t m = (size_t)(x + 2) * (y + 2) * (z + 2); L.q.assign(m, 0); L.b.assign(m, 0); L.r.assign(m, 0); Lv.push_back(std::move(L)); if ((x & 1) || (y & 1) || (z & 1) || min(x, min(y, z)) <= 5) break; x /= 2; y /= 2; z /= 2; }
	F ll = par("lung");
	faiRiccioli(Ric[0], {.36f * PT * ll, .16f * PT * ll, .08f * PT * ll, .04f * PT * ll}, par("pendenza"), SEME * 1000 + 1);
	faiRiccioli(Ric[1], {max(9.f, .05f * FX * ll), max(6.5f, .025f * FX * ll)}, .33f, SEME * 1000 + 2);
	bx0 = FX; bx1 = 0; by0 = FY; by1 = 0; bz0 = FZ; bz1 = 0; std::fill(Esp.begin(), Esp.end(), 1.f);
	scena(chi);
	int nft = (int)par("fotogrammi") + (int)par("coda"); F D = par("durata"), t0 = par("t_inizio"), ex = par("tempo_exp"); int cic = (int)par("fotogrammi"); vector<F> tempi(nft);
	for (int i = 0; i < nft; i++) tempi[i] = t0 + (par("coda") > 0 ? D * i / cic : (D - t0 * (ex != 1)) * std::pow((F)i / (cic - 1), ex));
	FILE *fi = fopen((dir + "/" + chi + ".img").c_str(), "wb"), *fm = fopen((dir + "/" + chi + ".moto").c_str(), "wb"); if (!fi || !fm) { fprintf(stderr, "non scrivo in %s\n", dir.c_str()); return 1; }
	auto ora = [] { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); };
	double inizio = ora(), tdis = 0; F t = 0; int passi = 0; vector<F> mo;
	for (int f = 0; f < nft; f++) {
		while (t < tempi[f] - 1e-6f) {
			F vm = max(velMax(), t < .1f && chi != "fumo" ? 1.5f : .05f), dt = min(min(par("cfl") * H / vm, par("dtmax")), tempi[f] - t); if (tempi[f] - t - dt < dt * .3f && tempi[f] - t < 1.3f * dt) dt = tempi[f] - t;
			sorgenti(t, dt); if (chi == "fiamma") fuocoContinuo(t);
			aggiornaZona(2 * par("cfl") + 3); brucia(t, dt); esposizione(); forze(t, dt); proietta((int)par("cicli")); rotazione();
			preparaSpostamento(dt, par("riccioli") * (par("riccioli_fine") + (1 - par("riccioli_fine")) * std::exp(-4 * t / par("durata")))); fase += dt * par("cambio"); spostaFini(); spostaVelocita(dt);
			t += dt; passi++;
		}
		if (f > 0) { moto(mo); fwrite(mo.data(), 4, mo.size(), fm); }
		double a = ora(); disegna(); pulisciAppoggi(); fwrite(Immagine.data(), 4, Immagine.size(), fi); tdis += ora() - a;
		std::fill(Acc[0].begin(), Acc[0].end(), 0.f); std::fill(Acc[1].begin(), Acc[1].end(), 0.f);
		if (f % 6 == 5 || f == nft - 1 || getenv("PARLA")) { fprintf(stderr, "  %s %d/%d  t=%.2f  passi %d  v %.2f  %.0f s\n", chi.c_str(), f + 1, nft, t, passi, velMax(), ora() - inizio); }
	}
	fclose(fi); fclose(fm);
	int lz0 = FZ, lz1 = 0; for (int k = 0; k < FZ; k++) { F m = 0; for (size_t i = 0; i < FXY; i++) m = max(m, S[(size_t)k * FXY + i]); if (m > .1f) { lz0 = min(lz0, k); lz1 = k + 1; } }
	FILE *fj = fopen((dir + "/" + chi + ".meta").c_str(), "w"); fprintf(fj, "{\"lato\":%d,\"moto_lato\":%d,\"fotogrammi\":%d,\"coda\":%d,\"durata\":%g,\"secondi\":%.1f,\"passi\":%d,\"tempi\":[", FX, NX, nft, (int)par("coda"), D, ora() - inizio, passi);
	for (int i = 0; i < nft; i++) fprintf(fj, "%s%.4f", i ? "," : "", tempi[i] - tempi[0]); fprintf(fj, "]}\n"); fclose(fj);
	fprintf(stderr, "  %s: %d passi, disegno %.0f s, totale %.0f s; fumo in profondità %d-%d su %d\n", chi.c_str(), passi, tdis, ora() - inizio, lz0, lz1, FZ);
	return 0;
}
