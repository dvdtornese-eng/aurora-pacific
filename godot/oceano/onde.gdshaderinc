// Onde cotte: lettura degli spostamenti e delle pendenze, uguale in dati_onde.gd (per le navi) e nello shader di prova.
global uniform sampler2D fondale_mappa : repeat_disable, filter_linear;
global uniform vec4 fondale_rettangolo;
global uniform vec2 fondale_quote;
// il fondale delle isole attorno alla mappa (Isole.fondale_largo): si legge solo fuori da quello sopra. Spento = rettangolo zero
uniform sampler2D fondale_largo : repeat_disable, filter_linear, hint_default_black;
uniform vec4 fondale_largo_rettangolo;
// il fondale fitto presso le isole dove si vola basso: quattro riquadri di 384 punti, in fondo alla stessa immagine (Isole._fondale_suo).
// Non è un'immagine a parte perché il mare ne può leggere 12 in tutto: con la tredicesima, su Mac e iPhone il cielo diventava nero
// (lo controlla strumenti/controlla-struttura.mjs). Spento = largo zero
uniform vec4 fondale_vicino_rettangoli[4];

const float FOTOGRAMMI = 32.0;
const float TEXEL_SPOST = 64.0;            // texel per lato delle texture di spostamento
const float FINE_ONDE_MEDIE_DA = 120.0;    // le onde medie spostano la maglia solo vicino
const float FINE_ONDE_MEDIE_A = 360.0;

uniform sampler2DArray spost0 : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray spost1 : filter_linear_mipmap, repeat_enable;
uniform vec3 onde_lato;
uniform vec3 onde_periodo;
uniform vec2 raggio_calmo;
uniform vec2 raggio_agitato;
uniform float maglia_passo = 1.0;          // passo più fitto della maglia (m)
uniform float maglia_m = 32.0;             // mezze celle per anello
uniform float maglia_raggio = 1900.0;      // oltre non ci sono onde nella maglia (m)

// metà della portata della distanza dalla riva nel canale G (come FONDALE_RIVA in isole/cuoci/rumore.py)
const float FONDALE_RIVA = 128.0;

// il riquadro grande sta in cima all'immagine ed è quadrato
vec4 leggi_fondale_largo(vec2 uv) {
	vec2 lati = vec2(textureSize(fondale_largo, 0));
	uv.y = min(uv.y, 1.0 - 0.5 / lati.x) * lati.x / lati.y;
	return textureLod(fondale_largo, uv, 0.0);
}

// quota del suolo (m, negativa sott'acqua), distanza dalla costa (m, senza segno), corallo
// (w = quanto mare aperto ha davanti, 0..1: un porto resta basso; fuori mappa è oceano)
vec4 leggi_fondale_e_apertura(vec2 xz) {
	vec2 uv = (xz - fondale_rettangolo.xy) / fondale_rettangolo.zw;
	vec4 t;
	if (uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		uv = (xz - fondale_largo_rettangolo.xy) / max(fondale_largo_rettangolo.zw, vec2(1.0));
		if (fondale_largo_rettangolo.z <= 0.0 || uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
			return vec4(-1000.0, FONDALE_RIVA, 0.0, 1.0);
		}
		t = leggi_fondale_largo(uv);
	} else {
		t = textureLod(fondale_mappa, uv, 0.0);
		// il bassofondo di un'isola appena fuori dal riquadro continua anche dentro: vince il fondale più alto. Solo lungo il bordo ovest
		if (fondale_largo_rettangolo.z > 0.0 && xz.x < fondale_rettangolo.x + 700.0) {
			vec4 l = leggi_fondale_largo((xz - fondale_largo_rettangolo.xy) / fondale_largo_rettangolo.zw);
			if (l.r > t.r) {
				t = l;
			}
		}
	}
	// presso le isole nuove la riva si legge fitta; dentro il riquadro di Midway vince il fondale più alto dei due
	bool dentro_mappa = all(greaterThan(xz, fondale_rettangolo.xy)) && all(lessThan(xz, fondale_rettangolo.xy + fondale_rettangolo.zw));
	for (int i = 0; i < 4; i++) {
		vec4 r = fondale_vicino_rettangoli[i];
		if (r.z > 0.0 && all(greaterThan(xz, r.xy)) && all(lessThan(xz, r.xy + r.zw))) {
			vec2 u = clamp((xz - r.xy) / r.zw, vec2(0.5 / 384.0), vec2(1.0 - 0.5 / 384.0));
			vec2 lati = vec2(textureSize(fondale_largo, 0));
			vec4 v = textureLod(fondale_largo, (vec2(0.0, lati.y - 768.0) + (vec2(float(i % 2), float(i / 2)) + u) * 384.0) / lati, 0.0);
			if (!dentro_mappa || v.r > t.r) {
				t = v;
			}
		}
	}
	return vec4(mix(fondale_quote.x, fondale_quote.y, t.r), abs(t.g - 0.5) * 2.0 * FONDALE_RIVA, t.b, t.a);
}

vec3 leggi_fondale(vec2 xz) {
	return leggi_fondale_e_apertura(xz).xyz;
}

// ------------------------------------------------------------------ niente ripetizione (gemello di trama.gd)
// Le onde cotte sono tessere di 523, 89 e 17 m: ognuna si legge in un punto storto da un rumore fisso nel mondo che non
// si ripete (celle numerate con un hash, nessuna lettura di texture), e la schiuma si accende a chiazze
vec2 due_casi(uint k) {
	uint h = aria_hash(k);
	return vec2(float(h >> 16u), float(h & 65535u)) / 65536.0;
}

vec2 rumore2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	uvec2 c = uvec2(ivec2(i));
	uint k = c.x * 1597u + c.y * 51749u;
	return mix(mix(due_casi(k), due_casi(k + 1597u), f.x), mix(due_casi(k + 51749u), due_casi(k + 53346u), f.x), f.y);
}

// dove si legge la tessera lunga e dove le due corte
vec2 storto0(vec2 p) {
	return p + (rumore2(p / 620.0) - 0.5) * 150.0;
}

vec2 storto1(vec2 p) {
	return p + (rumore2(p / 190.0 + 31.7) - 0.5) * 48.0;
}

// quanto si accendono le creste qui: in media circa 1, a chiazze di decine di metri e zone di 1-3 km
float porta_schiuma(vec2 p) {
	float chiazza = rumore2(p / 61.0 + 7.3).x;
	float zona = rumore2(p / 1700.0 + 3.1).y;
	return smoothstep(0.36, 0.66, chiazza) * 2.0 * mix(0.35, 1.45, smoothstep(0.25, 0.75, zona));
}

// indici dei due fotogrammi vicini e quanto pesa il secondo
vec3 fotogramma(float periodo) {
	float f = fract(tempo_mondo / periodo) * FOTOGRAMMI;
	float a = mod(floor(f), FOTOGRAMMI);
	return vec3(a, mod(a + 1.0, FOTOGRAMMI), fract(f));
}

// (dx, altezza, dz) di una cascata nei due stati del mare
vec3 spostamento(sampler2DArray t, vec2 p, float lato, float periodo, float r_calmo, float r_agitato, float mip) {
	vec3 f = fotogramma(periodo);
	vec2 uv = p / lato;
	vec3 somma = vec3(0.0);
	if (tempesta < 0.999) {
		vec3 a = mix(textureLod(t, vec3(uv, f.x), mip).rgb, textureLod(t, vec3(uv, f.y), mip).rgb, f.z);
		somma += (a * 255.0 - 128.0) / 127.0 * r_calmo * (1.0 - tempesta);
	}
	if (tempesta > 0.001) {
		vec3 a = mix(textureLod(t, vec3(uv, f.x + FOTOGRAMMI), mip).rgb, textureLod(t, vec3(uv, f.y + FOTOGRAMMI), mip).rgb, f.z);
		somma += (a * 255.0 - 128.0) / 127.0 * r_agitato * tempesta;
	}
	return somma;
}

// quanto restano alte le onde lunghe e medie: si spengono sul basso fondale e, con la distanza, nella maglia rada
vec2 ampiezze(float prof, float dist) {
	float lunghe = smoothstep(0.5, 14.0, prof) * (1.0 - smoothstep(maglia_raggio * 0.5, maglia_raggio * 0.92, dist));
	float medie = mix(0.12, 1.0, smoothstep(0.3, 9.0, prof)) * (1.0 - smoothstep(FINE_ONDE_MEDIE_DA, FINE_ONDE_MEDIE_A, dist));
	return vec2(lunghe, medie);
}

// lo spostamento totale della superficie nel punto p (non spostato), visto da `dist` metri
vec3 onda_totale(vec2 p, float dist, vec2 amp) {
	float passo = max(maglia_passo, dist / (maglia_m * 0.75));
	vec3 s = vec3(0.0);
	if (amp.x > 0.0) {
		float mip = log2(max(1.0, passo / (onde_lato.x / TEXEL_SPOST)));
		s += spostamento(spost0, storto0(p), onde_lato.x, onde_periodo.x, raggio_calmo.x, raggio_agitato.x, mip) * amp.x;
	}
	if (amp.y > 0.0) {
		float mip = log2(max(1.0, passo / (onde_lato.y / TEXEL_SPOST)));
		s += spostamento(spost1, storto1(p), onde_lato.y, onde_periodo.y, raggio_calmo.y, raggio_agitato.y, mip) * amp.y;
	}
	return s;
}
