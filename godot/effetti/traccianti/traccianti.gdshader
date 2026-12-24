shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: colpi, vampe di bocca e sbuffi di sparo in un disegno solo (vedi traccianti.gd).
// Ogni istanza è un quadro steso nel piano di vista. Davide, 24/12: come nel vecchio gioco web. Il colpo è una linea sottile
// giallo chiaro, punta piena e coda che sfuma; la vampa è un bagliore piccolo e tondo (niente stelle, niente aloni rossi);
// lo sbuffo è fumo grigio leggero (dal foglio). Niente solidi: il colpo va dritto, non cade, e allontanandosi si stringe e sbiadisce.
//
// Dati di un'istanza (nodo all'identità: MODEL_MATRIX sono numeri grezzi):
//   colonna 0 = punto di partenza in coordinate VERE, 1 = velocità (o direzione della vampa), 2 = (quanto brucia, fermato dopo, tipo + seme),
//   colonna 3 = (nato, classe 0 colpo / 1 vampa di un aereo / 1,25 vampa di nave o terra / 2 sbuffo, grandezza della vampa o resistenza dell'aria in 1/m)
// Le coordinate vere meno `origine` danno quelle di scena: allo scatto dell'origine mobile non c'è niente da riscrivere.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform vec4 misura[8];    // per tipo: x metà larghezza della punta (m), y lunghezza della linea (m)
uniform sampler2D foglio : source_color, repeat_disable, filter_linear_mipmap;     // solo lo sbuffo di fumo

const float LENTO = 1.0;         // velocità a cui si guardano i colpi degli aerei, sulla loro strada (Traccianti.LENTO): 1 come nel vecchio gioco
// la prospettiva della riga (Davide, 24/12): è larga in metri, quindi allontanandosi si stringe; vicino non passa mai PX_MAX,
// lontano non scende sotto PX_MIN ma diventa trasparente. Gli stessi numeri stanno in traccianti.gd (aspetto)
const float PX_MIN = 0.8;        // mezza larghezza minima della linea, in punti
const float PX_QUOTA = 0.0013;   // e mai sotto questa parte dell'altezza dello schermo
const float PX_MAX = 0.0025;     // massima, in parti dell'altezza dello schermo
const float FASCIA = 2.4;        // il quadro comprende l'alone: è tante volte più largo del cuore
const float PIENA_BORDO = 0.75;  // la contraerea che viene incontro non scende sotto questa forza: si deve vedere chi spara
// i due gialli del colpo (colori come si vedono, sRGB): punta giallo chiaro, alone e coda giallo chiaro
const vec3 GIALLO_PUNTA = vec3(1.0, 0.92, 0.56);
const vec3 GIALLO_CODA = vec3(1.0, 0.79, 0.28);

varying vec2 uv_foglio;
varying flat vec4 cosa;    // x: classe, y: nella vampa 1 se si vede di fianco, z: forza, w: livello di dettaglio (sbuffo)
varying vec2 quadro;       // nel colpo: capo e lato del quadro
varying vec4 aria;
varying flat float sfondo;   // quanto è chiaro il fondo (serve solo nel browser)
varying vec3 tinta;        // sbuffo: la sua luce

// punto della strada disegnata dopo t secondi: dritta, con la sola resistenza dell'aria. Davide, 23/12: il colpo va dritto fino a una certa distanza,
// non si guarda cadere. Chi decide dove colpisce è la simulazione (nucleo/combattimento/balistica.gd), che di metri ne perde pochi
vec3 lungo_volo(vec3 da, vec3 vel, float k, float t) {
	float kv = k * length(vel);
	float s = kv > 1e-5 ? log(1.0 + kv * t) / kv : t;
	return da + vel * s;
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
	bool vivo = eta >= 0.0 && dati.x > 0.0;
	vec3 posto = vec3(0.0);
	uv_foglio = vec2(0.0);
	cosa = vec4(classe, 0.0, 0.0, 0.0);
	quadro = vec2(capo, lato_v);
	tinta = vec3(1.0);
	aria = vec4(0.0);
	sfondo = 1.0;

	if (vivo && classe < 0.5) {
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
				// una sola larghezza per tutta la riga, presa a metà strada: allontanandosi si stringe e sbiadisce, ma non è mai un cono
				float vera = misura[tipo].x / (length(t + h) * 0.5 * px1);      // mezza larghezza vera della linea, in punti
				float minima = max(PX_MIN, PX_QUOTA * VIEWPORT_SIZE.y);
				float mezza = clamp(vera, minima, max(minima, PX_MAX * VIEWPORT_SIZE.y));
				float rt = length(t) * px1 * mezza;
				float rh = length(h) * px1 * mezza;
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
				float corta = max(rh * FASCIA * 6.0 * scorcio - l, 0.0) * smoothstep(espo, espo * 2.0, eta);     // appena uscito non si allunga: bucherebbe l'ala
				t -= avanti * corta;
				float r = (capo > 0.5 ? rh : rt) * FASCIA;
				posto = (capo > 0.5 ? h + avanti * rh : t) + lato * (r * lato_v);
				// si accende appena fuori dalla canna e si spegne mentre si allontana
				float f = eta / dati.x;
				cosa.z = smoothstep(-0.006, 0.012, eta) * (1.0 - smoothstep(0.7, 1.0, f)) * piena;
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
			float gr = grande * (0.85 + 0.3 * fract(seme * 7.31)) * mix(0.45, 1.0, smoothstep(2.5, 7.0, length(p)));
			if (classe > 1.1) gr = max(gr, length(p) * px1 * 3.0);     // navi e terra: da lontano il lampo resta grande qualche punto, si vede chi spara
			float lato_q = gr * 1.1;
			vec3 m = normalize(-p);
			vec3 di_lato = dir - m * dot(dir, m);
			float quanto = length(di_lato);
			vec3 x = vec3(1.0, 0.0, 0.0);
			if (quanto > 0.35) {
				x = di_lato / quanto;      // di fianco: il bagliore si allunga nella direzione della canna
				p += x * lato_q * 0.4;
				cosa.y = 1.0;
			} else {
				x = normalize(cross(vec3(0.0, 1.0, 0.0), m));
			}
			// le canne alari stanno sul bordo dell'ala, sotto: il lampo si porta un po' avanti e verso chi guarda, se no da dietro è sempre nascosto
			if (classe < 1.1) p += dir * 0.3 + m * min(1.7, length(p) * 0.25);
			vec3 y = normalize(cross(m, x));
			vec2 q = vec2(capo * 2.0 - 1.0, lato_v);
			posto = p + (x * q.x + y * q.y) * lato_q;
			cosa.z = 1.0;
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
			float forte = tipo == 3 || tipo >= 4 ? 0.6 : 0.4;
			cosa.z = forte * (1.0 - f) * (1.0 - f) * clamp(eta * 30.0, 0.0, 1.0) * clamp(vero / r, 0.0, 1.0) * smoothstep(5.0, 22.0, d);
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
	if (classe < 0.5) {
		float d = 1.0 - quadro.x;      // 0 la punta, 1 la coda
		float lungo = max(1.0 - pow(max(d, 0.0), 2.0), 0.0) * (1.0 - smoothstep(0.93, 1.0, quadro.x));   // piena quasi tutta, sfuma in coda: una linea, non un cono
		float q = abs(quadro.y) * FASCIA;      // in mezze larghezze: larga uguale da capo a coda (mai un cono), sfuma solo la luce
		float cuore = 1.0 - smoothstep(0.35, 1.15, q);
		float alone = exp(-q * q * 0.5) * 0.12;
		float a = clamp((cuore + alone * (1.0 - cuore)) * lungo * cosa.z * 1.6, 0.0, 1.0);
		vec3 c = da_foto(mix(GIALLO_CODA, GIALLO_PUNTA, cuore * smoothstep(0.15, 0.85, quadro.x)));
		// di giorno copre il fondo invece di sommarsi: il giallo sommato al blu del mare diventerebbe grigio
		luce = c * a * (0.85 + 0.45 * buio);
		copre = a * mix(1.0, 0.6, buio);
		luce = mix(luce, aria.rgb * copre, aria.a * 0.5);
	} else if (classe < 1.5) {
		// bagliore piccolo, sfumato e schiacciato (da dietro non deve parere una pallina); di fianco allungato lungo la canna
		vec2 q = vec2(quadro.x * 2.0 - 1.0, quadro.y);
		q = cosa.y > 0.5 ? vec2(q.x * 0.8, q.y * 1.9) : vec2(q.x, q.y * 1.8);
		float r2 = dot(q, q);
		float a = exp(-r2 * 4.5) * (1.0 - smoothstep(0.7, 1.0, r2)) * 0.75;
		vec3 c = da_foto(mix(GIALLO_CODA, GIALLO_PUNTA, exp(-r2 * 9.0)));
		luce = c * a * (classe > 1.1 ? 1.25 : 1.0) * (1.0 - aria.a * 0.5);
		copre = clamp(a * mix(0.75, 0.3, buio), 0.0, 1.0);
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
