shader_type spatial;
// La vernice di aerei, navi e mezzi: texture della catena dei modelli (colore, orm, normali) e l'aria di cielo/ al posto della
// nebbia di Godot, così un aereo lontano sfuma nello stesso cielo del mare. L'aria si calcola per vertice: un aereo è piccolo.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;   // R occlusione, G ruvidità, B metallo
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rilievo : hint_range(0.0, 2.0) = 1.0;
uniform float ruvidita_minima : hint_range(0.0, 1.0) = 0.44;   // vernice opaca di guerra: mai uno specchio

varying vec4 v_aria;

void vertex() {
	v_aria = aria_verso((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}

void fragment() {
	vec3 m = texture(orm, UV).rgb;
	ALBEDO = texture(colore, UV).rgb;
	AO = m.r;
	AO_LIGHT_AFFECT = 0.15;
	ROUGHNESS = max(m.g, ruvidita_minima);
	METALLIC = m.b;
	NORMAL_MAP = texture(normali, UV).rgb;
	NORMAL_MAP_DEPTH = rilievo;
	FOG = v_aria;
}
