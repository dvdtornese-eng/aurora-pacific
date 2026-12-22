// Il colore puro della casuarina, senza luce: serve solo a fotografarla (foto_albero.gd)
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://isole/casuarina.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color;
uniform float quanto_tinta;

void vertex() {
	VERTEX = casuarina_forma(VERTEX, vec2(0.0));
}

void fragment() {
	vec4 t = texture(foto, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	float verde = smoothstep(0.96, 1.12, t.g / max(t.r, 0.004));
	vec3 foglie = tinta * clamp(lum * 9.0, 0.45, 1.9);
	ALBEDO = mix(CASUARINA_LEGNO * lum, mix(t.rgb, foglie, quanto_tinta), verde);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
}
