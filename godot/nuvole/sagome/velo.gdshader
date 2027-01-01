// Coperto basso del maltempo per i telefoni: un solo piano attorno alla camera, con due letture di rumore.
// Il livello delle letture segue la distanza (non l'angolo di vista): guardato di taglio non si striscia.
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;      // vedi comune/colore.gdshaderinc
#else
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#endif

#include "res://comune/aria.gdshaderinc"

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float strato = 0.0;
uniform vec2 sgombro = vec2(0.0);       // meteo.gd (0 = dappertutto)

// luce del cielo e aria cambiano piano: si calcolano ai punti della ruota (sagome.gd), non a ogni punto dello schermo.
// Erano tre colori del cielo per punto su mezzo schermo, il pezzo più caro del temporale nel browser
varying vec3 punto;
varying float dist;
varying flat vec3 ventre;       // da sotto: la luce del cielo in alto; da sopra: quella che la riempie
varying vec4 aria;

void vertex() {
	punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dist = distance(punto.xz, CAMERA_POSITION_WORLD.xz);
	ventre = luce_cielo(vec3(0.0, 1.0, 0.0)) * (CAMERA_POSITION_WORLD.y < punto.y ? 1.0 : 0.8);
	aria = aria_verso(punto, CAMERA_POSITION_WORLD);
}

void fragment() {
	vec2 p = punto.xz + origine.xz - vento * tempo_mondo;
	float lod = clamp(log2(dist / 2200.0), 0.0, 5.0);
	float n = textureLod(rumore, p / 9100.0, lod).r * 0.62 + textureLod(rumore, p.yx / 2700.0 + vec2(0.37, 0.11), lod).r * 0.38;
	// lontano il disegno si spegne nel valore medio
	n = mix(n, 0.5, smoothstep(3500.0, 16000.0, dist));
	// col coperto pieno non ci sono squarci: restano solo nuvole più chiare e più scure
	float d = max(smoothstep(0.72 - strato * 0.55, 0.98 - strato * 0.45, n), smoothstep(0.55, 1.0, strato) * 0.97);
	float alfa = d * (1.0 - smoothstep(38000.0, 52000.0, dist));
	bool sotto = CAMERA_POSITION_WORLD.y < punto.y;
	// visto dall'alto sarebbe un pavimento di nuvole sopra il gioco: resta solo al largo. Da sotto è il cielo coperto
	if (!sotto && sgombro.y > 0.0) {
		alfa *= smoothstep(sgombro.x, sgombro.y, dist);
	}
	// da sotto il ventre grigio-azzurro, più scuro dove è spesso; da sopra il mare di nuvole al sole
	vec3 col = sotto ? ventre * mix(1.0, 0.62, strato * smoothstep(0.25, 0.75, n)) : ventre + sole_colore * (0.35 + 0.6 * n);
	col = mix(col, aria.rgb, sotto ? smoothstep(2500.0, 24000.0, dist) : aria.a);
#ifdef NEL_BROWSER
	ALBEDO = al_motore(gradazione(col));
#else
	ALBEDO = col * alfa;
#endif
	ALPHA = alfa;
}
