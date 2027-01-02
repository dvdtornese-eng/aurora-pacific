// La cabina vista da dentro, e gli strumenti che si muovono. Lo includono vernice.gdshader e le pelli ferite (ferita, monco) (23/12, Davide: «le visuali interne della
// carlinga ad ora molto grezze»). Non aggiunge forme: ridipinge le facce che il pilota vede, con le stesse per tutti gli aerei.
//   abitacolo   xyz = occhi del pilota nello spazio della maglia, w = acceso e quanto è grande la cabina (1 caccia, 1,7 bombardieri
//               coi posti affiancati). Lo mette Abitacolo (mezzi/viste/abitacolo.gd) solo
//               nella vista dalla cabina, sull'aereo di chi gioca, in una copia dei materiali sua: gli altri non pagano niente
//   volo_a/b/c  i valori degli strumenti; valgono dove il materiale ha «strumenti» = 1
// I posti dei quadranti sono quelli di strumenti/modelli/disegna_cruscotto.py; le strisce dell'immagine quelle di disegna_abitacolo.py
#ifndef ABITACOLO_INCLUSO
#define ABITACOLO_INCLUSO

uniform sampler2D abitacolo_disegno : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float strumenti = 0.0;
uniform vec4 abitacolo = vec4(0.0);
uniform vec3 ab_interno : source_color = vec3(0.34, 0.40, 0.26);   // la vernice di dentro: cambia con la nazione
uniform float interni = 0.0;      // 1 = sono i mobili veri della cabina (sedile, mensole, pedaliera), 2 = l'aereo che li ha: niente mobili dipinti
uniform vec4 canna = vec4(0.0);   // le armi delle postazioni: x = z della bocca nella maglia, y = lunghezza, w = accesa
uniform vec4 volo_a = vec4(150.0, 0.0, 0.0, 0.0);   // nodi, quota (m), prua (rad, 0 = nord, + = destra), salita (m/s)
uniform vec4 volo_b = vec4(0.6, 0.6, 0.0, 0.0);     // giri 0..1, manetta 0..1, rollio (rad, + = ala destra giù), beccheggio
uniform vec4 volo_c = vec4(1.0, 0.0, 0.0, 0.0);     // benzina 0..1, virata (rad/s, + = destra)

varying vec3 v_ab;            // il punto rispetto agli occhi. Una sola: nel browser dei telefoni le varianti contate sono poche

#define ABITACOLO_VERTICE v_ab = VERTEX - abitacolo.xyz;

// nel fragment, dopo aver scritto ALBEDO, ROUGHNESS, METALLIC e AO: dichiara «propria», la luce propria da aggiungere in fondo
#define ABITACOLO_FRAMMENTO(uv) \
	float propria = 0.0; \
	if (strumenti > 0.5 || abitacolo.w > 0.5) { \
		vec3 tinta = ALBEDO; \
		float ruvido = ROUGHNESS, metallo = METALLIC, ombra = AO; \
		ab_veste(uv, NORMAL * (mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX)), tinta, ruvido, metallo, ombra, propria); \
		ALBEDO = tinta; \
		ROUGHNESS = ruvido; \
		METALLIC = metallo; \
		AO = ombra; \
	}
#define ABITACOLO_LUCE_BROWSER v_riempie.rgb += da_foto(ALBEDO) * propria * (1.0 - 0.6 * buio);
#define ABITACOLO_LUCE EMISSION += ALBEDO * propria * (1.0 - 0.6 * buio);

float ab_sorte(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ab_grana(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(ab_sorte(i), ab_sorte(i + vec3(1.0, 0.0, 0.0)), f.x), mix(ab_sorte(i + vec3(0.0, 1.0, 0.0)), ab_sorte(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(ab_sorte(i + vec3(0.0, 0.0, 1.0)), ab_sorte(i + vec3(1.0, 0.0, 1.0)), f.x), mix(ab_sorte(i + vec3(0.0, 1.0, 1.0)), ab_sorte(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

// l'immagine è in strisce: si legge con le derivate del punto, se no sul cambio di striscia il mipmap fa una riga
vec4 ab_disegno(vec2 uv, vec2 dx, vec2 dy) {
	return textureGrad(abitacolo_disegno, uv, dx, dy);
}

// Viti e chiodi: file ogni «fila» metri, una testa di raggio «raggio» ogni «passo», sul piano della faccia (con due assi fissi sulle facce oblique
// diventavano ovali larghi come bottoni). Torna + sulla testa e - nell'ombra attorno; da lontano, sotto il punto di schermo, svanisce.
float ab_viti(vec3 p, vec3 n, float passo, float fila, float raggio, float punto) {
	vec3 a = abs(n);
	vec2 g = a.x > a.y && a.x > a.z ? p.zy : (a.y > a.z ? p.zx : p.xy);
	g = (fract(g / vec2(passo, fila)) - 0.5) * vec2(passo, fila);
	float d = length(g);
	float testa = smoothstep(raggio + punto, raggio - punto, d);
	float ombra = smoothstep(raggio * 2.0 + punto, raggio, length(g + vec2(0.0, raggio * 0.4))) * (1.0 - testa);
	return (testa - ombra) * clamp(raggio / punto - 0.4, 0.0, 1.0);
}

// La canna vista dal mitragliere: ferro brunito, il filo di luce sopra, il manicotto forato e le ghiere
float ab_ferro(vec3 normale, inout vec3 col, inout float ruvido, inout float metallo) {
	vec3 p = v_ab + abitacolo.xyz;
	vec3 n = normalize(normale);
	float d = p.z - canna.x;                                      // metri dalla bocca
	float grana = ab_grana(p * 90.0);
	col = vec3(0.055, 0.062, 0.072) * (0.75 + 0.5 * grana);
	col += vec3(0.20, 0.22, 0.25) * pow(clamp(n.y, 0.0, 1.0), 6.0) + vec3(0.05) * pow(clamp(abs(n.x), 0.0, 1.0), 4.0);
	metallo = 0.55;
	ruvido = 0.30 + 0.2 * grana;
	float manicotto = step(canna.y * 0.30, d) * step(d, canna.y * 0.82);
	vec2 g = vec2(fract(atan(n.y, n.x) * 1.2732 + mod(floor(d * 24.0), 2.0) * 0.5), fract(d * 24.0)) - 0.5;
	col *= 1.0 - 0.85 * manicotto * smoothstep(0.34, 0.24, length(g));
	float ghiera = max(smoothstep(0.032, 0.026, d), max(smoothstep(0.014, 0.010, abs(d - canna.y * 0.30)), smoothstep(0.014, 0.010, abs(d - canna.y * 0.82))));
	col = mix(col, vec3(0.22, 0.23, 0.24), ghiera);
	return 0.35;
}

// Ridipinge la cabina. Restituisce quanta luce propria dare (le cabine vere sono in ombra, ma a schermo devono leggersi)
float ab_cabina(vec3 normale, inout vec3 col, inout float ruvido, inout float metallo, inout float occlusione) {
	vec3 q = v_ab;
	vec3 p = v_ab + abitacolo.xyz;                                // grana e graffi stanno attaccati al metallo
	vec3 n = normalize(normale);                                  // nello spazio della maglia
	// il pilota sta sull'asse: chi ne è lontano, o più avanti del cruscotto, è il resto dell'aereo
	float largo = abitacolo.w;
	if (abs(q.x) > 0.8 * largo || q.y > 0.45 || q.y < -1.35 || q.z < -1.2 * largo || q.z > 0.95) {
		return 0.0;
	}
	if (interni == 1.0) {
		return 0.2;                                               // hanno già la loro vernice: solo un po' di luce
	}
	float sotto = smoothstep(-0.13, -0.24, q.y);                  // sotto il bordo dell'abitacolo
	// graffi, sporco e scrostature: su tutto, anche sui montanti del tettuccio
	float fine = ab_grana(p * 140.0);
	float grosso = ab_grana(p * 11.0);
	col *= 0.86 + 0.18 * grosso + 0.10 * fine;
	ruvido = clamp(ruvido + (grosso - 0.5) * 0.25, 0.25, 1.0);
	float scrosta = smoothstep(0.80, 0.86, ab_grana(p * 38.0) * 0.6 + fine * 0.4) * smoothstep(0.45, 0.75, grosso);
	col = mix(col, vec3(0.30, 0.31, 0.31), scrosta * 0.75);
	metallo = mix(metallo, 0.75, scrosta);
	ruvido = mix(ruvido, 0.38, scrosta);
	vec3 qx = dFdx(q), qy = dFdy(q);
	float punto = max(length(qx), length(qy)) * 0.5 + 1e-5;       // m: mezzo punto dello schermo
	if (strumenti > 0.5) {
		return 0.0;                                               // il cruscotto ha il suo disegno
	}
	if (q.y < -0.07 && q.z < -0.42 && q.z > -1.05 && abs(q.x) < (q.z > -0.62 ? 0.22 : 0.3) && (q.y > -0.34 || (n.y > 0.6 && q.y > -0.5))) {
		// davanti al pilota: palpebra, culatte, mirino e staffe. Sopra cuoio nero, il resto ferro brunito
		if (n.y > 0.6) {
			float cuoio = ab_grana(p * 260.0);
			col = vec3(0.016, 0.014, 0.012) * (0.6 + 0.9 * cuoio) + scrosta * 0.03;
			metallo = 0.0;
			ruvido = 0.55 + 0.3 * cuoio;
			return 0.03;
		}
		float testa = ab_viti(p, n, 0.045, 0.09, 0.0025, punto);
		col = vec3(0.095, 0.105, 0.110) * (0.75 + 0.5 * fine) + testa * 0.14 + scrosta * 0.08;
		metallo = 0.45;
		ruvido = 0.34 + 0.2 * grosso;
		return 0.22;
	}
	float alto = smoothstep(-0.45, -0.22, q.y);                   // montanti, tettuccio e bordo: si sfuma, niente righe
	float montante = 0.0;
	if (abs(q.x) < 0.75 * largo && dot(n, -q) > 0.0) {
		// visti da dentro sono più scuri; sopra il bordo hanno le loro viti
		col *= mix(1.0, 0.72, alto);
	}
	// montanti e telai attorno alla testa, di fronte e di costa: la vernice di dentro con le sue viti (non il muso, che guarda in su
	// sotto gli occhi, né la pelle di fuori, che guarda in là)
	montante = smoothstep(1.35, 1.2, length(q) / largo) * smoothstep(-0.4, -0.2, dot(n, -normalize(q)))
		* max(smoothstep(-0.16, 0.0, q.y), smoothstep(-0.42, -0.22, q.y) * smoothstep(0.65, 0.5, abs(n.y)));      // sfuma: un taglio netto faceva una riga sul sedile
	if (montante > 0.0) {
		vec3 dentro_col = mix(col, ab_interno * (0.70 + 0.18 * grosso) + scrosta * 0.12, 0.8);
		col = mix(col, dentro_col * (1.0 + 0.45 * ab_viti(p, n, 0.038, 0.11, 0.0028, punto)), montante);
		ruvido = mix(ruvido, 0.45 + 0.3 * grosso, montante);
	}
	if (interni == 2.0) {
		return mix(0.03, 0.28, montante);
	}
	// mensole, sedile e pavimento guardano in su; le fiancate guardano l'asse del pilota (le facce di fuori guardano in là)
	bool piano = n.y > 0.72 && q.y < -0.3 && abs(q.x) < 0.5 * largo && q.z > -1.05 * largo;
	float dentro = dot(n, normalize(vec3(-q.x, -0.55 - q.y, -0.25 - q.z) + vec3(0.0, 1e-4, 0.0)));
	float vano = step(abs(q.x), 0.75 * largo) * step(q.z, 0.66) * (piano ? 1.0 : smoothstep(-0.15, 0.05, dentro) * sotto);
	if (vano <= 0.0) {
		return mix(0.03, 0.28, montante);
	}
	float u = abs((q.z + 1.15) / 1.8);                             // davanti al disegno si ripete a specchio
	vec4 d = vec4(0.0);
	if (piano && q.y < -0.72) {
		vec2 uv = vec2(u, 0.6 + clamp(1.0 - abs(1.0 - mod(q.x + 0.5, 2.0)), 0.004, 0.996) * 0.2);
		d = ab_disegno(uv, vec2(qx.z / 1.8, qx.x * 0.2), vec2(qy.z / 1.8, qy.x * 0.2));
	} else if (piano && abs(q.x) > 0.14 && abs(q.x) < 0.5) {
		float v = clamp((abs(q.x) - 0.14) / 0.36, 0.004, 0.996);
		vec2 uv = vec2(u, 0.8 + v * 0.2);
		d = ab_disegno(uv, vec2(qx.z / 1.8, qx.x * 0.55), vec2(qy.z / 1.8, qy.x * 0.55));
	} else if (piano && q.z > -0.34) {
		// il cuscino del sedile: tela kaki, cuciture e le due cinghie delle gambe
		float trama = ab_grana(p * 420.0);
		float cinghia = smoothstep(0.030, 0.024, abs(abs(q.x) - 0.075));
		float cucitura = max(smoothstep(0.006, 0.002, abs(abs(q.x) - 0.125)), smoothstep(0.004, 0.001, abs(abs(abs(q.x) - 0.075) - 0.019)) * cinghia);
		col = mix(vec3(0.105, 0.088, 0.048), vec3(0.205, 0.180, 0.105), cinghia) * (0.7 + 0.6 * trama) * (0.85 + 0.3 * grosso);
		col += cucitura * step(0.45, fract(q.z * 60.0)) * 0.10;
		metallo = 0.0;
		ruvido = 0.92;
		return 0.12;
	} else if (piano) {
		// il tunnel dei comandi davanti al sedile
		col *= 0.55 * (1.0 + 0.6 * ab_viti(p, n, 0.05, 0.12, 0.003, punto));
		ruvido = 0.45;
	} else if (abs(n.x) > 0.3 && n.x * q.x < 0.0) {
		float v = clamp((-q.y - 0.22) / 0.8, 0.004, 0.996);
		vec2 uv = vec2(u, (step(0.0, q.x) + v) * 0.3);
		d = ab_disegno(uv, vec2(qx.z / 1.8, -qx.y / 0.8 * 0.3), vec2(qy.z / 1.8, -qy.y / 0.8 * 0.3));
		d.a *= smoothstep(0.3, 0.55, abs(n.x)) * (1.0 - alto);
	} else {
		// paratie davanti e dietro: lamiera con le file di rivetti
		col *= 1.0 + 0.5 * ab_viti(p, n, 0.038, 0.11, 0.0028, punto) * (1.0 - montante);
	}
	float a = d.a * vano;
	col = mix(col, d.rgb, a);
	float pezzo = smoothstep(0.75, 0.95, d.a) * vano;             // i pezzi sono lamiera, bachelite, ottone: un filo di lucido
	ruvido = mix(ruvido, 0.42, pezzo);
	metallo = mix(metallo, 0.25, pezzo);
	// in fondo alla vasca arriva meno luce
	float fondo = mix(0.42, 1.0, smoothstep(-1.15, -0.3, q.y));
	occlusione *= mix(1.0, fondo, vano);
	return max(mix(0.03, 0.2 * fondo, vano * (piano ? 1.0 : 1.0 - alto)), 0.28 * montante);
}

// ---- gli strumenti che si muovono ----

// una lancetta da «centro» verso «angolo» (0 = destra, in senso orario, come si disegnano), lunga r; torna quanto copre
float ab_lancetta(vec2 p, vec2 centro, float d, float angolo, float px) {
	vec2 q = p - centro;
	vec2 verso = vec2(cos(angolo), sin(angolo));
	float lungo = dot(q, verso);
	float largo = abs(q.x * verso.y - q.y * verso.x);
	float mezzo = d * 0.022 * (1.0 - 0.55 * clamp(lungo / (d * 0.36), 0.0, 1.0));
	return smoothstep(mezzo + px, mezzo - px, largo) * step(-d * 0.09, lungo) * step(lungo, d * 0.36);
}

void ab_quadrante(vec2 p, vec2 centro, float d, float angolo, float px, inout vec3 col, inout float luce) {
	if (abs(p.x - centro.x) > d * 0.5 || abs(p.y - centro.y) > d * 0.5) {
		return;
	}
	float ombra = ab_lancetta(p - vec2(2.0, 3.0), centro, d, angolo, px * 2.0);
	col *= 1.0 - 0.6 * ombra;
	float l = ab_lancetta(p, centro, d, angolo, px);
	col = mix(col, vec3(0.86, 0.82, 0.62), l);
	float perno = smoothstep(d * 0.055 + px, d * 0.055 - px, length(p - centro));
	col = mix(col, vec3(0.08, 0.085, 0.08), perno);
	luce = max(luce, l * 0.5);
}

void ab_orizzonte(vec2 p, vec2 centro, float d, float rollio, float beccheggio, float px, inout vec3 col, inout float luce) {
	vec2 q = p - centro;
	float r = d * 0.36;
	float disco = smoothstep(r + px, r - px, length(q));
	if (disco <= 0.0) {
		return;
	}
	float c = cos(rollio), s = sin(rollio);
	vec2 g = mat2(vec2(c, s), vec2(-s, c)) * q;                   // l'orizzonte resta fermo nel mondo: gira al contrario dell'aereo
	float quota = g.y - clamp(beccheggio / 0.7, -0.75, 0.75) * r;  // muso in su: l'orizzonte scende
	vec3 dentro = mix(vec3(0.10, 0.22, 0.34), vec3(0.055, 0.038, 0.022), smoothstep(-px, px, quota));
	dentro = mix(dentro, vec3(0.82, 0.80, 0.68), smoothstep(px * 2.0, px * 0.5, abs(quota)));
	for (int i = -2; i <= 2; i++) {                                // le tacche del beccheggio
		if (i != 0) {
			float tacca = smoothstep(px * 1.4, px * 0.4, abs(quota - float(i) * r * 0.24)) * step(abs(g.x), r * (abs(i) == 1 ? 0.2 : 0.32));
			dentro = mix(dentro, vec3(0.7, 0.69, 0.6), tacca);
		}
	}
	// l'aeroplanino fermo
	float ali = smoothstep(px * 2.4, px * 1.2, abs(q.y)) * step(r * 0.18, abs(q.x)) * step(abs(q.x), r * 0.62);
	float muso = smoothstep(r * 0.07 + px, r * 0.07 - px, length(q));
	dentro = mix(dentro, vec3(0.75, 0.36, 0.02), max(ali, muso));
	dentro *= 1.0 - 0.5 * smoothstep(r * 0.72, r, length(q));      // il vetro bombato
	col = mix(col, dentro, disco);
	luce = max(luce, disco * 0.25);
}

// Le lancette sopra il disegno del cruscotto. «uv» è quello dell'immagine: metà di sopra americana, metà di sotto giapponese
void ab_strumenti(vec2 uv, inout vec3 col, inout float luce) {
	bool giappone = uv.y > 0.5;
	vec2 p = vec2(uv.x * 1024.0, (uv.y - (giappone ? 0.5 : 0.0)) * 1024.0);
	float px = max(length(vec2(dFdx(p.x), dFdy(p.x))), 0.35);
	float nodi = volo_a.x;
	float vel = 2.094 + 5.498 * clamp((nodi - 40.0) / 280.0, -0.08, 1.02);                       // 120° + 315°
	float quota = -1.5708 + 6.2832 * fract(max(volo_a.y, 0.0) * (giappone ? 1.0 : 3.281) / 1000.0);
	float giri = 2.356 + 4.712 * (800.0 + 1900.0 * volo_b.x) / 3000.0;
	float aria = 2.356 + 4.712 * clamp(0.12 + 0.8 * volo_b.y, 0.0, 1.0);
	float salita = 3.1416 + 2.618 * clamp(volo_a.w / (giappone ? 20.0 : 20.3), -1.0, 1.0);
	float virata = -1.5708 + 0.5236 * clamp(volo_c.y / 0.0524, -1.5, 1.5);
	float benzina = 2.356 + 4.712 * clamp(volo_c.x, 0.0, 1.0);
	float prua = -1.5708 + volo_a.z;
	ab_quadrante(p, vec2(366.0, 98.0), 124.0, vel, px, col, luce);
	ab_quadrante(p, vec2(658.0, 98.0), 124.0, quota, px, col, luce);
	ab_quadrante(p, vec2(234.0, 100.0), 118.0, giri, px, col, luce);
	ab_quadrante(p, vec2(108.0, 104.0), 112.0, aria, px, col, luce);
	ab_quadrante(p, vec2(916.0, 104.0), 112.0, salita, px, col, luce);
	ab_quadrante(p, vec2(790.0, 100.0), 118.0, virata, px, col, luce);
	ab_quadrante(p, vec2(512.0, giappone ? 106.0 : 104.0), 118.0, prua, px, col, luce);
	ab_quadrante(p, vec2(giappone ? 790.0 : 776.0, giappone ? 244.0 : 246.0), giappone ? 92.0 : 104.0, benzina, px, col, luce);
	ab_quadrante(p, vec2(giappone ? 898.0 : 900.0, giappone ? 238.0 : 240.0), giappone ? 92.0 : 104.0, benzina, px, col, luce);
	ab_orizzonte(p, vec2(512.0, giappone ? 254.0 : 252.0), 146.0, volo_b.z, volo_b.w, px, col, luce);
}

// quello che fa ABITACOLO_FRAMMENTO: prima le lancette, poi la cabina attorno
void ab_veste(vec2 uv, vec3 normale, inout vec3 col, inout float ruvido, inout float metallo, inout float occlusione, inout float luce) {
	if (strumenti > 0.5) {
		ab_strumenti(uv, col, luce);
	}
	if (canna.w > 0.5) {
		luce = max(luce, ab_ferro(normale, col, ruvido, metallo));
	} else if (abitacolo.w > 0.5) {
		luce = max(luce, ab_cabina(normale, col, ruvido, metallo, occlusione));
		if (strumenti > 0.5) {
			col *= 1.25;
			luce = max(luce, 0.85);                               // il cruscotto si deve leggere anche controsole
		}
	}
}
#endif
