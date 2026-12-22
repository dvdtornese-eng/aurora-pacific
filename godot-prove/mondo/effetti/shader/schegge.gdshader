shader_type spatial;
// Rottami: lamiere e zolle vere (triangoli irregolari, non sprite) che volano, ruotano e cadono. Opache: nessuno strato.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.12, 0.11, 0.10);
uniform float brace = 0.0;          // bagliore residuo appena staccate
uniform float attrito = 0.5;
uniform vec3 limite = vec3(0.0, -19.6, 0.0);

instance uniform float eta = 0.0;
instance uniform vec3 spinta = vec3(0.0);
instance uniform float suolo = -100000.0;

varying vec3 v_col;

vec3 ruota(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	float t = eta - CUSTOM0.w;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 p = o + traiettoria(mat3(MODEL_MATRIX) * CUSTOM1.xyz + spinta, limite * sqrt(scala), attrito, max(t, 0.0));
	vec3 asse = normalize(CUSTOM2.xyz);
	float a = t * CUSTOM2.w;
	bool viva = t > 0.0 && t < CUSTOM1.w && p.y > suolo;
	vec3 pos = p + (viva ? ruota(VERTEX, asse, a) * scala : vec3(0.0));
	vec3 n = ruota(NORMAL, asse, a);
	if (dot(n, CAMERA_POSITION_WORLD - pos) < 0.0) {
		n = -n;
	}
	vec3 c = colore * (sole_colore * max(dot(n, sole_dir), 0.0) * 0.8 + luce_cielo(n));
	c += vec3(1.0, 0.25, 0.03) * brace * exp(-t * 3.0) * caso(CUSTOM2.w);
	vec4 ar = aria_verso(pos, CAMERA_POSITION_WORLD);
	v_col = mix(c, ar.rgb, ar.a);
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	ALBEDO = v_col;
}
