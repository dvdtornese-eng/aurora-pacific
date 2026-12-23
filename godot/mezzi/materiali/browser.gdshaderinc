// Aerei, navi, mezzi e ordigni nel browser (renderer Compatibility). Lì il sole con le ombre si somma al resto dopo la curva dello
// schermo e tutto esce slavato: vedi luce_tutta in comune/aria.gdshaderinc. Quindi il riempimento del cielo, i riflessi e l'aria
// passano da qui e si aggiungono nella luce del sole. Sugli altri renderer questo file non fa niente: lavora Godot.
//
//   #if CURRENT_RENDERER == RENDERER_COMPATIBILITY      (render_mode sta prima degli include: qui NEL_BROWSER non c'è ancora)
//   render_mode cull_back, ambient_light_disabled, fog_disabled;
//   #else …
//   #include "res://comune/aria.gdshaderinc"            lo shader deve avere `varying vec4 v_aria`, calcolata come sempre
//   #include "res://mezzi/materiali/browser.gdshaderinc"
//   vertex():    BROWSER_VERTICE(normale nel mondo)
//   fragment():  BROWSER_RIEMPI(quanto rilievo)         dopo ALBEDO, AO, ROUGHNESS, METALLIC e NORMAL_MAP, al posto di FOG
//                v_riempie.rgb += luce propria;         (lineare) al posto di EMISSION
//   light():     BROWSER_SOLE
// Vale all'aperto. In una sala chiusa (hangar) Vestito monta lo stesso shader senza questo ramo: vedi Vestito._al_chiuso.
// Controllo: prove/modelli/prova_vernice.gd. Taratura (confronto con Mobile): strumenti/modelli/tara_browser.sh
#ifndef BROWSER_INCLUSO
#define BROWSER_INCLUSO
// 1 sugli aerei, 0 su navi e mezzi (Vestito): metallo che brilla. Fuori dal ramo del browser: serve anche in hangar
uniform float lustro : hint_range(0.0, 2.0) = 1.0;
#ifdef NEL_BROWSER

// quanto il cielo di Godot (che lo campiona tutto) è più forte dei tre punti letti qui: tarato con strumenti/modelli/tara_browser.sh
const vec3 BROWSER_CIELO = vec3(3.0, 2.7, 2.1);
const float BROWSER_BASSO = 0.42;                        // col sole basso i tre punti cadono dove il cielo è più chiaro della media
const vec3 BROWSER_MARE = vec3(0.70, 0.85, 0.75);       // la luce che torna su dal mare: più di cielo.gdshader, che Godot sfuma col cielo
const float BROWSER_AO_SOLE = 0.15;    // quanto l'occlusione cotta scurisce anche il sole (come AO_LIGHT_AFFECT)

// i riflessi del sole sulla carlinga: quanto torna su vernice e su alluminio nudo
const float LUSTRO_VERNICE = 0.55;
const float LUSTRO_METALLO = 0.7; 
const float TETTO_VELO = 0.18;          // la parte larga schiarisce al più di tanto: le insegne si leggono sempre
// lo specchio del sole su un aereo: col sole basso davanti faceva bianche le ali intere. Si piega verso un tetto (luce lineare)
const float TETTO_SOLE_VERNICE = 0.12;
const float TETTO_SOLE_METALLO = 0.6;

varying vec3 v_asse;                    // l'asse della fusoliera, visto dalla camera
varying vec3 v_ala;                     // la verticale dell'aereo: ali e piani di coda guardano di là
varying vec3 v_pelle;                   // il punto sul modello, per le scaglie di lamiera

// rumore morbido a bassa spesa: le onde piccole della lamiera (con i seni venivano pallini in fila)
float browser_grana(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	vec4 c = fract(sin(vec4(0.0, 127.1, 311.7, 438.8) + dot(i, vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}

// Il punto a specchio vero, visto da dietro, sulla fusoliera non cade quasi mai: qui si toglie la parte lungo l'asse, così il
// riflesso scorre quando l'aereo vira. Due parti (23/12: «piccoli segni»): x un velo che schiarisce la lamiera in proporzione, così
// stelle e numeri restano; y la striscia stretta e i pochi lampi, gli unici che aggiungono luce bianca
vec2 browser_lampi(vec3 n, vec3 h, vec3 asse, vec3 ala, vec3 p, float metallo) {
	float nh = max(dot(n, normalize(h - asse * dot(h, asse))), 0.0);
	float grana = browser_grana(vec2(p.x * 1.9 + p.y * 2.7, p.z * 4.3) + nh * vec2(5.0, 8.0));
	float piatto = smoothstep(0.93, 0.995, abs(dot(n, ala)));   // sulle ali una fascia stretta le piglierebbe tutte insieme
	float velo = min(pow(nh, 60.0) * (0.15 + 0.2 * grana) * (1.0 - 0.7 * piatto), TETTO_VELO);
	float lampi = pow(nh, 220.0) * (0.4 + 0.8 * grana) * (1.0 - piatto) + smoothstep(0.86, 0.98, grana) * pow(nh, 40.0) * 1.0;
	return vec2(velo, lampi * mix(LUSTRO_VERNICE, LUSTRO_METALLO, metallo));
}

varying vec3 v_cielo_su;               // il cielo sopra e il mare sotto, per i riflessi
varying vec3 v_cielo_giu;
varying vec4 v_cielo_qui;              // rgb la luce del cielo su questo vertice, a = altezza della sua normale
varying vec4 v_riempie;                // da fragment() a light(): rgb riempimento, a occlusione

// la luce d'ambiente di cielo.gd: forza, e il fondo di colore fisso con il sole basso, di notte e nel temporale. Gli stessi numeri
vec3 browser_ambiente(vec3 cielo, bool riflesso) {
	float basso = 1.0 - smoothstep(8.0, 28.0, degrees(asin(clamp(aria_sole_vero().y, -1.0, 1.0))));
	float coperto = tempesta * (1.0 - buio);
	float forza = mix(mix(mix(0.62, 0.95, basso), 0.90, min(tempesta * 1.5, 1.0)), 1.1, buio) + 0.9 * aria_fulmine().x;
	cielo *= BROWSER_CIELO * mix(1.0, BROWSER_BASSO, basso * (1.0 - buio));
	if (riflesso) {
		return forza * cielo;
	}
	float quanto = mix(mix(mix(1.0, 0.62, basso), 0.62, coperto), 0.45, buio);
	vec3 fondo = mix(mix(vec3(0.0953, 0.1789, 0.4479), vec3(0.2332, 0.3672, 0.6724), basso * (1.0 - buio)), vec3(0.2747, 0.3419, 0.4479), coperto);
	return forza * mix(fondo, cielo, quanto);
}

// il cielo visto da una superficie con questa normale: metà volta e metà orizzonte in su, mare in giù, di lato un po' di tutto
vec4 browser_cielo(vec3 n, vec3 alto, vec3 intorno) {
	vec3 lato = cielo_colore(normalize(vec3(n.x, 0.0, n.z) + vec3(1e-4, 0.3, 0.0)));
	vec3 fianco = alto * 0.15 + lato * 0.35 + lato * BROWSER_MARE * 0.5;
	return vec4(browser_ambiente(n.y > 0.0 ? mix(fianco, (alto + intorno) * 0.5, n.y) : mix(fianco, intorno * BROWSER_MARE, -n.y), false), n.y);
}

// l'orizzonte in media: di fianco al sole e, per un terzo, dalla sua parte (al tramonto è lì che il cielo è caldo)
vec3 browser_intorno() {
	vec3 sole = aria_sole_vero();
	return mix(cielo_colore(normalize(vec3(-sole.z, 0.0, sole.x) + vec3(1e-5, 0.3, 0.0))), cielo_colore(normalize(vec3(sole.x, 0.0, sole.z) + vec3(1e-5, 0.3, 0.0))), 0.33);
}

// Lo zenit e l'orizzonte medio sono uguali per tutti i vertici del fotogramma: il processore li scrive in due puntini (Cielo, con
// mezzi/materiali/cielo_medio.gd) e a ogni vertice si risparmiano tre letture del cielo. Senza (immagine di ripiego 4x4: ferite,
// rottami, scritte, o niente cielo montato) si calcolano qui come prima
uniform sampler2D cielo_medio : hint_default_black, filter_nearest, repeat_disable;

vec3 browser_zenit() {
	if (textureSize(cielo_medio, 0).x == 2) {
		return texelFetch(cielo_medio, ivec2(0, 0), 0).rgb;
	}
	return cielo_colore(vec3(0.0, 1.0, 0.0));
}

vec3 browser_orizzonte() {
	if (textureSize(cielo_medio, 0).x == 2) {
		return texelFetch(cielo_medio, ivec2(1, 0), 0).rgb;
	}
	return browser_intorno();
}

// le varying si possono scrivere solo dentro vertex() e fragment(): queste sono macro
#define BROWSER_VERTICE(normale_mondo) \
	v_asse = normalize(mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0))); \
	v_ala = normalize(mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0))); \
	v_pelle = VERTEX; \
	v_cielo_su = browser_zenit(); \
	v_cielo_giu = browser_orizzonte(); \
	v_cielo_qui = browser_cielo(normalize(normale_mondo), v_cielo_su, v_cielo_giu); \
	v_cielo_su = browser_ambiente(mix(v_cielo_su, v_cielo_giu, 0.5), true); \
	v_cielo_giu = browser_ambiente(v_cielo_giu * BROWSER_MARE, true);

#define BROWSER_RIEMPI(rilievo_qui) \
	vec3 bn = vec3((NORMAL_MAP.xy * 2.0 - 1.0) * (rilievo_qui), 0.0); \
	bn.z = sqrt(max(1.0 - dot(bn.xy, bn.xy), 0.0)); \
	v_riempie = browser_riempi(da_foto(ALBEDO), AO, ROUGHNESS, METALLIC, normalize(TANGENT * bn.x + BINORMAL * bn.y + NORMAL * bn.z), VIEW, VIEW_MATRIX, v_cielo_su, v_cielo_giu, v_cielo_qui);

#define BROWSER_SOLE SPECULAR_LIGHT += browser_luce(ALBEDO, NORMAL, LIGHT, VIEW, ROUGHNESS, METALLIC, SPECULAR_AMOUNT, ATTENUATION * LIGHT_COLOR, VIEW_MATRIX, v_riempie, v_aria, v_asse, v_ala, v_pelle);

// riempimento e riflesso del cielo, come li farebbe Godot con la luce d'ambiente
vec4 browser_riempi(vec3 colore_vero, float ao, float ruvido, float metallo, vec3 n, vec3 verso, mat4 vista, vec3 cielo_su, vec3 cielo_giu, vec4 cielo_qui) {
	vec3 su = mat3(vista) * vec3(0.0, 1.0, 0.0);
	vec3 f0 = mix(vec3(0.04), colore_vero, metallo);
	vec4 r = ruvido * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	vec2 brdf = vec2(-1.04, 1.04) * (min(r.x * r.x, exp2(-9.28 * max(dot(n, verso), 0.0))) * r.x + r.y) + r.zw;
	vec3 specchio = f0 * brdf.x + brdf.y;
	// il rilievo della texture sposta la normale: più in su prende più cielo, più in giù più mare
	vec3 diffusa = max(cielo_qui.rgb + (cielo_su - cielo_giu) * 0.5 * (dot(n, su) - cielo_qui.a), vec3(0.0));
	vec3 riflessa = mix(cielo_giu, cielo_su, smoothstep(-0.7 - ruvido * 0.5, 0.2 + ruvido * 0.5, dot(reflect(-verso, n), su)));
	float quota = dot(reflect(-verso, n), su);
	float orizzonte = exp(-quota * quota * 30.0);
	riflessa *= mix(1.0, 0.85 + 0.25 * orizzonte - 0.15 * smoothstep(0.0, -0.45, quota), min(metallo * lustro, 1.0));
	riflessa += cielo_su * orizzonte * 0.05 * lustro * (1.0 - smoothstep(0.65, 0.95, ruvido));      // un filo anche sulla vernice
	return vec4((colore_vero * (1.0 - metallo) * diffusa + specchio * riflessa) * ao, ao);
}

// diffusa di Burley e riflesso GGX, gli stessi conti di Godot
vec3 browser_luce(vec3 colore_vero, vec3 n, vec3 l, vec3 v, float ruvido, float metallo, float quanto_specchio, vec3 arriva, mat4 vista, vec4 riempie, vec4 aria, vec3 asse, vec3 ala, vec3 pelle) {
	float nl = clamp(dot(n, l), 0.0, 1.0), nv = max(abs(dot(n, v)), 1e-4);
	vec3 h = normalize(v + l);
	float nh = clamp(dot(n, h), 0.0, 1.0), lh = clamp(dot(l, h), 0.0, 1.0);
	float f90 = 2.0 * lh * lh * ruvido - 0.5;
	float burley = (1.0 + f90 * pow(1.0 - nv, 5.0)) * (1.0 + f90 * pow(1.0 - nl, 5.0)) / PI;
	float a = ruvido * ruvido, k = nh * a;
	float g = a / max(1.0 - nh * nh + k * k, 1e-6);
	float d = g * g / PI;
	float vis = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-4);
	vec3 f0 = mix(vec3(0.04), colore_vero, metallo);
	vec3 f = f0 + (clamp(50.0 * f0.g, metallo, 1.0) - f0) * pow(1.0 - lh, 5.0);
	vec3 specchio_sole = min(d * vis, 8.0) * f * quanto_specchio * nl * arriva;
	specchio_sole /= 1.0 + min(lustro, 1.0) * dot(specchio_sole, vec3(0.21, 0.72, 0.07)) / mix(TETTO_SOLE_VERNICE, TETTO_SOLE_METALLO, metallo);
	vec3 luce = colore_vero * (1.0 - metallo) * burley * nl * arriva + specchio_sole;
	// solo dove il sole arriva (in ombra niente), mai di notte; gomme, tela e nero opaco non luccicano
	vec2 lampi = browser_lampi(n, h, asse, ala, pelle, metallo);
	float quanto = lustro * smoothstep(0.0, 0.25, nl) * riempie.a
			* (1.0 - smoothstep(0.65, 0.95, ruvido)) * (1.0 - buio);
	luce *= 1.0 + lampi.x * quanto * clamp(1.0 - dot(luce, vec3(0.21, 0.72, 0.07)), 0.0, 1.0);      // niente velo dove è già chiaro
	luce += mix(vec3(1.0), colore_vero, metallo * 0.45) * lampi.y * quanto * arriva;
	return luce_tutta(luce * mix(1.0, riempie.a, BROWSER_AO_SOLE), l, vista, riempie.rgb, aria);
}
#endif
#endif
