shader_type canvas_item;
// Una carta a figura piena: angoli tondi, l'immagine riempie il riquadro senza deformarsi, il fondo si scurisce sotto le scritte.
// `acceso` porta la carta scelta (o sotto il dito) alla luce piena e avvicina appena l'immagine.

uniform vec2 misura = vec2(150.0, 210.0);     // il riquadro, in unità dell'interfaccia
uniform float raggio = 10.0;
uniform float acceso : hint_range(0.0, 1.0) = 0.0;
uniform float fuoco_y = 0.42;                 // quale altezza dell'immagine resta se il riquadro è più basso

void fragment() {
	vec2 grande = vec2(textureSize(TEXTURE, 0));
	float s = max(misura.x / grande.x, misura.y / grande.y) * mix(1.0, 1.06, acceso);
	vec2 finestra = misura / (grande * s);
	vec2 uv = vec2(0.5, mix(finestra.y * 0.5, 1.0 - finestra.y * 0.5, fuoco_y)) + (UV - 0.5) * finestra;
	vec3 c = texture(TEXTURE, uv).rgb;
	c = mix(c * 0.86, c * 1.05, acceso);
	float giu = smoothstep(0.45, 0.9, UV.y);
	c = mix(c, vec3(0.039, 0.071, 0.086), giu * 0.88);
	vec2 q = abs(UV - 0.5) * misura - misura * 0.5 + raggio;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - raggio;
	COLOR = vec4(c, COLOR.a * (1.0 - smoothstep(-0.7, 0.7, d / max(fwidth(d), 1e-4))));
}
