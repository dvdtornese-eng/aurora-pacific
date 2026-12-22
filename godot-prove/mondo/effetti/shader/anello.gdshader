shader_type spatial;
// Disco sul piano del mare o del suolo: schiuma ad anello che si allarga, macchia che resta, onda d'urto sulla terra.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 colore : source_color = vec3(0.9, 0.93, 0.95);
uniform float r0 = 3.0;
uniform float r1 = 16.0;
uniform float cresce = 1.5;
uniform float durata = 8.0;
uniform float pieno = 0.35;         // quanto resta pieno il centro
uniform float opacita = 0.9;

instance uniform float eta = 0.0;

varying vec2 v_uv;
varying flat vec2 v_t;
varying vec4 v_aria;

void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float u = eta / (durata * sqrt(scala));
	float r = mix(r0, r1, 1.0 - exp(-cresce * max(eta, 0.0))) * scala;
	if (eta < 0.0 || u > 1.0) {
		r = 0.0;
	}
	vec3 pos = o + vec3(VERTEX.x, 0.0, VERTEX.y) * r;
	v_uv = VERTEX.xy;
	v_t = vec2(u, r);
	v_aria = aria_verso(o, CAMERA_POSITION_WORLD);
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	float d = length(v_uv);
	float n = texture(rumore, v_uv * 0.9 + 0.13).r;
	float n2 = texture(rumore, v_uv * 2.7 + vec2(v_t.x * 0.2, 0.41)).r;
	float bordo = d + (n - 0.5) * 0.85 + (n2 - 0.5) * 0.25;
	float anello = smoothstep(0.55, 0.78, bordo) * (1.0 - smoothstep(0.80, 0.98, bordo));
	float centro = (1.0 - smoothstep(0.25, 0.75, bordo)) * pieno;
	float u = v_t.x;
	float a = clamp((max(anello, centro) - u * 0.55) * 2.0, 0.0, 1.0);
	a *= smoothstep(0.25 + 0.45 * u, 0.75 + 0.2 * u, n2 * 0.75 + n * 0.25 + 0.12);
	a *= opacita * (1.0 - smoothstep(0.6, 1.0, u)) * (1.0 - smoothstep(0.9, 1.0, d));
	vec3 c = colore * (sole_colore * max(sole_dir.y, 0.0) * 0.6 + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.7);
	c = mix(c, v_aria.rgb, v_aria.a);
	ALBEDO = c * a;
	ALPHA = a;
}
