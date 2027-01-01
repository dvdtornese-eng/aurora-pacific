// Una nuvola intera come cartello rivolto alla camera. L'atlante ha 16 forme viste di lato, da 32 gradi e dall'alto,
// ognuna con la luce da 6 direzioni: si sfuma fra le due viste più vicine a come la si guarda e il sole di ogni ora
// accende il lato giusto. Il cartello è un poligono di otto punti attorno al disegno (atlante_contorni.json, cuoci.py):
// niente angoli vuoti da ridisegnare. Letture di texture per punto: 2-3 lontano, al più 7 da vicino.
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;      // vedi comune/colore.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://nuvole/luce.gdshaderinc"

uniform sampler2D luci_a : filter_linear_mipmap, repeat_disable;   // destra, sinistra, sopra, copertura
uniform sampler2D luci_b : filter_linear_mipmap, repeat_disable;   // davanti, dietro, cielo visibile, sotto
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;    // grana, grana fine, strappi, bolle (sagome.gd)

// per forma e vista quattro numeri alla volta: riquadro della cella; sinistra, destra, sotto, sopra; punti del lato di
// sotto e di destra; punti del lato di sopra e di sinistra. In coordinate della vista (-1..1 = tutta la nuvola)
uniform vec4 contorni[192];
// lontano si legge solo luci_a: davanti, dietro, sotto e cielo si indovinano (coefficienti di cuoci.py)
uniform vec3 stima_dietro;
uniform vec3 stima_sotto;
uniform vec3 stima_cielo;

uniform float strato = 0.0;                                        // coperto basso del maltempo (il piano a 1150 m)
uniform vec2 sgombro = vec2(0.0);                                  // da quanto a quanto compaiono: meteo.gd (0 = dappertutto)

const vec2 ATLANTE = vec2(2048.0, 1024.0);
const float QUOTA_BASE = 650.0;
const float ORIZZONTE = 52000.0;           // le stesse misure di sagome.gd
const float LONTANO_PICCOLE = 22000.0;
const float PICCOLO = 0.005;
const float CURVATURA = 2.6;
// entro tanti raggi la nuvola si disegna in due fogli, uno davanti al centro: chi ci entra sparisce per gradi
const vec2 DUE_FOGLI = vec2(1.25, 2.0);
const float FOGLIO_AVANTI = 0.6;           // di quanti raggi sta davanti il primo foglio
const vec2 LUCI_PIENE = vec2(3.5, 6.0);    // entro tanti raggi si legge anche la seconda tavola

varying vec4 uvs;               // coordinate dentro le due viste (xy la prima, zw la seconda)
varying vec4 posto;             // xy sul cartello (raggi e mezze altezze), z = altezza nella nuvola, w = altezza nel mondo
varying vec4 grana;             // xy coordinate del rumore, z quanto sfilacciare (sottovento e in basso), w verso il sole
varying flat vec4 celle;        // angolo della cella nell'atlante: prima vista (xy), seconda (zw)
varying flat vec4 modo;         // quanta seconda vista, opacità, velo (nuvole piccole), vicinanza
varying flat vec4 lontano;      // distanza del centro, mezza profondità, controluce, quanto si legge la seconda tavola
varying flat vec4 misure;       // altezza delle due celle (la prima col segno dello specchio), foglio davanti, quanto sono due
varying flat vec3 sole_qui;     // la luce nel riferimento del cartello (destra come nell'atlante, su, verso chi guarda)
varying flat vec4 diretta;      // rgb luce del sole; a = la base piatta si taglia (0 guardandola da sotto: ventre tondo)
varying flat vec3 alto;
varying flat vec3 basso;
varying flat vec3 pavimento;    // mai più scura di così (crepuscolo e notte)
varying flat float accanto;     // vicinanza, anche delle velate
varying flat vec4 aria;
varying flat vec4 incandescente;   // rgb oro dell'orlo, a = quanto il sole è basso

// il poligono di una vista portato sul cartello: scala e spostamento in y, specchiato in x, capovolto se vista da sotto
void poligono(int voce, vec2 ko, float specchio, float capovolto, out vec4 lati, out vec4 giu, out vec4 su) {
	lati = contorni[voce + 1];
	giu = contorni[voce + 2];
	su = contorni[voce + 3];
	if (capovolto > 0.5) {
		lati.zw = -lati.wz;
		vec4 g = giu;
		giu = vec4(su.xy, -g.wz);
		su = vec4(g.xy, -su.wz);
	}
	if (specchio < 0.0) {
		lati.xy = -lati.yx;
		vec4 g = giu;
		giu = vec4(-g.yx, su.zw);
		su = vec4(-su.yx, g.zw);
	}
	lati.zw = lati.zw * ko.x + ko.y;
	giu.zw = giu.zw * ko.x + ko.y;
	su.zw = su.zw * ko.x + ko.y;
}

// il punto del cartello (in coordinate della vista) dentro la cella
vec2 in_cella(int voce, vec2 q, vec2 ko, float specchio, float capovolto) {
	vec4 r = contorni[voce];
	float ny = (q.y - ko.y) / ko.x * (capovolto > 0.5 ? -1.0 : 1.0);
	return vec2((q.x * specchio - r.x) / (r.y - r.x), (r.w - ny) / (r.w - r.z));
}

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float raggio = length(MODEL_MATRIX[0].xyz);
	float alta = length(MODEL_MATRIX[1].xyz);
	float davanti_foglio = step(3.5, INSTANCE_CUSTOM.w);
	float densa = INSTANCE_CUSTOM.w - 4.0 * davanti_foglio;
	// al largo (quando nessuna è vicina) la fila all'orizzonte cresce: più alta e più larga, se no è una riga di puntini
	if (sgombro.y > 0.0) {
		float fila = smoothstep(sgombro.y, sgombro.y * 1.7, length(centro.xz - CAMERA_POSITION_WORLD.xz));
		raggio *= 1.0 + 0.25 * fila;
		alta *= 1.0 + 0.55 * fila;
	}
	float torre = step(1.5, densa);
	densa -= 2.0 * torre;
	// quanto si vede, secondo la distanza: sfuma quando si sta per entrarci, al suo orizzonte e quando è un puntino
	vec3 rel = centro - CAMERA_POSITION_WORLD;
	float scalata = length(vec3(rel.x, (QUOTA_BASE + alta * 0.35 - CAMERA_POSITION_WORLD.y) * raggio / alta, rel.z));
	float limite = mix(mix(LONTANO_PICCOLE, ORIZZONTE, smoothstep(320.0, 850.0, raggio)), ORIZZONTE, torre);
	float opaco = INSTANCE_CUSTOM.z * smoothstep(raggio * 0.2, raggio * 0.65, scalata)
			* (1.0 - smoothstep(limite * 0.84, limite, length(rel.xz)))
			* smoothstep(PICCOLO * 0.8, PICCOLO * 1.25, alta * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(length(rel), 1.0));
	// solo al largo: l'orlo più vicino della nuvola deve stare oltre il raggio sgombro
	if (sgombro.y > 0.0) {
		opaco *= smoothstep(sgombro.x, sgombro.y, length(rel.xz) - raggio);
	}
	// sotto il coperto il cumulonembo resta quasi tutto nascosto dietro le nuvole basse
	if (torre > 0.5 && CAMERA_POSITION_WORLD.y < 1200.0) {
		opaco *= 1.0 - 0.9 * strato;
	}
	vec3 verso = normalize(CAMERA_POSITION_WORLD - centro);        // dalla nuvola a chi guarda
	float gradi = degrees(asin(clamp(verso.y, -1.0, 1.0)));
	// cartello che guarda la camera ma resta «in piedi» (non ruota col rollio); a picco si appoggia all'asse della camera
	vec3 destra = cross(vec3(0.0, 1.0, 0.0), verso);
	float piano = length(destra);
	destra = piano < 0.25 ? normalize(mix(INV_VIEW_MATRIX[0].xyz, destra / max(piano, 1e-4), piano * 4.0)) : destra / piano;
	vec3 su = cross(verso, destra);
	float e = radians(abs(gradi));
	float semi_alto = (alta * cos(e) + 2.0 * raggio * sin(e)) * 0.5;

	// le due viste da sfumare
	int prima = 0;
	int seconda = 1;
	float t = smoothstep(3.0, 14.0, gradi);
	float sotto = 0.0;
	if (gradi >= 34.0) {
		prima = 1;
		seconda = 2;
		t = smoothstep(38.0, 78.0, gradi);
	} else if (gradi < 0.0) {
		seconda = 2;
		t = smoothstep(14.0, 62.0, -gradi);
		sotto = 1.0;
	}
	// una vista sola quando basta: metà letture
	if (t >= 0.999) {
		prima = seconda;
		t = 0.0;
	} else if (t <= 0.001) {
		seconda = prima;
		sotto = 0.0;
		t = 0.0;
	}
	float capo_b = sotto > 0.5 && seconda == 2 ? 1.0 : 0.0;
	float capo_a = prima == seconda ? capo_b : 0.0;
	int forma = int(INSTANCE_CUSTOM.x + 0.5);
	float specchio = INSTANCE_CUSTOM.y;
	// di quanto ogni vista si stira in altezza: mai oltre il suo disegno. Di lato il piede resta in fondo al cartello
	vec3 alte = vec3(alta, alta * 0.848 + raggio * 1.06, raggio * 2.0);
	float fa = min(semi_alto * 2.0, 1.12 * alte[prima]) / (semi_alto * 2.0);
	float fb = min(semi_alto * 2.0, 1.12 * alte[seconda]) / (semi_alto * 2.0);
	vec2 ko_a = vec2(fa, prima == 0 ? fa - 1.0 : 0.0);
	vec2 ko_b = vec2(fb, seconda == 0 ? fb - 1.0 : 0.0);
	int va = forma * 12 + prima * 4;
	int vb = forma * 12 + seconda * 4;
	vec4 lati;
	vec4 giu;
	vec4 sopra;
	poligono(va, ko_a, specchio, capo_a, lati, giu, sopra);
	if (vb != va) {
		vec4 l2;
		vec4 g2;
		vec4 s2;
		poligono(vb, ko_b, specchio, capo_b, l2, g2, s2);
		// l'unione dei due poligoni, lato per lato
		lati = vec4(min(lati.x, l2.x), max(lati.y, l2.y), min(lati.z, l2.z), max(lati.w, l2.w));
		giu = vec4(min(giu.x, g2.x), max(giu.y, g2.y), min(giu.z, g2.z), max(giu.w, g2.w));
		sopra = vec4(min(sopra.x, s2.x), max(sopra.y, s2.y), min(sopra.z, s2.z), max(sopra.w, s2.w));
	}
	int k = int(VERTEX.x + 0.5);
	vec2 q = k < 2 ? vec2(k == 0 ? giu.x : giu.y, lati.z)
			: (k < 4 ? vec2(lati.y, k == 2 ? giu.z : giu.w)
			: (k < 6 ? vec2(k == 4 ? sopra.y : sopra.x, lati.w) : vec2(lati.x, k == 6 ? sopra.w : sopra.z)));
	float distanza = distance(CAMERA_POSITION_WORLD, centro);
	// sotto la base non c'è niente: il cartello, inclinato, ci scenderebbe
	if (su.y > 0.3 && CAMERA_POSITION_WORLD.y > 650.0) {
		float fin = distanza / (distanza + raggio * 0.8);
		float quota_minima = CAMERA_POSITION_WORLD.y + (520.0 - CAMERA_POSITION_WORLD.y) / max(fin, 0.5);
		float y_minima = (quota_minima - centro.y) / (su.y * semi_alto);
		y_minima = min(y_minima, 0.0);
		if (y_minima > lati.z) {
			// gli angoli di sotto tagliati non servono più: il lato di sotto diventa quello intero, più in alto
			if (k < 2) {
				q = vec2(k == 0 ? lati.x : lati.y, y_minima);
			} else if (k == 2 || k == 7) {
				q.y = max(q.y, y_minima);
			}
		}
	}
	uvs = vec4(in_cella(va, q, ko_a, specchio, capo_a), in_cella(vb, q, ko_b, specchio, capo_b));
	celle = vec4(vec2(float(forma % 8) * 256.0, float(forma / 8) * 512.0 + float(prima) * 176.0),
			vec2(float(forma % 8) * 256.0, float(forma / 8) * 512.0 + float(seconda) * 176.0));

	// chi non si vede si riduce a un punto e non costa niente
	vec3 dal_centro = destra * q.x * raggio + su * q.y * semi_alto;
	// viste dall'alto le piccole non sono dischi: si allungano lungo il vento e si stringono di traverso
	vec2 lungo_vento = normalize(vento + vec2(1e-4, 0.0));
	float dall_alto = smoothstep(0.22, 0.75, abs(verso.y)) * (1.0 - smoothstep(600.0, 1100.0, raggio));
	float lungo = dot(dal_centro.xz, lungo_vento);
	float traverso = dot(dal_centro.xz, vec2(-lungo_vento.y, lungo_vento.x));
	// ognuna un po' a modo suo
	float diversa = fract(float(forma) * 0.37 + raggio * 0.013);
	dal_centro.xz += (lungo_vento * lungo * (0.10 + 0.40 * diversa) - vec2(-lungo_vento.y, lungo_vento.x) * traverso * (0.10 + 0.24 * diversa)) * dall_alto;
	// solo le nuvole compatte: negli sbuffi velati non ci si nasconde
	float lontana_da_me = max(distanza, 1.0);
	float doppia = (1.0 - smoothstep(DUE_FOGLI.x, DUE_FOGLI.y, lontana_da_me / raggio)) * step(520.0, raggio);
	if (davanti_foglio > 0.5 && doppia <= 0.0) {
		opaco = 0.0;
	}
	vec3 punto = centro + dal_centro * step(0.01, opaco);
	// il foglio davanti si avvicina alla camera restando identico sullo schermo (si scala attorno all'occhio)
	float avanti = davanti_foglio * min(raggio * FOGLIO_AVANTI, lontana_da_me * 0.5) * doppia;
	vec3 disegnato = CAMERA_POSITION_WORLD + (punto - CAMERA_POSITION_WORLD) * (1.0 - avanti / lontana_da_me);
	// la terra è tonda: le lontane scendono verso l'orizzonte (un poco più del vero, per chiudere la striscia sotto le basi)
	disegnato.y -= CURVATURA * dot(rel.xz, rel.xz) / 12742000.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(disegnato, 1.0);

	float velo = 1.0 - densa;
	accanto = 1.0 - smoothstep(1.8, 5.5, distanza / raggio);
	float vicina = accanto * (1.0 - min(velo * 2.0, 1.0));
	// legata alla nuvola (coordinate vere meno il vento): lo scatto dell'origine non la muove
	// (sul cumulonembo, tre volte e mezza più grande, la grana cresce con lui: se no sembra ghiaia che si ripete)
	grana.xy = vec2(q.x * specchio * raggio, q.y * semi_alto) / (torre > 0.5 ? raggio * 1.6 : 1700.0)
			+ fract((centro.xz + origine.xz - vento * tempo_mondo) * 0.00013) + float(forma) * 0.37;
	// metà contorno sfilacciato: quello sottovento e quello in basso
	float sottovento = dot(lungo_vento, destra.xz);
	grana.z = q.x * sottovento * 1.5 - q.y * 0.75 - 0.05 + dall_alto * 0.25;

	vec3 luce = nuvola_verso_luce();
	vec3 l = vec3(dot(luce, destra), dot(luce, su), dot(luce, verso));
	grana.w = dot(q, l.xy / max(length(l.xy), 0.05));
	sole_qui = vec3(l.x * specchio, l.y, l.z);
	vec3 luce_sole_qui;
	vec3 cima;
	vec3 piede_mare;
	nuvola_luci(-verso, distanza, luce_sole_qui, cima, piede_mare);
	diretta = vec4(luce_sole_qui, 1.0 - smoothstep(0.10, 0.36, -verso.y));
	alto = cima;
	basso = piede_mare;
	pavimento = nuvola_pavimento(-verso);
	float argento = NUV_AVANTI * pow(max(dot(-verso, luce), 0.0), 8.0);
	// l'orlo incandescente di tramonto e alba
	float basso_sole = nuvola_basso();
	incandescente = vec4(nuvola_oro() * NUV_ORLO * basso_sole * pow(max(dot(-verso, aria_sole_vero()), 0.0), 6.0), basso_sole);
	aria = aria_verso(centro, CAMERA_POSITION_WORLD);
	modo = vec4(t, opaco, velo, vicina);
	lontano = vec4(distanza, raggio * 0.8, argento, 1.0 - smoothstep(LUCI_PIENE.x, LUCI_PIENE.y, distanza / raggio));
	misure = vec4((prima == 2 ? 160.0 : 176.0) * specchio, seconda == 2 ? 160.0 : 176.0, davanti_foglio, doppia);
	posto = vec4(q, (punto.y - QUOTA_BASE) / max(alta, 1.0), punto.y);
}

void fragment() {
	float t = modo.x;
	float velo = modo.z;
	float vicina = modo.w;
	float piene = lontano.w;
	vec4 n = texture(rumore, grana.xy);
	float g = n.r * 0.65 + n.g * 0.35;
	// da vicino il disegno è molto ingrandito e il contorno verrebbe una cupola liscia: il rumore lo storce a bozzi.
	// Si legge sempre più in fuori (mai più in dentro), così la nuvola si ritira e non esce dal suo poligono
	float bozzi = vicina * clamp((0.78 - n.r) * 1.3 + (0.6 - n.g) * 0.35, 0.0, 1.0);
	vec2 da = uvs.xy + (uvs.xy - 0.5) * bozzi * 0.26;
	vec2 pa = (celle.xy + clamp(da, vec2(0.0), vec2(1.0)) * vec2(256.0, abs(misure.x))) / ATLANTE;
	vec4 a = texture(luci_a, pa);
	a.a *= step(abs(da.x - 0.5), 0.5) * step(abs(da.y - 0.5), 0.5);
	vec4 b = vec4(0.0);
	if (piene > 0.0) {
		b = texture(luci_b, pa);
	}
	// guardata da sotto, la vista di lato non porta con sé la riga dritta della sua base: si strappa a bocconi
	if (diretta.a < 1.0) {
		a.a *= mix(smoothstep(-0.02, 0.06 + 0.45 * g * g, 0.955 - uvs.y), 1.0, diretta.a);
	}
	float copre = a.a;
	if (t > 0.0) {
		vec2 db = uvs.zw + (uvs.zw - 0.5) * bozzi * 0.26;
		vec2 pb = (celle.zw + clamp(db, vec2(0.0), vec2(1.0)) * vec2(256.0, misure.y)) / ATLANTE;
		vec4 a1 = texture(luci_a, pb);
		a1.a *= step(abs(db.x - 0.5), 0.5) * step(abs(db.y - 0.5), 0.5);
		// sfumatura fra due viste: i colori pesano quanto copre ciascuna
		copre = mix(a.a, a1.a, t);
		float quota_b = a1.a * t / max(copre, 1e-4);
		a.rgb = mix(a.rgb, a1.rgb, quota_b);
		if (piene > 0.0) {
			b = mix(b, texture(luci_b, pb), quota_b);
		}
		// fra due disegni diversi l'orlo si sdoppia: lo si ricompatta
		copre = mix(copre, smoothstep(0.02, 0.85, copre), 4.0 * t * (1.0 - t));
	}
	if (copre < 0.006) {
		discard;
	}
	// le piccole sono velate: il rumore le sfilaccia e lasciano vedere il mare
	float screzio = 0.0;
	if (velo > 0.01) {
		float strappi = clamp((n.b - 0.5) * 2.2 + (g - 0.5) * 1.4 + 0.5, 0.0, 1.0);
		float quanto = min(velo * 2.0, 1.0);
		copre = mix(copre, clamp((copre - (1.0 - strappi) * 0.6) * 1.35, 0.0, 1.0), quanto) * (1.0 - velo * 0.6);
		screzio = (strappi - 0.5) * 0.3;
	}
	// metà del contorno compatto, l'altra metà sfilacciato e trasparente
	float sfilaccio = clamp(grana.z, 0.0, 1.0);
	float orlo = 1.0 - copre * copre * copre;
	copre = mix(copre, clamp((copre - (1.0 - g) * 1.05 * orlo) * 1.55, 0.0, 1.0), sfilaccio);
	// un filo di grana fine dentro, con la lettura che c'è già: le grandi masse restano quelle del disegno
	screzio += (n.g - 0.5) * 0.07 * (1.0 - vicina);
	copre *= 1.0 - 0.35 * sfilaccio * orlo;
	// bugne a cavolfiore dal rumore, illuminate dalla parte del sole (lontano i livelli ridotti le spengono da sé), e
	// da vicino l'orlo a bioccoli (sennò è una cupola)
	vec2 passo = sole_qui.xy / max(length(sole_qui.xy), 0.05) * vec2(0.030, -0.030);
	vec4 m = texture(rumore, grana.xy + passo);
	// (il disegno fine del rumore serve solo a due passi: nuvole a meno di mezzo chilometro o poco più)
	float a_due_passi = 1.0 - smoothstep(1.0, 2.2, lontano.x / lontano.y);
	screzio += (n.r - m.r) * (0.62 - 0.12 * vicina) + ((n.g - m.g) * 0.6 + (n.a - m.a) * 0.45) * a_due_passi * vicina;
	if (accanto > 0.0) {
		// da vicino il disegno dell'atlante è ingrandito cinque volte: il minuto (bozzi di 10-80 m) lo mette il rumore, e
		// l'orlo si sfrangia in brandelli che si sciolgono, non è più un ritaglio. Una velata, o la pancia vista da sotto, copre
		// a mezzo dappertutto: rosa allo stesso modo diventava una spugna, quindi si scioglie soltanto
		float compatta = vicina * diretta.a;
		vec4 f = texture(rumore, grana.xy * 5.3 + 0.21);
		float minuto = f.r * 0.6 + f.a * 0.25 + f.g * 0.15;
		screzio += (minuto - 0.5) * mix(0.20 * accanto, 0.60, compatta) * smoothstep(0.15, 0.9, copre);
		float roso = clamp(copre * 1.75 - (1.0 - g) * 0.45 - (1.0 - minuto) * 0.75, 0.0, 1.0);
		float sciolta = copre * smoothstep(0.0, 0.75, copre + (minuto - 0.5) * 0.35 + (g - 0.5) * 0.5);
		copre = mix(mix(copre, sciolta, accanto), roso * roso * (3.0 - 2.0 * roso), compatta);
	}
	float alfa = copre * modo.y;
	float quota = posto.w;
	// niente nuvola sotto la base: si guarda dove arriva lo sguardo quando è dentro la profondità della nuvola
	// (il cartello, inclinato, scende più della nuvola: senza questo si «specchierebbe» nel mare)
	float fin_qui = quota < CAMERA_POSITION_WORLD.y ? max(lontano.x - lontano.y * 0.4, 0.0) : lontano.x + lontano.y;
	// lontano il piede non è una riga: si scioglie nella foschia su una fascia più alta, e non pari
	float sciolto = smoothstep(7000.0, 26000.0, lontano.x) * (1.0 - smoothstep(1200.0, 2500.0, CAMERA_POSITION_WORLD.y));
	// da vicino la base è a brandelli, non un taglio di riga
	float brandelli = ((n.a - 0.5) * 220.0 + (n.g - 0.5) * 180.0) * vicina;
	float a_quota = CAMERA_POSITION_WORLD.y + (quota - CAMERA_POSITION_WORLD.y) * fin_qui / max(lontano.x, 1.0) + (g - 0.5) * (70.0 + 110.0 * vicina + 140.0 * sciolto) + brandelli;
	alfa *= mix(1.0, smoothstep(QUOTA_BASE - 45.0 - 70.0 * vicina, QUOTA_BASE + 35.0 + 130.0 * vicina + 160.0 * sciolto, a_quota), diretta.a);
	if (CAMERA_POSITION_WORLD.y < 1150.0) {
		// ciò che sta sopra il piano del coperto, da sotto, non si vede
		alfa *= 1.0 - strato * smoothstep(1000.0, 1250.0, quota);
	}
	if (alfa < 0.008) {
		discard;
	}
	float su = clamp(posto.z, 0.0, 1.0);
	// le quattro luci della seconda tavola: lette da vicino, indovinate lontano
	float media = (a.r + a.g) * 0.5;
	vec3 k = vec3(media, a.b, 1.0);
	// (con il sole alle spalle la stima piatta farebbe cerotti bianchi: il rilievo lo danno le tre luci della prima)
	float dav = mix(clamp(0.13 + 0.55 * media + 0.55 * a.b, 0.0, 1.0), b.r, piene);
	float die = mix(dot(k, stima_dietro), b.g, piene);
	float cielo = mix(dot(vec3(a.b, su, 1.0), stima_cielo), b.b, piene);
	float giu = mix(dot(k, stima_sotto), b.a, piene);
	vec3 peso = sole_qui * sole_qui;
	float sole = peso.x * (sole_qui.x > 0.0 ? a.r : a.g) + peso.y * (sole_qui.y > 0.0 ? a.b : giu) + peso.z * (sole_qui.z > 0.0 ? dav : die);
	// il piede della nuvola è in ombra: base più scura e azzurrina, mai nera
	float piede = smoothstep(-0.02, 0.56, posto.z);
	// il lato della grande massa, come in marcia.comp: il cartello visto come una cupola
	vec3 dosso = vec3(posto.x * 1.15, (posto.z - 0.4) * 1.5, 0.0);
	dosso.z = sqrt(max(1.0 - dot(dosso.xy, dosso.xy), 0.0));
	float fianco = smoothstep(-0.55, 0.6, dot(normalize(dosso), vec3(sole_qui.x * sign(misure.x), sole_qui.yz)));
	float lato_sole = smoothstep(-0.25, 0.75, grana.w);
	float velata = 1.0 - min(velo * 3.0, 1.0);
	// come luce_sole() della marcia: un fondo ovunque, e l'orlo d'argento guardando verso il sole (solo da quel lato)
	vec3 col = diretta.rgb * (NUV_FONDO + (1.0 - NUV_FONDO) * clamp(sole + screzio * 0.55, 0.0, 1.0))
			* (1.0 + lontano.z * (1.0 - copre * 0.6) * lato_sole * velata) * mix(NUV_ROVESCIO, 1.0, fianco) * mix(0.46, 1.0, piede);
	col += mix(basso, alto, su) * (0.4 + 0.62 * cielo) * mix(0.72, 1.0, piede) * (1.0 + screzio * 0.5);
	// in controluce l'orlo sottile si accende, solo dalla parte del sole
	col += diretta.rgb * lontano.z * 0.55 * (1.0 - 0.6 * incandescente.a) * (1.0 - smoothstep(0.3, 1.0, copre)) * lato_sole * velata;
	col += incandescente.rgb * (1.0 - smoothstep(0.25, 1.0, copre)) * lato_sole * velata;
	col = max(col, pavimento);
	// all'alba il rosa più il lilla del cielo faceva nuvole color confetto: il di più di magenta vira al pesca
	float confetto = max(min(col.r, col.b) - col.g, 0.0) * incandescente.a;
	col += vec3(0.0, 0.35, -0.75) * confetto;
	// e in basso, lontano, prende il colore dell'aria: niente stacco netto sopra l'orizzonte
	float in_foschia = smoothstep(9000.0, 32000.0, lontano.x) * (1.0 - smoothstep(0.05, 0.7, posto.z));
	// (le cime al sole stanno sopra la foschia: prendono meno aria della base e restano chiare contro il cielo)
	col = mix(col, aria.rgb, max(max(aria.a * mix(1.0, 0.62, smoothstep(0.15, 0.75, posto.z) * (1.0 - strato)), strato * 0.35), 0.45 * in_foschia));
	// i due fogli insieme coprono esattamente quanto il cartello solo: davanti la metà, dietro il resto
	float davanti = alfa * 0.5 * misure.w;
	alfa = misure.z > 0.5 ? davanti : (alfa - davanti) / max(1.0 - davanti, 0.004);
#ifdef NEL_BROWSER
	ALBEDO = al_motore(gradazione(col));
#else
	ALBEDO = col * alfa;
#endif
	ALPHA = alfa;
}
