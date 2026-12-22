// Quello che hanno in comune l'aereo colpito (ferita) e l'aereo che ha perso un pezzo (monco).
#ifndef FERITA_INCLUSA
#define FERITA_INCLUSA

uniform mat4 aereo_da_maglia = mat4(1.0);      // vertici della maglia -> riferimento del modello (metri, prua verso -Z, destra +X)
instance uniform int riga : instance_index(0) = -1;      // riga della tessitura dei danni; -1 = nessun colpo

varying vec3 v_p;          // punto nel riferimento dell'aereo
varying vec3 v_vista;      // dal punto alla camera, stesso riferimento
varying vec4 v_aria;

// quello che fa vertex(): le varying si scrivono solo lì dentro
#define FERITA_VERTICE \
	v_p = (aereo_da_maglia * vec4(VERTEX, 1.0)).xyz; \
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; \
	v_vista = mat3(aereo_da_maglia) * ((CAMERA_POSITION_WORLD - mondo) * mat3(MODEL_MATRIX)); \
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);

void ferita_pelle(inout Pelle s, vec3 p, vec3 dx, vec3 dy, vec3 vista) {
	if (riga >= 0) {
		vec3 ng = normalize(cross(dy, dx) + vec3(1e-9));
		if (dot(ng, vista) < 0.0) { ng = -ng; }
		danni(riga, p, ng, normalize(vista), length(abs(dx) + abs(dy)), tempo_mondo, s);
	}
}

vec3 ferita_normale(vec3 normale, vec3 piega, mat4 vista, mat4 modello) {
	vec3 giu = mat3(vista) * (mat3(modello) * (piega * mat3(aereo_da_maglia)));
	return normalize(normale + normalize(giu) * min(length(piega), 2.5));
}

#endif
