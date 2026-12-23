shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
// Le ombre a terra di alberi isolati, case e palazzi dove il sole non fa ombre (il browser): una macchia sfumata per ciascuno, distesa
// sul terreno dalla parte opposta al sole. La matrice dell'istanza non è quella del modello: le colonne x e z sono mezza larghezza e
// mezza profondità in metri (col giro della casa), la y è l'altezza. La maglia è un quadrato da -1 a 1. Nessuna lettura per pixel.
#include "res://comune/aria.gdshaderinc"
#include "res://isole/quote.gdshaderinc"

uniform sampler2D quote : repeat_disable, filter_linear;
uniform vec4 area_quote;            // x0, z0, largo, lungo della mappa larga
uniform vec2 scala_quote;           // quota di R = 0, escursione
uniform bool chioma = false;        // un albero: tonda, e staccata da terra quanto il tronco
uniform float forza = 0.5;
uniform float sfuma = 1000.0;       // distanza alla quale non se ne disegnano più

varying vec2 v_qui;
varying float v_forza;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float dist = distance(base, CAMERA_POSITION_WORLD);
	// l'ombra che non si disegna (lontana, di notte, col sole sotto) non legge né le quote né l'aria
	if (dist < sfuma && sole_dir.y > 0.02 && buio < 1.0) {
		float alto_sole = max(sole_dir.y, 0.22);                 // col sole basso le ombre lunghe si fermano a quattro volte e mezzo l'altezza
		vec2 via = -sole_dir.xz / max(length(sole_dir.xz), 0.001);
		vec2 lato = vec2(-via.y, via.x);
		float alto = MODEL_MATRIX[1].y;
		float lunga = alto * length(sole_dir.xz) / alto_sole;
		// quanto sporge la pianta della casa nei due versi: verso il sole e di traverso
		vec2 ax = MODEL_MATRIX[0].xz, az = MODEL_MATRIX[2].xz;
		float lungo_via = abs(dot(ax, via)) + abs(dot(az, via));
		float di_lato = abs(dot(ax, lato)) + abs(dot(az, lato));
		float centro = lunga * 0.5;
		float mezza = lungo_via + lunga * 0.5;
		if (chioma) {
			float raggio = length(ax);
			centro = lunga * 0.58;
			mezza = length(vec2(raggio, lunga * 0.36));
			di_lato = raggio;
		}
		v_qui = VERTEX.xz;
		vec2 p = base.xz + via * (centro + VERTEX.z * mezza) + lato * VERTEX.x * di_lato;
		vec3 mondo = vec3(p.x, quota_di(quote, (p + origine.xz - area_quote.xy) / area_quote.zw) * scala_quote.y + scala_quote.x, p.y);
		v_forza = forza * (1.0 - aria_verso(mondo, CAMERA_POSITION_WORLD).a) * mix(0.2, 1.0, sole_tra_nuvole(base))
				* (1.0 - smoothstep(sfuma * 0.7, sfuma, dist)) * smoothstep(0.02, 0.14, sole_dir.y) * (1.0 - buio);
		// tirata verso l'occhio lungo lo sguardo: sullo schermo non si muove, ma passa sopra le gobbe del terreno (vedi cielo/ombre_aerei.gdshader)
		vec3 visto = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;
		float lontano = max(length(visto), 0.001);
		float alza = 0.15 + dist * 0.004;
		float radente = clamp(abs(CAMERA_POSITION_WORLD.y - mondo.y) / lontano, 0.05, 1.0);
		VERTEX = v_forza > 0.004 ? visto * (1.0 - min(alza / radente, lontano * 0.3) / lontano) : vec3(0.0);
	} else {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float r = chioma ? length(v_qui) : pow(dot(v_qui * v_qui, v_qui * v_qui), 0.25);
	ALBEDO = al_motore(vec3(0.0));         // il nero è nero dappertutto, ma la regola dei colori vale per tutti
	ALPHA = v_forza * (1.0 - smoothstep(chioma ? 0.45 : 0.72, 1.0, r));
}
