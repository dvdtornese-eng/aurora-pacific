shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: traccianti, vampe di bocca e sbuffi di sparo in un disegno solo (vedi traccianti.gd).
// Ogni istanza è un quadro steso nel piano di vista: un colpo (testa e coda sulla sua traiettoria), una vampa o uno sbuffo.
// Un colpo ha anche il suo filo di fumo, nella stessa istanza (VERTEX.z = 0): resta nell'aria dove il colpo è passato, si allarga e si
// scioglie. Senza, e con una luce uguale fino all'ultimo metro, i traccianti sembravano aghi appesi al cielo (Davide, 22/12).
//
// Dati di un'istanza (nodo all'identità: MODEL_MATRIX sono numeri grezzi):
//   colonna 0 = punto di partenza in coordinate VERE, 1 = velocità (o direzione della vampa), 2 = (quanto brucia, fermato dopo, tipo + seme),
//   colonna 3 = (nato, classe 0 colpo / 1 vampa / 2 sbuffo, grandezza della vampa o resistenza dell'aria del colpo in 1/m)
// Le coordinate vere meno `origine` danno quelle di scena: allo scatto dell'origine mobile non c'è niente da riscrivere.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform vec4 cuore[8];    // rgb del corpo della scia, a: metà larghezza vera (m)
uniform vec4 alone[8];    // rgb del filo di bordo e della coda, a: lunghezza della scia (m)
uniform sampler2D minuti : source_color, repeat_disable, filter_linear_mipmap;

const float G = 9.8;      // come la simulazione (REGOLE.caduta)
const float LENTO = 0.65;  // i traccianti degli aerei si guardano rallentati, sulla loro stessa strada (Traccianti.LENTO)
const float FILO = 0.6;   // secondi che il fumo resta visibile dopo il passaggio (Traccianti.FILO)
const float ALONE = 2.0;  // quante mezze larghezze del filo prende l'alone morbido attorno
const float CEDE = 16.0;  // quanto (m) cala in più mentre finisce di bruciare: vedi Traccianti.CEDE

varying vec4 q;            // colpi: x = metri lungo la scia dalla coda, y = traverso (-1..1), z = lunghezza, w = forza
varying flat vec4 cosa;    // x: classe, y: tipo, z: seme, w: età (s)
varying flat vec4 misure;  // colpi: raggio coda, raggio testa, quanto è vicino a spegnersi, forza
varying flat vec2 coppia;  // colpi appaiati: metri dal mezzo a ciascun filo, in coda e in testa (0: filo singolo)
varying vec4 aria;
varying flat float sfondo;   // quanto è chiaro il fondo (serve solo nel browser)
varying vec3 tinta;        // sbuffo: la sua luce; vampa: il livello di dettaglio del foglio

// punto della traiettoria dopo t secondi: resistenza quadratica (la stessa di nucleo/combattimento/balistica.gd) e caduta.
// Gemella di Traccianti.lungo_volo: se cambia una cambia l'altra
vec3 lungo_volo(vec3 da, vec3 vel, float k, float t, float brucia) {
	float kv = k * length(vel);
	float s = kv > 1e-5 ? log(1.0 + kv * t) / kv : t;
	float muore = max(t / brucia - 0.55, 0.0) / 0.45;
	return da + vel * s + vec3(0.0, -0.5 * G * t * t - CEDE * muore * muore, 0.0);
}

void vertex() {
	vec3 da = MODEL_MATRIX[0].xyz - origine, vel = MODEL_MATRIX[1].xyz, dati = MODEL_MATRIX[2].xyz, altro = MODEL_MATRIX[3].xyz;
	float nato = altro.x, classe = altro.y, grande = altro.z;
	int tipo = int(floor(dati.z));
	float seme = fract(dati.z);
	float eta = (tempo_mondo - nato) * (classe < 0.5 && tipo < 5 ? LENTO : 1.0);     // i primi cinque tipi sono armi di bordo degli aerei
	float capo = VERTEX.x, lato_v = VERTEX.y;   // capo: 0 = coda (o bocca), 1 = testa; lato: -1, 0, 1
	float px1 = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // metri per pixel a un metro
	bool vivo = eta >= 0.0 && dati.x > 0.0 && (classe < 0.5 || VERTEX.z > 0.5);
	vec3 posto = vec3(0.0);
	coppia = vec2(0.0);
	cosa = vec4(classe, float(tipo), seme, eta);
	tinta = vec3(1.0);
	aria = vec4(0.0);
	sfondo = 1.0;

	if (vivo && classe < 0.5 && VERTEX.z < 0.5) {
		// il filo di fumo: dal punto più vecchio che si vede ancora fino alla testa. `capo` lo percorre, più fitto dov'è vecchio (e vicino)
		cosa.x = 3.0;
		float hi = min(eta, min(dati.x, dati.y)), lo = max(eta - FILO, 0.0);
		if (hi <= lo) {
			vivo = false;
		} else {
			float kv = max(grande * length(vel), 1e-4);
			float s0 = log(1.0 + kv * lo) / kv, s1 = log(1.0 + kv * hi) / kv;      // in spazio, non in tempo: la strada è quasi una retta
			float z0 = (VIEW_MATRIX * vec4(da + vel * s0, 1.0)).z, z1 = (VIEW_MATRIX * vec4(da + vel * s1, 1.0)).z;
			const float VICINO = -1.0;
			if (z0 > VICINO && z1 > VICINO) {
				vivo = false;
			} else {
				float a0 = z0 > VICINO ? (z0 - VICINO) / (z0 - z1) : 0.0, a1 = z1 > VICINO ? (z0 - VICINO) / (z0 - z1) : 1.0;
				float s = mix(s0, s1, mix(a0, a1, capo * capo));
				float t = (exp(kv * s) - 1.0) / kv, vecchio = max(eta - t, 0.0);
				vec3 p = lungo_volo(da, vel, grande, t, dati.x) + vec3(vento.x, 0.35, vento.y) * vecchio;
				vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
				float d = length(v);
				vec3 lato = cross((VIEW_MATRIX * vec4(vel, 0.0)).xyz, -v);
				float n = length(lato);
				lato = n > 1e-3 ? lato / n : vec3(1.0, 0.0, 0.0);
				float vero = cuore[tipo].a * (0.22 + 1.5 * sqrt(vecchio));      // metà larghezza: da pochi centimetri a una spanna abbondante
				float r = max(vero, d * px1 * 1.4);
				posto = v + lato * (r * lato_v);
				q = vec4(s * length(vel), lato_v, vecchio / FILO, min(vero / r, 1.0));
				tinta = vec3(0.74, 0.75, 0.78) * (sole_colore * 0.42 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.8);
				aria = aria_verso(p, CAMERA_POSITION_WORLD);
				sfondo = uscita_dietro((p.y - CAMERA_POSITION_WORLD.y) / max(distance(p, CAMERA_POSITION_WORLD), 0.01));
			}
		}
	} else if (vivo && classe < 0.5) {
		float fine = min(dati.x, dati.y);
		// la scia è lunga quanto dice il suo tipo, qualunque sia la velocità; appena uscito è quanto ha fatto dalla bocca
		float espo = alone[tipo].a * (0.9 + 0.2 * seme) / max(length(vel), 1.0);
		float th = min(eta, fine), tt = eta - espo;
		if (tt >= fine) {
			vivo = false;
		} else {
			vec3 mt = lungo_volo(da, vel, grande, max(tt, 0.0), dati.x), mh = lungo_volo(da, vel, grande, th, dati.x);
			vec3 t = (VIEW_MATRIX * vec4(mt, 1.0)).xyz, h = (VIEW_MATRIX * vec4(mh, 1.0)).xyz;
			// taglio al piano vicino: un colpo può passare alle spalle della camera
			const float VICINO = -0.6;
			if (t.z > VICINO && h.z > VICINO) {
				vivo = false;
			} else {
				if (t.z > VICINO) t = mix(h, t, (VICINO - h.z) / (t.z - h.z));
				if (h.z > VICINO) h = mix(t, h, (VICINO - t.z) / (h.z - t.z));
				float dt_ = length(t), dh = length(h);
				// Davide, 23/12: «fai gli spari come il vecchio gioco». Lì la riga era larga gli stessi punti a ogni distanza: un filo di luce con
				// il suo alone, mai meno di 2 punti di mezzo quadro
				float vero = cuore[tipo].a * (1.0 + 0.35 * buio);
				float piccolo = px1 * max(2.0, 0.0058 * VIEWPORT_SIZE.y);
				float rt = clamp(vero, dt_ * piccolo, dt_ * piccolo * 1.35);
				float rh = clamp(vero, dh * piccolo, dh * piccolo * 1.35);
				// il colpo del giocatore: due fili appaiati, come nel vecchio gioco
				coppia = vec2(max(0.25, rt * 1.2), max(0.25, rh * 1.2)) * step(0.1, classe);
				vec3 asse = h - t;
				vec3 m = normalize(-(h + t) * 0.5);
				vec3 lato = cross(asse, m);
				float n = length(lato);
				lato = n > 1e-4 ? lato / n : vec3(1.0, 0.0, 0.0);
				vec3 avanti = normalize(cross(m, lato));
				float l = max(dot(asse, avanti), 0.0);
				// vista da dietro la riga si accorcia fino a diventare una goccia a punta (il «triangolo»): resta lunga almeno sette volte la sua mezza larghezza
				float scorcio = smoothstep(0.0, 0.015, l / max(length(asse), 1e-3));
				float corta = max(rh * 7.0 * scorcio - l, 0.0) * smoothstep(espo, espo * 2.0, eta);     // appena uscito non si allunga: bucherebbe l'ala
				l += corta;
				t -= avanti * corta;
				float r = capo > 0.5 ? rh : rt;
				float largo = r * ALONE + (capo > 0.5 ? coppia.y : coppia.x);      // attorno al filo c'è posto per il suo alone
				posto = (capo > 0.5 ? h + avanti * r : t - avanti * r) + lato * (largo * lato_v);
				// y in metri di traverso: interpolata così resta dritta anche se la coda è più stretta della testa
				q = vec4(capo > 0.5 ? l + r : -r, largo * lato_v, l, 1.0);
				// brucia come una miccia: si accende appena fuori dalla canna, trema, arrossisce e si spegne
				float f = eta / dati.x;
				misure = vec4(rt, rh, smoothstep(0.55, 1.0, f), smoothstep(-0.006, 0.012, eta) * (1.0 - smoothstep(0.75, 1.0, f))
						* (0.88 + 0.12 * sin(eta * 190.0 + seme * 50.0) * sin(eta * 83.0 + seme * 90.0)));
				aria = aria_verso(mh, CAMERA_POSITION_WORLD);
				sfondo = uscita_dietro((mh.y - CAMERA_POSITION_WORLD.y) / max(distance(mh, CAMERA_POSITION_WORLD), 0.01));
			}
		}
	} else if (vivo && classe < 1.5) {
		// vampa: 1-2 fotogrammi (nel tempo del mondo, quindi al rallentatore dura di più)
		if (eta > dati.x) {
			vivo = false;
		} else {
			vec3 p = (VIEW_MATRIX * vec4(da, 1.0)).xyz;
			vec3 dir = (VIEW_MATRIX * vec4(vel, 0.0)).xyz;
			float forma = floor(seme * 2.999);
			// dalla cabina le canne sono a due metri: a grandezza piena la fiamma copre il parabrezza
			float gr = grande * (0.8 + 0.45 * fract(seme * 7.31)) * mix(0.45, 1.0, smoothstep(2.5, 7.0, length(p)));
			if (classe > 1.1) gr = max(gr, length(p) * px1 * 2.6);     // navi e terra: da lontano il lampo resta grande qualche punto, si vede chi spara
			float lunga = gr * (forma < 0.5 ? 2.3 : (forma < 1.5 ? 1.5 : 3.0));
			float larga = gr * (forma < 0.5 ? 0.95 : (forma < 1.5 ? 1.3 : 0.7));
			float fronte = gr * (forma < 1.5 ? 0.8 : 0.6);
			vec3 m = normalize(-p);
			vec3 asse = dir * lunga;
			vec3 lato = cross(asse, m);
			float n = length(lato);
			lato = n > 1e-4 ? lato / n : vec3(1.0, 0.0, 0.0);
			vec3 avanti = normalize(cross(m, lato));
			float l = max(dot(asse, avanti), 0.0);
			float raggio = max(larga, fronte);
			float s = capo > 0.5 ? l + raggio : -raggio;
			posto = p + avanti * s + lato * (raggio * lato_v);
			// x in metri lungo l'asse, y in metri di traverso; z quanto si vede di lato (0 = di punta)
			q = vec4(s, lato_v * raggio, l / max(lunga, 1e-3), 1.0);
			misure = vec4(lunga * max(l / max(lunga, 1e-3), 0.25), larga, fronte, forma);
			aria = aria_verso(da, CAMERA_POSITION_WORLD);
			sfondo = uscita_dietro((da.y - CAMERA_POSITION_WORLD.y) / max(distance(da, CAMERA_POSITION_WORLD), 0.01));
			// il livello del foglio secondo quanti pixel è grande la vampa (se no da lontano sfarfalla)
			tinta = vec3(clamp(log2(128.0 * px1 * length(p) / fronte), 0.0, 5.0));
		}
	} else if (vivo) {
		// sbuffo di fumo sottile: esce dalla canna, si ferma nell'aria (l'aereo lo lascia indietro), si apre e sparisce
		float f = eta / max(dati.x, 1e-3);
		if (f >= 1.0) {
			vivo = false;
		} else {
			vec3 w = vec3(vento.x, 0.0, vento.y);
			vec3 centro = da + vel * (0.14 * (1.0 - exp(-eta / 0.14))) + w * eta * 0.6 + vec3(0.0, 0.5 * eta, 0.0);
			vec3 p = (VIEW_MATRIX * vec4(centro, 1.0)).xyz;
			float r = grande * mix(0.2, 1.1, sqrt(f));
			float d = length(p);
			float vero = r;
			r = max(r, d * px1 * 1.7);
			posto = p + vec3((capo * 2.0 - 1.0) * r, lato_v * r, 0.0);
			float a = 0.20 * (1.0 - f) * (1.0 - f) * clamp(eta * 30.0, 0.0, 1.0) * clamp(vero / r, 0.0, 1.0) * smoothstep(5.0, 22.0, d);
			q = vec4(capo * 2.0 - 1.0, lato_v, f, a);
			tinta = vec3(0.48) * (sole_colore * 0.4 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.8);
			aria = aria_verso(centro, CAMERA_POSITION_WORLD);
			sfondo = uscita_dietro((centro.y - CAMERA_POSITION_WORLD.y) / max(distance(centro, CAMERA_POSITION_WORLD), 0.01));
		}
	}
	// istanze morte: tutti i vertici nello stesso punto, triangoli di area zero
	VERTEX = vivo ? posto : vec3(0.0);
}

// una cella del foglio «minuti» (4×4), uv 0..1 dentro la cella; fuori è vuoto
vec4 cella(int n, vec2 uv, float livello) {
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec2 c = vec2(float(n % 4), float(n / 4));
	vec4 p = textureLod(minuti, (c + clamp(uv, 0.02, 0.98)) * 0.25, livello) * dentro;
	return vec4(da_foto(p.rgb), p.a);
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
			dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float classe = cosa.x;
	int tipo = int(cosa.y + 0.5);
	float seme = cosa.z;
	vec3 luce;
	float copre;
	if (classe > 2.5) {
		// il filo: si attorciglia (il colpo gira su sé stesso), si sfilaccia e si scioglie; addosso alla camera non c'è
		float va = q.y + 0.38 * sin(q.x * 0.31 + seme * 40.0) * smoothstep(0.05, 0.5, q.z);
		float n = grana(vec2(q.x * 0.16 + seme * 90.0, va * 0.8 + q.z * 2.0)) * 0.6 + grana(vec2(q.x * 0.55, va * 1.6 + seme * 60.0)) * 0.4;
		float corpo = exp(-va * va * 5.0) * (1.0 - smoothstep(0.7, 1.0, abs(q.y)));
		copre = corpo * (1.0 - q.z) * (1.0 - q.z) * smoothstep(0.0, 0.14, q.z) * mix(1.0, clamp(n * 2.4 - 0.55, 0.0, 1.4), smoothstep(0.0, 0.45, q.z))
				* q.w * 0.32 * smoothstep(8.0, 60.0, length(VERTEX));
		copre = clamp(copre, 0.0, 1.0);
		luce = mix(tinta, aria.rgb, aria.a) * copre;
	} else if (classe < 0.5) {
		// il colpo, come nel vecchio gioco: un fuso appuntito, largo subito dietro la punta e sempre più tenue verso la coda (s = 0 coda, s = l testa).
		// Di traverso: cuore quasi bianco, corpo giallo, un filo ambra ai bordi e un alone che sfuma
		float s = q.x, l = q.z;
		float k = clamp(s / max(l, 1e-4), 0.0, 1.0);
		float r = mix(misure.x, misure.y, k);
		float disteso = smoothstep(0.6, 3.0, l / max(misure.y, 1e-4));      // guardato di punta è un punto tutto acceso
		float dal_filo = (abs(q.y) - mix(coppia.x, coppia.y, k)) / r;
		float oltre = max(s - l, 0.0) / misure.y + max(-s, 0.0) / misure.x;
		float d = length(vec2(dal_filo / mix(1.0, 0.45 + 0.55 * k, disteso), oltre));
		float x = d / 0.56;
		float alfa = exp(-x * x * 1.3) * (1.0 - smoothstep(0.85, 1.0, d)) * mix(1.0, pow(k, 1.1), disteso);
		vec3 bordo = alone[tipo].rgb;
		vec3 c = mix(vec3(1.2, 1.1, 0.72), cuore[tipo].rgb, smoothstep(0.02, 0.2, d));
		c = mix(c, bordo, smoothstep(0.32, 0.72, d));
		c = mix(c, bordo, max(misure.z, smoothstep(0.35, 1.0, 1.0 - k) * disteso * 0.7));     // la coda è ambra, e tutto arrossisce mentre si spegne
		// la testa: una brace piccola, bianca
		vec2 b = vec2((s - l) / (misure.y * 1.6), (abs(q.y) - coppia.y) / misure.y);
		float palla = exp(-dot(b, b) / 0.22) * (1.0 - misure.z);
		c = mix(c, vec3(1.3, 1.25, 1.0), palla * 0.8);
		alfa = clamp(alfa + palla * 0.6, 0.0, 1.0) * misure.w;
		// l'alone: quello che nel vecchio gioco faceva il bagliore dello schermo. Qui non c'è, lo si disegna: una luce che si somma
		float lontano = length(vec2(dal_filo, oltre * 1.5));
		float bagliore = exp(-lontano * lontano * 1.1) * (1.0 - smoothstep(1.2, ALONE, lontano)) * mix(1.0, k, disteso) * misure.w;
		// di giorno il colore copre il cielo (se no una luce che somma diventa bianca); di notte somma e basta
		luce = c * alfa * (1.0 + 0.6 * buio) + cuore[tipo].rgb * bagliore * 0.20 * (1.0 + buio);
		copre = clamp(alfa * mix(1.0, 0.45, buio) + bagliore * 0.09, 0.0, 1.0);
		luce = mix(luce, aria.rgb * copre, aria.a * 0.6);
	} else if (classe < 1.5) {
		float lunga = misure.x, larga = misure.y, fronte = misure.z;
		int forma = int(misure.w + 0.5);
		float di_lato = smoothstep(0.08, 0.4, q.z);
		float giro = seme * 6.2831;
		vec2 m = vec2(q.x, q.y);
		vec2 mr = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * m;
		vec3 c = vec3(0.0);
		float a = 0.0;
		{
			// di lato: la lingua di fiamma (cella 5, bocca in basso) o la scintilla lunga (cella 1) con sopra la vampa corta
			float u = q.x / lunga;
			float v = q.y / larga * (seme < 0.5 ? 1.0 : -1.0);
			float lv = tinta.x;
			vec4 lingua = cella(5, vec2(0.5 + v * 0.5, 0.92 - u * 0.80), lv);
			if (forma == 2) {
				vec4 filo = cella(1, vec2(0.5 + v * 0.45, 0.04 + u * 0.88), lv);
				lingua = lingua * 0.7 + filo * vec4(1.0, 0.62, 0.22, 1.0);
			} else if (forma == 1) {
				lingua += cella(5, vec2(0.5 + (v - 0.35 + u * 0.5) * 0.8, 0.92 - u * 1.25), lv) * 0.8;
			}
			// di fronte: petali (cella 6) e bagliore (cella 8), girati a caso
			vec4 petali = cella(6, vec2(0.5) + mr / (fronte * 2.0), lv);
			vec4 alone_b = cella(8, vec2(0.5) + m / (fronte * 2.0), lv);
			c = lingua.rgb * di_lato * 1.25 + petali.rgb * mix(1.1, 0.45, di_lato) + vec3(1.0, 0.45, 0.1) * alone_b.a * 0.45;
			a = lingua.a * di_lato * 0.75 + petali.a * mix(0.7, 0.3, di_lato) + alone_b.a * 0.12;
		}
		luce = c * vec3(1.9, 1.6, 1.3) * (1.0 - aria.a * 0.5);
		copre = clamp(a, 0.0, 1.0) * mix(0.8, 0.3, buio);
	} else {
		float d = length(q.xy);
		float n = grana(q.xy * 2.3 + seme * 31.0 + cosa.w * 2.0) * 0.65 + grana(q.xy * 5.1 + seme * 17.0) * 0.35;
		float corpo = 1.0 - smoothstep(0.15, 1.0, d + (0.5 - n) * 0.9);
		copre = corpo * q.w * (0.5 + n);
		luce = mix(tinta, aria.rgb, aria.a) * copre;
	}
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(luce, copre, aria.rgb * sfondo);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#else
	ALBEDO = luce;
	ALPHA = copre;
#endif
}
