shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
// Aurora Pacific 3D: le ombre degli aerei dove il sole non fa ombre (il browser). Un cartoncino per aereo, tutti in un ordine
// di disegno: dove va e com'è girato lo decide ombre_aerei.gd, qui ci sono la sagoma, la penombra, la foschia e le nuvole.
// Nero con trasparenza e non «blend_mul», come le chiazze: non lascia il riquadro in nessun renderer.
// INSTANCE_CUSTOM = (riquadro nell'immagine, quanto è scura, sfumatura del bordo in parti del riquadro, quanti m passa sopra la superficie)
#include "res://comune/aria.gdshaderinc"

#define OMBRE 8

// R = quanto della sagoma copre il punto (cuoci/ombre_aerei.gd)
uniform sampler2D sagome : filter_linear_mipmap, repeat_disable;
uniform vec2 riquadri = vec2(4.0, 3.0);
uniform float punti = 256.0;              // lato di un riquadro nell'immagine
// per le ombre sul ponte, due vec4 a testa: (a0, a_u, a_v, sul ponte) e (b0, b_u, b_v, 0). |a|,|b| > 1 = fuori dal ponte
uniform vec4 ponti[2 * OMBRE];

varying vec2 v_qui;                       // 0..1 nel riquadro
varying flat vec4 v_dati;
varying float v_forza;
varying vec2 v_ponte;

void vertex() {
	vec2 q = VERTEX.xz;
	v_qui = q + 0.5;
	v_dati = INSTANCE_CUSTOM;
	vec4 a = ponti[2 * INSTANCE_ID], b = ponti[2 * INSTANCE_ID + 1];
	v_ponte = a.w > 0.5 ? vec2(a.x + a.y * q.x + a.z * q.y, b.x + b.y * q.x + b.z * q.y) : vec2(0.0);
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// con la foschia sbiadisce come ciò che sta sotto; sotto una nuvola il sole è poco e l'ombra quasi sparisce
	v_forza = INSTANCE_CUSTOM.y * (1.0 - aria_verso(mondo, CAMERA_POSITION_WORLD).a) * mix(0.25, 1.0, sole_tra_nuvole(mondo));
	// si tira il cartoncino verso l'occhio lungo lo sguardo: sullo schermo non si muove, ma passa sopra le creste e le
	// gobbe del terreno. `alza` sono metri misurati in verticale, mai più di una parte della quota dell'aereo
	vec3 visto = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;
	float lontano = max(length(visto), 0.001);
	float radente = max(abs(dot(visto / lontano, normalize(mat3(VIEW_MATRIX) * MODEL_MATRIX[1].xyz))), 0.05);
	VERTEX = visto * (1.0 - min(INSTANCE_CUSTOM.w / radente, lontano * 0.3) / lontano);
}

float copre(vec2 p, float livello) {
	vec2 dentro = step(vec2(0.0), p) * step(p, vec2(1.0));
	float riga = floor((v_dati.x + 0.5) / riquadri.x);
	vec2 dove = vec2(v_dati.x - riga * riquadri.x, riga);
	return textureLod(sagome, (dove + clamp(p, 0.0, 1.0)) / riquadri, livello).r * dentro.x * dentro.y;
}

void fragment() {
	float r = v_dati.z;
	// il livello della mipmap: quanto basta per il bordo sfumato e, da lontano, per non sfarfallare
	float passo = max(length(dFdx(v_qui)), length(dFdy(v_qui)));
	float livello = clamp(log2(max(max(passo, r * 0.7) * punti, 1.0)), 0.0, 5.0);
	float c = copre(v_qui, livello) * 2.0 + copre(v_qui + vec2(r, r * 0.4), livello) + copre(v_qui + vec2(-r * 0.4, r), livello)
			+ copre(v_qui + vec2(-r, -r * 0.4), livello) + copre(v_qui + vec2(r * 0.4, -r), livello);
	vec2 ponte = step(abs(v_ponte), vec2(1.0));
	ALBEDO = al_motore(vec3(0.0));         // il nero è nero dappertutto, ma la regola dei colori vale per tutti
	ALPHA = c / 6.0 * v_forza * ponte.x * ponte.y;
}
