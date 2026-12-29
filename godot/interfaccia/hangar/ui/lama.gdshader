shader_type canvas_item;
// Il passaggio fra le schermate: una lama d'ambra di traverso, con un filo di taglio davanti e una scia scura dietro.

uniform float t = -1.0;
uniform float larga = 0.16;
uniform float inclinata = 0.55;
uniform float sporge = 0.45;                 // quanto oltre i bordi deve arrivare per entrare e uscire tutta
uniform vec2 misura = vec2(100.0, 40.0);
uniform vec3 ambra : source_color = vec3(1.0, 0.71, 0.24);

void fragment() {
	float d = UV.x + (UV.y - 0.5) * inclinata - t;
	float cuore = 1.0 - smoothstep(larga * 0.10, larga * 0.42, abs(d));
	float alone = exp(-pow(d / (larga * 0.9), 2.0));
	float filo = 1.0 - smoothstep(0.0, 0.007, abs(d - larga * 0.62));
	float scia = exp(-pow((d + larga * 0.95) / (larga * 0.7), 2.0));
	float viva = max(max(cuore * 0.82, filo * 0.95), alone * 0.30);
	vec3 c = mix(ambra, vec3(1.0, 0.95, 0.82), filo + cuore * 0.25);
	float buio = scia * 0.55 * (1.0 - viva);
	COLOR = vec4(mix(vec3(0.02, 0.04, 0.05), c, viva / max(viva + buio, 0.001)), clamp(viva + buio, 0.0, 0.92));
}
