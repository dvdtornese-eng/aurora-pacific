shader_type spatial;
// Scintille, schegge infuocate e goccioline: segmenti tirati lungo il moto, mai più sottili di un pixel e mezzo.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform vec3 caldo : source_color = vec3(1.0, 0.85, 0.55);
uniform vec3 freddo : source_color = vec3(0.9, 0.3, 0.05);
uniform float brilla = 6.0;          // > 0 brillano da sole; 0 = materia illuminata (acqua, terra)
uniform float copre = 0.0;         // quanto coprono lo sfondo
uniform float attrito = 1.0;
uniform vec3 limite = vec3(0.0, -10.0, 0.0);
uniform float scatto = 0.04;       // lunghezza del segmento: secondi di moto
uniform float ciclo = 0.0;         // > 0: rinascono (braci dell'incendio)

instance uniform float eta = 0.0;
instance uniform vec3 spinta = vec3(0.0);
instance uniform float suolo = -100000.0;

varying vec2 v_uv;
varying flat vec4 v_col;

void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	float t = eta - CUSTOM0.w;
	if (ciclo > 0.0 && t > 0.0) {
		t = mod(t, CUSTOM1.w);
	}
	float u = t / CUSTOM1.w;
	vec3 o = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 v0 = mat3(MODEL_MATRIX) * CUSTOM1.xyz + spinta;
	vec3 vl = limite * sqrt(scala);
	vec3 p1 = o + traiettoria(v0, vl, attrito, max(t, 0.0));
	vec3 p0 = o + traiettoria(v0, vl, attrito, max(t - scatto * (1.0 + CUSTOM2.z), 0.0));
	bool viva = t > 0.0 && u < 1.0 && p1.y > suolo;
	vec3 asse = p1 - p0;
	vec3 mezzo = (p0 + p1) * 0.5;
	vec3 lato = normalize(cross(asse + vec3(0.0, 0.001, 0.0), CAMERA_POSITION_WORLD - mezzo));
	float z = -(VIEW_MATRIX * vec4(mezzo, 1.0)).z;
	float pixel = 2.0 * max(z, 0.1) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) * sign(PROJECTION_MATRIX[1][1]);
	float larga = CUSTOM2.x * scala;
	float minima = abs(pixel) * 1.3;
	float resa = clamp(larga / minima, 0.25, 1.0);
	larga = max(larga, minima);
	vec3 dir = normalize(asse + vec3(0.0, 0.001, 0.0));
	vec3 pos = mix(p0, p1, VERTEX.y * 0.5 + 0.5) + dir * VERTEX.y * larga * 0.5 + lato * VERTEX.x * larga * 0.5;
	if (!viva) {
		pos = mezzo;
	}
	v_uv = VERTEX.xy;
	float sfuma = (1.0 - smoothstep(0.55, 1.0, u)) * resa;
	vec3 c;
	if (brilla > 0.0) {
		c = mix(caldo, freddo, smoothstep(0.0, 0.7, u)) * brilla * (0.6 + 0.8 * caso(CUSTOM2.z * 7.0));
	} else {
		c = caldo * (sole_colore * (0.55 + 0.25 * caso(CUSTOM2.z * 3.0)) + luce_cielo(vec3(0.0, 1.0, 0.0)) * 0.6);
	}
	vec4 a = aria_verso(mezzo, CAMERA_POSITION_WORLD);
	c = brilla > 0.0 ? c * (1.0 - a.a) : mix(c, a.rgb, a.a);
	v_col = vec4(c, sfuma);
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	float m = (1.0 - abs(v_uv.x)) * (1.0 - smoothstep(0.4, 1.0, abs(v_uv.y)));
	float a = m * v_col.a;
	ALBEDO = v_col.rgb * a;
	ALPHA = a * copre;
}
