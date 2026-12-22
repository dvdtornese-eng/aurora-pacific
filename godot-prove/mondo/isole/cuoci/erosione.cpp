// Erosione per le isole, chiamata da cuoci_mappa.py con ctypes. Due tecniche pubblicate, riscritte qui:
// - incisione fluviale "stream power" con soluzione implicita (Braun & Willett, Geomorphology 2013) sull'ordine
//   di drenaggio dato dal riempimento a priorità (Barnes, Lehman, Mulla 2014);
// - erosione a gocce (Hans T. Beyer 2015).
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <queue>
#include <vector>
#include <algorithm>

extern "C" void incidi(float* h, const uint8_t* attivo, int n, float passo, float k, float m, int giri, float* area_out) {
	const int N = n * n;
	std::vector<int> ordine; ordine.reserve(N);
	std::vector<int> ric(N);
	std::vector<float> area(N), pieno(N);
	std::vector<uint8_t> visto(N);
	const int dx[8] = {-1, 1, 0, 0, -1, 1, -1, 1}, dz[8] = {0, 0, -1, 1, -1, -1, 1, 1};
	typedef std::pair<float, int> P;
	for (int g = 0; g < giri; g++) {
		std::priority_queue<P, std::vector<P>, std::greater<P>> coda;
		ordine.clear();
		std::fill(visto.begin(), visto.end(), 0);
		for (int i = 0; i < N; i++) {
			int x = i % n, z = i / n;
			if (!attivo[i] || x == 0 || z == 0 || x == n - 1 || z == n - 1) { visto[i] = 1; pieno[i] = h[i]; ric[i] = i; }
		}
		for (int i = 0; i < N; i++) {
			if (!visto[i] || attivo[i]) continue;
			int x = i % n, z = i / n;
			for (int d = 0; d < 4; d++) {
				int a = x + dx[d], b = z + dz[d];
				if (a >= 0 && b >= 0 && a < n && b < n && attivo[b * n + a]) { coda.push(P(h[i], i)); break; }
			}
		}
		while (!coda.empty()) {
			int i = coda.top().second; coda.pop();
			int x = i % n, z = i / n;
			for (int d = 0; d < 8; d++) {
				int a = x + dx[d], b = z + dz[d];
				if (a < 0 || b < 0 || a >= n || b >= n) continue;
				int j = b * n + a;
				if (visto[j]) continue;
				visto[j] = 1;
				pieno[j] = std::max(h[j], pieno[i] + 0.001f);
				coda.push(P(pieno[j], j));
				ordine.push_back(j);
			}
		}
		// ricevente: la discesa più ripida sulla superficie riempita
		for (int j : ordine) {
			int x = j % n, z = j / n; float meglio = 0; ric[j] = j;
			for (int d = 0; d < 8; d++) {
				int a = x + dx[d], b = z + dz[d];
				if (a < 0 || b < 0 || a >= n || b >= n) continue;
				float s = (pieno[j] - pieno[b * n + a]) / (d < 4 ? 1.0f : 1.41421f);
				if (s > meglio) { meglio = s; ric[j] = b * n + a; }
			}
		}
		std::fill(area.begin(), area.end(), 1.0f);
		for (int t = (int)ordine.size() - 1; t >= 0; t--) { int j = ordine[t]; if (ric[j] != j) area[ric[j]] += area[j]; }
		for (int j : ordine) {
			int r = ric[j]; if (r == j) continue;
			float d = passo * ((r % n != j % n && r / n != j / n) ? 1.41421f : 1.0f);
			float f = k * powf(area[j] * passo * passo, m) / d;
			float nuovo = (h[j] + f * h[r]) / (1.0f + f);
			if (nuovo < h[j]) h[j] = nuovo;
		}
	}
	if (area_out) for (int i = 0; i < N; i++) area_out[i] = area[i];
}

// frana: dove la pendenza supera quella di riposo, il materiale scivola a valle
extern "C" void frana(float* h, const uint8_t* attivo, int n, float passo, float pendenza, int giri) {
	const float soglia = pendenza * passo;
	std::vector<float> d(n * n);
	const int vicini[4] = {-1, 1, -n, n};
	for (int g = 0; g < giri; g++) {
		std::fill(d.begin(), d.end(), 0.0f);
		for (int z = 1; z < n - 1; z++) for (int x = 1; x < n - 1; x++) {
			int i = z * n + x; if (!attivo[i]) continue;
			for (int v : vicini) { float s = h[i] - h[i + v] - soglia; if (s > 0) { d[i] -= s * 0.12f; d[i + v] += s * 0.12f; } }
		}
		for (int i = 0; i < n * n; i++) if (attivo[i]) h[i] += d[i];
	}
}

extern "C" void gocce(float* h, const uint8_t* attivo, int n, int quante, uint32_t seme) {
	uint32_t s = seme;
	auto caso = [&]() { s ^= s << 13; s ^= s >> 17; s ^= s << 5; return (s >> 8) / 16777216.0f; };
	std::vector<int> partenze;
	for (int i = 0; i < n * n; i++) if (attivo[i]) partenze.push_back(i);
	if (partenze.empty()) return;
	for (int q = 0; q < quante; q++) {
		int p = partenze[(int)(caso() * (partenze.size() - 1))];
		float px = p % n + caso(), pz = p / n + caso(), vx = 0, vz = 0, vel = 1, acqua = 1, carico = 0;
		for (int vita = 0; vita < 70; vita++) {
			int x = (int)px, z = (int)pz;
			if (x < 2 || z < 2 || x >= n - 3 || z >= n - 3) break;
			int i = z * n + x; if (!attivo[i]) break;
			float u = px - x, v = pz - z;
			float a = h[i], b = h[i + 1], c = h[i + n], e = h[i + n + 1];
			float gx = (b - a) * (1 - v) + (e - c) * v, gz = (c - a) * (1 - u) + (e - b) * u;
			float qui = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + e * u * v;
			vx = vx * 0.1f - gx * 0.9f; vz = vz * 0.1f - gz * 0.9f;
			float l = sqrtf(vx * vx + vz * vz); if (l < 1e-6f) break;
			px += vx / l; pz += vz / l;
			int x2 = (int)px, z2 = (int)pz; if (x2 < 1 || z2 < 1 || x2 >= n - 2 || z2 >= n - 2) break;
			float u2 = px - x2, v2 = pz - z2; int j = z2 * n + x2;
			float la = h[j] * (1 - u2) * (1 - v2) + h[j + 1] * u2 * (1 - v2) + h[j + n] * (1 - u2) * v2 + h[j + n + 1] * u2 * v2;
			float dh = la - qui;
			float cap = std::max(-dh, 0.05f) * vel * acqua * 3.0f;
			if (carico > cap || dh > 0) {
				float giu = dh > 0 ? std::min(dh, carico) : (carico - cap) * 0.3f;
				carico -= giu;
				h[i] += giu * (1 - u) * (1 - v); h[i + 1] += giu * u * (1 - v); h[i + n] += giu * (1 - u) * v; h[i + n + 1] += giu * u * v;
			} else {
				float via = std::min((cap - carico) * 0.3f, -dh);
				carico += via;
				// pennello 3x3 per non scavare aghi
				for (int b2 = -1; b2 <= 1; b2++) for (int a2 = -1; a2 <= 1; a2++) {
					float peso = (a2 == 0 && b2 == 0) ? 0.25f : ((a2 == 0 || b2 == 0) ? 0.125f : 0.0625f);
					h[i + b2 * n + a2] -= via * peso;
				}
			}
			vel = sqrtf(std::max(0.0f, vel * vel - dh * 0.6f)); acqua *= 0.98f;
		}
	}
}
