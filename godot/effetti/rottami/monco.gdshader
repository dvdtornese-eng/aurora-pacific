shader_type spatial;
// L'aereo che ha perso un pezzo: la stessa maglia dei rottami, ferma sull'aereo, senza i pezzi che non ha più. Lo strappo combacia con
// quello del pezzo che vola via perché è lo stesso taglio visto dall'altra parte.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/danni/pelle.gdshaderinc"
#include "res://effetti/danni/danni.gdshaderinc"
#include "res://effetti/danni/ferita.gdshaderinc"
#include "res://effetti/rottami/strappo.gdshaderinc"

instance uniform int restano : instance_index(1) = 0;      // un bit per ogni pezzo ancora attaccato
varying vec3 v_lati;

void vertex() {
	FERITA_VERTICE
	v_lati = CUSTOM1.xyz;
	if (((restano >> int(CUSTOM0.w + 0.5)) & 1) == 0) { VERTEX = vec3(0.0); }
}

void fragment() {
	Pelle s = pelle_sana(UV);
	ferita_pelle(s, v_p, dFdx(v_p), dFdy(v_p), v_vista);
	if (!strappo(s, strappo_bordo(v_lati, restano), v_p, 0.0, 0.0, 100.0, FRONT_FACING, length(fwidth(v_p)))) { discard; }
	ALBEDO = al_motore(s.alb);
	ROUGHNESS = clamp(s.ruv, 0.0, 1.0);
	METALLIC = s.met;
	SPECULAR = s.spec;
	AO = s.ao;
	AO_LIGHT_AFFECT = 0.15;
	EMISSION = al_motore(s.emi);
	NORMAL_MAP = texture(normali, UV).rgb;
	NORMAL_MAP_DEPTH = s.fn;
	if (dot(s.piega, s.piega) > 1e-6) { NORMAL = ferita_normale(NORMAL, s.piega, VIEW_MATRIX, MODEL_MATRIX); }
	FOG = v_aria;
}
