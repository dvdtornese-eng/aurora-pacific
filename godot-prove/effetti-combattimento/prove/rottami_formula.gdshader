// Solo per la prova: calcola sulla SCHEDA la stessa formula dei pezzi e scrive i numeri, bit per bit, nei punti
// dell'immagine (x = pezzo, y = coordinata), per confrontarli con quelli di GDScript.
shader_type canvas_item;
render_mode blend_disabled, unshaded;
#include "res://effetti/rottami/moto.gdshaderinc"

uniform vec3 perni[32];
uniform vec3 fuori[32];
uniform float raggi[32];
uniform vec3 vel;
uniform float spinta = 1.0;
uniform float t = 1.0;
uniform int seme = 0;

void fragment() {
	int i = int(FRAGCOORD.x);
	int c = int(FRAGCOORD.y);
	vec3 asse;
	float ang;
	vec3 p = perni[i] + moto_pezzo(uint(seme) * 97u + uint(i), fuori[i], raggi[i], vel, spinta, t, asse, ang);
	float v = c == 0 ? p.x : (c == 1 ? p.y : p.z);
	uint b = floatBitsToUint(v);
	COLOR = vec4(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u), float(b >> 24u)) / 255.0;
}
