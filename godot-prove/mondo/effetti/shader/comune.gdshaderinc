// Pezzi comuni degli effetti. Ogni particella è una formula chiusa dell'età (`eta`): niente stato, stesso tempo = stessa
// immagine, si può saltare avanti e indietro (replay, foto).
#include "res://comune/aria.gdshaderinc"

// posizione dopo t secondi di un corpo lanciato con velocità v0, con attrito `k` e velocità limite `vl`
// (la stessa formula sta in maglie.gd per le scie dei rottami: se cambia, vanno cambiate tutte e due)
vec3 traiettoria(vec3 v0, vec3 vl, float k, float t) {
	float e = (1.0 - exp(-k * t)) / k;
	return v0 * e + vl * (t - e);
}

float caso(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}
