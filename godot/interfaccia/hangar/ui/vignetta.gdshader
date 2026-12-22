shader_type canvas_item;
// Scurisce i bordi e il fondo: l'occhio va sull'aereo e le scritte si leggono.

uniform float fondo = 0.55;
uniform float bordi = 0.5;

void fragment() {
	vec2 d = (UV - vec2(0.5, 0.48)) * vec2(1.05, 1.1);
	float v = smoothstep(0.32, 0.80, length(d)) * bordi;
	float giu = smoothstep(0.62, 1.0, UV.y) * fondo;
	float su = smoothstep(0.30, 0.0, UV.y) * 0.5;
	COLOR = vec4(0.015, 0.028, 0.036, clamp(v + giu + su, 0.0, 0.85));
}
