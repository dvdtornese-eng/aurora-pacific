// Il pennacchio del vulcano: cartoncini tondi, sfrangiati da un rumore, che salgono in fila e si allargano.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

#include "res://comune/colore.gdshaderinc"
#include "res://comune/aria.gdshaderinc"
#include "res://oceano/piega.gdshaderinc"

uniform sampler2D grana : filter_linear_mipmap, repeat_enable;
uniform float alto = 850.0;
uniform float quanti = 30.0;

varying vec3 v_colore;
varying vec4 v_aria;
varying float v_velo;
varying float v_seme;

const float SALE_IN = 70.0;            // secondi di uno sbuffo, dalla bocca a che svanisce

void vertex() {
	float i = float(INSTANCE_ID);
	float eta = fract(tempo_mondo / SALE_IN + i / quanti);
	float seme = fract(i * 0.6180339);
	float raggio = mix(55.0, 330.0, pow(eta, 0.8)) * (0.85 + 0.3 * seme);
	vec3 bocca = MODEL_MATRIX[3].xyz;
	// sale svelto alla bocca, poi piano; il vento lo porta via sempre di più (un filo anche a vento zero)
	vec2 porta = (vento + vec2(3.0, 1.2)) * SALE_IN * 0.8 * eta * eta;
	vec2 qua_e_la = vec2(sin(i * 2.4 + eta * 7.0), cos(i * 1.7 + eta * 5.0)) * raggio * 0.3;
	vec3 c = bocca + vec3(porta.x + qua_e_la.x, alto * (1.0 - (1.0 - eta) * (1.0 - eta)) - 30.0, porta.y + qua_e_la.y);
	c.y = terra_alzata(c, CAMERA_POSITION_WORLD);
	vec3 destra = INV_VIEW_MATRIX[0].xyz, su = INV_VIEW_MATRIX[1].xyz;
	vec3 punto = c + (destra * VERTEX.x + su * VERTEX.y) * raggio;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(punto, 1.0);
	// più scuro e bruno alla bocca, poi grigio chiaro; il sole schiarisce la metà alta
	vec3 tinta = mix(vec3(0.085, 0.072, 0.064), vec3(0.36, 0.35, 0.34), smoothstep(0.03, 0.5, eta));
	vec3 cielo = luce_cielo(vec3(0.0, 1.0, 0.0));
	// il cielo lo schiarisce ma non lo tinge: un fumo di cenere non è viola
	vec3 luce = mix(cielo, vec3(dot(cielo, vec3(0.33))), 0.7) * 1.3 + sole_colore * (0.16 + 0.10 * VERTEX.y);
	v_colore = tinta * luce;
	v_aria = aria_verso(c, CAMERA_POSITION_WORLD);
	// entrare nel pennacchio non deve accecare: lo sbuffo vicino alla camera si apre
	v_velo = smoothstep(0.0, 0.05, eta) * (1.0 - smoothstep(0.55, 1.0, eta)) * smoothstep(raggio * 0.4, raggio * 2.0, distance(c, CAMERA_POSITION_WORLD));
	v_seme = seme;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(grana, UV * 0.55 + vec2(v_seme, v_seme * 3.7)).r;
	float a = (1.0 - smoothstep(0.35, 1.0, length(p) + (n - 0.5) * 0.9)) * v_velo * 0.85;
	ALBEDO = al_motore(gradazione(mix(v_colore * (0.82 + 0.36 * n), v_aria.rgb, v_aria.a)));
	ALPHA = a;
}
