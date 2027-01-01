// Il cielo che si vede: colore dalla tabella dell'atmosfera (aria.gdshaderinc), disco del sole con alone, luna con la
// fase, stelle e Via Lattea disegnate in codice. Dischi e stelle non entrano nella radianza (luce e riflessi dei
// materiali): il sole lo fa già la luce direzionale.
shader_type sky;

#include "res://comune/aria.gdshaderinc"

uniform int versione = 0;          // cambiarla fa rifare la radianza (la scrive cielo.gd quando il mondo cambia)
uniform vec3 disco_sole = vec3(30.0, 28.0, 24.0);   // luminosità del disco, già col colore dell'ora

const float RAGGIO_SOLE = 0.016;   // radianti: più del vero (0,0046), per leggerlo sul telefono
const float RAGGIO_LUNA = 0.0170;
const vec3 LUNA_LUCE = vec3(0.744, 0.198, 0.638);    // da dove è illuminata la luna: gibbosa
const vec3 ASSE_LATTEA = vec3(0.566, 0.424, -0.707); // perpendicolare alla fascia della Via Lattea

float caso3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float rumore(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(caso3(i), caso3(i + vec3(1, 0, 0)), f.x), mix(caso3(i + vec3(0, 1, 0)), caso3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(caso3(i + vec3(0, 0, 1)), caso3(i + vec3(1, 0, 1)), f.x), mix(caso3(i + vec3(0, 1, 1)), caso3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float sfumato(vec3 p) {
	return rumore(p) * 0.57 + rumore(p * 2.13) * 0.29 + rumore(p * 4.37) * 0.14;
}

// un punto di luce per cella di una griglia 3D: `scala` fissa quante sono. `punto_schermo` è l'angolo di un pixel: una
// stella più piccola di un pixel e mezzo l'antialias temporale la cancella, quindi si allarga e si attenua un po'
vec3 stelle(vec3 d, float scala, float quante, float grandezza, float punto_schermo) {
	vec3 cella = floor(d * scala);
	float h = caso3(cella);
	if (h > quante) {
		return vec3(0.0);
	}
	vec3 dove = cella + 0.25 + 0.5 * vec3(caso3(cella + 17.0), caso3(cella + 31.0), caso3(cella + 47.0));
	float dist = length(d - normalize(dove)) * scala;
	float m = caso3(cella + 5.0);
	float raggio = max(grandezza, 1.05 * punto_schermo * scala);
	// poche brillanti e tante appena visibili, col centro a punta: tutte forti e piatte sembravano fiocchi di neve
	float m2 = m * m;
	float punto = smoothstep(raggio, 0.0, dist);
	punto *= punto * (0.07 + 0.30 * m2 + 1.9 * m2 * m2 * m2 * m2) * (grandezza / raggio);
	punto *= 0.82 + 0.18 * sin(tempo_mondo * (1.5 + 3.0 * m) + h * 900.0);
	return mix(vec3(1.0, 0.82, 0.62), vec3(0.66, 0.79, 1.0), caso3(cella + 61.0)) * punto;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = cielo_colore(d);
	float sereno = 1.0 - smoothstep(0.40, 0.82, copertura);

	// cielo coperto: solo una grana larga di chiari e scuri (le nuvole vere sono di un altro componente)
	float velo = smoothstep(0.45, 0.9, copertura);
	if (velo > 0.0 && d.y > 0.0) {
		vec3 p = vec3(d.xz / (d.y + 0.16) * 1.3, tempo_mondo * 0.004);
		p.xy += vento * tempo_mondo * 0.0012;
		float n = sfumato(p);
		c *= mix(1.0, 0.30 + 1.40 * n, velo * smoothstep(0.0, 0.18, d.y) * (0.40 + 0.50 * tempesta));
	}
	// sotto l'orizzonte: il riflesso del mare, più scuro (dà la luce dal basso ai modelli). Comincia sotto l'orizzonte
	// vero visto da alta quota (a 6.500 m sta 2,6 gradi giù), dove il mare deve avere il colore del cielo
	c *= mix(vec3(1.0), vec3(0.34, 0.46, 0.55), smoothstep(-0.05, -0.30, d.y));

	if (!AT_CUBEMAP_PASS) {
		vec3 sole = aria_sole_vero();
		float cs = dot(d, sole);
		float orizzonte = smoothstep(-0.004, 0.002, d.y);
		if (cs > 0.9) {
			float ang = acos(min(cs, 1.0));
			float r = ang / RAGGIO_SOLE;
			// cuore pieno e orlo che si scioglie nell'alone: mai una palla dai bordi netti
			float disco = smoothstep(1.45, 0.45, r);
			vec3 alone = disco_sole * (0.090 * exp(-ang * 48.0) + 0.014 * exp(-ang * 12.0));
			c += (disco_sole * disco + alone) * sereno * orizzonte * (1.0 - buio);
		}
		if (buio > 0.0) {
			float notte = smoothstep(0.25, 0.9, buio) * sereno;
			// Via Lattea: fascia sfumata con le nubi di polvere scure
			float fascia = dot(d, ASSE_LATTEA);
			float banda = exp(-fascia * fascia * 22.0);
			float nubi = sfumato(d * 7.0);
			float polvere = smoothstep(0.42, 0.70, sfumato(d * 13.0 + 40.0)) * exp(-fascia * fascia * 90.0);
			float alto = smoothstep(0.015, 0.22, d.y);
			// stelle e Via Lattea si spengono prima che il sole spunti
			float scuro = 1.0 - smoothstep(-0.10, -0.01, sole.y);
			c += vec3(0.020, 0.024, 0.036) * scuro * banda * (0.25 + 1.5 * nubi * nubi) * (1.0 - 0.75 * polvere) * notte * alto;
			float px = length(fwidth(d));
			c += (stelle(d, 170.0, 0.026, 0.26, px) * 0.85 + stelle(d, 330.0, 0.014 + 0.10 * banda, 0.40, px) * 0.18) * notte * alto * scuro;

			// la luna, con la fase, i «mari» scuri e il chiarore intorno
			float cl = dot(d, ARIA_LUNA);
			if (cl > 0.96) {
				vec3 destra = normalize(cross(ARIA_LUNA, vec3(0.0, 1.0, 0.0)));
				vec3 su = cross(destra, ARIA_LUNA);
				vec2 p = vec2(dot(d, destra), dot(d, su)) / RAGGIO_LUNA;
				float r = length(p);
				float ang = acos(min(cl, 1.0));
				c += vec3(0.20, 0.27, 0.40) * (0.09 * exp(-ang * 55.0) + 0.012 * exp(-ang * 9.0)) * buio * sereno;
				if (r < 1.05) {
					vec3 n = vec3(p, sqrt(max(1.0 - r * r, 0.0)));
					float lume = smoothstep(-0.04, 0.30, dot(n, LUNA_LUCE));
					float mari = smoothstep(0.42, 0.72, sfumato(n * 2.6 + 3.0));
					float grana = 0.86 + 0.28 * rumore(n * 11.0);
					vec3 luna = vec3(0.93, 0.94, 0.90) * (1.0 - 0.42 * mari) * grana * (0.012 + 1.35 * lume * (0.65 + 0.35 * n.z));
					c = mix(c, luna, smoothstep(1.03, 0.94, r) * notte * orizzonte);
				}
			}
		}
	}
	float trema = 0.0;
#ifdef NEL_BROWSER
	// a 8 bit la sfumatura del cielo fa fasce: un tremolio fermo di un livello, diverso da punto a punto e uguale a ogni fotogramma
	if (!AT_CUBEMAP_PASS) {
		trema = (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * (1.6 / 255.0);
	}
#endif
	COLOR = al_motore(AT_CUBEMAP_PASS ? c : gradazione(c)) + vec3(trema);
}
