// La luce del palco, uguale in tutti i renderer. La parte che chiede tempo (ombre morbide, luce che passa sotto la pelle, rimbalzi) è già
// nel colore del modello, calcolata in Blender sull'originale di Meshy con queste stesse luci (strumenti/personaggi/cuoci_luce.py). Qui si
// aggiunge ciò che cambia quando ci si muove: riflessi, contorno, e un ritocco della luce quando la testa gira.
// Tutto in luce lineare, con le direzioni nello spazio del mondo.
#ifndef LUCE_DEL_PALCO
#define LUCE_DEL_PALCO

#include "res://comune/colore.gdshaderinc"

const vec3 CHIAVE = vec3(0.7526, 0.3565, 0.5546);        // sole basso, davanti a destra
const vec3 CONTORNO = vec3(-0.6930, 0.3898, -0.6064);    // cielo, da dietro a sinistra
const vec3 COLORE_CHIAVE = vec3(1.34, 1.072, 0.804);
const vec3 COLORE_CONTORNO = vec3(0.90, 1.16, 1.45);

/** quanto cielo arriva da una direzione */
vec3 cielo(vec3 n) {
	float su = n.y;
	vec3 basso = mix(vec3(0.030, 0.027, 0.025), vec3(0.23, 0.20, 0.18), smoothstep(-0.35, 0.06, su));
	return mix(basso, vec3(0.12, 0.18, 0.29), smoothstep(0.06, 0.95, su));
}

float ggx(float nh, float a) {
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	return a2 / (3.14159 * d * d);
}

/** riflesso di una luce larga: `larga` è metà dell'angolo da cui la si vede */
float riflesso(vec3 n, vec3 v, vec3 l, float ruvido, float larga, float f0) {
	vec3 h = normalize(l + v);
	float nl = max(dot(n, l), 0.0);
	float nv = max(dot(n, v), 0.05);
	float a = ruvido * ruvido;
	float a_larga = min(a + larga * 0.5, 1.0);
	float k = a * 0.5 + 0.05;
	float ombra = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float f = f0 + (1.0 - f0) * pow(1.0 - max(dot(v, h), 0.0), 5.0);
	return ggx(max(dot(n, h), 0.0), a_larga) * (a * a) / (a_larga * a_larga) * ombra * f * nl * 3.14159;
}

vec3 riflesso_del_cielo(vec3 n, vec3 v, float ruvido, float f0) {
	float nv = max(dot(n, v), 0.0);
	vec4 r = ruvido * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a004 = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
	vec2 ab = vec2(-1.04, 1.04) * a004 + r.zw;
	return cielo(mix(reflect(-v, n), n, ruvido * 0.6)) * (f0 * ab.x + ab.y);
}

/** la luce morbida che cade su una superficie girata così: serve solo come rapporto fra la testa girata e la testa com'era in Blender */
vec3 quanta(vec3 n, float chiave, float aria) {
	float k = clamp((dot(n, CHIAVE) + 0.35) / 1.35, 0.0, 1.0);
	float c = clamp((dot(n, CONTORNO) + 0.2) / 1.2, 0.0, 1.0);
	return COLORE_CHIAVE * k * (0.12 + chiave) + COLORE_CONTORNO * c * aria * 0.7 + cielo(n) * (0.3 + aria) + 0.05;
}

/** da luce a schermo come una pellicola: le luci forti sbiancano piano invece di bruciare (AgX, approssimazione di Benjamin Wrensch: LICENZA-AGX.txt) */
vec3 pellicola(vec3 c) {
	const mat3 dentro = mat3(vec3(0.842479062253094, 0.0423282422610123, 0.0423756549057051), vec3(0.0784335999999992, 0.878468636469772, 0.0784336),
		vec3(0.0792237451477643, 0.0791661274605434, 0.879142973793104));
	const mat3 fuori = mat3(vec3(1.19687900512017, -0.0528968517574562, -0.0529716355144438), vec3(-0.0980208811401368, 1.15190312990417, -0.0980434501171241),
		vec3(-0.0990297440797205, -0.0989611768448433, 1.15107367264116));
	vec3 x = dentro * max(c, vec3(1e-6));
	x = clamp((log2(x) + 12.47393) / 16.5, 0.0, 1.0);
	vec3 x2 = x * x;
	vec3 x4 = x2 * x2;
	x = 15.5 * x4 * x2 - 40.14 * x4 * x + 31.96 * x4 - 6.868 * x2 * x + 0.4298 * x2 + 0.1191 * x - 0.00232;
	x = pow(max(x, vec3(0.0)), vec3(1.36));                  // un po' più di contrasto e di colore, come nella prova in Blender
	x = mix(vec3(dot(x, vec3(0.2126, 0.7152, 0.0722))), x, 1.05);
	x = fuori * x;
	return pow(clamp(x, 0.0, 1.0), vec3(2.2));
}

/** ultima passata: esposizione, pellicola, e una grana sottile che toglie le strisce nelle ombre */
vec3 sviluppa(vec3 c, vec2 punto) {
	float grana = fract(52.9829189 * fract(dot(punto, vec2(0.06711056, 0.00583715)))) - 0.5;
	return al_motore(max(pellicola(c * 1.32) + grana * 0.0012, vec3(0.0)));
}

#endif
