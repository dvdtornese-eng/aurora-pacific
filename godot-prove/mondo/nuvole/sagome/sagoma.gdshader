// Uno sbuffo di cumulo come cartello rivolto alla camera, illuminato con le due texture cotte («six-way lighting»):
// il sole a ogni ora accende il lato giusto. Niente lettura della profondità (telefoni): due letture per pixel.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D luci_a : filter_linear_mipmap, repeat_disable;   // destra, sopra, dietro, copertura
uniform sampler2D luci_b : filter_linear_mipmap, repeat_disable;   // sinistra, sotto, davanti, spessore

varying vec2 atlante;
varying vec3 peso;          // quadrati della direzione del sole nel riferimento del cartello
varying vec3 lato;          // verso del sole sui tre assi
varying vec3 diretta;
varying vec3 alto;
varying vec3 basso;
varying vec4 aria;
varying vec3 mondo;         // xy = altezza del punto e della base, z = opacità
varying float argento;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float semi_largo = length(MODEL_MATRIX[0].xyz);
	float semi_alto = length(MODEL_MATRIX[1].xyz);
	vec3 verso = normalize(centro - CAMERA_POSITION_WORLD);
	// cartello «in piedi»: non ruota col rollio dell'aereo; guardando a picco si appoggia all'asse della camera
	vec3 destra = cross(verso, vec3(0.0, 1.0, 0.0));
	destra = length(destra) < 0.2 ? normalize(mix(INV_VIEW_MATRIX[0].xyz, destra, length(destra) * 5.0)) : normalize(destra);
	vec3 su = cross(destra, verso);
	float specchio = INSTANCE_CUSTOM.y;
	vec3 punto = centro + destra * VERTEX.x * semi_largo + su * VERTEX.y * semi_alto;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(punto, 1.0);

	vec2 cella = vec2(mod(INSTANCE_CUSTOM.x, 2.0), floor(INSTANCE_CUSTOM.x / 2.0));
	vec2 uv = vec2(VERTEX.x * specchio, -VERTEX.y) * 0.5 + 0.5;
	atlante = (cella + uv) * 0.5;
	vec3 l = vec3(dot(sole_dir, destra) * specchio, dot(sole_dir, su), dot(sole_dir, -verso));
	peso = l * l;
	lato = step(vec3(0.0), l);
	diretta = sole_colore * 1.3 * mix(1.0, 0.25, tempesta);
	alto = luce_cielo(vec3(0.0, 1.0, 0.0));
	basso = luce_cielo(vec3(0.0, -1.0, 0.0)) * vec3(0.55, 0.65, 0.78) + sole_colore * 0.035;
	argento = 0.9 * pow(max(dot(verso, sole_dir), 0.0), 10.0);
	aria = aria_verso(centro, CAMERA_POSITION_WORLD);
	mondo = vec3(punto.y, INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.z);
}

void fragment() {
	vec4 a = texture(luci_a, atlante);
	vec4 b = texture(luci_b, atlante);
	// base piatta: sotto la quota di condensazione non c'è nuvola
	float alfa = a.a * mondo.z * smoothstep(mondo.y - 60.0, mondo.y + 110.0, mondo.x);
	if (alfa < 0.01) {
		discard;
	}
	float sole = peso.x * mix(b.r, a.r, lato.x) + peso.y * mix(b.g, a.g, lato.y) + peso.z * mix(a.b * 0.4, b.b, lato.z);   // controluce tenuto basso o ogni sbuffo ha il suo orlo
	float su = clamp((mondo.x - mondo.y) / 900.0, 0.0, 1.0);
	vec3 col = diretta * sole * (1.0 + argento * (1.0 - b.a)) + mix(basso, alto, su) * (0.5 + 0.7 * su) * (0.5 + 0.6 * b.g);
	col = mix(col, aria.rgb, aria.a);
	ALBEDO = col * alfa;
	ALPHA = alfa;
}
