shader_type spatial;
// Mare provvisorio: piano senza rilievo, onde solo nelle normali, riflesso del cielo e scia di sole. Il mare vero lo fa altri.
render_mode unshaded, fog_disabled;
#include "res://scena/cielo.gdshaderinc"
uniform sampler2D onde : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 acqua_fonda : source_color = vec3(0.020, 0.095, 0.150);
uniform vec3 acqua_chiara : source_color = vec3(0.045, 0.190, 0.240);
varying vec3 posto;

void vertex() {
	posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// ogni strato è girato di un angolo diverso, così il disegno che si ripete non fa righe
vec2 pendenza(vec2 p, float scala, vec2 moto, float c, float s) {
	mat2 gira = mat2(vec2(c, s), vec2(-s, c));
	vec2 n = texture(onde, (gira * p) / scala + moto * TIME / scala).xy * 2.0 - 1.0;
	return transpose(gira) * n;
}

void fragment() {
	vec3 vista = CAMERA_POSITION_WORLD - posto;
	float lontano = length(vista);
	vec3 v = vista / lontano;
	float calma = 1.0 / (1.0 + lontano / 2500.0);
	vec2 g = pendenza(posto.xz, 610.0, vec2(6.0, 2.5), 0.93, 0.37) * 0.15
		+ pendenza(posto.xz, 217.0, vec2(-3.0, 4.0), 0.33, 0.94) * 0.14 * calma
		+ pendenza(posto.xz, 59.0, vec2(2.0, -2.2), -0.71, 0.70) * 0.12 * calma * calma * calma;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	float fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	vec3 s = normalize(sole_dir);
	float macchie = texture(onde, posto.xz / 2900.0 + vec2(TIME * 0.001)).x;
	vec3 corpo = mix(acqua_fonda, acqua_chiara, clamp((macchie - 0.35) * 2.2, 0.0, 1.0));
	vec3 c = mix(corpo, colore_cielo(r), clamp(fresnel, 0.0, 0.85));
	// scintillio: stretto vicino, più largo e tenue lontano (se no diventa sabbia)
	float lucido = mix(60.0, 500.0, calma);
	c += luce_sole * pow(max(dot(r, s), 0.0), lucido) * mix(0.5, 2.2, calma);
	float foschia = 1.0 - exp(-lontano / 14000.0);
	vec3 aria = colore_cielo(normalize(vec3(-v.x, 0.0, -v.z)));
	c = mix(c, aria, foschia * foschia * 0.4 + smoothstep(8000.0, 38000.0, lontano) * 0.92);
	ALBEDO = c;
}
