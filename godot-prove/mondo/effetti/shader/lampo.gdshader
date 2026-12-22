shader_type spatial;
// Il lampo del contatto (stella bianca calda, pochi fotogrammi), il bagliore che resta e l'onda d'urto in aria.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://effetti/shader/comune.gdshaderinc"

uniform float raggio = 10.0;
uniform float forza = 12.0;
uniform float durata = 0.12;
uniform float bagliore = 0.6;       // secondi del bagliore arancio attorno
uniform float onda = 0.0;           // forza dell'anello d'urto
uniform vec3 tinta : source_color = vec3(1.0, 0.55, 0.2);
uniform float tremolio = 0.0;       // > 0: vampa che si riaccende (colpi al secondo)
uniform float raffica = 1.0e9;      // secondi di fuoco (solo vampa)
uniform vec3 scarto = vec3(0.0);    // posto della bocca rispetto al nodo

instance uniform float eta = 0.0;
instance uniform float suolo = -100000.0;
varying float v_alto_suolo;

varying vec2 v_uv;
varying flat vec4 v_t;              // lampo, bagliore, raggio dell'onda, forza dell'onda

void vertex() {
	float scala = length(MODEL_MATRIX[0].xyz);
	vec3 o = (MODEL_MATRIX * vec4(scarto, 1.0)).xyz;
	float t = eta;
	float seme = 0.0;
	if (tremolio > 0.0) {
		seme = caso(floor(t * tremolio));
		t = fract(t * tremolio) / tremolio;
	}
	float l = step(0.0, t) * step(eta, raffica) * (1.0 - smoothstep(durata * 0.35, durata, t));
	float b = step(0.0, t) * exp(-t / max(bagliore, 0.001) * 3.0) * step(t, bagliore);
	float ro = 1.0 - exp(-t * 5.0);
	float fo = onda * step(0.0, t) * (1.0 - smoothstep(0.05, 0.35, t));
	v_t = vec4(l, b, ro, fo);
	float grande = max(max(l * 1.0, b * 2.0 + step(0.001, b) * 1.0), step(0.001, fo) * ro * 4.0);
	float r = raggio * scala * (tremolio > 0.0 ? 0.6 + 0.8 * seme : 1.0);
	vec3 avanti = normalize(CAMERA_POSITION_WORLD - o);
	o += avanti * min(r, distance(CAMERA_POSITION_WORLD, o) * 0.5);   // davanti alla palla di fuoco
	v_uv = VERTEX.xy * grande;
	float a = seme * TAU;
	v_uv = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v_uv;
	vec3 pos = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * r * grande * 0.9;
	v_alto_suolo = suolo > -90000.0 ? (pos.y - suolo) / max(r, 0.1) : 10.0;
	VERTEX = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
}

void fragment() {
	float r = length(v_uv);
	float ang = atan(v_uv.y, v_uv.x);
	float stella = pow(abs(cos(ang * 3.0 + 0.6)), 30.0) * 0.7 + pow(abs(cos(ang * 5.0 - 1.1)), 60.0) * 0.5;
	float nucleo = exp(-r * r * 22.0) + exp(-r * 5.0) * stella;
	vec3 c = vec3(1.0, 0.87, 0.62) * nucleo * v_t.x * forza;
	c += tinta * (exp(-r * r * 4.0) * v_t.x * 0.22 + exp(-r * r * 1.6) * v_t.y * 0.05) * forza;
	float anello = exp(-pow((r - v_t.z * 3.6) * 9.0, 2.0));
	c += vec3(0.85, 0.85, 0.9) * anello * v_t.w;
	ALBEDO = c * smoothstep(-0.05, 0.7, v_alto_suolo);
	ALPHA = 0.0;
}
