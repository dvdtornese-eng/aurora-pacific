shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: le scie continue (vedi nastri.gd). Ogni istanza è un TRATTO tra due punti della scia, scritto una volta.
// Il vertex shader calcola dall'età di ciascun capo dove sono finiti i due punti (vento, salita, serpeggio), ci passa in mezzo
// con una curva (niente spigoli), gira il nastro verso la camera e decide larghezza e forza. Due tratti vicini usano gli
// stessi numeri per il punto che hanno in comune, quindi i bordi del giunto coincidono esattamente: né fessure né doppioni.
//
// Dati di un'istanza (il nodo sta all'identità, quindi MODEL_MATRIX sono i numeri grezzi):
//   (posizioni in coordinate VERE: meno `origine` sono quelle di scena)
//   colonna 0 = posizione del capo vecchio, 2 = posizione del capo nuovo
//   colonna 1 = (nato capo vecchio, metri di scia al capo nuovo, curva al capo vecchio)
//   colonna 3 = (forza+largo nuovo, forza+largo vecchio + 2^22·capi, curva al capo nuovo)
//   COLOR     = (velocità del capo vecchio, secondi fra i due capi)      CUSTOM = (velocità del capo nuovo, stile + seme)
//               capi: 1 = la scia comincia qui, 2 = finisce qui. Curva: quanto e verso dove gira la scia in quel punto (1/m).
//   COLOR e CUSTOM nel browser arrivano a 16 bit (vedi sedici_bit.gd): lì vanno solo numeri a cui undici cifre bastano.
// I metri al capo vecchio si rifanno qui: metri nuovi meno la lunghezza del tratto (nastri.gd li conta allo stesso modo).
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
// una riga per stile (la tabella sta in nastri.gd)
uniform vec4 misure[16];   // raggio alla nascita, raggio a fine vita, vita (s), opacità
uniform vec4 colore_da[16]; // rgb lineare alla nascita, a: quanto il bordo è strappato (0..1)
uniform vec4 colore_a[16]; // rgb lineare a fine vita, a: metri di scia per un ciclo del rumore
uniform vec4 moto[16];     // salita (m/s), quanto segue il vento (0..1), serpeggio (m), fuoco in testa (0..1)

const float MARGINE = 1.5;   // il quadro è più largo del fumo: il rumore del bordo può uscire

const vec2 CHIARO_VICINO = vec2(0.012, 0.045);   // vapore e benzina: da quanto larghi (mezze altezze dello schermo) a quanto spariscono
varying vec4 q;       // x: metri di scia / grana, y: traverso (-MARGINE..MARGINE), z: età/vita, w: forza
varying vec4 sole;    // sole lungo il lato, verso la camera, lungo la scia; w: età (s)
varying vec3 ambiente;
varying vec3 albedo;
varying vec4 aria;
varying float sfondo;  // quanto è chiaro il fondo (serve solo nel browser)
varying vec4 stile;   // x: strappo, y: fuoco, z: seme, w: quanto riempie lo schermo (0..1)
varying float quota;
varying float punta;   // 0 sul taglio di un capo della scia, 1 dentro

// dove il vento e il calore hanno portato un punto di età eta (s); «deriva» è la velocità di quello spostamento,
// «piega» quanto il serpeggio inclina la scia (metri di lato per ogni metro di scia), «torce» quanto la fa girare (1/m)
vec3 spostamento(float eta, float s, int st, float seme, out vec3 deriva, out vec3 piega, out vec3 torce) {
	vec3 w = vec3(vento.x, 0.0, vento.y) * moto[st].y;
	float a = 1.0 - exp(-eta / 1.5);             // il vento lo prende piano
	float b = exp(-eta / 2.5);                   // il caldo sale e poi si ferma
	vec3 d = w * (eta - 1.5 * a) + vec3(0.0, moto[st].x * (2.5 * (1.0 - b) + 0.35 * eta), 0.0);
	deriva = w * a + vec3(0.0, moto[st].x * (b + 0.35), 0.0);
	// serpeggio: il fumo vecchio non resta una riga, si torce. Onde lunghe (parecchi tratti), altrimenti il nastro si piega su di sé
	float amp = moto[st].z * smoothstep(0.0, 2.2, eta);
	float k = 1.0 / max(colore_a[st].a, 1.0);
	vec3 kk = vec3(0.75, 0.95, 0.62) * k;
	vec3 fase = s * kk + seme * vec3(40.0, 120.0, 200.0) + eta * vec3(0.7, 0.5, 0.6);
	d += amp * vec3(sin(fase.x), 0.7 * sin(fase.y), cos(fase.z));
	piega = amp * kk * vec3(cos(fase.x), 0.7 * cos(fase.y), -sin(fase.z));
	torce = -amp * kk * kk * vec3(sin(fase.x), 0.7 * sin(fase.y), cos(fase.z));
	return d;
}

// la curva di un punto, tre numeri in uno (8 bit ciascuno, fino a 0,04 per metro = raggio 25 m)
vec3 curva_di(float n) {
	float z = floor(n / 65536.0);
	float y = floor((n - z * 65536.0) / 256.0);
	float x = n - z * 65536.0 - y * 256.0;
	return (vec3(x, y, z) - 128.0) / 127.0 * 0.04;
}

void vertex() {
	vec3 P0 = MODEL_MATRIX[0].xyz - origine, V0 = COLOR.rgb, P1 = MODEL_MATRIX[2].xyz - origine, V1 = INSTANCE_CUSTOM.xyz;
	vec3 ore = MODEL_MATRIX[1].xyz, altro = MODEL_MATRIX[3].xyz;
	float t0 = ore.x, t1 = ore.x + COLOR.a;
	int nuovo = int(altro.x + 0.5), vecchio = int(altro.y + 0.5), capi = vecchio >> 22;
	float f0 = float(vecchio & 1023) / 1023.0, l0 = float((vecchio >> 10) & 4095);
	float f1 = float(nuovo & 1023) / 1023.0, l1 = float(nuovo >> 10);
	int st = int(INSTANCE_CUSTOM.w);
	float seme = fract(INSTANCE_CUSTOM.w);
	float vita = misure[st].z;
	float u_in = VERTEX.x, lato_v = VERTEX.y * MARGINE;
	if (f0 + f1 <= 0.0 || tempo_mondo - t1 > vita || tempo_mondo < t0) {
		// tratto morto (o non ancora nato, nel replay all'indietro): triangoli di area zero
		VERTEX = vec3(0.0);
	} else {
		float dt = max(t1 - t0, 1e-4);
		float s1 = ore.y;
		float s0 = s1 - length(P1 - P0) - moto[st].x * (t1 - t0) * 0.6;
		// all'indietro nel tempo il tratto si accorcia dalla parte nuova
		float u = min(u_in, clamp((tempo_mondo - t0) / dt, 0.0, 1.0));
		vec3 d0v, d1v, g0, g1, h0, h1;
		vec3 Q0 = P0 + spostamento(max(tempo_mondo - t0, 0.0), s0, st, seme, d0v, g0, h0);
		vec3 Q1 = P1 + spostamento(max(tempo_mondo - t1, 0.0), s1, st, seme, d1v, g1, h1);
		vec3 M0 = (V0 - d0v + g0 * length(V0)) * dt, M1 = (V1 - d1v + g1 * length(V1)) * dt;
		// le tangenti non possono essere molto più lunghe del tratto (la direzione ai capi non cambia)
		float lungo = length(Q1 - Q0);
		M0 *= min(1.0, 1.6 * lungo / max(length(M0), 1e-5));
		M1 *= min(1.0, 1.6 * lungo / max(length(M1), 1e-5));
		float u2 = u * u, u3 = u2 * u;
		vec3 p = (2.0 * u3 - 3.0 * u2 + 1.0) * Q0 + (u3 - 2.0 * u2 + u) * M0 + (-2.0 * u3 + 3.0 * u2) * Q1 + (u3 - u2) * M1;
		vec3 tg = (6.0 * u2 - 6.0 * u) * (Q0 - Q1) + (3.0 * u2 - 4.0 * u + 1.0) * M0 + (3.0 * u2 - 2.0 * u) * M1;
		if (dot(tg, tg) < 1e-6) {
			tg = Q1 - Q0 + vec3(0.0, 1e-4, 0.0);
		}
		tg = normalize(tg);

		float eta = max(tempo_mondo - mix(t0, t1, u), 0.0);
		float f = clamp(eta / vita, 0.0, 1.0);
		float r = mix(misure[st].x, misure[st].y, pow(f, 0.55)) * mix(l0, l1, u) / 256.0 * mix(0.55, 1.0, clamp(eta * 9.0, 0.0, 1.0));
		// la colonna di chi precipita resta piena e nera molto più a lungo
		float a = misure[st].w * mix(f0, f1, u) * pow(1.0 - f, mix(1.25, 0.55, moto[st].w)) * clamp(eta * 14.0 + 0.2, 0.0, 1.0);

		vec3 verso = CAMERA_POSITION_WORLD - p;
		float d = length(verso);
		verso /= max(d, 1e-4);
		vec3 c = cross(tg, verso);
		float sn = length(c);
		// guardato di punta il nastro si stringe (senza mai rigirarsi di colpo)
		vec3 lato = c / max(sn, 0.22);
		// mai più sottile di un pixel e mezzo: da lontano più trasparente, invece
		float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float minimo = px * 0.9;
		if (r < minimo) {
			a *= max(0.3, r / minimo);
			r = minimo;
		}
		// da vicinissimo sparisce invece di coprire lo schermo; un nastro largo visto di punta si schiaccerebbe in lame: si dirada
		a *= smoothstep(1.5, 7.0, d) * (1.0 - smoothstep(0.16, 0.8, r / d));
		// il fumo già largo che si attraversa volando (come gli sbuffi, DIRADA in particelle.gdshader): lì si vedrebbero solo macchie e
		// orli accesi dal sole. Quello appena uscito no: è attaccato all'aereo e la ripresa di un abbattimento lo guarda da pochi metri
		float riempie = smoothstep(0.05, 0.18, r / d);
		a *= 1.0 - 0.92 * riempie * smoothstep(0.03, 0.16, f);
		// vapore e benzina sono fili chiari: accanto alla camera diventerebbero assi bianche, quindi si sciolgono subito e a ogni età
		a *= 1.0 - step(0.8, colore_da[st].r) * smoothstep(CHIARO_VICINO.x, CHIARO_VICINO.y, r / d * abs(PROJECTION_MATRIX[1][1]));
		// accanto alla camera il nastro è anche più stretto: i triangoli enormi diventerebbero lame scure
		r = min(r, d * 0.16);
		a *= mix(1.0, 0.45 + 0.55 * smoothstep(0.06, 0.5, sn), clamp((r / d - 0.006) * 70.0, 0.0, 1.0));
		// largo E vicino: di punta i triangoli si aprono a ventaglio e si accavallano (righe nere): lì sparisce del tutto
		a *= mix(1.0, smoothstep(0.1, 0.6, sn), smoothstep(0.05, 0.16, r / d));
		// dalla parte interna di una curva il lato non può andare oltre il centro della curva (vista così com'è sullo
		// schermo), se no il nastro si accartoccia: lì si stringe. La curva è un dato del punto, uguale per i due tratti
		float largo = r * lato_v;
		float ks = dot(mix(curva_di(ore.z) + h0, curva_di(altro.z) + h1, u), c / max(sn, 1e-4));
		if (largo * ks > 0.0) {
			float tetto = max(0.8 * sn * sn / max(abs(ks), 1e-5), r * 0.15);
			// quel lato stretto si fa anche più tenue: dove il nastro si piega su di sé gli strati si sommerebbero in lame scure
			a *= mix(0.3, 1.0, clamp(tetto / max(abs(largo), 1e-4), 0.0, 1.0));
			largo = sign(largo) * min(abs(largo), tetto);
		}
		vec3 mondo = p + lato * largo;
		quota = mondo.y;
		punta = 1.0;
		if ((capi & 1) != 0) {
			punta = u_in * 1.6;
		}
		if ((capi & 2) != 0) {
			punta = min(punta, (1.0 - u_in) * 1.6);
		}
		VERTEX = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;

		float s = mix(s0, s1, u);
		q = vec4(s / colore_a[st].a, lato_v, f, a);
		vec3 lato_n = sn > 1e-4 ? c / sn : vec3(0.0, 1.0, 0.0);
		vec3 fronte = normalize(cross(lato_n, tg));
		sole = vec4(dot(lato_n, sole_dir), dot(fronte, sole_dir), dot(tg, sole_dir), eta);
		// dentro il fumo la luce del cielo rimbalza e perde un po' del suo azzurro (come in particelle.gdshader)
		ambiente = luce_cielo(vec3(0.0, 0.35, 0.0)) * (1.0 + 0.35 * lato_n.y * sign(lato_v));
		ambiente = mix(ambiente, vec3(dot(ambiente, vec3(0.3, 0.5, 0.2))), 0.65);
		albedo = mix(colore_da[st].rgb, colore_a[st].rgb, clamp(f * mix(1.6, 0.9, moto[st].w), 0.0, 1.0));
		aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
		sfondo = uscita_dietro(-verso.y);
		stile = vec4(colore_da[st].a, moto[st].w, seme, riempie);
	}
}

void fragment() {
	float vn = q.y, f = q.z, eta = sole.w;
	// vicino a chi la lascia la scia è liscia e piena, poi si strappa
	float strappo = stile.x * (0.35 + 0.65 * smoothstep(0.0, 0.22, f));
	vec2 p = vec2(q.x * 0.20 + stile.z * 13.7, vn * 0.19 + stile.z * 7.1);
	vec4 n1 = texture(rumore, p + vec2(eta * 0.012, eta * 0.005), stile.w * 1.5);
	vec4 n2 = texture(rumore, p * vec2(2.9, 2.3) + vec2(-eta * 0.031, eta * 0.017) + (n1.gb - 0.5) * 0.11, stile.w * 2.5);
	// il bordo: i grandi sbuffi lo gonfiano e lo mordono, il dettaglio lo sfilaccia
	float r = abs(vn) + ((0.5 - n1.r) * 1.7 + (0.5 - n2.a) * 0.7) * strappo;
	float corpo = 1.0 - smoothstep(0.12, 1.22, r);
	corpo *= 1.0 - smoothstep(MARGINE - 0.35, MARGINE, abs(vn));
	// dove la scia comincia o finisce: punta tonda e sfrangiata, mai un taglio dritto
	float tondo = clamp(punta, 0.0, 1.0);
	corpo *= smoothstep(0.0, 1.0, tondo * (1.6 - min(abs(vn), 1.0) * 0.7) - (0.5 - n2.a) * 0.9 * (1.0 - tondo));
	float grumi = 0.6 * n1.r + 0.4 * n2.a;
	float densita = corpo * mix(1.0, 0.25 + 1.5 * grumi, strappo);
	// con l'età i buchi si allargano
	float soglia = f * 0.42 * stile.x;
	float a = q.w * smoothstep(soglia, soglia + 0.8, densita);

	// il fumo scuro (aerei colpiti, detriti) ha due strati: un cuore fitto appena uscito, che scurisce, e attorno un velo che poi si dirada
	float scuro = step(dot(albedo, vec3(0.3, 0.5, 0.2)), 0.16);
	float nucleo = (1.0 - smoothstep(0.1, 0.8, r)) * (1.0 - smoothstep(0.08, 0.5, f)) * scuro * clamp(tondo, 0.0, 1.0);
	a *= 1.0 - scuro * 0.55 * smoothstep(0.1, 0.5, f) * smoothstep(0.25, 0.9, abs(vn));
	a = max(a, min(q.w * 1.25, 1.0) * nucleo);

	// volume finto: un cilindro di fumo illuminato dal lato del sole, con i grumi in rilievo
	float v = clamp(vn, -1.0, 1.0);
	vec2 g = (n1.gb - 0.5) + 0.55 * (n2.gb - 0.5);
	// il rilievo si spegne con l'età e ha un limite: sul fumo vecchio visto da vicino farebbe righe nere
	float rilievo = clamp((g.x * sole.z + g.y * sole.x) * 2.6 * strappo, -0.4, 0.4) * (1.0 - smoothstep(0.15, 0.5, f));
	float ndl = sole.x * v + sole.y * sqrt(max(1.0 - v * v, 0.0)) - rilievo;
	float diffusa = clamp(ndl * 0.6 + 0.42, 0.0, 1.0);
	vec3 luce = ambiente * 0.8 + sole_colore * diffusa * diffusa * 0.85;
	// sole dietro il fumo: le parti sottili si accendono
	float controluce = pow(max(-sole.y, 0.0), 5.0) * (1.0 - corpo * 0.8);
	luce += sole_colore * controluce * 0.5;
	// dove il fumo è sottile la luce lo attraversa e lo schiarisce: senza questo, contro il mare, il bordo sembra blu
	vec3 tinta = mix(albedo, max(albedo, vec3(0.20, 0.19, 0.18)), (1.0 - corpo) * 0.75);
	vec3 c = tinta * luce * (0.55 + 0.9 * n2.a * strappo + 0.45 * (1.0 - strappo));
	c = mix(c * (1.0 - 0.45 * nucleo), aria.rgb, aria.a);

	// chi brucia o precipita: la fiamma che resta indietro. Si guarda anche da dieci metri (la ripresa di un abbattimento): lingue
	// larghe e sfocate col cuore quasi bianco. Il rumore fino del fumo, piegato su di sé, lì sembrava marmo venato di marrone
	vec3 fuoco = vec3(0.0);
	if (stile.y > 0.0 && eta < 0.7) {
		vec4 lingue = textureLod(rumore, vec2(q.x * 0.33 + stile.z * 5.3, vn * 0.16 + stile.z * 3.1 + eta * 0.05), 3.0);
		vec4 guizzi = textureLod(rumore, vec2(q.x * 0.71 - eta * 0.4, vn * 0.27 + stile.z * 9.7), 2.6);
		float scosta = (lingue.r - 0.5) * 1.5 + (guizzi.a - 0.5) * 0.7;
		// si assottiglia e si spezza in lingue mentre si spegne
		float vecchia = clamp(eta / 0.42, 0.0, 1.0);
		float traverso = abs(vn + scosta * mix(0.25, 0.8, vecchia));
		float calore = (1.0 - smoothstep(0.0, mix(1.05, 0.70, vecchia), traverso)) * exp(-eta / 0.135);
		calore = clamp(calore * (1.15 + scosta * mix(0.3, 1.4, vecchia)) - vecchia * 0.10, 0.0, 1.0) * step(0.001, q.w) * tondo;
		// filamenti tirati lungo la corsa, tra giallo e arancio: senza, da vicino sembrava una pennellata liscia (28/12). Cambiano solo il calore di
		// ciò che già brucia, mai fino al bruno: il marmo venato del 22/12 non torna
		vec4 fili = textureLod(rumore, vec2(q.x * 0.55 - eta * 0.8 + stile.z * 2.3, vn * 0.62 + (lingue.g - 0.5) * 0.35 + stile.z * 6.1), 1.6);
		float vivo = calore + ((fili.a - 0.45) * 0.60 + (fili.r - 0.5) * 0.50) * smoothstep(0.12, 0.45, calore);
		calore = clamp(vivo, min(calore, 0.34), max(calore, 0.70));      // tra arancio pieno e giallo: il cuore resta chiaro, il bruno non torna
		fuoco = mix(vec3(0.75, 0.09, 0.006), vec3(1.55, 0.44, 0.045), smoothstep(0.04, 0.32, calore));
		fuoco = mix(fuoco, vec3(1.95, 1.05, 0.28), smoothstep(0.28, 0.62, calore));
		fuoco = mix(fuoco, vec3(2.0, 1.75, 1.15), smoothstep(0.62, 0.95, calore));
		float acceso = smoothstep(0.0, 0.30, calore) * stile.y;
		fuoco *= acceso * (1.0 - aria.a * 0.6);
		// dove c'è fiamma il fumo non c'è ancora: se no i suoi grumi neri la rigano
		c *= 1.0 - 0.92 * acceso;
		a = max(a, acceso * 0.85);
	}
	// il fumo che tocca il mare si sfuma con la quota (niente profondità dello schermo)
	float terra = smoothstep(-0.3, 1.6, quota);
	a *= terra;
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(c * a + fuoco * terra, a, aria.rgb * sfondo);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#else
	ALBEDO = c * a + fuoco * terra;
	ALPHA = a;
#endif
}
