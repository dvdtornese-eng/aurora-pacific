// Le scritte di chi gioca, stese sopra la vernice dell'aereo (material_overlay): proiettate di fianco, un pannello per lato,
// più la fascia di riconoscimento tutt'intorno alla fusoliera. Le coordinate sono quelle del mezzo (muso verso -z).
shader_type spatial;
// Prendono la luce come la vernice sotto: nel browser la fa browser.gdshaderinc, se no escono slavate e galleggiano.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode blend_mix, depth_draw_never, cull_back, ambient_light_disabled, fog_disabled;
#else
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://mezzi/materiali/browser.gdshaderinc"

uniform sampler2D pannelli : source_color, filter_linear_mipmap, repeat_disable;  // sopra il lato sinistro, sotto il destro
uniform mat4 al_mezzo;                 // dallo spazio di questa maglia a quello del mezzo
uniform vec4 riquadro;                 // z0, y0 (basso), z1, y1 (alto) del pannello
uniform float largo = 1.2;             // oltre |x| non si scrive (le ali)
uniform vec4 fascia = vec4(0.0);       // z0, z1, y0, y1
uniform float fascia_largo = 0.0;
uniform vec4 fascia_colore : source_color = vec4(0.0);

varying vec3 punto;
varying vec3 verso;
varying vec4 v_aria;

void vertex() {
	punto = (al_mezzo * vec4(VERTEX, 1.0)).xyz;
	verso = mat3(al_mezzo) * NORMAL;
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
#ifdef NEL_BROWSER
	BROWSER_VERTICE(MODEL_NORMAL_MATRIX * NORMAL)
#endif
}

void fragment() {
	vec4 c = vec4(0.0);
	if (fascia_colore.a > 0.0 && punto.z > fascia.x && punto.z < fascia.y && punto.y > fascia.z && punto.y < fascia.w && abs(punto.x) < fascia_largo) {
		c = fascia_colore;
	}
	vec3 n = normalize(verso);
	bool di_fianco = abs(n.x) > 0.4 && n.x * punto.x > 0.0 && abs(punto.x) < largo;
	if (di_fianco && punto.z > riquadro.x && punto.z < riquadro.z && punto.y > riquadro.y && punto.y < riquadro.w) {
		// da sinistra si legge dal muso alla coda, da destra al contrario: ognuno il suo pannello, mai a specchio
		bool sinistra = punto.x < 0.0;
		float u = (sinistra ? punto.z - riquadro.x : riquadro.z - punto.z) / (riquadro.z - riquadro.x);
		float v = (riquadro.w - punto.y) / (riquadro.w - riquadro.y) * 0.5 + (sinistra ? 0.0 : 0.5);
		vec4 t = texture(pannelli, vec2(u, v));
		float a = t.a + c.a * (1.0 - t.a);
		c = vec4(a > 0.0 ? (t.rgb * t.a + c.rgb * c.a * (1.0 - t.a)) / a : vec3(0.0), a);
	}
	if (c.a < 0.02) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	AO = 1.0;
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
#ifdef NEL_BROWSER
	BROWSER_RIEMPI(0.0)
#else
	FOG = v_aria;
#endif
}

#ifdef NEL_BROWSER
void light() {
	BROWSER_SOLE
}
#endif
