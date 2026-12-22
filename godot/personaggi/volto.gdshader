shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;
// Pelle, casco e giubbotto del pilota. `colore` porta già la luce morbida del palco (vedi palco/luce.gdshaderinc); qui ci sono i riflessi e gli occhi.
// UV2 è il riquadro degli occhi visto di fronte, 104 x 36 mm con lo zero in alto a sinistra; fuori dagli occhi vale -1 e legge il bordo, vuoto.
// `occhi`: rosso = dentro le palpebre, verde = altezza sopra la palpebra di sotto (12 mm = 1), blu = ombra delle palpebre e ciglia.
// Il busto usa lo stesso shader con `pelle` a zero.

#include "res://personaggi/palco/luce.gdshaderinc"

/** colore già illuminato: da 0 a 2 con la curva 2.2, letto così com'è nel file */
uniform sampler2D colore : filter_linear_mipmap_anisotropic, repeat_disable;
/** rosso = quanta aria c'è attorno, verde = ruvidezza, blu = luce principale che ci arriva */
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D occhi : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D iride : filter_linear_mipmap, repeat_disable;
uniform float pelle : hint_range(0.0, 1.0) = 1.0;
/** centro dei due occhi nel riquadro, in mm */
uniform vec4 centri = vec4(20.5, 17.8, 83.2, 17.8);
uniform float raggio_iride = 5.6;
/** dove guardano: spostamento dell'iride in mm, x verso destra dell'immagine, y verso l'alto */
uniform vec2 sguardo = vec2(0.0);
/** quanto sono scese le palpebre: lo stesso valore della forma eyeBlink */
uniform float chiusura : hint_range(0.0, 1.0) = 0.0;
/** come sono girati la testa e il busto nel mondo */
uniform mat3 testa = mat3(1.0);
uniform mat3 busto = mat3(1.0);

const vec2 RIQUADRO = vec2(104.0, 36.0);
const float BULBO = 12.0;       // raggio dell'occhio, mm
const vec3 FINESTRA = vec3(0.388, 0.485, 0.784);          // il punto di luce negli occhi: come in ogni ritratto, un po' più davanti del sole
const vec3 BIANCO = vec3(0.47, 0.41, 0.365);

varying vec3 mondo;
varying float su_testa;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	su_testa = smoothstep(-0.325, -0.22, VERTEX.y);
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo);
	vec3 rilievo = texture(normali, UV).xyz * 2.0 - 1.0;
	rilievo.z = sqrt(max(1.0 - dot(rilievo.xy, rilievo.xy), 0.0));
	vec3 n = normalize(TANGENT * rilievo.x - BINORMAL * rilievo.y + NORMAL * rilievo.z);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 cotta = pow(texture(colore, UV).rgb, vec3(2.2)) * 2.0;
	vec3 s = texture(orm, UV).rgb;
	float aria = s.r;

	// la testa gira sotto le luci: il colore cotto vale per la posizione di Blender, il rapporto lo porta a quella di adesso
	vec3 allora = mix(n * busto, n * testa, su_testa);       // moltiplicare a sinistra = girare all'indietro
	vec3 c = cotta * clamp(quanta(n, s.b, aria) / quanta(allora, s.b, aria), 0.5, 1.8);

	float arriva = smoothstep(0.02, 0.30, s.b / max(dot(allora, CHIAVE), 0.15));
	float f0 = mix(0.045, 0.030, pelle);
	float chiuso = mix(aria, 1.0, 0.25) * aria;
	vec3 lucido = COLORE_CHIAVE * arriva * mix(riflesso(n, v, CHIAVE, s.g, 0.12, f0), riflesso(n, v, CHIAVE, s.g * 0.62, 0.12, f0), 0.22 * pelle);
	lucido += COLORE_CONTORNO * aria * aria * mix(1.0, 0.22, pelle) * riflesso(n, v, CONTORNO, s.g, 0.17, f0);
	lucido += riflesso_del_cielo(n, v, s.g, f0) * chiuso * mix(0.75, 0.55, pelle);
	// la peluria del volto e il pelo del colletto prendono luce di taglio
	float taglio = pow(1.0 - max(dot(n, v), 0.0), 4.0);
	lucido += taglio * chiuso * mix(0.10, 0.05, pelle) * (COLORE_CONTORNO * max(dot(n, CONTORNO) + 0.3, 0.0) + COLORE_CHIAVE * s.b);
	c += lucido;

	vec3 o = texture(occhi, UV2).rgb;
	if (pelle > 0.5 && UV2.x >= 0.0) {
		vec2 mm = UV2 * RIQUADRO;
		mm.y += chiusura * 0.93 * o.g * 12.0;                // la palpebra porta giù la pelle dipinta, non l'occhio che ci sta dietro
		vec2 dal_centro = mm - (UV2.x < 0.5 ? centri.xy : centri.zw);
		vec2 da_iride = dal_centro - vec2(sguardo.x, -sguardo.y);
		float r = length(da_iride) / raggio_iride;
		vec2 b = dal_centro / BULBO;
		float tondo = min(dot(b, b), 0.96);
		vec3 dritta = vec3(b.x, -b.y, sqrt(max(1.0 - tondo, 0.04)));
		vec3 nb = normalize(testa * dritta);
		// la cornea, davanti all'iride, sporge: è lei che tiene il punto di luce
		vec2 gobba = b + da_iride / raggio_iride * 0.30 * (1.0 - smoothstep(0.75, 1.15, r));
		vec3 nc = normalize(testa * vec3(gobba.x, -gobba.y, sqrt(max(1.0 - dot(gobba, gobba), 0.04))));

		vec3 col_iride = pow(texture(iride, da_iride / (2.0 * raggio_iride) + 0.5).rgb, vec3(2.2));
		// la luce entra dalla cornea e accende l'iride dalla parte opposta
		float acceso = 1.0 + 1.1 * clamp(dot(normalize(da_iride + 1e-4), normalize(vec2(-CHIAVE.x, CHIAVE.y))), 0.0, 1.0) * smoothstep(0.25, 0.8, r) * s.b;
		vec3 bianco = BIANCO * mix(vec3(1.0), vec3(0.80, 0.50, 0.44), smoothstep(0.35, 1.0, abs(b.x)) * 0.75);     // rosato verso gli angoli
		vec3 bulbo = mix(col_iride * acceso, bianco, smoothstep(0.86, 1.10, r));
		float k = clamp((dot(nb, CHIAVE) + 0.25) / 1.25, 0.0, 1.0);
		vec3 luce = COLORE_CHIAVE * k * (0.05 + s.b) + cielo(nb) * 2.2 * aria + 0.05;
		bulbo *= luce * o.b * o.b;
		float palpebra = smoothstep(0.35, 0.8, o.b);
		bulbo += COLORE_CHIAVE * riflesso(nc, v, FINESTRA, 0.20, 0.09, 0.035) * (0.35 + 0.65 * arriva) * palpebra * 1.7;
		bulbo += riflesso_del_cielo(nc, v, 0.12, 0.03) * palpebra;
		c = mix(c * o.b, bulbo, o.r);
	}
	ALBEDO = sviluppa(c, FRAGCOORD.xy);
}
