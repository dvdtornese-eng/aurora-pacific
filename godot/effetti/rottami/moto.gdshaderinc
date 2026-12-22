// Il moto dei pezzi che volano: una formula, non una simulazione. Le stesse formule stanno in GDScript in moto.gd (class MotoPezzi):
// se cambi qui, cambia lì. La prova `--moto` di prove/effetti/foto.gd le confronta e si ferma se divergono.
#ifndef MOTO_INCLUSO
#define MOTO_INCLUSO

// numero a caso ripetibile 0..1 (stessi conti in GDScript: interi senza segno a 32 bit)
float moto_caso(uint seme, uint k) {
	uint x = seme * 0x9e3779b9u + k;
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return float(x >> 8u) / 16777216.0;
}

// spostamento dopo t secondi: partenza v0, attrito dell'aria k (1/s), gravità
vec3 moto_spostamento(vec3 v0, float k, float t) {
	vec3 vl = vec3(0.0, -9.81, 0.0) / k;                   // velocità limite
	return vl * t + (v0 - vl) * ((1.0 - exp(-k * t)) / k);
}

// ruota v attorno all'asse unitario a
vec3 moto_ruota(vec3 v, vec3 a, float angolo) {
	float c = cos(angolo), s = sin(angolo);
	return v * c + cross(a, v) * s + a * (dot(a, v) * (1.0 - c));
}

// Tutto discende da seme, direzione verso fuori (mondo), raggio e velocità dell'aereo. Restituisce lo spostamento; asse e angolo per la
// rotazione attorno al perno.
vec3 moto_pezzo(uint seme, vec3 fuori, float raggio, vec3 vel, float spinta, float t, out vec3 asse, out float angolo) {
	vec3 caso = vec3(moto_caso(seme, 1u), moto_caso(seme, 2u), moto_caso(seme, 3u)) - 0.5;
	vec3 dir = normalize(fuori / max(length(fuori), 0.001) + caso * 0.9 + vec3(0.0, 0.25, 0.0));
	float svelto = mix(5.0, 19.0, moto_caso(seme, 4u)) * (1.3 - clamp(raggio / 3.0, 0.0, 0.8)) * spinta;
	float k = 0.28 + 0.45 * moto_caso(seme, 5u);
	vec3 d = moto_spostamento(vel + dir * svelto, k, t);
	// i pezzi larghi e piatti ondeggiano come foglie
	vec3 lato = normalize(vec3(-dir.z, 0.0, dir.x) + vec3(0.001, 0.0, 0.0));
	float ampio = 0.7 * clamp(raggio - 0.6, 0.0, 1.5) * spinta;
	float fase = 6.2831853 * moto_caso(seme, 6u);
	d += lato * (ampio * (sin(t * (2.0 + 2.5 * moto_caso(seme, 7u)) + fase) - sin(fase)) * (1.0 - exp(-t)));
	asse = normalize(vec3(moto_caso(seme, 8u), moto_caso(seme, 9u), moto_caso(seme, 10u)) - 0.5 + vec3(0.0001));
	// parte veloce e rallenta, ma non si ferma mai del tutto
	angolo = mix(3.0, 11.0, moto_caso(seme, 11u)) / (1.0 + raggio * 0.45) * (0.4 + 0.6 * spinta) * (0.35 * t + 0.65 * (1.0 - exp(-1.2 * t)) / 1.2);
	return d;
}

#endif
