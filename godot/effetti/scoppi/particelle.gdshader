shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: fuoco, fumo, acqua, terra e scintille degli scoppi. Un effetto intero = un MultiMesh = una chiamata.
// Una particella è una riga di numeri scritta quando nasce: dov'è, quanto è grande e di che colore è lo calcola questo shader
// dal solo `tempo_mondo`. Così rallentatore, pausa, replay e foto di prova funzionano da soli e il processore non fa niente.
//
// Dati di un'istanza (nodo all'identità: MODEL_MATRIX sono numeri grezzi):
//   colonna 0 = punto di nascita in coordinate VERE (meno `origine` = scena), 1 = velocità alla nascita (forma «asse»: l'asse),
//   colonna 2 = (raggio alla nascita, raggio a fine vita, vita in secondi), 3 = (nata a, angolo, giro in rad/s)
//   COLOR = tinta (lineare) e opacità     CUSTOM = (strato·64 + cella dei minuti, seme, quanto può crescere con la distanza, quota vera di mare o terra lì sotto)
// Uno strato (fuoco, fumo, scintille…) è una riga delle tabelle qui sotto: le riempie scoppi/ricette.gd.
//
// La luce viene da «sei parti»: ogni fotogramma dei fogli dice quanta luce rimanda verso la camera un sole messo a destra, a
// sinistra, sopra, sotto, davanti o dietro. Pesandole con la direzione vera del sole lo stesso scoppio va bene a ogni ora.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"
#include "res://effetti/bagliori.gdshaderinc"

const int STRATI = 16;
const float SI_VEDE_FINO_A = 60.0;       // metri, come in scoppi.gd: da qui in là il centro di un colpo cresce con la distanza, se no su un telefono è mezzo pixel
const float ACQUA_GRIGIA = 0.75, ACQUA_SOLE = 0.85, ACQUA_CIELO = 1.5, ACQUA_VETRO = 0.36;   // l'acqua sollevata: quanto il sole perde la sua tinta, quanto pesano sole, cielo e la luce che la attraversa da dietro
const float LAMPO_S = 0.05;     // quanto dura il lampo di chi salta la parte a punte del filmato
const float DIRADA_DA = 0.10, DIRADA_A = 0.32;   // raggio / distanza: con 60 gradi di campo, da un sesto a mezza altezza dello schermo
const float CELLA = 341.0 / 2048.0;      // lato di un fotogramma nel foglio (6×6)
uniform vec4 moto[STRATI];     // forma (0 sfera, 1 asse, 2 scintilla, 3 anello), attrito 1/s, spinta m/s² (+ sale), quanto segue il vento
uniform vec4 misura[STRATI];   // esponente della crescita, comparsa e inizio della dissolvenza (frazioni di vita), contatto morbido (m)
uniform vec4 foglio[STRATI];   // quale (0 = a, 1 = b, 2 = minuti), esponente del tempo, scintille: esposizione (s), gli altri: quanto si dirada da vicino (0..1), ripete (0/1)
uniform vec4 lume[STRATI];     // forza del fuoco (negativa: è acqua), quanto in fretta si spegne, quanto prende la luce del giorno, bagliore dal basso
uniform vec4 altro[STRATI];    // da quale punto del filmato si parte (0..1; negativo: prima il lampo, poi da lì), quanto in fretta si spegne il bagliore dal basso, di quanto (m) chi rinasce cambia posto (negativo: quanto è più stretta una colonna), mai più vicino di (m; se negativo: quanta foschia si toglie)
uniform sampler2DArray foglio_a : repeat_disable, filter_linear_mipmap;
uniform sampler2DArray foglio_b : repeat_disable, filter_linear_mipmap;
uniform sampler2D moto_a : repeat_disable, filter_linear;       // spostamento da un fotogramma al successivo
uniform sampler2D moto_b : repeat_disable, filter_linear;
uniform sampler2D minuti : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler3D rumore : repeat_enable, filter_linear;    // per sfrangiare il fumo, muovere le fiamme e l'onda d'urto
uniform float grana_forza = 0.0;
uniform float sole_neutro = 0.0;         // quanto il sole perde la sua tinta sul fumo: all'alba quello di una bomba diventava color mattone
uniform vec4 perno = vec4(0.5);          // punto della cella che sta sul centro: foglio a (xy), foglio b (zw)
uniform vec2 moto_max = vec2(0.0);
instance uniform float spento = 1.0e9;   // da quest'ora in poi chi ripete non rinasce più
instance uniform vec3 deriva = vec3(0.0); // velocità di chi porta l'effetto (una nave che brucia)

varying flat vec4 cosa;        // quale foglio, cella o fotogramma, fotogramma dopo, quanto è passato fra i due
varying vec4 q;                // uv nella cella, quota sopra il suolo, livello di dettaglio del foglio
varying flat vec3 sole_c;      // il sole visto dalla particella: destra, alto, verso la camera
varying flat vec3 su_c;        // l'alto vero, visto uguale
varying flat vec4 tinta;       // colore e opacità finale
varying flat vec4 fuoco;       // forza del fuoco, contatto morbido, bagliore dal basso, luce del giorno
varying flat vec3 l_sole;
varying flat vec3 l_alto;
varying flat vec3 l_lato;
varying vec4 aria;
varying flat vec3 vicino_caldo;   // la luce degli scoppi e dei fuochi lì attorno
varying flat float sfondo;   // quanto è chiaro il fondo (serve solo nel browser)
varying flat vec4 grana;     // seme, età (0..1), secondi, e: per il fumo quanto si sfrangia, per le fiamme quanto il vento le piega

float a_caso(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	vec3 p0 = MODEL_MATRIX[0].xyz - origine, v0 = MODEL_MATRIX[1].xyz, d2 = MODEL_MATRIX[2].xyz, d3 = MODEL_MATRIX[3].xyz;
	int s = int(INSTANCE_CUSTOM.x + 0.5) >> 6;
	float seme = INSTANCE_CUSTOM.y, vita = max(d2.z, 1e-3), t = tempo_mondo - d3.x;
	bool viva = t >= 0.0 && d2.z > 0.0;
	if (foglio[s].w > 0.5 && viva) {
		// chi ripete rinasce ogni `vita` secondi, un po' diversa ogni volta
		float giro_n = floor(t / vita);
		float nata = d3.x + giro_n * vita;
		viva = nata < spento;
		t -= giro_n * vita;
		seme = fract(seme + giro_n * 0.6180340);
		p0 += deriva * (nata - d3.x);
		if (altro[s].z > 0.0) {
			// uno sbarramento non scoppia due volte nello stesso punto: ogni rinascita ha il suo posto e la sua direzione
			float g = TAU * a_caso(seme + 0.37);
			p0 += vec3(cos(g), 0.0, sin(g)) * altro[s].z * sqrt(a_caso(seme + 0.11)) + vec3(0.0, (a_caso(seme + 0.73) - 0.5) * altro[s].z, 0.0);
			v0.xz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * v0.xz;
		}
	} else {
		viva = viva && t < vita;
	}
	float f = t / vita;
	int forma = int(moto[s].x + 0.5), quale = int(foglio[s].x + 0.5);

	// dov'è: attrito dell'aria, spinta (il caldo sale, le schegge cadono) e vento, in una formula sola
	float k = max(moto[s].y, 0.02);
	vec3 arrivo = vec3(vento.x, 0.0, vento.y) * moto[s].w + vec3(0.0, moto[s].z / k, 0.0);
	vec3 parte = forma == 1 || forma == 3 ? vec3(0.0) : v0;
	float e = exp(-k * t);
	vec3 centro = p0 + arrivo * t + (parte - arrivo) * ((1.0 - e) / k);
	vec3 vel = arrivo + (parte - arrivo) * e;
	float r = mix(d2.x, d2.y, pow(f, misura[s].x));

	vec3 occhio = CAMERA_POSITION_WORLD, n = occhio - centro;
	float d = max(length(n), 1e-3);
	n /= d;
	// lo si decide guardando, non alla nascita: la ripresa di un abbattimento passa in un attimo da trecento metri a dieci
	r *= clamp(d / SI_VEDE_FINO_A, 1.0, max(INSTANCE_CUSTOM.z, 1.0));
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);     // metri per pixel lì dov'è
	if (altro[s].w < 0.0) {
		r = max(r, px * 2.0);      // il piede di una colonna lontana resta una linea continua, non un tratteggio
	}
	float a = COLOR.a * smoothstep(0.0, max(misura[s].y, 1e-3), f) * (1.0 - smoothstep(misura[s].z, 1.0, f));
	// ciò che si vede solo da lontano sfuma prima che ci si arrivi
	a *= altro[s].w > 0.0 ? smoothstep(altro[s].w, altro[s].w * 2.0, d) : 1.0;
	vec3 destra, alto, posto;
	vec2 m = VERTEX.xy;      // -1..1, y in alto
	if (forma == 2) {
		// scintilla: la striscia che lascia in una posa della foto, mai più sottile di un pixel e mezzo
		vec3 dietro = centro - vel * foglio[s].z;
		vec3 asse = centro - dietro;
		destra = cross(asse, n);
		float ld = length(destra);
		destra = ld > 1e-4 ? destra / ld : vec3(1.0, 0.0, 0.0);
		alto = normalize(cross(n, destra));
		float lunga = max(abs(dot(asse, alto)), r * 2.0);
		float largo = max(r, px * 1.5);
		a *= clamp(r / (px * 0.6), 0.25, 1.0);
		posto = centro - alto * lunga * 0.5 + destra * (m.x * largo * 3.0) + alto * (m.y * (lunga * 0.5 + largo));
	} else if (forma == 3) {
		// l'onda d'urto: un quadro coricato sul piano che le è dato, col cerchio disegnato nel fragment
		vec3 piano = normalize(v0);
		destra = normalize(cross(piano, abs(piano.x) < 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0)));
		alto = cross(piano, destra);
		a *= smoothstep(0.3, 1.2, d / max(r, 1e-3));
		posto = centro + (destra * m.x + alto * m.y) * r;
	} else {
		if (quale == 2 && forma == 0 && lume[s].x > 0.0) {
			// lampi e aloni: un quadro piatto infilato nello scafo o nel terreno si vede tagliato. Sta davanti a ciò che illumina, grande uguale sullo schermo
			float via = min(r, d * 0.4);
			centro += n * via;
			r *= 1.0 - via / d;
		}
		// il «su» del disegno è quello vero, finché non si guarda dall'alto: lì si passa piano a quello della camera
		vec3 su = forma == 1 ? normalize(v0) : normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, smoothstep(0.75, 0.97, abs(n.y))));
		float lungo = dot(su, n);
		// la colonna d'acqua resta in piedi, ma di punta si gira verso chi guarda invece di diventare una riga
		float quanto = forma == 1 ? smoothstep(0.25, 0.85, abs(lungo)) : 1.0;
		alto = normalize(su - n * (lungo * quanto) + vec3(1e-5, 0.0, 0.0));
		destra = normalize(cross(alto, n));
		vec2 pe = quale == 1 ? perno.zw : perno.xy;
		if (quale == 2) {
			pe = forma == 1 ? vec2(0.5, 0.92) : vec2(0.5);
		}
		float ang = d3.y + d3.z * t;
		vec2 c = vec2(cos(ang), sin(ang));
		// si gira la terna: così il sole resta dov'è mentre il disegno ruota
		vec3 dd = destra * c.x + alto * c.y, aa = alto * c.x - destra * c.y;
		destra = dd;
		alto = aa;
		vec2 mm = m - vec2(pe.x * 2.0 - 1.0, 1.0 - pe.y * 2.0);
		posto = centro + (destra * mm.x * (forma == 1 ? 1.0 - max(-altro[s].z, 0.0) : 1.0) + alto * mm.y) * r;
		// il chiarore di un fuoco che brucia non sta fermo
		if (quale == 2 && foglio[s].w > 0.5 && (int(INSTANCE_CUSTOM.x + 0.5) & 63) == 8) {
			a *= 0.72 + 0.28 * sin(tempo_mondo * 17.0 + seme * 40.0) * sin(tempo_mondo * 7.3 + seme * 11.0);
		}
		// attraversando uno scoppio lo schermo non si copre tutto: chi è addosso alla camera sfuma
		a *= smoothstep(0.12, 0.75, d / max(r, 1e-3));
		// il fumo di chi cade davanti si attraversa di continuo: quanto più uno sbuffo è grande sullo schermo, tanto meno copre
		a *= 1.0 - foglio[s].z * smoothstep(DIRADA_DA, DIRADA_A, r / d);
		// e da molto lontano non sfarfalla: più tenue invece che più piccolo di un pixel
		a *= clamp(r / px, 0.0, 1.0);
	}
	viva = viva && a > 0.003;
	VERTEX = viva ? (VIEW_MATRIX * vec4(posto, 1.0)).xyz : vec3(0.0);

	float fot = 35.0 * mix(abs(altro[s].x), 1.0, pow(clamp(f, 0.0, 1.0), 1.0 / max(foglio[s].y, 0.01)));
	// punto di partenza negativo: prima il lampo (i primi due disegni), poi si salta fin lì. In mezzo la contraerea è una stella a punte
	fot = altro[s].x < 0.0 && t < LAMPO_S ? 1.6 * t / LAMPO_S : fot;
	if (foglio[s].w > 0.5 && forma == 1) {
		fot = mod(f * 36.0 + seme * 36.0, 36.0);     // la fiamma gira in tondo
	}
	float primo = floor(fot);
	// la fiamma che brucia su qualcosa (cicla, sta in piedi, tocca) ha numero -1: nel fragment le si toglie la base squadrata
	bool fiamma = foglio[s].w > 0.5 && forma == 1 && misura[s].w > 0.0;
	bool sfrangia = quale == 1 && lume[s].x >= 0.0 && altro[s].w >= 0.0;
	grana = vec4(seme, f, t, fiamma ? dot(vec3(vento.x, 0.0, vento.y) - deriva, destra) * 0.012 : (sfrangia ? grana_forza : 0.0));
	cosa = vec4(forma == 3 ? 3.0 : (fiamma ? -1.0 : float(quale)), quale == 2 ? float(int(INSTANCE_CUSTOM.x + 0.5) & 63) : primo, foglio[s].w > 0.5 && forma == 1 ? mod(primo + 1.0, 36.0) : min(primo + 1.0, 35.0), fract(fot));
	float lato_px = quale == 2 ? 256.0 : CELLA * float(quale == 1 ? textureSize(foglio_b, 0).x : textureSize(foglio_a, 0).x);
	q = vec4(m.x * 0.5 + 0.5, 0.5 - m.y * 0.5, posto.y - INSTANCE_CUSTOM.w, clamp(log2(lato_px * px / (2.0 * max(r, 1e-3))), 0.0, 4.5));
	if (forma == 2) {
		q.w = 1.0;
	}
	sole_c = vec3(dot(sole_dir, destra), dot(sole_dir, alto), dot(sole_dir, n));
	su_c = vec3(destra.y, alto.y, n.y);
	tinta = vec4(COLOR.rgb, a);
	fuoco = vec4(lume[s].x * exp(-f * lume[s].y) * (0.85 + 0.3 * a_caso(seme)), misura[s].w, lume[s].w * exp(-f * altro[s].y * mix(1.0, 0.55, buio)) * mix(1.0, 1.5, buio), lume[s].z);
	l_sole = sole_colore * sole_tra_nuvole(centro);
	l_sole = mix(l_sole, vec3(dot(l_sole, vec3(0.3, 0.5, 0.2))), sole_neutro);
	// dentro il fumo la luce del cielo rimbalza e perde un po' del suo azzurro
	l_alto = luce_cielo(vec3(0.0, 1.0, 0.0));
	// (e in una colonna di due chilometri lo perde quasi tutto: se no, contro il cielo, il nero della nafta diventa blu)
	bool grande = altro[s].w < 0.0;
	float grigio = grande ? 0.85 : 0.45;
	l_alto = mix(l_alto, vec3(dot(l_alto, vec3(0.3, 0.5, 0.2))), grigio);
	l_lato = luce_cielo(vec3(0.0, -0.2, 0.0));
	l_lato = mix(l_lato, vec3(dot(l_lato, vec3(0.3, 0.5, 0.2))), grigio);
	vicino_caldo = baglio_su(centro + vec3(origine.x, 0.0, origine.z), n, 1.0);
	aria = aria_verso(centro, occhio);
	sfondo = uscita_dietro((centro.y - occhio.y) / max(distance(centro, occhio), 0.01));
	if (grande) {
		aria.a *= 1.0 + altro[s].w;
		aria.rgb = mix(aria.rgb, vec3(1.0, 0.97, 0.95) * dot(aria.rgb, vec3(0.3, 0.5, 0.2)), 0.6);
	}
}

vec2 nella_cella(float i, vec2 uv) {
	return (vec2(mod(i, 6.0), floor(i / 6.0)) + clamp(uv, 0.012, 0.988)) * CELLA;
}

// il calore diventa colore: brace, arancio, giallo, quasi bianco. Mai oltre 2,0: di più lo schermo del telefono taglia
vec3 brace(float c) {
	// brace scura, arancio pieno, giallo caldo, quasi bianco (i colori della fotografia, resi lineari)
	vec3 x = mix(vec3(0.10, 0.008, 0.001), vec3(0.72, 0.085, 0.008), smoothstep(0.10, 0.36, c));
	x = mix(x, vec3(1.45, 0.42, 0.045), smoothstep(0.36, 0.60, c));
	x = mix(x, vec3(1.95, 0.98, 0.24), smoothstep(0.60, 0.80, c));
	x = mix(x, vec3(2.0, 1.75, 1.10), smoothstep(0.82, 1.0, c));
	return x * smoothstep(0.0, 0.16, c);
}

vec3 quadro(vec3 v) {
	return max(v, vec3(0.0)) * max(v, vec3(0.0));
}

void fragment() {
	vec3 c;
	float copre;
	if (cosa.x > 2.5) {
		// l'onda d'urto: un anello sottile e irregolare, che si assottiglia allargandosi
		vec2 p = q.xy * 2.0 - 1.0;
		float d = length(p), spesso = mix(0.26, 0.07, grana.y);
		float n = texture(rumore, vec3(p * 0.8 + grana.x * 5.0, grana.x * 3.0 + grana.z * 0.1)).r;
		float banda = smoothstep(1.0 - spesso * 2.4, 1.0 - spesso * 0.5, d) * (1.0 - smoothstep(1.0 - spesso * 0.5, 1.0, d)) * smoothstep(0.15, 0.75, n);
		copre = banda * tinta.a;
		c = tinta.rgb * (l_sole * 0.55 + l_alto * 0.9) * copre;
		c = mix(c, aria.rgb * copre, aria.a);
	} else if (cosa.x > 1.5) {
		// i pezzi piccoli: già colorati, col colore moltiplicato per la copertura
		vec2 cella = vec2(mod(cosa.y, 4.0), floor(cosa.y / 4.0));
		vec4 p = textureLod(minuti, (cella + clamp(q.xy, 0.01, 0.99)) * 0.25, min(q.w, 4.0));
		p.rgb = da_foto(p.rgb);
		// i pezzetti di lamiera sono disegnati quasi neri: qui prendono la vernice di chi è colpito, se no da vicino sono puntini
		p.rgb = cosa.y > 13.5 ? mix(p.rgb, vec3(0.53 * p.a), 0.6) : p.rgb;
		copre = p.a * tinta.a;
		vec3 giorno = l_sole * (0.45 + 0.35 * max(sole_c.z, 0.0)) + l_alto * 0.9;
		c = p.rgb * tinta.rgb * tinta.a * mix(vec3(fuoco.x), giorno, fuoco.w);
		// il punto caldo dei colpi a segno (lampi 2-4 con una tinta calda: quelli bianchi di scoppi e contraerea restano com'erano)
		if (cosa.y > 1.5 && cosa.y < 4.5 && tinta.b < 0.6) {
			vec2 r = q.xy * 2.0 - 1.0;
			float d2 = dot(r, r);
			float alone = exp(-d2 * 10.0) * (1.0 - smoothstep(0.4, 0.8, d2)) * tinta.a;
			c += tinta.rgb * alone * fuoco.x * 0.4;
			copre = min(copre + alone * 0.2, 1.0);
		}
		c = mix(c, aria.rgb * copre, aria.a);
		// la luce pura somma, non copre: quanto più è fuoco tanto meno nasconde quello che ha dietro
		copre *= mix(0.35, 1.0, fuoco.w);
	} else {
		vec2 uv = q.xy;
		float lingua = 1.0;
		if (cosa.x < -0.5) {
			// nel filmato il fuoco è un getto coi lati dritti e il fondo piatto: tanti vicini, da lontano, erano una fila di cubetti gialli.
			// Qui ondeggia, si stringe salendo e sotto sfuma a lingue. 0,5236 = un dodicesimo di giro: il ciclo dei 36 disegni si chiude
			float alta = clamp((0.86 - uv.y) / 0.72, 0.0, 1.0), passo = (cosa.y + cosa.w) * 0.5236;
			uv.x = 0.5 + (uv.x - 0.5) * (0.80 + 0.75 * alta) + 0.045 * alta * sin(alta * 7.0 - passo * 2.0);
			// le lingue si strappano salendo e il vento le piega
			float n = texture(rumore, vec3(uv * vec2(1.9, 1.3) + vec2(grana.x * 5.0, grana.z * 0.9), grana.x + grana.z * 0.2)).r;
			uv.x += ((n - 0.5) * 0.24 - clamp(grana.w, -0.22, 0.22)) * alta;
			lingua = smoothstep(0.0, 0.30, alta + 0.10 * sin(uv.x * 31.0 + passo) + 0.05 * sin(uv.x * 67.0 - passo * 2.0));
		}
		vec2 ua = nella_cella(cosa.y, uv), ub = nella_cella(cosa.z, uv);
		vec4 a0, b0, a1, b1;
		// fra un fotogramma e l'altro ogni punto si sposta lungo il suo moto: 36 disegni sembrano un filmato
		if (cosa.x < 0.5) {
			vec2 va = (textureLod(moto_a, ua, 0.0).rg * 2.0 - 1.0) * moto_max.x, vb = (textureLod(moto_a, ub, 0.0).rg * 2.0 - 1.0) * moto_max.x;
			ua = nella_cella(cosa.y, uv - va * cosa.w);
			ub = nella_cella(cosa.z, uv + vb * (1.0 - cosa.w));
			a0 = textureLod(foglio_a, vec3(ua, 0.0), q.w); b0 = textureLod(foglio_a, vec3(ua, 1.0), q.w);
			a1 = textureLod(foglio_a, vec3(ub, 0.0), q.w); b1 = textureLod(foglio_a, vec3(ub, 1.0), q.w);
		} else {
			vec2 va = (textureLod(moto_b, ua, 0.0).rg * 2.0 - 1.0) * moto_max.y, vb = (textureLod(moto_b, ub, 0.0).rg * 2.0 - 1.0) * moto_max.y;
			ua = nella_cella(cosa.y, uv - va * cosa.w);
			ub = nella_cella(cosa.z, uv + vb * (1.0 - cosa.w));
			a0 = textureLod(foglio_b, vec3(ua, 0.0), q.w); b0 = textureLod(foglio_b, vec3(ua, 1.0), q.w);
			a1 = textureLod(foglio_b, vec3(ub, 0.0), q.w); b1 = textureLod(foglio_b, vec3(ub, 1.0), q.w);
		}
		vec4 la = mix(a0, a1, cosa.w), lb = mix(b0, b1, cosa.w);
		if (cosa.x > 0.5 && grana.w > 0.0) {
			// fumo: densità che cambia da punto a punto e da sbuffo a sbuffo, e alla fine si strappa invece di svanire tutto insieme
			float n = texture(rumore, vec3(q.xy * 1.4 + grana.x * vec2(7.0, 13.0) + grana.z * vec2(0.02, -0.04), grana.x * 3.0 + grana.z * 0.05)).r;
			lingua *= 1.0 - grana.w * mix(0.28, 0.70, grana.y * grana.y) * (1.0 - smoothstep(0.25, 0.70, n));
		}
		// fra una lingua e l'altra si vede attraverso
		lingua *= cosa.x < -0.5 ? smoothstep(0.12, 0.48, lb.a) : 1.0;
		la *= lingua;
		lb *= lingua;
		// le sei luci sono salvate con la radice quadrata e già moltiplicate per la copertura
		vec3 davanti = vec3(la.r, la.b, lb.b), contro = vec3(la.g, lb.r, lb.g);      // destra, alto, davanti / sinistra, basso, dietro
		davanti *= davanti;
		contro *= contro;
		float sole = dot(quadro(sole_c), davanti) + dot(quadro(-sole_c), contro);
		float su = dot(quadro(su_c), davanti) + dot(quadro(-su_c), contro);
		float giu = dot(quadro(-su_c), davanti) + dot(quadro(su_c), contro);
		float tutte = dot(davanti + contro, vec3(1.0));
		float lati = max(tutte - su - giu, 0.0);
		copre = la.a;
		vec3 giorno = l_sole * sole * 2.1 + l_alto * (su * 0.75 + lati * 0.13) + l_lato * (giu * 0.6 + lati * 0.2);
		if (fuoco.x < 0.0) {
			// acqua: con la luce piena del fumo chiaro una colonna usciva dallo schermo tutta bianca, una sagoma senza pieghe, e all'alba color
			// sabbia. Qui le pieghe contano il doppio, il corpo denso in ombra prende il cielo e ciò che ha dietro, e il sole tinge poco
			float s_piega = sole / max(la.a, 0.05);
			vec3 sole_acqua = mix(l_sole, vec3(dot(l_sole, vec3(0.3, 0.5, 0.2))), ACQUA_GRIGIA);
			giorno = la.a * (sole_acqua * s_piega * s_piega * ACQUA_SOLE + l_alto * vec3(0.86, 1.0, 1.08) * (su * 0.6 + lati * 0.08) / max(la.a, 0.05) * ACQUA_CIELO + aria.rgb * ACQUA_VETRO);
		}
		c = tinta.rgb * giorno * fuoco.w;
		// dove il fumo è sottile la luce lo attraversa: senza questo, contro il cielo, sembra un buco blu
		c += (l_sole * 0.09 + l_alto * 0.28) * la.a * (1.0 - la.a) * fuoco.w * (fuoco.x < 0.0 ? 0.5 : 1.0);
		// il fumo sopra le fiamme è acceso da sotto
		c += tinta.rgb * vec3(1.6, 0.42, 0.06) * (giu + lati * 0.3) * fuoco.z;
		c += tinta.rgb * vicino_caldo * la.a * (fuoco.x < 0.0 ? 0.35 : 1.3);
		c = mix(c, aria.rgb * copre, aria.a);
		// anche il fuoco ha le sue pieghe: dove la palla fa ombra a sé stessa è più scuro
		float pieghe = mix(0.55, 1.25, clamp(davanti.z / max(la.a, 0.05) * 1.7, 0.0, 1.0));
		// il cuore di un fuoco che brucia è più chiaro del resto, e trema
		float cuore = 0.0;
		if (cosa.x < -0.5) {
			vec2 qc = (q.xy - vec2(0.5, 0.74)) * vec2(5.0, 3.4);
			cuore = exp(-dot(qc, qc)) * (0.75 + 0.25 * sin(grana.z * 13.0 + grana.x * 30.0));
		}
		c += brace(clamp(lb.a * min(fuoco.x, 1.15) * mix(0.9, 1.04, pieghe) + cuore * lb.a * 0.5, 0.0, 1.0)) * pieghe * (1.0 - aria.a * 0.8) * step(0.001, fuoco.x);
		c *= tinta.a;
		copre *= tinta.a;
		if (cosa.x < -0.5 && grana_forza > 0.0) {
			// braci che salgono sopra le lingue, allungate nel verso in cui vanno: sono nel quadro della fiamma, non costano particelle
			float e = 0.0;
			for (int i = 0; i < 4; i++) {
				float k = float(i) + grana.x * 9.0, fase = fract(grana.z * 0.75 + k * 0.27);
				vec2 dove = vec2(0.5 + 0.22 * sin(k * 7.0 + fase * 3.0) * (0.4 + fase) - grana.w * fase, 0.58 - fase * 0.56);
				e += smoothstep(0.024, 0.006, length((q.xy - dove) * vec2(1.0, 0.4))) * (1.0 - fase);
			}
			e = min(e, 1.0) * tinta.a * (1.0 - aria.a * 0.8);
			c += brace(0.72) * e;
			copre = min(copre + e * 0.6, 1.0);
		}
	}
	// dove tocca mare o terra il fumo si sfuma con la quota: niente taglio netto, e niente lettura della profondità dello schermo
	float tocca = fuoco.y > 0.0 ? smoothstep(-0.25 * fuoco.y, fuoco.y, q.z) : 1.0;
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(c * tocca, copre * tocca, aria.rgb * sfondo);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#else
	ALBEDO = c * tocca;
	ALPHA = copre * tocca;
#endif
}
