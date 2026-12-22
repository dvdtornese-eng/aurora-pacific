// Il terreno delle isole: un solo materiale. La quota viene dalla mappa; gli strati (sabbia bagnata e asciutta, terra
// rossa, basalto a strati in triplanare, erba, giungla vista dall'alto, corallo, pista battuta) si scelgono in base a
// pendenza, quota, umidità e distanza dalla riva. Le ombre lunghe delle montagne si calcolano sui vertici.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;

#include "res://comune/aria.gdshaderinc"

uniform sampler2D quote : repeat_disable, filter_linear;
uniform sampler2D rilievo : repeat_disable, filter_linear_mipmap;   // RG normale (x, z), B ombra d'ambiente, A umido
uniform sampler2D maschere : repeat_disable, filter_linear_mipmap;  // R giungla, G sabbia, B corallo, A terreno battuto
uniform vec4 area;                                                  // x0, z0, lato, pixel
uniform sampler2D t_sabbia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_sabbia : filter_linear_mipmap;
uniform sampler2D t_roccia : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_roccia : filter_linear_mipmap;
uniform sampler2D t_terra : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_erba : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_chioma : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_chioma : filter_linear_mipmap;
uniform sampler2D t_rumore : filter_linear_mipmap;
uniform vec4 pista;              // centro x, z, direzione x, z (zero = niente pista)
uniform vec2 pista_misure;       // mezza lunghezza, mezza larghezza
uniform float alberi_fino = 1800.0;
uniform float passi_ombra = 14.0;

instance uniform float gonna = 4.0;

varying vec3 mondo;
varying float ombra_monte;
varying float ombra_nubi;

vec2 uv_area(vec2 p) {
	return (p - area.xy) / area.z;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = textureLod(quote, uv_area(w.xz), 0.0).r;
	VERTEX.y = h + min(VERTEX.y, 0.0) * gonna;
	mondo = vec3(w.x, h, w.z);
	// ombra delle montagne: si cammina verso il sole sulla mappa delle quote
	ombra_monte = 1.0;
	if (sole_dir.y > 0.0 && sole_dir.y < 0.93) {
		float lato_xz = max(length(sole_dir.xz), 0.05);
		float t = 14.0;
		for (int i = 0; i < int(passi_ombra); i++) {
			vec3 p = mondo + sole_dir * t;
			float sopra = textureLod(quote, uv_area(p.xz), 0.0).r - p.y;
			ombra_monte = min(ombra_monte, clamp(1.0 - sopra / (t * 0.045 + 3.0), 0.0, 1.0));
			t = t * 1.32 + 8.0 / lato_xz;
		}
	}
	ombra_nubi = sole_tra_nuvole(mondo);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

vec3 nor_tex(sampler2D t, vec2 uv) {
	vec2 n = texture(t, uv).xy * 2.0 - 1.0;
	return vec3(n.x, 0.0, n.y);
}

float striscia(float d, float mezza, float morbido) {
	return 1.0 - smoothstep(mezza - morbido, mezza + morbido, abs(d));
}

void fragment() {
	vec2 uv = uv_area(mondo.xz);
	vec4 ril = texture(rilievo, uv);
	vec4 msk = texture(maschere, uv);
	float h = mondo.y;
	float dist = length(mondo - CAMERA_POSITION_WORLD);
	vec2 nxz = ril.xy * 2.0 - 1.0;
	vec3 n = normalize(vec3(nxz.x, sqrt(max(1.0 - dot(nxz, nxz), 0.02)), nxz.y));
	float pend = 1.0 - n.y;

	vec4 r_largo = texture(t_rumore, mondo.xz / 1900.0);
	vec4 r_medio = texture(t_rumore, mondo.xz / 310.0 + vec2(0.37, 0.11));
	vec4 r_fine = texture(t_rumore, mondo.xz / 47.0);

	// --- giungla vista dall'alto: due scale di chiome, mai la stessa piastrella in fila ---
	vec2 uc = mondo.xz / 128.0 + (r_medio.gb - 0.5) * 0.22;
	vec4 ch = texture(t_chioma, uc);
	vec4 ch2 = texture(t_chioma, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * mondo.xz / 517.0);
	float lontano = smoothstep(180.0, 900.0, dist);
	vec3 giungla = ch.rgb * mix(vec3(1.0), ch2.rgb * 6.5, 0.55 * lontano);
	giungla = mix(giungla, vec3(0.038, 0.082, 0.022), smoothstep(2500.0, 9000.0, dist) * 0.6);
	giungla *= mix(vec3(0.72, 0.85, 0.8), vec3(1.28, 1.14, 0.78), smoothstep(0.3, 0.72, r_largo.g));
	giungla *= (0.8 + 0.45 * r_medio.r) * 0.9;
	// vicino, sotto gli alberi veri: sottobosco scuro e terra
	vec3 sotto = mix(texture(t_erba, mondo.xz / 5.3).rgb * 0.42, texture(t_terra, mondo.xz / 9.0).rgb * 0.38, smoothstep(0.45, 0.65, r_fine.g));
	float da_sotto = 1.0 - smoothstep(alberi_fino * 0.25, alberi_fino * 0.85, dist);
	giungla = mix(giungla, mix(sotto, giungla * 0.6, 0.35), da_sotto);

	// --- erba delle radure e delle creste ---
	vec3 erba = texture(t_erba, mondo.xz / 6.7).rgb * 0.72;
	erba = mix(erba, texture(t_erba, mondo.xz / 71.0).rgb * 0.68, smoothstep(30.0, 250.0, dist));
	erba *= mix(vec3(0.75, 0.9, 0.75), vec3(1.25, 1.12, 0.8), r_medio.g);
	// macchie di felci scure, terra che affiora e zolle secche
	erba *= mix(1.0, 0.55, smoothstep(0.52, 0.68, texture(t_rumore, mondo.xz / 130.0).g));
	erba = mix(erba, texture(t_terra, mondo.xz / 8.0).rgb * 0.9, smoothstep(0.6, 0.76, texture(t_rumore, mondo.xz / 83.0).b) * 0.7);

	vec3 col = erba;
	float ruvido = 0.92;
	vec3 piega = vec3(0.0);

	float w_giungla = smoothstep(0.28, 0.72, msk.r + (r_fine.r - 0.5) * 0.6 + (ch.a - 0.5) * 0.4);
	col = mix(col, giungla, w_giungla);
	piega += nor_tex(n_chioma, uc) * w_giungla * mix(0.25, 1.5, smoothstep(120.0, 700.0, dist)) * (1.0 - 0.55 * smoothstep(3000.0, 9000.0, dist));
	float ombra_chiome = mix(1.0, 0.35 + 0.85 * smoothstep(0.1, 0.8, ch.a), w_giungla * (1.0 - da_sotto));

	// --- terra rossa vulcanica: frane e creste spoglie ---
	float w_terra = smoothstep(0.62, 0.74, r_medio.a * 0.4 + r_medio.g * 0.6 + pend * 0.25) * smoothstep(0.1, 0.3, pend) * (1.0 - ril.a * 0.7);
	vec4 te = texture(t_terra, mondo.xz / 11.0);
	col = mix(col, te.rgb * (0.8 + 0.4 * r_largo.r), w_terra);

	// --- basalto: pareti e canaloni, in triplanare, con gli strati delle colate ---
	float w_roccia = smoothstep(0.38, 0.56, pend + (r_fine.g - 0.5) * 0.28 + (r_medio.r - 0.5) * 0.18);
	w_roccia = max(w_roccia, smoothstep(540.0, 700.0, h + 140.0 * (r_medio.g - 0.5)) * smoothstep(0.2, 0.42, pend));
	if (w_roccia > 0.002) {
		vec3 peso = pow(abs(n), vec3(5.0));
		peso /= peso.x + peso.y + peso.z;
		float s = 1.0 / 58.0;
		vec2 ux = vec2(mondo.z, -mondo.y) * s;
		vec2 uz = vec2(mondo.x, -mondo.y) * s;
		vec2 uy = mondo.xz * s;
		vec4 ro = texture(t_roccia, ux) * peso.x + texture(t_roccia, uz) * peso.z + texture(t_roccia, uy) * peso.y;
		float grande = texture(t_roccia, (ux * peso.x + uz * peso.z + uy * peso.y) * 0.19 + 0.31).a;
		float strati = texture(t_rumore, vec2(mondo.y / 260.0 + r_medio.r * 0.12, 0.3)).b;
		vec3 roccia = ro.rgb * (0.82 + 0.9 * grande) * mix(vec3(0.82, 0.8, 0.82), vec3(1.22, 1.1, 0.95), smoothstep(0.35, 0.65, strati));
		// colature scure e ciuffi verdi nelle fessure
		float colata = texture(t_rumore, vec2((mondo.x + mondo.z) / 90.0, mondo.y / 700.0)).g;
		roccia *= 1.0 - 0.4 * smoothstep(0.52, 0.72, colata);
		float verde = smoothstep(0.43, 0.6, r_fine.r * 0.55 + r_medio.a * 0.45 - (ro.a - 0.5) * 0.5) * (1.0 - smoothstep(0.66, 0.9, pend));
		roccia = mix(roccia, giungla * 0.85, verde);
		float alto = smoothstep(0.0, 1.0, w_roccia * 1.6 - 0.3 + (ro.a - 0.5));
		w_roccia = mix(alto, w_roccia, 0.25);
		col = mix(col, roccia, w_roccia);
		vec3 nr = nor_tex(n_roccia, ux) * peso.x;
		vec3 nz = nor_tex(n_roccia, uz) * peso.z;
		piega = mix(piega, vec3(nz.x, -nr.z - nz.z, nr.x) * 0.9, w_roccia);
		ombra_chiome = mix(ombra_chiome, 0.7 + 0.5 * ro.a, w_roccia);
	}

	// --- sabbia: asciutta, bagnata dove arriva l'onda, fondale della laguna ---
	float w_sabbia = smoothstep(0.3, 0.7, msk.g + (r_fine.b - 0.5) * 0.5 + (r_medio.b - 0.5) * 0.3);
	float onda = 0.34 + 0.16 * sin(tempo_mondo * 0.75 + r_medio.r * 14.0) + (r_fine.g - 0.5) * 0.3;
	float bagnata = 1.0 - smoothstep(onda, onda + 0.35, h);
	if (w_sabbia > 0.002) {
		vec4 sa = texture(t_sabbia, mondo.xz / 5.0);
		vec3 sab = sa.rgb * mix(0.86, 1.08, texture(t_sabbia, mondo.xz / 43.0).a) * (0.9 + 0.2 * r_medio.g);
		// alghe e detriti sulla linea di marea
		float detriti = striscia(h - 0.95 - (r_fine.a - 0.5) * 0.5, 0.14, 0.1) * smoothstep(0.55, 0.7, r_fine.b);
		sab = mix(sab, vec3(0.09, 0.07, 0.04), detriti * 0.7);
		sab *= mix(vec3(1.0), vec3(0.55, 0.5, 0.42), bagnata * step(-0.3, h));
		col = mix(col, sab, w_sabbia);
		ruvido = mix(ruvido, mix(0.9, 0.22, bagnata * step(-0.2, h)), w_sabbia);
		piega = mix(piega, nor_tex(n_sabbia, mondo.xz / 5.0) * 0.6 * (1.0 - bagnata), w_sabbia);
		ombra_chiome = mix(ombra_chiome, 1.0, w_sabbia);
	}
	// --- fondo del mare: corallo, alghe, sabbia chiara nelle radure ---
	if (h < 0.3) {
		float w_cor = smoothstep(0.2, 0.75, msk.b + (r_fine.r - 0.5) * 0.7) * (1.0 - smoothstep(-0.1, 0.3, h));
		float tipo = texture(t_rumore, mondo.xz / 19.0).g;
		vec3 corallo = mix(vec3(0.045, 0.035, 0.018), vec3(0.17, 0.11, 0.055), smoothstep(0.35, 0.6, tipo));
		corallo = mix(corallo, vec3(0.30, 0.13, 0.13), smoothstep(0.6, 0.75, r_fine.g));
		corallo = mix(corallo, vec3(0.08, 0.15, 0.07), smoothstep(0.6, 0.75, r_medio.b));
		corallo *= 0.55 + 0.9 * texture(t_roccia, mondo.xz / 9.0).a;
		col = mix(col, corallo, w_cor);
		col *= mix(vec3(1.0), vec3(0.16, 0.30, 0.42), smoothstep(10.0, 45.0, -h));
	}

	// --- pista e piazzole di corallo battuto ---
	vec2 rel = mondo.xz - pista.xy;
	float lungo = dot(rel, pista.zw);
	float dentro = dot(rel, vec2(pista.w, -pista.z));
	float frastaglio = (r_fine.r - 0.5) * 5.0 + (r_fine.a - 0.5) * 1.6;
	float w_pista = striscia(lungo, pista_misure.x + frastaglio, 1.2) * striscia(dentro, pista_misure.y + frastaglio, 1.0);
	float w_duro = max(w_pista, smoothstep(0.3, 0.7, msk.a + (r_fine.a - 0.5) * 0.5)) * step(0.01, pista.z * pista.z);
	if (w_duro > 0.002) {
		vec4 sa = texture(t_sabbia, mondo.zx / 7.0);
		vec3 batt = vec3(0.37, 0.31, 0.215) * (0.62 + 0.75 * sa.a) * (0.72 + 0.55 * r_medio.r);
		// chiazze di riparazione e zone più polverose
		batt = mix(batt, vec3(0.45, 0.41, 0.32), smoothstep(0.55, 0.7, texture(t_rumore, vec2(lungo / 230.0, dentro / 60.0)).g) * 0.7);
		batt = mix(batt, vec3(0.20, 0.14, 0.085), smoothstep(0.58, 0.72, r_fine.g) * 0.45);
		batt *= mix(0.82, 1.0, w_pista);
		// segni di ruote: due solchi scuri, sbandate e gomma dove si tocca terra
		float sbanda = (texture(t_rumore, vec2(lungo / 640.0, 0.71)).g - 0.5) * 7.0;
		float solco = striscia(dentro - sbanda - 2.3, 0.55, 0.35) + striscia(dentro - sbanda + 2.3, 0.55, 0.35);
		float strisce = texture(t_rumore, vec2(lungo / 190.0, dentro / 9.0)).b;
		float tocco = striscia(abs(lungo) - pista_misure.x + 170.0, 110.0, 90.0) * striscia(dentro, 9.0, 6.0);
		batt *= 1.0 - w_pista * (0.45 * solco * smoothstep(0.3, 0.7, strisce) + 0.5 * tocco * smoothstep(0.45, 0.75, strisce) + 0.22 * smoothstep(0.55, 0.8, strisce) * striscia(dentro, 14.0, 8.0));
		// ciuffi d'erba schiacciata ai margini
		float margine = smoothstep(pista_misure.y - 7.0, pista_misure.y, abs(dentro)) * smoothstep(0.55, 0.7, r_fine.g);
		batt = mix(batt, erba * 0.9, margine * 0.6 * w_pista);
		col = mix(col, batt, w_duro);
		piega *= 1.0 - w_duro;
		ombra_chiome = mix(ombra_chiome, 1.0, w_duro);
		ruvido = mix(ruvido, 0.95, w_duro);
	}

	vec3 nn = normalize(n + piega);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = ruvido;
	float ao = ril.b * clamp(ombra_chiome, 0.3, 1.15);
	// luce del cielo calcolata qui (uguale nei due renderer): di più dall'alto, meno nelle valli
	// (un filo di sole rimbalzato dal mare e dalle valli, perché i versanti in ombra non diventino neri)
	EMISSION = col * (luce_cielo(nn) * 1.25 + sole_colore * 0.022) * ao;
	ALBEDO *= mix(0.55, 1.0, ao);
	FOG = aria_verso(mondo, CAMERA_POSITION_WORLD);
}

void light() {
	float diffusa = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float ombra = LIGHT_IS_DIRECTIONAL ? ombra_monte * ombra_nubi : 1.0;
	DIFFUSE_LIGHT += diffusa * ATTENUATION * LIGHT_COLOR / PI * ombra;
	if (ROUGHNESS < 0.5) {
		float lucido = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 60.0);
		SPECULAR_LIGHT += lucido * (0.5 - ROUGHNESS) * ATTENUATION * LIGHT_COLOR / PI * ombra;
	}
}
