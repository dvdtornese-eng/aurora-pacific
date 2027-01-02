shader_type spatial;
// La vernice di aerei, navi e mezzi: texture della catena dei modelli (colore, orm, normali) e l'aria di cielo/ al posto della
// nebbia di Godot, così un aereo lontano sfuma nello stesso cielo del mare. L'aria si calcola per vertice: un aereo è piccolo.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_back, ambient_light_disabled, fog_disabled;       // la luce la fa browser.gdshaderinc
#else
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://mezzi/materiali/browser.gdshaderinc"
#include "res://mezzi/materiali/abitacolo.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;   // R occlusione, G ruvidità, B metallo
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rilievo : hint_range(0.0, 2.0) = 1.0;
// il 3D disegnato a meno pixel dello schermo sceglie mappe più piccole e le righe dei pannelli si impastano: questo ne prende di più
// grandi. 0 = come sempre; lo mette Nitido sul mezzo di chi gioca (0,5 compensa la scala 0,75: log2(1/0,75) = 0,42)
uniform float nitido : hint_range(0.0, 1.0) = 0.0;
uniform float ruvidita_minima : hint_range(0.0, 1.0) = 0.44;   // vernice opaca di guerra: mai uno specchio
uniform vec3 velatura = vec3(1.0);          // ciò che sta a terra: più chiaro per vederlo, nero quando è bruciato

varying vec4 v_aria;
#ifdef AL_CHIUSO
// nell'hangar le lampade battono tutte su ciò che guarda in alto, e visto dall'alto l'aereo diventava bianco, senza più stelle
// né pannelli: lì la vernice chiara si smorza e si fa opaca
varying float v_su;
#endif

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	ABITACOLO_VERTICE
#ifdef AL_CHIUSO
	v_su = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
#endif
#ifdef NEL_BROWSER
	BROWSER_VERTICE(MODEL_NORMAL_MATRIX * NORMAL)
#endif
}

void fragment() {
	vec3 m = texture(orm, UV, -nitido).rgb;
	ALBEDO = texture(colore, UV, -nitido).rgb;
	ALBEDO *= velatura;
	if (interni == 1.0) {
		ALBEDO *= COLOR.rgb;                    // l'ombra di contatto fra i pezzi della cabina
	}
	AO = m.r;
	AO_LIGHT_AFFECT = 0.15;
	ROUGHNESS = max(m.g, ruvidita_minima);
	METALLIC = m.b;
#ifdef AL_CHIUSO
	float alto = smoothstep(0.0, 0.75, v_su);
	// si smorza la vernice chiara, di più dove guarda in alto: quella scura resta com'è
	ALBEDO *= 1.0 - smoothstep(0.08, 0.4, dot(ALBEDO, vec3(0.299, 0.587, 0.114))) * (0.3 + 0.22 * alto);
	ROUGHNESS = max(ROUGHNESS, smoothstep(0.6, 0.95, v_su));    // niente lampi di luce sulle ali; i fianchi restano lucidi
#endif
	NORMAL_MAP = texture(normali, UV, -nitido).rgb;
	NORMAL_MAP_DEPTH = rilievo;
	ABITACOLO_FRAMMENTO(UV)
#ifdef NEL_BROWSER
	BROWSER_RIEMPI(rilievo)
	ABITACOLO_LUCE_BROWSER
#else
	FOG = v_aria;
	ABITACOLO_LUCE
#endif
}

#ifdef NEL_BROWSER
void light() {
	BROWSER_SOLE
}
#endif
