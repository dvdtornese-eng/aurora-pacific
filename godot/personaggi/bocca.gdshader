shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Denti e interno della bocca. Stanno all'ombra delle labbra, e con le ombre vere si vedrebbe un buco nero; senza ombre ci entrerebbe la
// luce che arriva da dietro la testa. Qui conta solo la luce che viene da davanti al volto, e ne passa una parte.

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/** quanta della luce davanti arriva fin lì */
uniform float passa : hint_range(0.0, 1.0) = 0.5;
uniform float bagnato : hint_range(0.0, 1.0) = 0.3;
/** come è girata la testa nel mondo */
uniform mat3 testa = mat3(1.0);

varying vec3 avanti;

void vertex() {
	avanti = (VIEW_MATRIX * vec4(testa[2], 0.0)).xyz;
}

void fragment() {
	ALBEDO = texture(colore, UV).rgb;
	ROUGHNESS = 0.3;
	AO = passa;
}

void light() {
	float davanti = clamp(dot(LIGHT, normalize(avanti)), 0.0, 1.0);
	float presa = mix(davanti, clamp(dot(NORMAL, LIGHT), 0.0, 1.0), 0.5) * step(0.001, davanti);
	vec3 arriva = ATTENUATION * LIGHT_COLOR * passa;
	DIFFUSE_LIGHT += arriva * presa / PI;
	SPECULAR_LIGHT += arriva * davanti * bagnato * pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 70.0);
}
