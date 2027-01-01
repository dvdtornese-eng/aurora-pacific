shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
// Aurora Pacific 3D: il bagliore caldo alla bocca dei collettori (vedi scarichi.gd). VERTEX = la bocca, UV = l'angolo del quadro.
// Di fianco è una piccola lingua verso la coda, da dietro un tondo. La tinta è quella dei fuochi di LuciNotte.
#include "res://comune/aria.gdshaderinc"

instance uniform vec2 stato = vec2(0.0);      // regime (0 spento, 0,45 crociera, 1 a tutta), lato del motore fermo

const vec3 FUOCO = vec3(1.0, 0.42, 0.11);     // LuciNotte.FUOCO

varying vec3 q;          // x, y del quadro, forza

void vertex() {
	vec3 bocca = VERTEX;
	float regime = stato.y != 0.0 && bocca.x * stato.y > 0.0 ? 0.0 : stato.x;
	vec3 c = (MODELVIEW_MATRIX * vec4(bocca, 1.0)).xyz;
	vec3 coda = normalize(mat3(MODELVIEW_MATRIX) * vec3(0.0, 0.0, 1.0));
	float d = length(c);
	vec3 lato = cross(coda, -c / max(d, 1e-3));
	float fianco = length(lato);
	lato = fianco > 1e-3 ? lato / fianco : vec3(1.0, 0.0, 0.0);
	// il tremolio: piccolo, diverso da bocca a bocca
	float guizzo = 0.85 + 0.15 * sin(tempo_mondo * 53.0 + bocca.x * 7.0 + bocca.z * 3.0) * sin(tempo_mondo * 31.0 + bocca.x * 13.0);
	float r = (0.13 + 0.07 * regime) * guizzo;
	float lunga = (0.25 + 0.40 * regime) * guizzo;
	vec3 asse = mix(cross(lato, -c / max(d, 1e-3)) * r, coda * lunga, smoothstep(0.15, 0.6, fianco));
	vec3 p = c + lato * (UV.x * r) + asse * (UV.y + 0.6);
	// un palmo verso chi guarda: la lamiera non lo taglia a metà
	p *= 1.0 - min(0.22 / max(d, 1.0), 0.2);
	// dal posto di pilotaggio non si vede
	q = vec3(UV, regime * guizzo * smoothstep(3.5, 6.0, d));
	VERTEX = regime > 0.0 ? p : vec3(0.0);
}

void fragment() {
	float r2 = dot(q.xy, q.xy);
	float fuori = max(1.0 - r2, 0.0);
	float cuore = exp(-6.0 * r2);
	// di notte si vede di più
	ALBEDO = al_motore(FUOCO * mix(0.45, 1.0, cuore) * (1.0 + 0.15 * buio));
	ALPHA = clamp(q.z * fuori * (0.25 * fuori + 0.75 * cuore) * (0.9 + 0.5 * buio), 0.0, 1.0);
}
