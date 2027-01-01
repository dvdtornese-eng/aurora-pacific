// La pelle degli aerei come la fa mezzi/materiali/vernice.gdshader (stesse texture, stessi conti), con in più quello che serve ai danni.
// La includono ferita (l'aereo colpito), monco (l'aereo che ha perso un pezzo) e rottami. Se la vernice cambia, qui si cambia uguale:
// prove/effetti/prova_rottami.gd confronta le due e si ferma se divergono, altrimenti un aereo cambierebbe colore al primo colpo.
#ifndef PELLE_INCLUSA
#define PELLE_INCLUSA
#include "res://comune/colore.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;   // R occlusione, G ruvidità, B metallo
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rilievo : hint_range(0.0, 2.0) = 1.0;
uniform float nitido : hint_range(0.0, 1.0) = 0.0;
uniform float ruvidita_minima : hint_range(0.0, 1.0) = 0.44;
uniform sampler3D rumore : filter_linear_mipmap, repeat_enable;   // R liscio, G medio, B fine, A grana

struct Pelle {
	vec3 alb;
	float ruv;
	float met;
	float ao;
	float spec;
	vec3 emi;
	float fn;       // quanto conta la mappa delle normali
	vec3 piega;     // di quanto si piega la lamiera, riferimento dell'aereo
};

// i conti dei danni sono in luce lineare: alla fine ALBEDO ed EMISSION passano da `al_motore`
Pelle pelle_sana(vec2 uv) {
	vec3 m = texture(orm, uv, -nitido).rgb;
	return Pelle(da_foto(texture(colore, uv, -nitido).rgb), max(m.g, ruvidita_minima), m.b, m.r, 0.5, vec3(0.0), rilievo, vec3(0.0));
}

// livello di dettaglio del rumore (32 punti per giro) quando lo si campiona con questa frequenza
float lod_di(float passo, float frequenza) {
	return max(log2(passo * frequenza * 32.0), 0.0);
}

#endif
