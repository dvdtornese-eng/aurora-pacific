shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: traccianti, vampe di bocca e sbuffi di sparo in un disegno solo (vedi traccianti.gd).
// Ogni istanza è un quadro steso nel piano di vista: un colpo (testa e coda sulla sua traiettoria), una vampa o uno sbuffo.
//
// Dati di un'istanza (nodo all'identità: MODEL_MATRIX sono numeri grezzi):
//   colonna 0 = punto di partenza in coordinate VERE, 1 = velocità (o direzione della vampa), 2 = (vita, fermato dopo, tipo + seme),
//   colonna 3 = (nato, classe 0 colpo / 1 vampa / 2 sbuffo, grandezza della vampa o resistenza dell'aria del colpo in 1/m)
// Le coordinate vere meno `origine` danno quelle di scena: allo scatto dell'origine mobile non c'è niente da riscrivere.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform vec4 cuore[8];    // rgb del nucleo, a: metà larghezza dell'alone (m)
uniform vec4 alone[8];    // rgb dell'alone, a: esposizione della foto (s)
uniform sampler2D minuti : source_color, repeat_disable, filter_linear_mipmap;

const float G = 9.8;      // come la simulazione (REGOLE.caduta)

varying vec4 q;            // colpi: x = metri lungo la scia dalla coda, y = traverso (-1..1), z = lunghezza, w = forza
varying flat vec4 cosa;    // x: classe, y: tipo, z: seme, w: età (s)
varying flat vec4 misure;  // raggio coda, raggio testa, -, -
varying vec4 aria;
varying flat float sfondo;   // quanto è chiaro il fondo (serve solo nel browser)
varying vec3 tinta;        // sbuffo: la sua luce; vampa: il livello di dettaglio del foglio

// punto della traiettoria dopo t secondi: resistenza quadratica (la stessa di nucleo/combattimento/balistica.gd) e caduta.
// Gemella di Traccianti.lungo_volo: se cambia una cambia l'altra
vec3 lungo_volo(vec3 da, vec3 vel, float k, float t) {
	float kv = k * length(vel);
	float s = kv > 1e-5 ? log(1.0 + kv * t) / kv : t;
	return da + vel * s + vec3(0.0, -0.5 * G * t * t, 0.0);
}

void vertex() {
	vec3 da = MODEL_MATRIX[0].xyz - origine, vel = MODEL_MATRIX[1].xyz, dati = MODEL_MATRIX[2].xyz, altro = MODEL_MATRIX[3].xyz;
	float nato = altro.x, classe = altro.y, grande = altro.z;
	int tipo = int(floor(dati.z));
	float seme = fract(dati.z);
	float eta = tempo_mondo - nato;
	float capo = VERTEX.x, lato_v = VERTEX.y;   // capo: 0 = coda (o bocca), 1 = testa; lato: -1, 0, 1
	float px1 = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // metri per pixel a un metro
	bool vivo = eta >= 0.0 && dati.x > 0.0;
	vec3 posto = vec3(0.0);
	cosa = vec4(classe, float(tipo), seme, eta);
	tinta = vec3(1.0);
	aria = vec4(0.0);
	sfondo = 1.0;

	if (vivo && classe < 0.5) {
		float fine = min(dati.x, dati.y);
		float espo = alone[tipo].a * (0.85 + 0.3 * seme) * (1.0 + 0.7 * buio);     // al buio l'occhio la trattiene di più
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
				float dt_ = length(t), dh = length(h);
				float vero = cuore[tipo].a * (1.0 + 0.35 * buio);
				// mai sotto 1,3 pixel di luce (quadro di 3,4): da lontano più tenue, invece. Da vicino non più grande di una certa parte dello schermo
				float rt = clamp(vero, dt_ * px1 * 1.7, max(dt_ * px1 * 1.7, dt_ * 0.007));
				float rh = clamp(vero, dh * px1 * 1.7, max(dh * px1 * 1.7, dh * 0.007));
				float forza = mix(0.65, 1.0, clamp(vero / max(dh * px1 * 1.7, 1e-4), 0.0, 1.0));
				vec3 asse = h - t;
				vec3 m = normalize(-(h + t) * 0.5);
				vec3 lato = cross(asse, m);
				float n = length(lato);
				lato = n > 1e-4 ? lato / n : vec3(1.0, 0.0, 0.0);
				vec3 avanti = normalize(cross(m, lato));
				float l = max(dot(asse, avanti), 0.0);
				// lontano la riga diventa più corta che larga e pare una fila di puntini: non scende mai sotto otto pixel, né sotto il 2,2% del
				// quadro (anche vista da dietro, sparando noi); solo quella che va dritta via dall'occhio resta un punto
				float scorcio = smoothstep(0.0, 0.015, l / max(length(asse), 1e-3));
				float corta = max(dh * px1 * max(8.0, 0.022 * VIEWPORT_SIZE.y) * scorcio - l, 0.0);
				l += corta;
				t -= avanti * corta;
				float r = capo > 0.5 ? rh : rt;
				posto = (capo > 0.5 ? h + avanti * r : t - avanti * r) + lato * (r * lato_v);
				q = vec4(capo > 0.5 ? l + r : -r, lato_v, l, forza);
				misure = vec4(rt, rh, 0.0, 0.0);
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
			float a = 0.30 * (1.0 - f) * (1.0 - f) * clamp(eta * 30.0, 0.0, 1.0) * clamp(vero / r, 0.0, 1.0) * smoothstep(5.0, 22.0, d);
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
	if (classe < 0.5) {
		// il colpo: una capsula dalla coda (s = 0) alla testa (s = l), raggio che va da quello della coda a quello della testa
		float s = q.x, l = q.z;
		float k = clamp(s / max(l, 1e-4), 0.0, 1.0);
		float r = mix(misure.x, misure.y, k);
		float oltre = max(-s, 0.0) / misure.x + max(s - l, 0.0) / misure.y;
		float d = length(vec2(oltre, q.y));
		// lungo la scia: la testa è piena, la coda si spegne (se si guarda di punta è un punto tutto acceso)
		float disteso = smoothstep(0.6, 3.0, l / max(misure.y, 1e-4));
		float forte = mix(1.0, mix(0.06, 1.0, pow(k, 1.6)), disteso);
		float stretto = mix(1.0, 0.45 + 0.55 * k, disteso);      // la coda è anche più sottile
		float ds = d / stretto;
		float nucleo = exp(-ds * ds / 0.05);
		float bagliore = exp(-ds * ds / 0.36) * (1.0 - smoothstep(0.8, 1.0, d));
		float palla = exp(-dot(vec2((s - l) / misure.y, q.y), vec2((s - l) / misure.y, q.y)) / 0.11);   // la brace in testa
		luce = cuore[tipo].rgb * (nucleo * forte * 1.15 + palla * 0.35)
				+ alone[tipo].rgb * bagliore * (1.0 - nucleo * 0.85) * forte * (1.0 + 0.5 * buio);
		// di giorno il colore copre un poco il cielo (se no una luce che somma diventa bianca); di notte somma e basta
		copre = clamp(nucleo * 0.95 + bagliore * 0.8, 0.0, 1.0) * forte * mix(1.0, 0.35, buio);
		luce *= q.w;
		copre *= q.w;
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
