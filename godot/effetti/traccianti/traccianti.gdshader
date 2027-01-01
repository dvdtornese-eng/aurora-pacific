shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: colpi, vampe di bocca e sbuffi di sparo in un disegno solo (vedi traccianti.gd).
// Davide, 24/12 (12:52): via le linee gialle, come nella prima versione del 22/12. Di un colpo si vede l'aria che sposta: una scia sottile
// di fumo (VERTEX.z = 0) che resta dov'è passato, si allarga, si sfilaccia e si scioglie. Il proiettile (VERTEX.z = 1) è un puntino chiaro
// in testa, che si legge appena. Navi e armi a terra (Davide, 25/12) non fanno fumo: solo il proiettile, una linea breve e sottile. La vampa è un soffio di luce, poi resta lo sbuffo di fumo.
//
// Dati di un'istanza (nodo all'identità: MODEL_MATRIX sono numeri grezzi):
//   colonna 0 = punto di partenza in coordinate VERE, 1 = velocità (o direzione della vampa), 2 = (quanto brucia, fermato dopo, tipo + seme),
//   colonna 3 = (nato, classe 0 colpo / 0,25 colpo di un altro aereo o di una nave / 1 vampa di un aereo / 1,25 vampa di nave o terra / 2 sbuffo, grandezza della vampa o resistenza dell'aria in 1/m)
// Le coordinate vere meno `origine` danno quelle di scena: allo scatto dell'origine mobile non c'è niente da riscrivere.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform vec4 misura[8];    // per tipo: x metà larghezza del proiettile (m), y sua lunghezza (m), z metà larghezza della scia (m), w secondi che resta
uniform sampler2D foglio : source_color, repeat_disable, filter_linear_mipmap;     // solo lo sbuffo di fumo

const float LENTO = 1.0;         // velocità a cui si guardano i colpi degli aerei, sulla loro strada (Traccianti.LENTO): 1 come nel vecchio gioco
// la prospettiva della riga (Davide, 24/12): è larga in metri, quindi allontanandosi si stringe; vicino non passa mai PX_MAX,
// lontano non scende sotto PX_MIN ma diventa trasparente. Gli stessi numeri stanno in traccianti.gd (aspetto)
const float PX_MIN = 0.9;        // mezza larghezza minima della linea, in punti
const float PX_QUOTA = 0.0013;   // e mai sotto questa parte dell'altezza dello schermo
const float PX_MAX = 0.0025;     // massima, in parti dell'altezza dello schermo
const float FASCIA = 2.4;        // il quadro comprende l'alone: è tante volte più largo del cuore
const float FINE_BORDO = 0.95;   // la linea minima dei colpi di navi e terra: tanti e lontani, restano fili. 0.6 parevano aghi, «poco poco più spessi» (Davide, 25/12 22:07)
const float CORTA_BORDO = 0.07;   // quando passano accanto alla camera la loro linea non è mai più lunga di così, in altezze di schermo
const float CORTA_SUA = 0.2;       // e quella di chi gioca, quando la ripresa di un abbattimento guarda i colpi da vicino
const float PIENA_BORDO = 0.75;  // la contraerea che viene incontro non scende sotto questa forza: si deve vedere chi spara
const float SCIA_PIENA = 0.55;   // quanto copre la scia nel suo punto più denso: leggera, il bersaglio si vede attraverso
// la luce del proiettile e della vampa (colori come si vedono, sRGB): bianco caldo, mai giallo
const vec3 LUCE_PUNTA = vec3(1.0, 0.96, 0.88);
const float LAMPO_MAX = 6.5;       // navi e terra: per quanto lontano, il lampo non è mai più grande di così (m): sta dentro la nave
const vec2 FIAMMA = vec2(0.34, 0.095);      // la fiammata è un volume: quanto è lunga e quanto è spessa, in grandezze del lampo
const float SBOCCO = 0.24;         // e in cima si apre in uno sbuffo di luce tondo
const vec3 LUCE_BORDO = vec3(1.0, 0.70, 0.44);      // attorno al lampo di navi e terra: caldo, non giallo
const vec3 LUCE_CODA = vec3(1.0, 0.88, 0.70);

varying vec2 uv_foglio;
varying flat vec4 cosa;    // x: classe, y: nella vampa 1 se si vede di fianco, z: forza, w: livello di dettaglio (sbuffo)
varying vec2 quadro;       // nel colpo: capo e lato del quadro
varying vec4 filo;         // scia: x = metri lungo la strada, y = traverso (-1..1), z = quanto è vecchia (0..1), w = seme
varying vec4 aria;
varying flat float sfondo;   // quanto è chiaro il fondo (serve solo nel browser)
varying vec3 tinta;        // fumo: la sua luce; proiettile e vampa: quanto è chiaro attorno

// punto della strada disegnata dopo t secondi: dritta, con la sola resistenza dell'aria. Davide, 23/12: il colpo va dritto fino a una certa distanza,
// non si guarda cadere. Chi decide dove colpisce è la simulazione (nucleo/combattimento/balistica.gd), che di metri ne perde pochi
vec3 lungo_volo(vec3 da, vec3 vel, float k, float t) {
	float kv = k * length(vel);
	float s = kv > 1e-5 ? log(1.0 + kv * t) / kv : t;
	return da + vel * s;
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
			dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// quanta luce c'è attorno: proiettile e vampa si schiariscono con lei, se no all'alba e di notte (l'occhio si apre) diventano mattoncini bianchi
float chiaro_attorno() {
	return dot(sole_colore * 0.42 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.8, vec3(0.3, 0.5, 0.2));
}

// angolo (0..1 nella cella) di una cella 128 × 128 del foglio 512 × 512, dalla metà in giù
vec2 cella(int n, vec2 uv) {
	return vec2(float(n % 4), 2.0 + float(n / 4)) * 0.25 + clamp(uv, 0.01, 0.99) * 0.25;
}

void vertex() {
	vec3 da = MODEL_MATRIX[0].xyz - origine, vel = MODEL_MATRIX[1].xyz, dati = MODEL_MATRIX[2].xyz, altro = MODEL_MATRIX[3].xyz;
	float nato = altro.x, classe = altro.y, grande = altro.z;
	int tipo = int(floor(dati.z));
	float seme = fract(dati.z);
	float eta = (tempo_mondo - nato) * (classe < 0.5 && tipo < 5 ? LENTO : 1.0);     // i primi cinque tipi sono armi di bordo degli aerei
	float capo = VERTEX.x, lato_v = VERTEX.y;   // capo: 0 = coda (o bocca), 1 = testa; lato: -1, 0, 1
	float px1 = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // metri per pixel a un metro
	bool vivo = eta >= 0.0 && dati.x > 0.0 && (classe < 0.5 || VERTEX.z > 0.5)
			&& (VERTEX.z > 0.5 || misura[tipo].z > 0.0);     // navi e terra non hanno la scia
	vec3 posto = vec3(0.0);
	uv_foglio = vec2(0.0);
	cosa = vec4(classe, 0.0, 0.0, 0.0);
	quadro = vec2(capo, lato_v);
	filo = vec4(0.0);
	tinta = vec3(1.0);
	aria = vec4(0.0);
	sfondo = 1.0;

	if (vivo && classe < 0.5 && VERTEX.z < 0.5) {
		// la scia: dal punto più vecchio che si vede ancora fino alla testa. `capo` la percorre, più fitto dov'è vecchia (e vicina)
		cosa.x = 3.0;
		float resta = misura[tipo].w * (0.85 + 0.3 * seme);
		float hi = min(eta, min(dati.x, dati.y)), lo = max(eta - resta, 0.0);
		if (hi <= lo) {
			vivo = false;
		} else {
			float kv = max(grande * length(vel), 1e-4);
			float s0 = log(1.0 + kv * lo) / kv, s1 = log(1.0 + kv * hi) / kv;      // in spazio, non in tempo: la strada è una retta
			float z0 = (VIEW_MATRIX * vec4(da + vel * s0, 1.0)).z, z1 = (VIEW_MATRIX * vec4(da + vel * s1, 1.0)).z;
			const float VICINO = -1.0;
			if (z0 > VICINO && z1 > VICINO) {
				vivo = false;
			} else {
				float a0 = z0 > VICINO ? (z0 - VICINO) / (z0 - z1) : 0.0, a1 = z1 > VICINO ? (z0 - VICINO) / (z0 - z1) : 1.0;
				float s = mix(s0, s1, mix(a0, a1, capo * capo));
				float t = (exp(kv * s) - 1.0) / kv, vecchio = max(eta - t, 0.0);
				vec3 p = lungo_volo(da, vel, grande, t) + vec3(vento.x, 0.35, vento.y) * vecchio;
				vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
				float d = length(v);
				vec3 lato = cross((VIEW_MATRIX * vec4(vel, 0.0)).xyz, -v);
				float n = length(lato);
				lato = n > 1e-3 ? lato / n : vec3(1.0, 0.0, 0.0);
				float vero = misura[tipo].z * (0.22 + 1.5 * sqrt(vecchio));      // metà larghezza: da pochi centimetri a una spanna abbondante
				float r = max(vero, d * px1 * max(1.6, 0.0036 * VIEWPORT_SIZE.y));
				posto = v + lato * (r * lato_v);
				filo = vec4(s * length(vel), lato_v, vecchio / resta, seme);
				float piena = min(vero / r, 1.0);
				// alla fine della corsa la scia finisce sfumando, non tagliata
				// la scia dei colpi degli altri che passa accanto alla camera era un raggio grigio: si dirada prima. Anche
				// quella del suo mitragliere, che tira all'indietro verso la camera. Quella dei colpi che si allontanano resta com'è
				cosa.z = piena * (classe > 0.1 || (VIEW_MATRIX * vec4(vel, 0.0)).z > -0.7 * length(vel) ? smoothstep(25.0, 100.0, d) : smoothstep(8.0, 60.0, d)) * (1.0 - smoothstep(0.75, 1.0, t / dati.x));
				tinta = max(vec3(0.80, 0.81, 0.84) * (sole_colore * 0.42 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.8), vec3(0.085, 0.087, 0.095));
				aria = aria_verso(p, CAMERA_POSITION_WORLD);
				tinta = max(tinta, vec3(min(dot(aria.rgb, vec3(0.3, 0.5, 0.2)) * 3.0, 0.42)));      // all'alba il cielo è più chiaro di ciò che illumina: il fumo ne prende la luce, se no pare fuliggine
				sfondo = uscita_dietro((p.y - CAMERA_POSITION_WORLD.y) / max(distance(p, CAMERA_POSITION_WORLD), 0.01));
			}
		}
	} else if (vivo && classe < 0.5) {
		float fine = min(dati.x, dati.y);
		float espo = misura[tipo].y * (0.85 + 0.3 * seme) / max(length(vel), 1.0);     // la linea è la strada degli ultimi istanti
		float th = min(eta, fine), tt = eta - espo;
		if (tt >= fine) {
			vivo = false;
		} else {
			vec3 mt = lungo_volo(da, vel, grande, max(tt, 0.0)), mh = lungo_volo(da, vel, grande, th);
			vec3 t = (VIEW_MATRIX * vec4(mt, 1.0)).xyz, h = (VIEW_MATRIX * vec4(mh, 1.0)).xyz;
			// taglio al piano vicino: un colpo può passare alle spalle della camera
			const float VICINO = -0.6;
			if (t.z > VICINO && h.z > VICINO) {
				vivo = false;
			} else {
				if (t.z > VICINO) t = mix(h, t, (VICINO - h.z) / (t.z - h.z));
				if (h.z > VICINO) h = mix(t, h, (VICINO - t.z) / (h.z - t.z));
				// a pochi metri diciotto metri di strada attraversavano mezzo cielo: la coda si accorcia, contando i punti sullo schermo
				float lunga = length(t.xy / t.z - h.xy / h.z) / (px1 * VIEWPORT_SIZE.y * (tipo >= 5 || classe > 0.1 ? CORTA_BORDO : CORTA_SUA));
				if (lunga > 1.0) {
					float q = 1.0 / lunga;
					t = mix(h, t, q * h.z / mix(t.z, h.z, q));
				}
				// una sola larghezza per tutta la riga, presa a metà strada: allontanandosi si stringe e sbiadisce, ma non è mai un cono
				float vera = misura[tipo].x / (length(t + h) * 0.5 * px1);      // mezza larghezza vera della linea, in punti
				float minima = max(PX_MIN, PX_QUOTA * VIEWPORT_SIZE.y) * (tipo >= 5 ? FINE_BORDO : 1.0);
				float mezza = clamp(vera, minima, max(minima, PX_MAX * VIEWPORT_SIZE.y));
				if (tipo >= 5) mezza = minima;      // sempre un filo, anche da vicino
				// conta la profondità, non la distanza: se no un colpo che esce di lato accanto alla camera diventa un mattone bianco
				float rt = -t.z * px1 * mezza;
				float rh = -h.z * px1 * mezza;
				float piena = pow(clamp(vera / minima, 0.0, 1.0), 0.25);      // più sottile di così non si disegna: si fa trasparente
				if (tipo >= 5) piena = max(piena, PIENA_BORDO);
				vec3 asse = h - t;
				vec3 m = normalize(-(h + t) * 0.5);
				vec3 lato = cross(asse, m);
				float n = length(lato);
				lato = n > 1e-4 ? lato / n : vec3(1.0, 0.0, 0.0);
				vec3 avanti = normalize(cross(m, lato));
				float l = max(dot(asse, avanti), 0.0);
				// da dietro si vede quasi di punta: resta comunque una linea breve (mai un punto), lunga alcune volte la sua larghezza
				float scorcio = smoothstep(0.0, 0.006, l / max(length(asse), 1e-3));
				float corta = max(rh * FASCIA * 2.0 * scorcio - l, 0.0) * smoothstep(espo, espo * 2.0, eta);     // appena uscito non si allunga: bucherebbe l'ala
				t -= avanti * corta;
				float r = (capo > 0.5 ? rh : rt) * FASCIA;
				posto = (capo > 0.5 ? h + avanti * rh : t) + lato * (r * lato_v);
				// si accende appena fuori dalla canna e si spegne mentre si allontana
				float f = eta / dati.x;
				cosa.z = smoothstep(-0.006, 0.012, eta) * (1.0 - smoothstep(0.7, 1.0, f)) * piena;
				tinta = vec3(chiaro_attorno());
				tinta.g = tipo >= 5 ? 0.16 : 0.09;      // il minimo al buio: chi spara dal mare e da terra si deve vedere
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
			// dalla cabina le canne sono a due metri: a grandezza piena la fiamma copre il parabrezza
			float gr = grande * (classe > 1.1 ? 3.0 : 1.0) * (0.85 + 0.3 * fract(seme * 7.31)) * mix(0.45, 1.0, smoothstep(2.5, 7.0, length(p)));
			bool bordo = classe > 1.1;
			float stretto = 1.0;
			if (bordo) {
				// da lontano resta grande qualche punto, si vede chi spara, ma mai più di una torretta
				gr = max(gr, min(length(p) * px1 * max(3.0, 0.0065 * min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y)), LAMPO_MAX));
				gr = max(gr, length(p) * px1 * 1.3);
				// un quadro piatto infilato nello scafo si vede tagliato: lo si porta davanti a chi guarda, grande uguale sullo schermo
				float via = min(gr * 1.5, length(p) * 0.3);
				stretto = 1.0 - via / length(p);
			}
			float lato_q = gr * (bordo ? 1.45 : 1.1);
			vec3 m = normalize(-p);
			vec3 di_lato = dir - m * dot(dir, m);
			float quanto = length(di_lato);
			vec3 x = vec3(1.0, 0.0, 0.0);
			if (bordo) {
				if (quanto > 0.01) x = di_lato / quanto;
				p = (p + di_lato * gr * 0.45) * stretto;
				lato_q *= stretto;
				cosa.y = quanto;
				cosa.w = seme;
			} else if (quanto > 0.35) {
				x = di_lato / quanto;      // di fianco: il bagliore si allunga nella direzione della canna
				p += x * gr * 0.44;
				cosa.y = 1.0;
			} else {
				x = normalize(cross(vec3(0.0, 1.0, 0.0), m));
			}
			// le canne alari stanno sul bordo dell'ala, sotto: il lampo si porta un po' avanti e verso chi guarda, se no da dietro è sempre nascosto
			if (classe < 1.1) p += dir * 0.3 + m * min(1.7, length(p) * 0.25);
			vec3 y = normalize(cross(m, x));
			vec2 q = vec2(capo * 2.0 - 1.0, lato_v);
			posto = p + (x * q.x + y * q.y) * lato_q;
			cosa.z = classe > 1.1 ? 1.0 - 0.75 * eta / dati.x : 1.0;      // navi e terra: uno scatto di luce che cala, non un faro acceso
			tinta = vec3(chiaro_attorno());
			aria = aria_verso(da, CAMERA_POSITION_WORLD);
			sfondo = uscita_dietro((da.y - CAMERA_POSITION_WORLD.y) / max(distance(da, CAMERA_POSITION_WORLD), 0.01));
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
			float r = grande * mix(0.35, 1.2, sqrt(f));
			float d = length(p);
			float vero = r;
			r = max(r, d * px1 * 1.7);
			float giro = seme * 6.2831 + f * (seme - 0.5);
			vec2 q = vec2(capo * 2.0 - 1.0, lato_v);
			vec2 g = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * q;
			posto = p + vec3(g * r, 0.0);
			// i cannoni (vampa più grande) fanno un fumo più denso
			float forte = tipo >= 3 ? 0.7 : 0.55;
			cosa.z = forte * (1.0 - f) * (1.0 - f) * clamp(eta * 30.0, 0.0, 1.0) * clamp(vero / r, 0.0, 1.0) * smoothstep(4.0, 14.0, d);
			uv_foglio = cella(5, q * 0.5 + 0.5);
			tinta = vec3(0.62) * (sole_colore * 0.4 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.8);
			aria = aria_verso(centro, CAMERA_POSITION_WORLD);
			sfondo = uscita_dietro((centro.y - CAMERA_POSITION_WORLD.y) / max(distance(centro, CAMERA_POSITION_WORLD), 0.01));
		}
	}
	// istanze morte: tutti i vertici nello stesso punto, triangoli di area zero
	VERTEX = vivo ? posto : vec3(0.0);
}

void fragment() {
	float classe = cosa.x;
	vec3 luce;
	float copre;
	if (classe > 2.5) {
		// la scia si attorciglia (il colpo gira su sé stesso), si sfilaccia e si scioglie; addosso alla camera non c'è
		float va = filo.y + 0.38 * sin(filo.x * 0.31 + filo.w * 40.0) * smoothstep(0.05, 0.5, filo.z);
		float n = grana(vec2(filo.x * 0.16 + filo.w * 90.0, va * 0.8 + filo.z * 2.0)) * 0.6 + grana(vec2(filo.x * 0.55, va * 1.6 + filo.w * 60.0)) * 0.4;
		float corpo = exp(-va * va * 5.0) * (1.0 - smoothstep(0.7, 1.0, abs(filo.y)));
		copre = clamp(corpo * (1.0 - filo.z) * (1.0 - filo.z) * smoothstep(0.0, 0.03, filo.z)
				* mix(1.0, clamp(n * 2.4 - 0.55, 0.0, 1.4), smoothstep(0.0, 0.45, filo.z)) * cosa.z * SCIA_PIENA * mix(1.0, 0.5, buio), 0.0, 1.0);
		luce = mix(tinta, aria.rgb, aria.a) * copre;
	} else if (classe < 0.5) {
		float d = 1.0 - quadro.x;      // 0 la punta, 1 la coda
		float lungo = max(1.0 - pow(max(d, 0.0), 2.0), 0.0) * (1.0 - smoothstep(0.93, 1.0, quadro.x));   // piena quasi tutta, sfuma in coda: una linea, non un cono
		float q = abs(quadro.y) * FASCIA;      // in mezze larghezze: larga uguale da capo a coda (mai un cono), sfuma solo la luce
		float cuore = 1.0 - smoothstep(0.45, 1.15, q);
		float alone = exp(-q * q * 0.45) * 0.26 * (1.0 - smoothstep(1.7, FASCIA, q));     // il bagliore disegnato, sottile: nel browser quello vero è spento
		float a = clamp((cuore + alone * (1.0 - cuore)) * lungo * cosa.z, 0.0, 1.0) * 0.55;     // un puntino appena
		vec3 c = da_foto(mix(LUCE_CODA, LUCE_PUNTA, cuore * smoothstep(0.15, 0.85, quadro.x)));
		luce = c * a * clamp(tinta.r * 1.5, tinta.g, 0.8);
		copre = a * mix(1.0, 0.6, buio);
		luce = mix(luce, aria.rgb * copre, aria.a * 0.5);
	} else if (classe < 1.5) {
		// bagliore piccolo, sfumato e schiacciato (da dietro non deve parere una pallina); di fianco allungato lungo la canna
		vec2 q = vec2(quadro.x * 2.0 - 1.0, quadro.y);
		if (classe > 1.1) {
			// navi e terra: la luce di due volumi sfumati (la fiammata lungo la canna, lo sbuffo in cima) attraversati dallo sguardo. Di lato è lunga,
			// di punta è tonda e più viva, dall'alto sta in mezzo: cambia con l'angolo senza scatti
			vec2 g = vec2(q.x * 1.45 + 0.45 * cosa.y, q.y * 1.45);       // in grandezze del lampo, dalla bocca
			float lungo = length(vec2(FIAMMA.x * cosa.y, FIAMMA.y * sqrt(max(1.0 - cosa.y * cosa.y, 0.0))));
			vec2 a1 = (g - vec2(0.34 * cosa.y, 0.0)) / vec2(max(lungo, FIAMMA.y), FIAMMA.y);
			vec2 a2 = (g - vec2(0.74 * cosa.y, 0.0)) / SBOCCO;
			vec2 z = g * 3.4 + cosa.w * 90.0;
			float mossa = pow(grana(z) * 0.62 + grana(z * 2.3) * 0.38, 2.0) * 3.6;      // lingue di fuoco, ogni colpo le sue
			float cuore = exp(-dot(a1, a1) * 0.5) * 1.5 * min(FIAMMA.x / max(lungo, FIAMMA.y), 2.6);
			float sbuffo = exp(-dot(a2, a2) * 0.5) * mossa;
			float a = (1.0 - exp(-(cuore + sbuffo * 0.75) * cosa.z)) * (1.0 - smoothstep(0.75, 1.0, length(q)));
			vec3 c = da_foto(mix(LUCE_BORDO, LUCE_PUNTA, clamp(cuore * 0.8 + sbuffo * 0.12, 0.0, 1.0)));
			luce = c * a * clamp(tinta.r * 2.0, 0.32, 1.0) * 1.15 * (1.0 - aria.a * 0.5);
			copre = clamp(a * mix(0.75, 0.3, buio), 0.0, 1.0);
		} else {
			q = cosa.y > 0.5 ? vec2(q.x * 0.8, q.y * 1.9) : vec2(q.x, q.y * 1.8);
			float r2 = dot(q, q);
			float a = exp(-r2 * 4.5) * (1.0 - smoothstep(0.7, 1.0, r2)) * 0.36 * cosa.z;
			vec3 c = da_foto(mix(LUCE_CODA, LUCE_PUNTA, exp(-r2 * 9.0)));
			if (cosa.y < 0.5) a *= mix(0.6, 1.0, buio);      // da dietro, di giorno, è appena un soffio: la scena la fa il fumo
			luce = c * a * clamp(tinta.r * 2.0, 0.14, 1.0) * (1.0 - aria.a * 0.5);
			copre = clamp(a * mix(0.75, 0.3, buio), 0.0, 1.0);
		}
	} else {
		vec4 p = texture(foglio, uv_foglio);
		copre = p.a * cosa.z;
		luce = mix(tinta * (0.6 + 0.8 * p.r), aria.rgb, aria.a) * copre;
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
