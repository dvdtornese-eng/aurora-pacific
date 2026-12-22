shader_type sky;
#include "res://scena/cielo.gdshaderinc"
uniform sampler2D nuvole : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	vec3 c = colore_cielo(normalize(vec3(d.x, max(d.y, 0.0), d.z)));
	// veli alti, leggeri: un rumore steso su un piano lontano, che sfuma verso l'orizzonte
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.12);
		float n = texture(nuvole, uv * vec2(0.09, 0.16)).r * 0.7 + texture(nuvole, uv * 0.37 + vec2(0.31)).r * 0.3;
		float velo = smoothstep(0.50, 0.80, n) * smoothstep(0.015, 0.14, d.y);
		float verso = max(dot(d, normalize(sole_dir)), 0.0);
		c = mix(c, mix(vec3(0.82, 0.84, 0.88), luce_sole, pow(verso, 4.0)), velo * 0.55);
	}
	c += luce_sole * smoothstep(0.99990, 0.99996, dot(d, normalize(sole_dir))) * 4.0;
	COLOR = c;
}
