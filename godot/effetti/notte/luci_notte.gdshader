shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;      // vedi effetti/uscita.gdshaderinc
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
#endif
// Aurora Pacific 3D: ciò che di notte fa luce nell'aria e sull'acqua, tutto in un disegno solo (vedi luci_notte.gd).
// Ogni istanza è un quadro. MODEL_MATRIX sono numeri grezzi, in coordinate VERE:
//   colonna 0 = dove, 1 = direzione × lunghezza (fascio, scarico), 2 = (tipo, raggio, forza), 3 = colore
// Tipi: 0 alone attorno a un fuoco o a una lampada · 1 riflesso sul mare · 2 fiammella di uno scarico · 3 fascio di un proiettore
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

const float ALONE_SCARICO = 2.6;      // il quadro di uno scarico è tante volte più largo della fiammella: ci sta il suo chiarore
const float FASCIO = 0.0115;      // quanto si apre un proiettore, per parte (rad)
const mat2 GIRO_A = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)), GIRO_B = mat2(vec2(0.34, 0.94), vec2(-0.94, 0.34));   // le scaglie: due grane storte, se no sull'acqua si vedono i quadretti
const float SPALLA = 0.2, TETTO = 0.45;      // il riflesso di uno scoppio: fin qui com'è, poi si arrotonda e non brucia mai a bianco pieno

varying vec4 q;               // 0: x,y nel quadro · 1: punto sul mare (scena) · 2 e 3: x di traverso, y lungo 0..1, z metri lungo
varying flat vec4 cosa;       // tipo, raggio, forza, seme
varying flat vec3 colore;
varying flat vec3 lume;       // 1: dov'è la luce (scena) · 3: dov'è la lampada (davanti alla camera)
varying flat vec3 asse;       // 3: da che parte va il fascio (davanti alla camera)
varying float limpida;        // quanto ne passa l'aria fino a chi guarda
varying vec3 sfondo;          // il colore che c'è dietro (serve solo nel browser)

float caso(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void vertex() {
	vec3 p = MODEL_MATRIX[0].xyz - origine, v = MODEL_MATRIX[1].xyz, dati = MODEL_MATRIX[2].xyz;
	int tipo = int(dati.x + 0.5);
	float raggio = dati.y, forza = dati.z * buio;
	vec3 occhio = CAMERA_POSITION_WORLD;
	float px1 = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);     // metri per pixel a un metro
	float seme = caso(float(INSTANCE_ID) + 1.0);
	vec2 m = VERTEX.xy;
	vec3 posto = vec3(0.0);
	float tira = 0.0;              // quanti metri verso l'occhio, solo per la profondità
	q = vec4(m, 0.0, 1.0);
	lume = p;
	asse = vec3(0.0, 1.0, 0.0);
	vec3 lontano = p;
	if (tipo == 0) {
		vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
		float d = length(c);
		posto = c + vec3(m * max(raggio, d * px1 * 2.5), 0.0);
		forza *= clamp(raggio / max(d * px1 * 2.5, 1e-4), 0.0, 1.0);
		tira = max(raggio, d * 0.6);       // il chiarore sta nell'aria anche davanti: il mare non lo taglia a metà
	} else if (tipo == 1) {
		// dal piede del fuoco verso chi guarda: la striscia di luce sull'acqua
		vec2 verso = occhio.xz - p.xz;
		float d = length(verso);
		verso = d > 1.0 ? verso / d : vec2(0.0, 1.0);
		float largo = raggio * 2.0 + 0.8 * min(max(occhio.y, p.y), 900.0);
		float lungo = min(d, raggio * 45.0 + p.y * 6.0);
		vec2 s = p.xz + verso * mix(-largo * 0.7, lungo + largo * 0.7, m.y * 0.5 + 0.5) + vec2(-verso.y, verso.x) * m.x * largo;
		lontano = vec3(s.x, 0.0, s.y);
		q = vec4(lontano, 1.0);
		posto = (VIEW_MATRIX * vec4(lontano, 1.0)).xyz;
		tira = clamp(length(posto) * 0.06, 0.5, 60.0);        // le onde vere salgono e scendono: la luce sta sempre sopra
	} else {
		vec3 da = (VIEW_MATRIX * vec4(p, 1.0)).xyz, a = (VIEW_MATRIX * vec4(p + v, 1.0)).xyz;
		vec3 qui = m.y < 0.0 ? da : a;
		float lunga = length(v);
		// il quadro del fascio copre soltanto: quanto è chiaro ogni punto lo dice la distanza dal suo asse
		float r = tipo == 3 ? 1.8 * (raggio + (m.y > 0.0 ? lunga * FASCIO : 0.0)) : raggio;
		float minimo = length(qui) * px1 * 1.2;
		if (tipo == 2) {
			// vista da dietro la fiammella è un puntino: sotto il chilometro resta grande due pixel e chiara, se no di notte nessuno trova nessuno
			float vicina = smoothstep(2200.0, 700.0, length(qui));
			minimo *= 1.0 + 0.9 * vicina;
			forza *= clamp(r / minimo, 0.12 + 0.55 * vicina, 1.0) * (0.8 + 0.4 * caso(floor(tempo_mondo * 24.0) + seme * 91.0));
		}
		r = max(r, minimo);
		asse = (a - da) / max(lunga, 1e-3);
		if (tipo == 3) {
			lume = da;
			// chi ci sta dentro non vede il fascio: vede la lampada che abbaglia (è il suo alone) e l'aereo illuminato
			float quota = clamp(-dot(da, asse), 0.0, lunga);
			forza *= smoothstep(2.0, 9.0, length(da + asse * quota) / (raggio + quota * FASCIO));
		}
		vec3 lato = cross(asse, normalize(-qui));
		float fianco = length(lato);
		lato = fianco > 1e-3 ? lato / fianco : vec3(1.0, 0.0, 0.0);
		float largo_q = tipo == 2 ? ALONE_SCARICO : 1.0;
		posto = qui + lato * (m.x * r * largo_q) + (tipo == 2 ? asse * (m.y * r) : vec3(0.0));
		// da dietro la fiammella punta verso chi guarda e il quadro sarebbe di taglio, cioè niente: lì diventa un tondo
		float di_punta = tipo == 2 ? 1.0 - smoothstep(0.15, 0.6, fianco) : 0.0;
		posto += cross(lato, normalize(-qui)) * (m.y * r * di_punta);
		q = vec4(m.x * largo_q, m.y * 0.5 + 0.5, (m.y * 0.5 + 0.5) * lunga, tipo == 2 ? di_punta : 1.0);
		lontano = p + v * (m.y * 0.5 + 0.5) * 0.4;
	}
	cosa = vec4(float(tipo), raggio, forza, seme);
	colore = MODEL_MATRIX[3].xyz;
	vec4 aria = aria_verso(lontano, occhio);
	limpida = 1.0 - aria.a;
	sfondo = aria.rgb * (tipo == 1 ? 0.08 : uscita_dietro(normalize(lontano - occhio).y));
	bool viva = forza > 0.002 && raggio > 0.0;
	VERTEX = viva ? posto : vec3(0.0);
	vec4 clip = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (viva && tira > 0.0 && VERTEX.z < -tira - 1.0) {
		vec4 qua = PROJECTION_MATRIX * vec4(VERTEX * (1.0 - tira / length(VERTEX)), 1.0);
		clip.z = qua.z / qua.w * clip.w;
	}
	POSITION = clip;
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
			dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	int tipo = int(cosa.x + 0.5);
	float raggio = cosa.y;
	vec3 luce = colore * cosa.z * limpida;
	if (tipo == 0) {
		float r = length(q.xy), fuori = max(1.0 - r, 0.0);
		luce *= fuori * fuori * (0.25 + 1.0 / (1.0 + 40.0 * r * r));
	} else if (tipo == 1) {
		// le facce delle onde che stanno all'angolo giusto rimandano il fuoco: più lontano è il punto, più storte devono essere
		vec3 p = vec3(q.x, 0.0, q.z), l = lume - p, v = CAMERA_POSITION_WORLD - p;
		// un incendio è largo: ogni punto dell'acqua riflette il pezzo di fuoco che gli sta di fronte
		vec2 lato = normalize(vec2(-v.z, v.x) + vec2(1e-4, 0.0));
		float fianco = dot(l.xz, lato);
		l.xz -= lato * clamp(fianco, -raggio * 0.7, raggio * 0.7);
		float a2 = dot(l, l);
		l = normalize(l);
		v = normalize(v);
		vec3 h = normalize(l + v);
		float ripide = mix(0.040, 0.080, tempesta);
		float quante = exp(-(h.x * h.x + h.z * h.z) / max(h.y * h.y, 1e-3) / ripide) / max(h.y * h.y * h.y * h.y, 0.05);
		float specchio = 0.02 + 0.98 * pow(1.0 - max(dot(v, h), 0.0), 5.0);
		float arriva = raggio * raggio / (a2 + raggio * raggio * 1.2) * exp(-0.5 * fianco * fianco / (raggio * raggio + a2 * 0.01));
		// scaglie: da vicino si vedono una per una, da lontano si fondono
		vec2 vero = q.xz + origine.xz;
		float punto = length(fwidth(q.xz));
		float fini = grana(GIRO_A * vero * 0.55 + vec2(tempo_mondo * 0.9, tempo_mondo * 0.5)) * grana(GIRO_B * vero * 0.23 - vec2(tempo_mondo * 0.45, 0.0));
		float larghe = grana(vero * 0.045 + tempo_mondo * 0.10);
		float scaglie = mix(smoothstep(0.08, 0.72, fini) * 2.5, 1.0, smoothstep(0.8, 5.0, punto)) * mix(0.45 + 1.1 * larghe, 1.0, smoothstep(8.0, 40.0, punto));
		luce *= quante * (specchio * 9.0 + 0.16) * arriva * scaglie;
		float picco = max(luce.r, max(luce.g, luce.b)), oltre = max(picco - SPALLA, 0.0);
		luce *= (picco - oltre + oltre / (1.0 + oltre / (TETTO - SPALLA))) / max(picco, 1e-4);     // stessa tinta, meno forza
	} else if (tipo == 2) {
		// azzurra appena fuori dal tubo, poi arancio che si perde
		float lungo = q.y;
		float corpo = exp(-q.x * q.x * mix(3.0, 6.0, lungo)) * smoothstep(0.0, 0.12, lungo) * (1.0 - smoothstep(0.25, 1.0, lungo));
		float giro = q.x * q.x + (lungo * 2.0 - 1.0) * (lungo * 2.0 - 1.0);
		corpo = mix(corpo, exp(-3.5 * giro) * (1.0 - smoothstep(0.7, 1.0, giro)), q.w);
		vec3 azzurra = mix(vec3(0.55, 0.70, 1.25), vec3(0.16, 0.42, 1.15), q.w);
		float attorno = exp(-q.x * q.x * 0.6 - (lungo - 0.3) * (lungo - 0.3) * 14.0) * (1.0 - smoothstep(1.6, ALONE_SCARICO, abs(q.x))) * smoothstep(0.0, 0.2, lungo) * (1.0 - smoothstep(0.8, 1.0, lungo)) * 0.16;
		luce *= corpo * mix(azzurra, vec3(1.25, 0.55, 0.18), smoothstep(0.1, 0.55, lungo) * (1.0 - q.w)) + vec3(1.25, 0.55, 0.18) * attorno;
	} else {
		// lo sguardo passa a `lontano` metri dall'asse, all'altezza `s`: la luce lì è quella della lampada sparsa su un cerchio più
		// grande, per il tratto di fascio che si attraversa. Vale anche per chi ci sta dentro, che vede un velo e non una parete
		vec3 dir = normalize(VERTEX), n = cross(dir, asse);
		float b = dot(dir, asse), e = dot(dir, lume), g = dot(asse, lume), sotto = max(1.0 - b * b, 1e-4);
		float s = (b * e - g) / sotto, t = (e - b * g) / sotto;
		float lunga = q.z / max(q.y, 1e-4);
		float r = raggio + max(s, 0.0) * FASCIO;
		float lontano = abs(dot(lume, n)) / max(length(n), 1e-3);
		float polvere = 0.75 + 0.5 * grana(vec2(s * 0.011 - tempo_mondo * 0.35, cosa.w * 40.0));
		// bordi sfumati; guardato quasi di punta il fascio non si somma in un velo
		luce *= exp(-1.3 * lontano * lontano / (r * r)) * pow(raggio / r, 0.72) / max(length(n), 0.6) * polvere;
		luce *= smoothstep(-1.0, 1.0, s) * (1.0 - smoothstep(0.55, 1.0, s / lunga)) * smoothstep(-r, r, t);
	}
	luce = min(luce, vec3(2.0));
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(luce, 0.0, sfondo);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#else
	ALBEDO = luce;
#endif
}
