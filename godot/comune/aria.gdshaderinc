// Aurora Pacific 3D: l'aria. Un posto solo per il colore del cielo, l'aria tra la camera e un punto (prospettiva aerea) e
// l'ombra delle nuvole: lo includono mare, terreno, nuvole ed effetti, così orizzonte, foschia e riflessi combaciano sempre.
//
//   #include "res://comune/aria.gdshaderinc"
//   FOG = aria_verso(posizione_mondo, CAMERA_POSITION_WORLD);     // nei materiali: sostituisce la nebbia di Godot
//
// Il colore del cielo sereno viene da una tabella cotta in anticipo (cielo/cuoci/atmosfera.py, metodo di Hillaire 2020:
// Rayleigh, Mie, ozono e dispersione multipla) che il componente `cielo/` mette in `cielo_lut`: una lettura per direzione.
// Senza il componente `cielo` (tabella vuota) resta un cielo a gradiente di ripiego. Il lampo dei fulmini sta qui,
// calcolato dal solo `tempo_mondo`, così cielo, mare e foschia si accendono insieme.
#ifndef ARIA_INCLUSA
#define ARIA_INCLUSA

#include "res://comune/colore.gdshaderinc"

global uniform vec3 origine;             // dove sta nella simulazione lo zero della scena: posizione vera = scena + origine
global uniform vec3 sole_dir;
global uniform vec3 sole_colore;        // luce diretta del sole (lineare, già con la forza), dopo l'atmosfera
global uniform float ora_giorno;
global uniform vec2 sole_verso;         // da che parte sta il sole vero sul piano (x, z), anche sotto l'orizzonte
global uniform float buio;              // 0 giorno, 1 notte
global uniform float tempesta;          // 0 calmo, 1 temporale
global uniform float copertura;         // quanto cielo è coperto, 0..1
global uniform vec2 vento;              // metri al secondo, (x, z)
global uniform float tempo_mondo;       // secondi
global uniform float nebbia_densita;    // 1 = aria limpida dei tropici
global uniform sampler3D cielo_lut : repeat_disable, filter_linear;      // vedi cielo/cuoci/atmosfera.py
global uniform sampler2D nuvole_ombra : repeat_disable, filter_linear;   // R: quanto sole passa (1 = tutto)
global uniform vec4 nuvole_ombra_rettangolo;                             // x0, z0, largo, lungo

// forma della tabella: le stesse costanti stanno in cielo/cuoci/atmosfera.py
#define ARIA_LUT_DIM vec3(64.0, 64.0, 32.0)
const float ARIA_DENSITA = 4.5e-5;      // estinzione per metro al livello del mare (cielo.gd usa gli stessi due numeri)
const float ARIA_DALL_ALTO = 0.62;       // quota della densità vista da 4800 m in su, con il bel tempo
const float ARIA_LIMPIDA = 0.6;         // quota della densità nei primi chilometri, con il bel tempo
const vec3 ARIA_ORIZZONTE = vec3(0.62, 0.76, 0.89);   // l'orizzonte col sole alto: azzurro caldo, non latte
const vec3 ARIA_VICINA = vec3(0.74, 0.87, 1.05);        // l'aria dei primi chilometri: più azzurra, mai bianca
const float ARIA_SOLE_A0 = -0.890601;   // atan(4 · sin(-18°))
const float ARIA_SOLE_A1 = 1.325818;    // atan(4)
// la luna sta sempre lì (come Mondo.LUNA)
const vec3 ARIA_LUNA = vec3(0.6203, 0.6203, 0.4802);
const vec3 ARIA_LUNA_TINTA = vec3(0.034, 0.044, 0.068);    // il cielo di luna è lo stesso cielo, fioco e freddo
const vec3 ARIA_NOTTE_FONDO = vec3(0.0022, 0.0042, 0.0100);

// ------------------------------------------------------------------ la gradazione
// «Kodachrome in movimento» (docs/art-direction/): nel browser non c'è la LUT, quindi ogni materiale passa da qui il suo colore
// FINITO (lineare, aria compresa), subito prima della curva dello schermo. Mai su un ALBEDO illuminato. Fuori dal browser non
// fa niente: lì ci pensa la LUT del cielo, e non va data due volte. Solo aritmetica. Di notte e in tempesta si fa da parte.
const float GRADA_PERNO = 0.36;         // il grigio di mezzo (lineare) che il contrasto lascia dov'è
const float GRADA_CONTRASTO = 0.23;     // sotto il perno più scuro (mare, ombre), sopra appena più chiaro
const float GRADA_FONDO = 0.065;        // chi è già scuro non scende sotto questa luce (canale più alto): il mare fondo non diventa nero
const float GRADA_COLORE = 1.38;        // saturazione dei colori smorti; chi è già carico (laguna, mare) ne prende poca
const vec3 GRADA_OMBRA = vec3(0.88, 0.98, 1.10);     // ombre fredde
const vec3 GRADA_LUCE = vec3(1.13, 1.01, 0.84);      // luci calde, ma non sul blu di mare e cielo
const vec3 GRADA_BLU_FONDO = vec3(1.08, 0.98, 0.93);  // l'acqua fonda: blu di Prussia, non blu elettrico

vec3 gradazione(vec3 c) {
#ifdef NEL_BROWSER
	c = max(c, vec3(0.0));
	float suo = max(max(c.r, c.g), c.b);
	float quanto = 1.0 - 0.75 * max(buio, tempesta);
	float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
	// contrasto a S: la spalla la fa già la curva dello schermo, qui i chiari si fermano presto e i bianchi non bruciano
	c *= pow((min(y, 0.55) + 0.03) / (GRADA_PERNO + 0.03), GRADA_CONTRASTO * quanto);
	y = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float alto = max(max(c.r, c.g), c.b);
	float carico = (alto - min(min(c.r, c.g), c.b)) / (alto + 1e-4);
	c = max(mix(vec3(y), c, 1.0 + (GRADA_COLORE - 1.0) * (1.0 - 0.85 * carico) * quanto), vec3(0.0));
	// quanto è blu (mare, cielo) e quanto è verde (giungla, erba): il caldo va alle luci che non sono blu
	float blu = smoothstep(0.15, 0.6, (c.b - c.r) / (c.b + 1e-4));
	float verde = clamp((c.g - max(c.r, c.b)) / (c.g + 1e-4) * 2.0, 0.0, 1.0);
	c.r *= 1.0 + 0.30 * verde * quanto;
	float chiaro = y / (y + 0.14);
	// sul blu già pieno del mare l'ombra non aggiunge altro blu: lo fa solo più cupo
	c *= mix(vec3(1.0), mix(mix(GRADA_OMBRA, GRADA_BLU_FONDO, blu), mix(GRADA_LUCE, vec3(1.0), blu), chiaro), quanto);
	c *= max(1.0, min(suo, GRADA_FONDO) / max(max(max(c.r, c.g), c.b), 1e-5));
#endif
	return c;
}

// ------------------------------------------------------------------ il sole vero
// Di notte `sole_dir` passa alla luna: il cielo invece deve seguire il sole che tramonta sotto l'orizzonte.
vec3 aria_sole_vero() {
	if (ora_giorno >= 6.0 && ora_giorno <= 18.0) {
		return sole_dir;
	}
	bool sera = ora_giorno > 12.0;
	float gradi = max(8.5 - (sera ? ora_giorno - 18.0 : 6.0 - ora_giorno) * 11.3, -18.0);
	float a = radians(gradi);
	return vec3(sole_verso.x * cos(a), sin(a), sole_verso.y * cos(a));
}

// una lettura della tabella: altezza del sole (seno), coseno dell'angolo orizzontale dal sole, altezza dello sguardo
vec3 aria_tabella(float seno_sole, float cos_az, float h) {
	vec3 u = vec3(
		sqrt(acos(clamp(cos_az, -1.0, 1.0)) / PI),
		sqrt(asin(clamp(h, 0.0, 1.0)) * (2.0 / PI)),
		clamp((atan(4.0 * seno_sole) - ARIA_SOLE_A0) / (ARIA_SOLE_A1 - ARIA_SOLE_A0), 0.0, 1.0));
	return textureLod(cielo_lut, (u * (ARIA_LUT_DIM - 1.0) + 0.5) / ARIA_LUT_DIM, 0.0).rgb;
}

// ------------------------------------------------------------------ i fulmini (gemelli di cielo/fulmini.gd)
uint aria_hash(uint x) {
	x = x * 747796405u + 2891336453u;
	uint w = ((x >> ((x >> 28u) + 4u)) ^ x) * 277803737u;
	return (w >> 22u) ^ w;
}

float aria_caso(int n, int k) {
	return float(aria_hash(uint(n) * 97u + uint(k)) >> 8u) / 16777216.0;
}

// x = luce del lampo (0..1), yz = verso il fulmine sul piano (x, z), w = quanto dista in metri
vec4 aria_fulmine() {
	if (tempesta < 0.55) {
		return vec4(0.0);
	}
	int n = int(floor(tempo_mondo / 4.0));
	if (aria_caso(n, 0) > 0.8 * smoothstep(0.55, 1.0, tempesta)) {
		return vec4(0.0);
	}
	float t0 = float(n) * 4.0 + 0.2 + aria_caso(n, 1) * 2.8;
	float luce = 0.0;
	for (int k = 0; k < 3; k++) {
		if (k > 0 && aria_caso(n, 2 + k) > 0.6) {
			continue;
		}
		float dt = tempo_mondo - t0 - float(k) * (0.09 + aria_caso(n, 5 + k) * 0.12);
		if (dt >= 0.0) {
			luce = max(luce, (k == 0 ? 1.0 : 0.7) * exp(-dt * 11.0));
		}
	}
	float a = aria_caso(n, 8) * TAU;
	return vec4(luce, cos(a), sin(a), 1500.0 + aria_caso(n, 9) * 5000.0);
}

// ripiego senza tabella (componente `cielo` non montato)
vec3 aria_ripiego(vec3 dir) {
	float h = clamp(dir.y, 0.0, 1.0);
	vec3 zenit = mix(vec3(0.07, 0.20, 0.48), vec3(0.002, 0.004, 0.012), buio);
	vec3 orizzonte = mix(vec3(0.50, 0.66, 0.78), vec3(0.010, 0.014, 0.028), buio);
	return mix(orizzonte, zenit, 1.0 - pow(1.0 - h, 4.0));
}

// colore del cielo (lineare, senza disco del sole) in una direzione unitaria
vec3 cielo_colore(vec3 dir) {
	float h = clamp(dir.y, 0.0, 1.0);
	vec2 piano = normalize(dir.xz + vec2(1e-5, 0.0));
	vec3 sole = aria_sole_vero();
	vec3 c;
	if (textureSize(cielo_lut, 0).x < 32) {
		c = aria_ripiego(dir);
	} else {
		c = vec3(0.0);
		if (sole.y > -0.19) {
			c = aria_tabella(sole.y, dot(piano, normalize(sole.xz + vec2(1e-5, 0.0))), h);
		}
		if (buio > 0.0) {
			vec3 luna = aria_tabella(ARIA_LUNA.y, dot(piano, normalize(ARIA_LUNA.xz)), h);
			c += (luna * ARIA_LUNA_TINTA + ARIA_NOTTE_FONDO) * buio;
		}
	}
	// col sole alto la tabella fa un orizzonte quasi bianco, più chiaro delle nuvole: fino a una ventina di gradi lo si
	// porta a un azzurro caldo (vale per cielo, foschia e riflessi insieme). All'alba, al tramonto e di notte non tocca
	float raso = 1.0 - smoothstep(0.0, 0.36, h);
	c *= mix(vec3(1.0), ARIA_ORIZZONTE, raso * raso * smoothstep(0.25, 0.60, sole.y));
	// cielo coperto: il grigio prende il posto del sereno (colori del gioco attuale)
	float velo = smoothstep(0.45, 0.9, copertura);
	if (velo > 0.0) {
		float basso = (1.0 - h) * (1.0 - h) * (1.0 - h);
		vec3 grigio = mix(mix(vec3(0.085, 0.115, 0.145), vec3(0.026, 0.038, 0.052), tempesta),
				mix(vec3(0.300, 0.340, 0.368), vec3(0.180, 0.215, 0.240), tempesta), basso);
		// sotto il temporale l'orizzonte è a fasce: scrosci lontani più scuri e squarci più chiari, contro cui le sagome
		// si leggono. Dipende solo dalla direzione, così cielo, riflessi e foschia restano d'accordo
		if (tempesta > 0.0) {
			float x = (atan(piano.y, piano.x) / TAU + 0.5) * 40.0 + tempo_mondo * 0.004;
			int i = int(floor(x));
			float n = mix(aria_caso(i % 40, 31), aria_caso((i + 1) % 40, 31), smoothstep(0.0, 1.0, fract(x)));
			grigio *= 1.0 + (n - 0.5) * 0.95 * tempesta * (1.0 - smoothstep(0.02, 0.16, h));
		}
		float giorno = smoothstep(-0.14, 0.35, sole.y);
		// sotto il coperto resta un po' del colore del momento (caldo verso il sole basso)
		grigio = mix(grigio * vec3(0.012, 0.016, 0.028) / 0.02, grigio, giorno) + c * 0.06;
		c = mix(c, grigio, velo);
	}
	vec4 f = aria_fulmine();
	if (f.x > 0.0) {
		float verso = max(dot(piano, f.yz), 0.0);
		c += vec3(0.30, 0.37, 0.56) * f.x * (0.30 + 0.60 * verso * verso * verso * verso * (1.0 - h));
	}
	return c;
}

// luce che arriva dal cielo su una superficie con questa normale (per materiali senza luce di Godot, es. nuvole e fumo)
vec3 luce_cielo(vec3 normale) {
	vec3 sole = aria_sole_vero();
	vec2 lato = normalize(vec2(-sole.z, sole.x) + vec2(1e-5, 0.0));     // di fianco al sole: la media dell'orizzonte
	vec3 alto = cielo_colore(vec3(0.0, 1.0, 0.0));
	vec3 basso = cielo_colore(vec3(lato.x * 0.94, 0.34, lato.y * 0.94));
	return mix(basso * 0.30, alto * 0.45 + basso * 0.38, normale.y * 0.5 + 0.5) + vec3(0.002, 0.003, 0.006) * buio;
}

// come aria_verso, ma l'aria copre almeno `minimo` (0..1). La usa il mare lontano: quando copre tutto, il colore è
// quello del cielo sull'orizzonte nella stessa direzione (tinta compresa), così fra mare e cielo non resta nessun bordo
vec4 aria_coperta(vec3 punto, vec3 camera, float minimo) {
	vec3 v = punto - camera;
	float d = length(v);
	vec3 dir = v / max(d, 0.001);
	// densità che cala con la quota (scala 1800 m), integrata lungo il raggio
	float k = 1.0 / 1800.0, dy = dir.y * d * k;
	float medio = exp(-max(camera.y, 0.0) * k) * (abs(dy) > 1e-3 ? (1.0 - exp(-dy)) / dy : 1.0);
	// con il bel tempo i primi chilometri sono più limpidi (i colori di isole e navi non si devono lavare); da 35 km in
	// poi la densità è piena, così l'orizzonte resta fuso col cielo
	float limpido = mix(mix(ARIA_LIMPIDA, 1.0, tempesta), 1.0, smoothstep(6000.0, 35000.0, d));
	// dall'alto si guarda attraverso aria più asciutta: a 5000 m le isole non devono sbiadire nel bianco
	float alta = mix(mix(1.0, ARIA_DALL_ALTO, smoothstep(1800.0, 4800.0, camera.y)), 1.0, tempesta);
	float a = max(clamp(1.0 - exp(-d * medio * ARIA_DENSITA * limpido * alta * nebbia_densita), 0.0, 1.0), minimo);
	// da vicino si guarda un filo sopra l'orizzonte; dove l'aria copre tutto, il cielo che sta proprio lì
	vec3 verso = normalize(vec3(dir.x, max(dir.y, 0.015 * (1.0 - a)), dir.z));
	vec3 c = cielo_colore(verso);
	// con il sole basso pochi chilometri d'aria non sono arrossati né abbaglianti come l'orizzonte, che ne somma
	// centinaia: da vicino si usa quasi il colore di fianco al sole (una lettura in più), così i colori non si lavano.
	// Il colore lontano resta per un terzo solo verso il sole (dorato); alle spalle il rosa è roba dell'orizzonte
	vec3 sole = aria_sole_vero();
	float basso = (1.0 - smoothstep(0.35, 0.60, sole.y)) * smoothstep(-0.05, 0.05, sole.y) * (1.0 - smoothstep(0.45, 0.9, copertura));
	if (basso > 0.0 && textureSize(cielo_lut, 0).x >= 32) {
		float davanti = max(dot(normalize(dir.xz + vec2(1e-5, 0.0)), normalize(sole.xz + vec2(1e-5, 0.0))), 0.0);
		c = mix(c, mix(aria_tabella(sole.y, 0.0, verso.y), c, 0.35 * davanti), basso * (1.0 - a * a));
	}
	// a media distanza l'aria è più azzurra (Rayleigh), solo lontano prende il colore dell'orizzonte
	return vec4(c * mix(ARIA_VICINA, vec3(1.0), a), a);
}

// l'aria tra camera e punto: rgb = colore, a = quanto copre (da scrivere in FOG)
vec4 aria_verso(vec3 punto, vec3 camera) {
	return aria_coperta(punto, camera, 0.0);
}

// quanto sole arriva a terra in quel punto dopo le nuvole (1 = tutto)
float sole_tra_nuvole(vec3 punto) {
	vec2 p = punto.xz + origine.xz - sole_dir.xz / max(sole_dir.y, 0.15) * punto.y;
	vec2 uv = (p - nuvole_ombra_rettangolo.xy) / nuvole_ombra_rettangolo.zw;
	vec2 b = smoothstep(vec2(0.0), vec2(0.05), uv) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - uv);
	return mix(1.0, texture(nuvole_ombra, uv).r, b.x * b.y);
}

#ifdef NEL_BROWSER
// Quando il sole fa ombra, il renderer del browser porta sullo schermo il sole da una parte e tutto il resto (EMISSION, luce
// d'ambiente, FOG) dall'altra, e somma i due colori già pronti: 0,5 + 0,5 lì fa bianco, e ogni cosa esce slavata. Chi scrive
// light() mette quindi tutto nella luce del sole: `render_mode … fog_disabled`, EMISSION e FOG vuoti, il riempimento passato
// con un varying, e in light()   SPECULAR_LIGHT += luce_tutta(colore già illuminato, LIGHT, VIEW_MATRIX, riempimento, aria);
// Esempio: isole/pianta.gdshader. Le altre luci (lampi, fulmini, piste) si aggiungono e basta.
vec3 luce_tutta(vec3 illuminato, vec3 luce, mat4 vista, vec3 riempie, vec4 aria) {
	bool sole = dot(luce, mat3(vista) * sole_dir) > 0.9999;
	return sole ? gradazione(mix(illuminato + riempie, aria.rgb, aria.a)) : illuminato * (1.0 - aria.a);
}
#endif

#endif
