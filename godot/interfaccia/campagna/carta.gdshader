shader_type canvas_item;
// La carta nautica del Pacifico. L'immagine porta tre misure (strumenti/interfaccia/carta_pacifico.py): qui diventano mare,
// terra, costa, linee d'acqua e reticolo. Le linee si calcolano sullo schermo, così restano sottili a ogni ingrandimento.

uniform sampler2D carta : filter_linear, repeat_disable;
uniform vec4 vista = vec4(0.0, 0.0, 1.0, 1.0);      // angolo e misura della parte che si vede, da 0 a 1
uniform vec4 gradi = vec4(100.0, 222.0, -36.0, 61.0); // ovest, est, sud e nord (questi due in gradi di Mercatore)
uniform float punti_per_grado = 8.0;                // punti dello schermo in un grado: decide spessore e passo delle linee
uniform float pixel = 1.0;                          // pixel veri in un punto: il bordo delle linee è sempre di un pixel

const vec3 SECCA = vec3(0.270, 0.490, 0.520);
const vec3 FONDO = vec3(0.055, 0.125, 0.190);
const vec3 PIANA = vec3(0.740, 0.630, 0.420);
const vec3 MONTE = vec3(0.420, 0.340, 0.220);
const vec3 CHINA = vec3(0.110, 0.115, 0.110);

float linea(float distanza, float spessa) {
	return 1.0 - smoothstep(spessa * 0.5, spessa * 0.5 + 0.9 / pixel, abs(distanza));
}

float grana(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = vista.xy + UV * vista.zw;
	vec3 m = texture(carta, uv).rgb;
	float texel_per_grado = float(textureSize(carta, 0).x) / (gradi.y - gradi.x);
	// distanza dalla costa in punti dello schermo: positiva a terra
	float costa = (m.r * 255.0 - 128.0) / 8.0 / texel_per_grado * punti_per_grado;
	float profonda = m.g;
	vec3 mare = mix(SECCA, FONDO, smoothstep(0.05, 0.86, profonda));
	// le fasce di profondità, appena accennate
	mare *= 1.0 - 0.055 * smoothstep(0.46, 0.49, profonda) - 0.055 * smoothstep(0.66, 0.69, profonda) - 0.05 * smoothstep(0.80, 0.83, profonda);
	// le linee d'acqua attorno alle coste, come sulle carte incise
	float acqua = linea(costa + 3.5, 0.6) * 0.42 + linea(costa + 7.5, 0.5) * 0.26 + linea(costa + 12.0, 0.4) * 0.14;
	mare = mix(mare, CHINA, acqua * step(costa, 0.0));
	vec3 terra = mix(PIANA, MONTE, smoothstep(0.12, 0.75, m.g)) * (0.62 + 0.76 * m.b);
	vec3 c = mix(mare, terra, smoothstep(-0.6 / pixel, 0.6 / pixel, costa));
	c = mix(c, CHINA, linea(costa, 1.1) * 0.85);
	// il reticolo: un meridiano e un parallelo ogni dieci gradi
	float lon = mix(gradi.x, gradi.y, uv.x);
	float lat = degrees(2.0 * atan(exp(radians(mix(gradi.w, gradi.z, uv.y)))) - PI * 0.5);
	vec2 g = vec2(lon, lat) / 10.0;
	vec2 resto = abs(fract(g + 0.5) - 0.5) * 10.0 * punti_per_grado;
	resto.y /= max(cos(radians(lat)), 0.2);
	c = mix(c, vec3(0.93, 0.88, 0.74), max(linea(resto.x, 0.4), linea(resto.y, 0.4)) * 0.17);
	c *= 0.965 + 0.07 * grana(FRAGCOORD.xy * 0.75);
	// la luce dell'alba arriva da in alto a destra
	c += vec3(0.16, 0.08, 0.01) * (1.0 - smoothstep(0.0, 0.85, length(UV - vec2(0.92, 0.04))));
	// i bordi vanno in ombra: le scritte sopra si leggono
	vec2 d = (UV - 0.5) * vec2(1.0, 1.06);
	c *= 1.0 - 0.62 * smoothstep(0.34, 0.78, length(d));
	COLOR = vec4(c, 1.0);
}
