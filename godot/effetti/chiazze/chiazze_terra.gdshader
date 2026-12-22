shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, shadows_disabled;
// Aurora Pacific 3D: la terra bruciata intorno a uno scoppio (vedi chiazze.gd). La maglia è appoggiata sul terreno da chiazze.gd.
// Trasparenza normale e non «blend_mul»: il renderer del telefono dimezza i colori che scrive, e moltiplicando si vedrebbe il riquadro.
// L'istanza porta la posa in coordinate VERE; CUSTOM = (nata in due numeri, durata, forza).
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"
#include "res://effetti/sedici_bit.gdshaderinc"

uniform sampler2D trama : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 v_lato;
varying flat vec3 v_dati;    // forza, seme, raggio
varying vec3 v_luce;
varying vec4 v_aria;

void vertex() {
	float eta = tempo_mondo - ora_di(INSTANCE_CUSTOM.xy);
	float raggio = length(MODEL_MATRIX[0].xyz);
	v_lato = UV * 2.0 - 1.0;
	if (eta < 0.0 || eta >= INSTANCE_CUSTOM.z || raggio <= 0.0) {
		VERTEX = vec3(0.0, -1.0e6, 0.0);
	} else {
		VERTEX -= origine;
		vec3 verso = CAMERA_POSITION_WORLD - VERTEX;
		VERTEX += verso * clamp(0.004 + 0.45 / max(length(verso), 1.0), 0.0, 0.08);
	}
	v_aria = aria_verso(VERTEX, CAMERA_POSITION_WORLD);
	v_luce = sole_colore * sole_tra_nuvole(VERTEX) * max(sole_dir.y, 0.0) + cielo_colore(vec3(0.0, 1.0, 0.0));
	v_dati = vec3(INSTANCE_CUSTOM.w * smoothstep(0.0, 0.25, eta) * (1.0 - smoothstep(0.8, 1.0, eta / INSTANCE_CUSTOM.z)), fract(dot(MODEL_MATRIX[3].xz, vec2(0.0137, 0.0291))), raggio);
}

void fragment() {
	float r = length(v_lato), seme = v_dati.y;
	vec2 p = v_lato * v_dati.z;
	vec4 fine = texture(trama, p / 5.0 + seme * 7.0);
	vec4 larga = texture(trama, p / 23.0 + seme * 3.0);
	// i getti partono dal centro: lo stesso rumore letto lungo l'angolo fa raggi, non macchie tonde
	vec2 verso = v_lato / max(r, 1e-3);
	float raggi = textureLod(trama, verso * 0.16 + seme * 5.0, 3.0).r * 0.6 + textureLod(trama, verso * 0.43 + seme * 2.0, 2.0).r * 0.4;
	float bordo = 0.50 + 0.75 * (raggi - 0.5) + (larga.r - 0.5) * 0.25;
	// bruciato pieno in mezzo, poi cenere sempre più rada: il bordo si sgrana, non sfuma come una lampada
	float bruciato = 1.0 - smoothstep(bordo * 0.35, bordo * 1.25, r);
	bruciato = smoothstep(0.0, 0.75, bruciato * 1.35 - (fine.r - 0.35) * 0.55);
	bruciato *= 1.0 - smoothstep(0.80, 0.98, r);
	// il fondo del cratere: terra smossa, più chiara dell'annerito che ha intorno
	float cratere = 1.0 - smoothstep(0.09, 0.15, r + (larga.r - 0.5) * 0.08);
	float orlo = smoothstep(0.09, 0.15, r) * (1.0 - smoothstep(0.15, 0.24, r + (fine.r - 0.5) * 0.08));
	vec3 col = vec3(0.028, 0.024, 0.021) * (0.7 + 0.8 * fine.r);
	col = mix(col, vec3(0.115, 0.092, 0.068) * (0.6 + 0.7 * fine.r), orlo * 0.75);
	col = mix(col, vec3(0.034, 0.028, 0.024), cratere);
	ALBEDO = col * v_luce;
	ALPHA = clamp(max(bruciato * 0.86, max(cratere, orlo) * 0.92), 0.0, 1.0) * v_dati.x;
	FOG = v_aria;
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_luce * 0.10);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
