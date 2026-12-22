// Rimette sullo schermo le nuvole calcolate piccole: colora (sole, cielo, aria dalla stessa libreria di tutto il resto)
// e ingrandisce scegliendo i pixel vicini che stanno alla stessa distanza, così i bordi di aerei e isole restano netti.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://nuvole/luce.gdshaderinc"

uniform sampler2D nuvole : filter_nearest, repeat_disable;
uniform sampler2D distanze : filter_nearest, repeat_disable;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;

const float NITIDEZZA = 0.75;
const float NIENTE = 49000.0;      // da qui in su la marcia non ha trovato nuvole (la distanza massima è 50.000)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float z = texture(profondita, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	v.xyz /= v.w;
	float scena = z <= 0.0 ? 65000.0 : min(length(v.xyz), 65000.0);

	ivec2 misura = textureSize(nuvole, 0);
	vec2 st = SCREEN_UV * vec2(misura) - 0.5;
	vec2 base = floor(st + 0.5);
	// i nove punti piccoli attorno: si leggono una volta sola
	vec4 qui[9];
	vec4 lontani[9];
	// la nuvola più vicina qui intorno: vale per i punti che in questo fotogramma la marcia non ha toccato (la media fra i
	// fotogrammi però li può avere coperti)
	float prima_vicina = 65000.0;
	float media_vicina = 65000.0;
	float coperto = 0.0;
	for (int k = 0; k < 9; k++) {
		ivec2 p = clamp(ivec2(base) + ivec2(k % 3 - 1, k / 3 - 1), ivec2(0), misura - 1);
		qui[k] = texelFetch(nuvole, p, 0);
		coperto = max(coperto, qui[k].a);
	}
	if (coperto < 0.004) {
		discard;
	}
	for (int k = 0; k < 9; k++) {
		ivec2 p = clamp(ivec2(base) + ivec2(k % 3 - 1, k / 3 - 1), ivec2(0), misura - 1);
		lontani[k] = texelFetch(distanze, p, 0);
		if (lontani[k].b < NIENTE) {
			prima_vicina = min(prima_vicina, lontani[k].b);
			media_vicina = min(media_vicina, lontani[k].g);
		}
	}
	// due filtri a campana sugli stessi 3 x 3 punti piccoli: quello stretto toglie la grana, la differenza con quello largo
	// ridà il filo ai bordi che l'ingrandimento (e la media fra i fotogrammi) avrebbero ammorbidito
	vec4 stretta = vec4(0.0);
	vec4 larga = vec4(0.0);
	vec2 pesi = vec2(0.0);
	vec4 minimo = vec4(1e5);
	vec4 massimo = vec4(0.0);
	float lontana = 0.0;
	float quanta = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 d = base + vec2(float(k % 3 - 1), float(k / 3 - 1)) - st;
		vec4 g = lontani[k];
		float inizio = g.b < NIENTE ? g.b : prima_vicina;
		float mezzo = g.b < NIENTE ? g.g : media_vicina;
		// di questa nuvola si tiene solo la parte davanti a ciò che si vede in questo pixel: un aereo davanti resta
		// intero, uno dentro sparisce per gradi
		// (chi ha marciato fino alla stessa distanza l'ha già tagliata da sé: non si taglia due volte)
		float davanti = clamp((scena - inizio) / max(2.0 * (mezzo - inizio), 60.0), 0.0, 1.0);
		float oltre = smoothstep(0.005, 0.04, (g.r - scena) / max(scena, 1.0));
		vec4 c = qui[k] * mix(1.0, davanti, oltre);
		// chi si è fermato prima (la marcia ha toccato un oggetto più vicino) non sa cosa c'è oltre: quasi non conta
		float sa = 1.0 - smoothstep(0.05, 0.2, (scena - g.r) / max(scena, 1.0));
		vec2 w = exp(-dot(d, d) * vec2(3.2, 0.9)) * (sa + 1e-5);
		stretta += c * w.x;
		larga += c * w.y;
		pesi += w;
		lontana += mezzo * c.a * w.x;
		quanta += c.a * w.x;
		if (dot(d, d) < 2.0 && sa > 0.5) {
			minimo = min(minimo, c);
			massimo = max(massimo, c);
		}
	}
	stretta /= max(pesi.x, 1e-9);
	larga /= max(pesi.y, 1e-9);
	// mai oltre i valori dei vicini: niente aloni
	vec4 n = clamp(stretta + (stretta - larga) * NITIDEZZA, min(minimo, stretta), max(massimo, stretta));
	if (n.a < 0.004) {
		discard;
	}
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(normalize(v.xyz), 0.0)).xyz);
	float dist = min(lontana / max(quanta, 1e-9), 50000.0);
	vec3 sole;
	vec3 alto;
	vec3 basso;
	nuvola_luci(dir, dist, sole, alto, basso);
	// stessi colori delle sagome dei telefoni: n.g = cielo visto dalla parte alta, n.b da quella bassa
	vec3 col = sole * n.r + alto * n.g + basso * n.b;
	// orli incandescenti: con il sole basso il bordo sottile verso il sole prende l'oro dell'orizzonte
	float acceso = nuvola_basso();
	if (acceso > 0.0) {
		col += nuvola_oro() * NUV_ORLO * acceso * pow(max(dot(dir, aria_sole_vero()), 0.0), 6.0) * n.a * (1.0 - smoothstep(0.25, 1.0, n.a));
	}
	// l'aria davanti alla nuvola, alla sua distanza media in questo punto
	vec4 aria = aria_verso(CAMERA_POSITION_WORLD + dir * dist, CAMERA_POSITION_WORLD);
	col = mix(col, aria.rgb * n.a, aria.a);
	ALBEDO = col;
	ALPHA = n.a;
}
