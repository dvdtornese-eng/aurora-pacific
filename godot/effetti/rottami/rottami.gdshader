shader_type spatial;
// I pezzi che volano: tutti nella stessa maglia, ognuno si muove da sé nel vertex shader (moto.gdshaderinc). Una riga per esplosione o
// per pezzo perso, scritta alla nascita:
//   INSTANCE_CUSTOM = velocità dell'aereo (xyz) e seme·32 + spinta·20 (negativo = i pezzi scelti volano insieme, attaccati)
//   COLOR = istante (due numeri), pezzi scelti: primi 11 bit, altri 11 bit. Tutti numeri che a 16 bit restano esatti (sedici_bit.gd)
// Le posizioni arrivano in coordinate vere; qui si toglie `origine`.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode world_vertex_coords, cull_disabled, ambient_light_disabled, fog_disabled, shadows_disabled;       // la luce la fa browser.gdshaderinc, come per la vernice
#else
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
#endif
#include "res://comune/aria.gdshaderinc"
#include "res://mezzi/materiali/browser.gdshaderinc"
#include "res://effetti/rottami/moto.gdshaderinc"
#include "res://effetti/danni/pelle.gdshaderinc"
#include "res://effetti/sedici_bit.gdshaderinc"
#include "res://effetti/rottami/strappo.gdshaderinc"

const int PEZZI_MAX = 24;
uniform vec4 perni[PEZZI_MAX];       // centro (xyz) e raggio (w) di ogni pezzo
uniform vec3 centro = vec3(0.0);     // da dove scappano i pezzi di uno scoppio
uniform float vita = 14.0;
// i pezzi che Jolt sta muovendo (fisica.gd), due righe per ognuno: perno (vero) e chiave (caso·32 + pezzo + 1, 32 se volano insieme); quaternione,
// lungo quanto è grande il pezzo (chi sparisce si rimpicciolisce)
const int FISICI_MAX = 16;
uniform vec4 fisici[FISICI_MAX * 2];
uniform int quanti_fisici = 0;
uniform float solo_perni = 0.0;      // solo per la prova: maggiore di zero rimpicciolisce ogni pezzo attorno al suo perno

varying vec3 v_loc;
varying vec4 v_aria;
varying vec3 v_lati;
varying float v_eta;
varying flat float v_seme;
varying flat float v_cotto;
varying flat int v_insieme;

vec3 gira(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }

void vertex() {
	int pezzo = int(CUSTOM0.w + 0.5);
	int scelti = int(COLOR.b + 0.5) | (int(COLOR.a + 0.5) << 11);
	float t = tempo_mondo - ora_di(COLOR.rg);
	bool insieme = INSTANCE_CUSTOM.w < 0.0;
	int caso = int(abs(INSTANCE_CUSTOM.w) + 0.5);
	float spinta = float(caso & 31) / 20.0;
	uint seme = uint(caso >> 5) * 97u + (insieme ? 77u : uint(pezzo));
	v_eta = t;
	v_lati = CUSTOM1.xyz;
	v_seme = float(seme % 64u) / 64.0;
	v_cotto = insieme ? 0.0 : mix(0.35, 1.0, moto_caso(seme, 12u));      // qualche pezzo esce annerito, qualcuno quasi pulito
	v_insieme = insieme ? scelti : 0;
	int mosso = -1;
	int chiave = caso * 32 + (insieme ? 31 : pezzo) + 1;
	for (int i = 0; i < quanti_fisici; i++) {
		if (int(fisici[i * 2].w + 0.5) == chiave) { mosso = i; }
	}
	if (t < 0.0 || (t > vita && mosso < 0) || ((scelti >> pezzo) & 1) == 0) {
		VERTEX = vec3(0.0);      // non ancora nato, già sparito o non scelto: triangoli schiacciati
	} else {
		vec3 perno = CUSTOM0.xyz;
		float raggio = CUSTOM1.w;
		if (insieme) {
			perno = vec3(0.0);
			float quanti = 0.0;
			for (int i = 0; i < PEZZI_MAX; i++) {
				if (((scelti >> i) & 1) == 1) { perno += perni[i].xyz * perni[i].w; quanti += perni[i].w; }
			}
			perno /= quanti;
			raggio = 0.0;
			for (int i = 0; i < PEZZI_MAX; i++) {
				if (((scelti >> i) & 1) == 1) { raggio = max(raggio, distance(perni[i].xyz, perno) + perni[i].w * 0.5); }
			}
		}
		vec3 p0 = (MODEL_MATRIX * vec4(perno, 1.0)).xyz;
		vec3 asse;
		float ang;
		vec3 d = moto_pezzo(seme, mat3(MODEL_MATRIX) * (perno - centro), raggio, INSTANCE_CUSTOM.xyz, spinta, t, asse, ang);
		vec3 rel = VERTEX - p0;
		v_loc = transpose(mat3(MODEL_MATRIX)) * rel + perno;
		if (solo_perni > 0.0) { rel *= solo_perni; ang = 0.0; }
		VERTEX = p0 - origine + d + moto_ruota(rel, asse, ang);
		if (mosso >= 0) {
			vec4 q = fisici[mosso * 2 + 1];
			float grande = length(q);
			q /= grande;
			mat3 dritto = transpose(mat3(MODEL_MATRIX));
			VERTEX = fisici[mosso * 2].xyz - origine + gira(dritto * rel, q) * grande;
			NORMAL = gira(dritto * NORMAL, q);
			TANGENT = gira(dritto * TANGENT, q);
			BINORMAL = gira(dritto * BINORMAL, q);
		} else {
			NORMAL = moto_ruota(NORMAL, asse, ang);
			TANGENT = moto_ruota(TANGENT, asse, ang);
			BINORMAL = moto_ruota(BINORMAL, asse, ang);
		}
	}
	v_aria = aria_verso(VERTEX, CAMERA_POSITION_WORLD);
#ifdef NEL_BROWSER
	BROWSER_VERTICE(NORMAL)
#endif
	COLOR = vec4(1.0);
}

void fragment() {
	Pelle s = pelle_sana(UV);
	if (!strappo(s, strappo_bordo(v_lati, v_insieme), v_loc, v_seme, v_cotto, v_eta, FRONT_FACING, length(fwidth(v_loc)))) { discard; }
	ALBEDO = al_motore(s.alb);
	ROUGHNESS = s.ruv;
	METALLIC = s.met;
	SPECULAR = s.spec;
	AO = s.ao;
	AO_LIGHT_AFFECT = 0.15;
	NORMAL_MAP = texture(normali, UV, -nitido).rgb;
	NORMAL_MAP_DEPTH = s.fn;
#ifdef NEL_BROWSER
	BROWSER_RIEMPI(s.fn)
	v_riempie.rgb += s.emi;
#else
	EMISSION = s.emi;
	FOG = v_aria;
#endif
}

#ifdef NEL_BROWSER
void light() {
	BROWSER_SOLE
}
#endif
