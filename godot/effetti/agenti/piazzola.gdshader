shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Una macchia sul terreno, senza modelli: la terra chiara battuta sotto aerei fermi e cannoni, e l'ombra scura sotto carri e jeep
// Un quadrato a MultiMesh; INSTANCE_CUSTOM è il colore (lineare) e quanto copre.
// La luce è quella delle chiazze sulla terra (effetti/chiazze/chiazze_terra.gdshader).
#include "res://comune/aria.gdshaderinc"

varying vec4 v_tinta;
varying vec2 v_qui;
varying vec3 v_luce;
varying vec4 v_aria;

void vertex() {
	v_tinta = INSTANCE_CUSTOM;
	v_qui = UV * 2.0 - 1.0;
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
	v_luce = sole_colore * sole_tra_nuvole(mondo) * max(sole_dir.y, 0.0) + cielo_colore(vec3(0.0, 1.0, 0.0));
	// un filo verso la camera: il terreno disegnato da lontano è più rozzo di quello che si urta e la coprirebbe.
	// Al massimo 30 cm: di più la macchia passava davanti alle ali degli aerei fermi (29/12)
	vec3 occhio = CAMERA_POSITION_WORLD - mondo;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mondo + occhio * min(0.001, 0.3 / max(length(occhio), 1.0)), 1.0);
}

void fragment() {
	// bordo morbido e un po' rotto: non un bollino tondo disegnato sul prato
	float r = length(v_qui) + 0.07 * sin(v_qui.x * 11.0 + v_qui.y * 7.0) + 0.05 * sin(v_qui.y * 17.0 - v_qui.x * 5.0);
	// copre quasi tutto: basta la conversione per il browser, senza la somma delle trasparenze di uscita_mista
	ALBEDO = al_motore(v_tinta.rgb * v_luce);
	ALPHA = v_tinta.a * (1.0 - smoothstep(0.62, 1.0, r));
	FOG = v_aria;
}
