// Il colore puro della casuarina, senza luce: serve solo a fotografarla (foto_albero.gd)
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://comune/colore.gdshaderinc"      // senza scheda grafica Godot passa da solo a OpenGL: la foto deve uscire uguale
#include "res://isole/casuarina.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color;
uniform float quanto_tinta;
uniform bool casuarina = true;         // no: palma e latifoglia, coi colori del modello (la tinta la mette pianta.gdshader)

uniform float centro = 5.5;            // altezza del centro della chioma: le foglie lì attorno stanno in ombra (0 = no, come nella palma)

varying vec3 n_modello;
varying vec3 v_modello;

void vertex() {
	n_modello = NORMAL;
	v_modello = VERTEX;
	if (casuarina) {
		VERTEX = casuarina_forma(VERTEX, vec2(0.0));
	}
}

void fragment() {
	vec4 t = texture(foto, UV);
	t.rgb = da_foto(t.rgb);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	float verde = quanto_foglia(t.rgb);
	vec3 foglie = da_foto(tinta) * clamp(lum * 9.0, 0.45, 1.9);
	vec3 col;
	if (casuarina) {
		col = mix(CASUARINA_LEGNO * lum, mix(FOGLIA_VERA * lum, foglie, quanto_tinta), verde);
	} else {
		// le facce rivolte in giù e le foglie dentro la chioma sono in ombra: senza, è una macchia piatta e più chiara di quella vera
		vec3 n = normalize(n_modello) * (FRONT_FACING ? 1.0 : -1.0);
		float dentro = 1.0 - smoothstep(1.5, 5.5, distance(v_modello, vec3(0.0, centro, 0.0)));
		col = t.rgb * mix(0.35, 1.0, smoothstep(-0.8, 0.6, n.y)) * (1.0 - 0.78 * dentro * (centro > 0.0 ? verde : 0.0));
	}
	ALBEDO = al_motore(col);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
}
