// Una nuvola intera come cartello rivolto alla camera. L'atlante ha 16 forme viste di lato, da 40 gradi
// e dall'alto, ognuna con la luce da 6 direzioni: si sfuma fra le due viste più vicine a come la si guarda e il sole di
// ogni ora accende il lato giusto. Niente lettura della profondità (telefoni): quattro letture per punto.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://nuvole/luce.gdshaderinc"

uniform sampler2D luci_a : filter_linear_mipmap, repeat_disable;   // destra, sopra, dietro, copertura
uniform sampler2D luci_b : filter_linear_mipmap, repeat_disable;   // sinistra, sotto, davanti, cielo visibile
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;    // increspature dell'orlo per le nuvole vicine

uniform float strato = 0.0;                                        // coperto basso del maltempo (il piano a 1150 m)

const vec2 ATLANTE = vec2(2048.0, 1024.0);
const float QUOTA_BASE = 650.0;
const float ORIZZONTE = 52000.0;           // le stesse misure di sagome.gd
const float LONTANO_PICCOLE = 22000.0;
const float PICCOLO = 0.005;
const float CURVATURA = 2.6;
// entro queste distanze la nuvola si disegna in due fogli, uno davanti al centro: chi ci entra sparisce per gradi
const vec2 DUE_FOGLI = vec2(2400.0, 3400.0);
const float FOGLIO_AVANTI = 0.6;           // di quanti raggi sta davanti il primo foglio

// pochi «varying»: sui telefoni e nel renderer Mobile sono contati
varying vec4 uvs;               // coordinate dentro le due viste (xy la prima, zw la seconda)
varying vec4 posto;             // xy sul cartello (-1..1), z = altezza nella nuvola (0..1), w = altezza nel mondo
varying vec4 grana;             // xy coordinate delle increspature, z quale foglio, w quanto i fogli sono due
varying flat vec4 celle;        // forma e vista della prima (xy) e della seconda (zw)
varying flat vec4 modo;         // quanta seconda vista, guardata da sotto, opacità, velo (nuvole piccole)
varying flat vec4 lontano;      // distanza del centro, mezza profondità, controluce, grana (solo da vicino)
varying vec3 peso;              // quadrati della direzione del sole nel riferimento del cartello
varying flat vec3 lato;         // verso del sole sui tre assi
varying flat vec3 sole_qui;     // il sole nel riferimento del cartello (destra, su, verso chi guarda)
varying flat vec3 diretta;
varying flat vec3 alto;
varying flat vec3 basso;
varying flat vec4 aria;
varying vec3 sfrangia;            // xy rumore tirato lungo il vento, z quanto si guarda dall'alto
varying flat vec4 incandescente;   // rgb oro dell'orlo, a = quanto il sole è basso

// quanto è alta sul cartello la nuvola vista da quella inclinazione (0, 32, 90 gradi)
float alta_vista(int vista, float alta, float raggio) {
	return vista == 0 ? alta : (vista == 1 ? alta * 0.848 + raggio * 1.06 : raggio * 2.0);
}

vec2 nell_atlante(float forma, int vista, vec2 uv) {
	vec2 cella = vec2(mod(forma, 8.0), floor(forma / 8.0));
	float riga = vista == 0 ? 0.0 : (vista == 1 ? 176.0 : 352.0);      // di lato, da 32 gradi, dall'alto
	vec2 misura = vec2(256.0, vista == 2 ? 160.0 : 176.0);
	return (cella * vec2(256.0, 512.0) + vec2(0.0, riga) + clamp(uv, vec2(0.004), vec2(0.996)) * misura) / ATLANTE;
}

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float raggio = length(MODEL_MATRIX[0].xyz);
	float alta = length(MODEL_MATRIX[1].xyz);
	float torre = step(1.5, INSTANCE_CUSTOM.w);
	// quanto si vede, secondo la distanza: sfuma quando si sta per entrarci, al suo orizzonte e quando è un puntino
	vec3 rel = centro - CAMERA_POSITION_WORLD;
	float scalata = length(vec3(rel.x, (QUOTA_BASE + alta * 0.35 - CAMERA_POSITION_WORLD.y) * raggio / alta, rel.z));
	float limite = mix(mix(LONTANO_PICCOLE, ORIZZONTE, smoothstep(320.0, 850.0, raggio)), ORIZZONTE, torre);
	float opaco = INSTANCE_CUSTOM.z * smoothstep(raggio * 0.2, raggio * 0.65, scalata)
			* (1.0 - smoothstep(limite * 0.84, limite, length(rel.xz)))
			* smoothstep(PICCOLO * 0.8, PICCOLO * 1.25, alta * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(length(rel), 1.0));
	vec3 verso = normalize(CAMERA_POSITION_WORLD - centro);        // dalla nuvola a chi guarda
	float gradi = degrees(asin(clamp(verso.y, -1.0, 1.0)));
	// cartello che guarda la camera ma resta «in piedi» (non ruota col rollio); a picco si appoggia all'asse della camera
	vec3 destra = cross(vec3(0.0, 1.0, 0.0), verso);
	float piano = length(destra);
	destra = piano < 0.25 ? normalize(mix(INV_VIEW_MATRIX[0].xyz, destra / max(piano, 1e-4), piano * 4.0)) : destra / piano;
	vec3 su = cross(verso, destra);
	float e = radians(abs(gradi));
	float semi_alto = (alta * cos(e) + 2.0 * raggio * sin(e)) * 0.5;
	// chi non si vede si riduce a un punto e non costa niente
	vec3 dal_centro = destra * VERTEX.x * raggio + su * VERTEX.y * semi_alto;
	// viste dall'alto le piccole non sono dischi: si allungano lungo il vento e si stringono di traverso
	vec2 lungo_vento = normalize(vento + vec2(1e-4, 0.0));
	float dall_alto = smoothstep(0.22, 0.75, abs(verso.y)) * (1.0 - smoothstep(600.0, 1100.0, raggio));
	float lungo = dot(dal_centro.xz, lungo_vento);
	float traverso = dot(dal_centro.xz, vec2(-lungo_vento.y, lungo_vento.x));
	// ognuna un po' a modo suo
	float diversa = fract(INSTANCE_CUSTOM.x * 0.37 + raggio * 0.013);
	dal_centro.xz += (lungo_vento * lungo * (0.25 + 0.55 * diversa) - vec2(-lungo_vento.y, lungo_vento.x) * traverso * (0.10 + 0.22 * diversa)) * dall_alto;
	vec3 punto = centro + dal_centro * step(0.01, opaco);
	// il foglio davanti si avvicina alla camera restando identico sullo schermo (si scala attorno all'occhio)
	float lontana_da_me = max(length(rel), 1.0);
	// solo le nuvole compatte: negli sbuffi velati non ci si nasconde
	float doppia = (1.0 - smoothstep(DUE_FOGLI.x, DUE_FOGLI.y, lontana_da_me)) * step(520.0, raggio);
	float avanti = VERTEX.z * min(raggio * FOGLIO_AVANTI, lontana_da_me * 0.5) * doppia;
	vec3 disegnato = CAMERA_POSITION_WORLD + (punto - CAMERA_POSITION_WORLD) * (1.0 - avanti / lontana_da_me);
	// lontano il foglio di dietro non serve: si riduce a un punto
	if (VERTEX.z < 0.5 && doppia <= 0.0) {
		disegnato = centro;
	}
	// la terra è tonda: le lontane scendono verso l'orizzonte (un poco più del vero, per chiudere la striscia sotto le basi)
	disegnato.y -= CURVATURA * dot(rel.xz, rel.xz) / 12742000.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(disegnato, 1.0);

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
	float forma = INSTANCE_CUSTOM.x;
	float specchio = INSTANCE_CUSTOM.y;
	vec2 uv = vec2(VERTEX.x * specchio, -VERTEX.y) * 0.5 + 0.5;
	// una vista non si tira in altezza oltre il suo disegno: sopra e sotto resta vuota
	float h_a = VERTEX.y * semi_alto * 2.0 / min(semi_alto * 2.0, 1.12 * alta_vista(prima, alta, raggio));
	float h_b = VERTEX.y * semi_alto * 2.0 / min(semi_alto * 2.0, 1.12 * alta_vista(seconda, alta, raggio));
	vec2 a = vec2(uv.x, 0.5 - h_a * 0.5);
	if (prima == 0 && gradi > 0.0) {
		// di lato il piede resta in fondo al cartello, dove lo ha anche la vista dall'alto: niente doppioni
		a.y = 1.0 - (VERTEX.y + 1.0) * semi_alto / min(semi_alto * 2.0, 1.12 * alta);
	}
	vec2 b = vec2(uv.x, 0.5 - h_b * 0.5 * (sotto > 0.5 ? -1.0 : 1.0));
	uvs = vec4(a, b);
	celle = vec4(forma, float(prima), forma, float(seconda));
	float distanza = distance(CAMERA_POSITION_WORLD, centro);
	float vicina = 1.0 - smoothstep(2.0, 7.0, distanza / raggio);
	// legata alla nuvola (coordinate vere meno il vento): lo scatto dell'origine non la muove
	grana = vec4(vec2(VERTEX.x * specchio * raggio, VERTEX.y * semi_alto) / 700.0 + fract((centro.xz + origine.xz - vento * tempo_mondo) * 0.00013) + forma * 0.37,
			VERTEX.z, doppia);
	sfrangia = vec3(lungo / 1100.0 + forma * 0.29, traverso / 340.0 + diversa * 3.0, dall_alto);

	vec3 l = vec3(dot(sole_dir, destra) * specchio, dot(sole_dir, su), dot(sole_dir, verso));
	peso = l * l;
	sole_qui = vec3(dot(sole_dir, destra), l.y, l.z);
	lato = step(vec3(0.0), l);
	vec3 luce_sole_qui;
	vec3 cima;
	vec3 piede_mare;
	nuvola_luci(-verso, distanza, luce_sole_qui, cima, piede_mare);
	diretta = luce_sole_qui;
	alto = cima;
	basso = piede_mare;
	float argento = NUV_AVANTI * pow(max(dot(-verso, sole_dir), 0.0), 8.0);
	// l'orlo incandescente di tramonto e alba
	float basso_sole = nuvola_basso();
	incandescente = vec4(nuvola_oro() * NUV_ORLO * basso_sole * pow(max(dot(-verso, aria_sole_vero()), 0.0), 6.0), basso_sole);
	aria = aria_verso(centro, CAMERA_POSITION_WORLD);
	// sotto il coperto il cumulonembo resta quasi tutto nascosto dietro le nuvole basse
	if (torre > 0.5 && CAMERA_POSITION_WORLD.y < 1200.0) {
		opaco *= 1.0 - 0.9 * strato;
	}
	modo = vec4(t, sotto, opaco, 1.0 - (INSTANCE_CUSTOM.w - 2.0 * torre));
	lontano = vec4(distanza, raggio * 0.8, argento, vicina);
	posto = vec4(VERTEX.x, VERTEX.y, (punto.y - QUOTA_BASE) / max(alta, 1.0), punto.y);
}

void fragment() {
	vec2 pa = nell_atlante(celle.x, int(celle.y + 0.5), uvs.xy);
	vec2 pb = nell_atlante(celle.z, int(celle.w + 0.5), uvs.zw);
	vec4 a0 = texture(luci_a, pa);
	vec4 b0 = texture(luci_b, pa);
	vec4 a1 = texture(luci_a, pb);
	vec4 b1 = texture(luci_b, pb);
	// fuori dal disegno della vista non c'è niente
	float g = texture(rumore, grana.xy).r * 0.65 + texture(rumore, grana.xy * 3.1).r * 0.35;
	a0.a *= step(abs(uvs.y - 0.5), 0.5);
	if (celle.y < 0.5) {
		// la base è piatta ma sfrangiata, non tagliata col righello
		a0.a *= smoothstep(0.0, 0.03 + 0.22 * g * g, 1.0 - uvs.y);
	}
	a1.a *= step(abs(uvs.w - 0.5), 0.5);
	float t = modo.x;
	// sfumatura fra due viste: i colori pesano quanto copre ciascuna
	float copre = mix(a0.a, a1.a, t);
	float k = a1.a * t / max(copre, 1e-4);
	vec3 a = mix(a0.rgb, a1.rgb, k);
	vec4 b = mix(b0, b1, k);
	// fra due disegni diversi l'orlo si sdoppia: lo si ricompatta
	copre = mix(copre, smoothstep(0.02, 0.85, copre), 4.0 * t * (1.0 - t));
	// le piccole sono velate: il rumore le sfilaccia e lasciano vedere il mare
	float velo = modo.w;
	if (velo > 0.01) {
		float strappi = clamp((texture(rumore, grana.xy * 2.3 + vec2(0.41, 0.17)).r - 0.5) * 2.2 + (g - 0.5) * 1.6 + 0.5, 0.0, 1.0);
		// da vicino meno strappi: ingranditi diventerebbero un pizzo di puntini
		float quanto = min(velo * 2.0, 1.0) * (1.0 - 0.7 * lontano.w);
		copre = mix(copre, clamp((copre - (1.0 - strappi) * 0.6) * 1.35, 0.0, 1.0), quanto) * (1.0 - velo * 0.6);
		a *= 1.0 + (strappi - 0.5) * 0.3;
		b.a *= 1.0 + (strappi - 0.5) * 0.3;
	}
	float vicina = lontano.w * (1.0 - min(velo * 2.0, 1.0));
	if (vicina > 0.0) {
		// ingrandita, la sagoma si sfrangia a bioccoli invece di sfocarsi
		copre = mix(copre, clamp((copre - (1.0 - g) * 0.42 * (1.0 - copre * copre)) * 1.35, 0.0, 1.0), vicina);
		a *= 1.0 + (g - 0.5) * 0.4 * vicina;
		b.a *= 1.0 + (g - 0.5) * 0.4 * vicina;
	}
	if (sfrangia.z > 0.01) {
		// l'orlo visto dall'alto si strappa in filacce lungo il vento; il cuore resta pieno
		float filacce = texture(rumore, sfrangia.xy).r * 0.6 + texture(rumore, sfrangia.xy * 2.7 + vec2(0.31, 0.62)).r * 0.4;
		float strappata = clamp((copre - (1.0 - filacce) * 0.95 * (1.0 - copre * copre * copre)) * 1.6, 0.0, 1.0);
		copre = mix(copre, strappata, sfrangia.z);
	}
	// da vicino il disegno cotto è troppo ingrandito: bugne e pieghe fini dal rumore, sennò il dorso è un lenzuolo liscio
	float bugne = 1.0;
	if (vicina > 0.0) {
		float fine = texture(rumore, grana.xy * 2.6 + vec2(0.13, 0.71)).r * 0.65 + texture(rumore, grana.xy * 6.1 + vec2(0.57, 0.29)).r * 0.35;
		bugne = 1.0 + (fine - 0.55) * 0.42 * vicina;
	}
	float alfa = copre * modo.z;
	float quota = posto.w;
	// niente nuvola sotto la base: si guarda dove arriva lo sguardo quando è dentro la profondità della nuvola
	// (il cartello, inclinato, scende più della nuvola: senza questo si «specchierebbe» nel mare)
	float fin_qui = quota < CAMERA_POSITION_WORLD.y ? max(lontano.x - lontano.y * 0.4, 0.0) : lontano.x + lontano.y;
	// lontano il piede non è una riga: si scioglie nella foschia su una fascia più alta, e non pari
	float sciolto = smoothstep(7000.0, 26000.0, lontano.x) * (1.0 - smoothstep(1200.0, 2500.0, CAMERA_POSITION_WORLD.y));
	float a_quota = CAMERA_POSITION_WORLD.y + (quota - CAMERA_POSITION_WORLD.y) * fin_qui / max(lontano.x, 1.0) + (g - 0.5) * 420.0 * sciolto;
	alfa *= smoothstep(QUOTA_BASE - 110.0, QUOTA_BASE + 420.0 * sciolto, a_quota);
	if (CAMERA_POSITION_WORLD.y < 1150.0) {
		// ciò che sta sopra il piano del coperto, da sotto, non si vede
		alfa *= 1.0 - strato * smoothstep(1000.0, 1250.0, quota);
	}
	if (alfa < 0.008) {
		discard;
	}
	float sole = peso.x * mix(b.r, a.r, lato.x) + peso.y * mix(b.g, a.g, lato.y) + peso.z * mix(a.b, b.b, lato.z);
	// guardata da sotto, il ventre non prende il sole diretto: solo l'orlo
	sole = mix(sole, sole * 0.25 + (1.0 - copre) * 0.5, modo.y * t);
	float su = clamp(posto.z, 0.0, 1.0);
	// il piede della nuvola è in ombra: grigio-azzurro, mai nero
	float piede = smoothstep(-0.05, 0.55, posto.z);
	float cielo = mix(b.a, b.a * 0.55, modo.y * t);
	// il lato della grande massa, come in marcia.comp: il cartello visto come una cupola
	vec3 dosso = vec3(posto.x * 1.15, (posto.z - 0.4) * 1.5, 0.0);
	dosso.z = sqrt(max(1.0 - dot(dosso.xy, dosso.xy), 0.0));
	float fianco = smoothstep(-0.55, 0.6, dot(normalize(dosso), sole_qui));
	// come luce_sole() della marcia: un fondo ovunque, e l'orlo d'argento guardando verso il sole
	vec3 col = diretta * (NUV_FONDO + (1.0 - NUV_FONDO) * sole) * (1.0 + lontano.z * (1.0 - copre * 0.5) * (1.0 - min(velo * 3.0, 1.0))) * mix(NUV_ROVESCIO, 1.0, fianco) * mix(0.6, 1.0, piede);
	col += mix(basso, alto, su) * (0.4 + 0.62 * cielo);
	col *= bugne;
	// in controluce l'orlo sottile si accende, come nella marcia
	// (con il sole basso l'argento lascia il posto all'oro, più sotto)
	col += diretta * lontano.z * 0.55 * (1.0 - 0.6 * incandescente.a) * (1.0 - smoothstep(0.3, 1.0, copre)) * (1.0 - min(velo * 3.0, 1.0));
	col += incandescente.rgb * (1.0 - smoothstep(0.25, 1.0, copre)) * (1.0 - min(velo * 3.0, 1.0));
	// e in basso, lontano, prende il colore dell'aria: niente stacco netto sopra l'orizzonte
	float in_foschia = smoothstep(9000.0, 32000.0, lontano.x) * (1.0 - smoothstep(0.05, 0.7, posto.z));
	col = mix(col, aria.rgb, max(max(aria.a, strato * 0.35), 0.6 * in_foschia));
	// i due fogli insieme coprono esattamente quanto il cartello solo: davanti la metà, dietro il resto
	float davanti = alfa * (1.0 - 0.5 * grana.w);
	alfa = grana.z > 0.5 ? davanti : (alfa - davanti) / max(1.0 - davanti, 0.004);
	ALBEDO = col * alfa;
	ALPHA = alfa;
}
