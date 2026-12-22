shader_type spatial;
// La contraerea tutt'attorno a chi gioca: nuvole nere che scoppiano e restano lì. Tutte in un MultiMesh (una chiamata sola), col
// disegno degli scoppi veri (foglio «flak», primo strato: la copertura). INSTANCE_CUSTOM = (ora di nascita in due numeri, raggio in
// metri, seme): vedi effetti/sedici_bit.gd.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"
#include "res://effetti/sedici_bit.gdshaderinc"

const float LATO = 1.0 / 6.0;      // il foglio è di 6×6 fotogrammi
const float DURA = 9.0;

uniform sampler2DArray foglio : repeat_disable, filter_linear_mipmap;
uniform vec2 perno = vec2(0.46, 0.49);

varying vec4 v_aria;
varying float v_eta;
varying float v_seme;

void vertex() {
	float nata = ora_di(INSTANCE_CUSTOM.xy);
	float eta = tempo_mondo - nata;
	v_eta = eta;
	v_seme = INSTANCE_CUSTOM.w;
	vec3 centro = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// sale appena e si allarga
	float raggio = (eta < -0.01 || eta > DURA) ? 0.0 : INSTANCE_CUSTOM.z * (1.0 + 0.09 * eta);
	centro.y += eta * 0.6;
	vec3 occhio = CAMERA_POSITION_WORLD;
	v_aria = aria_verso(centro, occhio);
	float giro = v_seme * 6.2832;
	vec2 q = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * VERTEX.xy;
	vec3 nello_spazio = (VIEW_MATRIX * vec4(centro, 1.0)).xyz + vec3(q * raggio * 2.0, 0.0);
	VERTEX = nello_spazio;
}

void fragment() {
	// lo scoppio si apre nel primo secondo, poi cambia piano
	float quale = floor(35.0 * clamp(pow(max(v_eta, 0.0) / 3.0, 0.55), 0.0, 1.0));
	vec2 cella = vec2(mod(quale, 6.0), floor(quale / 6.0));
	vec2 uv = (cella + clamp(UV + perno - vec2(0.5), vec2(0.0), vec2(1.0))) * LATO;
	float copre = texture(foglio, vec3(uv, 0.0)).a;
	float a = copre * 0.86 * (1.0 - smoothstep(5.5, DURA, v_eta));
	vec3 colore = mix(vec3(0.014, 0.014, 0.018), vec3(0.085, 0.09, 0.10), smoothstep(0.6, 7.0, v_eta)) * (0.7 + 0.7 * v_seme);
	// il sole batte in cima: senza, sembrano macchie d'inchiostro
	colore *= 1.0 + 3.0 * smoothstep(0.55, 0.15, UV.y) * copre;
	// il lampo dello scoppio
	float lampo = 1.0 - smoothstep(0.05, 0.16, v_eta);
	colore = mix(colore, vec3(2.4, 1.1, 0.35), lampo);
	ALBEDO = mix(colore, v_aria.rgb, v_aria.a);
	ALPHA = a * (1.0 - v_aria.a * 0.5);
	if (ALPHA < 0.004) {
		discard;
	}
#ifdef NEL_BROWSER
	vec4 esce = uscita_mista(ALBEDO * ALPHA, ALPHA, v_aria.rgb);
	ALBEDO = esce.rgb;
	ALPHA = esce.a;
#endif
}
