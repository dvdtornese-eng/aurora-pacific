shader_type spatial;
// L'elica vera, da ferma e a pochi giri: stessa vernice dell'aereo. Quando gira forte le pale si sciolgono a grana fine e resta
// il mozzo; al loro posto c'è il disco (elica_disco.gdshader). Solo qui c'è un `discard`: sul resto dell'aereo costerebbe.
// Il taglio al mozzo è netto: sfumato a grana lasciava quadretti neri attorno all'ogiva, visibili da vicino (29/12).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_back, ambient_light_disabled, fog_disabled;       // la luce la fa browser.gdshaderinc
#else
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://mezzi/materiali/browser.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float mozzo = 0.32;             // m dal perno: più in qua non sparisce niente
instance uniform float sparita : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_aria;
varying float v_raggio;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	v_raggio = length(VERTEX.xy);
#ifdef NEL_BROWSER
	BROWSER_VERTICE(MODEL_NORMAL_MATRIX * NORMAL)
#endif
}

void fragment() {
	float grana = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (grana < sparita * step(mozzo * 1.15, v_raggio) * 1.001) {
		discard;
	}
	vec3 m = texture(orm, UV).rgb;
	ALBEDO = texture(colore, UV).rgb;
	AO = m.r;
	ROUGHNESS = max(m.g, 0.44);
	METALLIC = m.b;
	NORMAL_MAP = texture(normali, UV).rgb;
#ifdef NEL_BROWSER
	BROWSER_RIEMPI(0.0)              // una pala è sottile e si vede piccola: il rilievo conta solo per il sole
#else
	FOG = v_aria;
#endif
}

#ifdef NEL_BROWSER
void light() {
	BROWSER_SOLE
}
#endif
