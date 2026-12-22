// Alberi, cespugli, palme, rocce e le chiome lontane: foto delle foglie ritagliata, vento leggero, normali gonfiate
// (la chioma prende luce come un volume), un poco di luce che passa attraverso le foglie.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform float vento_forza = 1.0;
uniform float gonfia = 1.0;
uniform float batuffolo = 0.0;
uniform vec3 tono_foglie : source_color = vec3(1.0);   // porta il verde delle foto a quello della giungla dipinta

varying vec3 mondo;
varying vec3 n_mondo;
varying float alto;
varying float ombra_nubi;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	alto = clamp(VERTEX.y / 9.0, 0.0, 1.2);
	if (gonfia > 0.5 && batuffolo < 0.5) {
		// normale verso fuori dal centro della chioma
		vec3 fuori = normalize(vec3(VERTEX.x, max(VERTEX.y - 6.0, -1.5) + 2.0, VERTEX.z));
		NORMAL = normalize(mix(NORMAL, fuori, 0.75));
	}
	n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (vento_forza > 0.0 && batuffolo < 0.5) {
		float fase = w.x * 0.11 + w.z * 0.07;
		float spinta = clamp(length(vento) / 9.0, 0.3, 2.0) * vento_forza;
		float su = max(VERTEX.y, 0.0) / 10.0;
		vec2 muovi = normalize(vento + 1e-4) * spinta * su * su * (0.22 + 0.16 * sin(tempo_mondo * 1.3 + fase));
		muovi += vec2(sin(tempo_mondo * 3.1 + w.y * 1.7 + fase), cos(tempo_mondo * 2.7 + w.x * 1.3)) * 0.06 * spinta * su;
		mat3 inversa = inverse(mat3(MODEL_MATRIX));
		VERTEX += inversa * vec3(muovi.x, 0.0, muovi.y);
	}
	mondo = w;
	ombra_nubi = sole_tra_nuvole(base);
}

void fragment() {
	vec4 t = texture(foto, UV);
	vec3 col;
	float ao;
	if (batuffolo > 0.5) {
		// il colore è quello della giungla dipinta sul terreno
		col = texture(foto, mondo.xz / 61.0 + UV).rgb * 1.1;
		ao = clamp(0.55 + (mondo.y - MODEL_MATRIX[3].y) / 9.0, 0.5, 1.0);
	} else {
		ALPHA = t.a;
		// lontano le mipmap assottigliano le foglie: si abbassa la soglia per non spelacchiare le chiome
		ALPHA_SCISSOR_THRESHOLD = mix(0.42, 0.16, smoothstep(30.0, 260.0, length(mondo - CAMERA_POSITION_WORLD)));
		col = t.rgb * COLOR.rgb;
		// tronchi: quello che non è verde si scalda (grigio-bruno, non azzurro); le foglie un poco più chiare
		float verde = smoothstep(1.0, 1.16, t.g / max(t.r, 0.004));   // rapporto: vale anche per i verdi scuri
		col *= mix(vec3(0.95, 0.76, 0.55), tono_foglie * 1.3, verde);
		ao = mix(0.6, 1.0, clamp(alto * 1.5, 0.0, 1.0));
	}
	// il colore per istanza arriva insieme a quello dei vertici in COLOR
	if (batuffolo > 0.5) {
		col *= COLOR.rgb;
	}
	vec3 nm = normalize(n_mondo);
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	ALBEDO = col * mix(0.65, 1.0, ao);
	ROUGHNESS = 0.9;
	vec3 cielo = luce_cielo(nm);
	EMISSION = col * (mix(cielo, vec3(dot(cielo, vec3(0.33))), 0.45) * 1.25 + sole_colore * 0.022) * ao;
	FOG = aria_verso(mondo, CAMERA_POSITION_WORLD);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float diffusa = clamp(d * 0.8 + 0.2, 0.0, 1.0);
	float attraverso = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * 0.35;
	float ombra = LIGHT_IS_DIRECTIONAL ? ombra_nubi : 1.0;
	DIFFUSE_LIGHT += (diffusa + attraverso) * ATTENUATION * LIGHT_COLOR / PI * ombra;
}
