shader_type spatial;
// Traccianti: strie sottili con cuore chiaro, mai sotto un pixel e mezzo. La raffica parte dal nodo e va verso -Z.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform float velocita = 830.0;     // m/s
uniform float lunghezza = 16.0;
uniform float portata = 1.1;        // secondi di volo
uniform float raffica = 1.2;        // secondi di fuoco

instance uniform float eta = 0.0;

varying vec2 v_uv;
varying flat float v_resa;

void vertex() {
	float t = eta - CUSTOM0.w;
	vec3 o = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 dir = normalize(mat3(MODEL_MATRIX) * CUSTOM1.xyz);
	float d1 = velocita * max(t, 0.0);
	float d0 = max(d1 - lunghezza, 0.0);
	vec3 giu = vec3(0.0, -4.9 * t * t, 0.0);
	vec3 p1 = o + dir * d1 + giu;
	vec3 p0 = o + dir * d0 + giu;
	bool viva = t > 0.0 && t < portata && CUSTOM0.w < raffica;
	vec3 mezzo = (p0 + p1) * 0.5;
	vec3 lato = normalize(cross(dir, CAMERA_POSITION_WORLD - mezzo));
	float largo = 0.0;
	vec3 pos = mix(p0, p1, VERTEX.y * 0.5 + 0.5);
	float z = max(-(VIEW_MATRIX * vec4(pos, 1.0)).z, 0.1);
	float pixel = abs(2.0 * z / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
	largo = max(0.36, pixel * 3.6);
	v_resa = clamp(0.5 / (pixel * 3.0) * 3.0, 0.45, 1.0);
	pos += lato * VERTEX.x * largo * 0.5 + dir * VERTEX.y * largo * 0.5;
	if (!viva) {
		pos = o;
	}
	v_uv = VERTEX.xy;
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	float x = abs(v_uv.x);
	float coda = smoothstep(-1.0, 0.7, v_uv.y) * (1.0 - smoothstep(0.85, 1.0, v_uv.y));
	float cuore = exp(-x * x * 16.0);
	float alone = exp(-x * x * 3.0);
	vec3 c = vec3(1.0, 0.72, 0.28) * cuore * 3.6 + vec3(1.0, 0.22, 0.02) * alone * 2.4;
	ALBEDO = c * coda * v_resa;
	ALPHA = alone * coda * 0.8 * v_resa;
}
