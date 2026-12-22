shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Cemento a lastre con macchie d'olio, la pedana dipinta attorno all'aereo e l'ombra di contatto cotta dalla sua sagoma.
// Fuori dal portone il piazzale è più chiaro. Il rumore è una sola texture ripetibile.
// Il cemento è lucidato: riflette il portone aperto sull'alba (il conto è esatto: dove il riflesso passa per il vano del portone si
// vede il cielo) e l'aereo, che arriva da uno specchio disegnato a parte (SpecchioHangar).

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D ombra : filter_linear, repeat_disable, hint_default_black;
uniform vec4 ombra_rett = vec4(0.0, 0.0, 8.0, 8.0);   // centro x, z e mezzo lato
uniform float ombra_forza = 0.0;
uniform float ombra_scarto = 0.0;    // l'aereo che esce porta con sé la sua ombra
uniform vec2 ombra_verso = vec2(1.0, 0.0);
uniform float raggio = 8.0;          // la pedana
uniform float porta_z = 30.0;
uniform float largo = 25.0;
uniform float porta_larga = 18.0;    // mezza larghezza del vano
uniform float porta_alta = 13.0;
uniform sampler2D alba : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sole_verso = vec3(0.0, 0.2, 0.98);
uniform sampler2D specchio : filter_linear, repeat_disable, hint_default_transparent;
uniform float specchio_forza = 0.0;
uniform float lucido = 1.15;
uniform float acceso = 1.0;

#include "res://interfaccia/hangar/sala/alba.gdshaderinc"

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float riga(float d, float mezza) {
	float w = fwidth(d) + 0.001;
	return 1.0 - smoothstep(mezza - w, mezza + w, abs(d));
}

// il cielo visto nel pavimento attraverso il portone, da un punto e in una direzione
vec3 nel_portone(vec3 da, vec3 verso) {
	float t = (porta_z - da.z) / max(verso.z, 0.01);
	vec2 q = da.xy + verso.xy * t;
	float vano = smoothstep(porta_larga, porta_larga * 0.86, abs(q.x)) * smoothstep(porta_alta, porta_alta * 0.8, q.y) * step(0.01, verso.z);
	// da fuori, sul piazzale, il cielo si vede tutto
	vano = mix(vano, 1.0, step(porta_z, da.z));
	return textureLod(alba, alba_uv(verso, sole_verso), 3.2).rgb * vano;
}

void fragment() {
	vec2 p = pos.xz;
	float grana = texture(rumore, p * 0.83).r;
	float nuvola = texture(rumore, p * 0.027).r;
	float macchia = texture(rumore, p * 0.058 + vec2(0.37, 0.11)).r;
	vec3 c = vec3(0.128, 0.130, 0.128) * (0.82 + 0.16 * grana + 0.42 * nuvola);
	float olio = smoothstep(0.76, 0.93, macchia);
	c *= 1.0 - 0.34 * olio;
	// giunti fra le lastre di 6 metri
	vec2 g = abs(fract(p / 6.0 + 0.5) - 0.5) * 6.0;
	float giunto = max(riga(g.x, 0.025), riga(g.y, 0.025));
	c *= 1.0 - 0.45 * giunto;
	// pedana: anello tratteggiato, anello chiaro e quattro tacche, consumati
	float r = length(p);
	float a = atan(p.y, p.x);
	float tratti = step(fract(a * 14.0 / PI), 0.58);
	float giallo = riga(r - raggio, 0.11) * tratti + riga(r - raggio * 1.08, 0.03)
		+ step(raggio * 0.70, r) * step(r, raggio * 0.93) * max(riga(p.x, 0.07), riga(p.y, 0.07));
	float bianco = riga(r - raggio * 0.84, 0.035);
	// la linea di rullaggio verso il portone
	giallo += riga(p.x, 0.09) * step(raggio * 1.15, p.y);
	float usura = smoothstep(0.34, 0.66, grana * 0.45 + nuvola * 0.65);
	c = mix(c, vec3(0.50, 0.33, 0.035), clamp(giallo, 0.0, 1.0) * (0.45 + 0.45 * usura));
	c = mix(c, vec3(0.42, 0.40, 0.34), bianco * (0.3 + 0.35 * usura));
	float fuori = max(smoothstep(porta_z - 0.6, porta_z + 0.6, pos.z), smoothstep(largo - 0.3, largo + 0.3, abs(pos.x)));
	c = mix(c, c * vec3(1.55, 1.5, 1.35), fuori);
	// ombra di contatto
	vec2 uv = (p - ombra_verso * ombra_scarto - ombra_rett.xy) / (ombra_rett.zw * 2.0) + 0.5;
	float o = 0.0;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		o = texture(ombra, uv).r * ombra_forza;
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c * (1.0 - o) * 0.44;
#else
	ALBEDO = c * (1.0 - o) * 0.24;
#endif
	ROUGHNESS = clamp(0.62 + 0.2 * grana + 0.16 * nuvola - 0.12 * olio + giunto * 0.2, 0.4, 0.98);
	SPECULAR = 0.16 * (1.0 - o);
	// il riflesso: più forte di striscio, rotto dalla grana del cemento e allungato in verticale come su ogni pavimento lucido
	vec3 guarda = normalize(pos - CAMERA_POSITION_WORLD);
	float radente = pow(1.0 - clamp(-guarda.y, 0.0, 1.0), 4.0);
	vec2 storta = (vec2(grana, texture(rumore, p * 0.61 + vec2(0.2, 0.6)).r) - 0.5) * 0.05;
	vec3 su = normalize(vec3(storta.x, 1.0, storta.y));
	vec3 r0 = reflect(guarda, su);
	vec3 r1 = normalize(r0 + vec3(0.0, 0.07, 0.0));
	vec3 r2 = normalize(r0 + vec3(0.0, 0.18, 0.0));
	vec3 riflesso = nel_portone(pos, r0) * 0.45 + nel_portone(pos, r1) * 0.33 + nel_portone(pos, r2) * 0.22;
	vec2 su_schermo = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + storta * vec2(0.4, 0.9);
	vec4 aereo = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		aereo += texture(specchio, su_schermo + vec2(0.0, (float(i) - 1.5) * 0.006)) * 0.25;
	}
	riflesso = mix(riflesso, aereo.rgb, clamp(aereo.a, 0.0, 1.0) * specchio_forza);
	float quanto = lucido * mix(0.14, 0.90, radente) * (1.0 - 0.55 * nuvola * (1.0 - olio)) * (1.0 - giunto * 0.6);
	EMISSION = riflesso * quanto * acceso;
	AO = 1.0 - o * 0.9;
	AO_LIGHT_AFFECT = 0.5;
}
