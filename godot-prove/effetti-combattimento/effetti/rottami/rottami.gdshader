// I frantumi: tutti i pezzi nella stessa maglia, ognuno si muove da sé nel vertex shader con la formula di
// moto.gdshaderinc. CUSTOM0 = perno (xyz) e numero del pezzo (w); CUSTOM1 = metri dagli spigoli strappati (xyz), raggio (w).
// Dato di ogni esplosione: INSTANCE_CUSTOM = velocità dell'aereo (xyz) e istante (w); COLOR = seme, spinta.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/rottami/moto.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0);
uniform sampler2D tex_colore : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normali : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_ruvido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_metallo : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 canale_ruvido = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 canale_metallo = vec4(1.0, 0.0, 0.0, 0.0);
uniform float ruvidita = 1.0;
uniform float metallicita = 0.0;
uniform float specolare = 0.5;
uniform float forza_normali = 1.0;
uniform sampler3D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 centro = vec3(0.0);     // da dove scappano i pezzi
uniform float vita = 10.0;
uniform float solo_perni = 0.0;      // solo per la prova: > 0 rimpicciolisce ogni pezzo attorno al suo perno

varying vec3 v_loc;
varying vec4 v_aria;
varying vec3 v_bordo;
varying float v_eta;
varying flat float v_seme;

void vertex() {
	vec3 perno = CUSTOM0.xyz;
	int pezzo = int(CUSTOM0.w + 0.5);
	float t = tempo_mondo - INSTANCE_CUSTOM.w;
	v_loc = VERTEX;
	v_bordo = CUSTOM1.xyz;
	v_eta = t;
	uint seme = uint(COLOR.r + 0.5) * 97u + uint(pezzo);
	v_seme = float(seme % 64u) / 64.0;
	float s2 = dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (t < 0.0 || t > vita) {
		VERTEX = vec3(0.0);      // non ancora nato o già sparito: triangoli schiacciati
	} else {
		vec3 p0 = (MODEL_MATRIX * vec4(perno, 1.0)).xyz;
		vec3 fuori = mat3(MODEL_MATRIX) * (perno - centro);
		vec3 asse;
		float ang;
		vec3 d = moto_pezzo(seme, fuori, CUSTOM1.w, INSTANCE_CUSTOM.xyz, COLOR.g, t, asse, ang);
		vec3 rel = mondo - p0;
		if (solo_perni > 0.0) { rel *= solo_perni; ang = 0.0; }
		vec3 nuovo = p0 + d + moto_ruota(rel, asse, ang);
		VERTEX += (nuovo - mondo) * mat3(MODEL_MATRIX) / s2;
		NORMAL = moto_ruota(mat3(MODEL_MATRIX) * NORMAL, asse, ang) * mat3(MODEL_MATRIX) / s2;
		TANGENT = moto_ruota(mat3(MODEL_MATRIX) * TANGENT, asse, ang) * mat3(MODEL_MATRIX) / s2;
		BINORMAL = moto_ruota(mat3(MODEL_MATRIX) * BINORMAL, asse, ang) * mat3(MODEL_MATRIX) / s2;
		mondo = nuovo;
	}
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
	COLOR = vec4(1.0);
}

void fragment() {
	vec3 alb = colore.rgb * texture(tex_colore, UV).rgb;
	float ruv = dot(texture(tex_ruvido, UV), canale_ruvido) * ruvidita;
	float met = dot(texture(tex_metallo, UV), canale_metallo) * metallicita;
	float spec = specolare;
	float ao = 1.0;
	vec3 emi = vec3(0.0);
	float fn = forza_normali;
	vec3 q = v_loc + v_seme * 7.0;
	vec4 n1 = texture(rumore, q * 0.21);
	vec4 n2 = texture(rumore, q * 0.83);
	vec4 n3 = texture(rumore, q * 2.1);
	float brace = 1.0 - smoothstep(0.7, 3.2, v_eta);
	float tremolio = 0.6 + 0.8 * texture(rumore, q * 1.3 + vec3(0.0, -v_eta * 0.4, -v_eta * 0.9)).b;

	float bordo = min(v_bordo.x, min(v_bordo.y, v_bordo.z));    // metri dal bordo strappato
	// lamiera sfrangiata: il bordo perde denti irregolari
	if (bordo < 0.14 && bordo < (n3.g - 0.36) * 0.26 + (n2.b - 0.45) * 0.1) { discard; }

	// annerito dallo scoppio: chiazze di fuliggine morbide, più fitte vicino al bordo
	float fumo = smoothstep(0.34, 0.68, n1.r * 0.65 + n2.g * 0.35 + (1.0 - smoothstep(0.0, 0.8, bordo)) * 0.14);
	alb = mix(alb, alb * 0.14 + vec3(0.004), fumo * 0.88);
	ruv = mix(ruv, 0.82, fumo);
	met *= 1.0 - fumo * 0.75;

	// bordo: carbone, un filo di lamiera nuda, poca brace
	float d = bordo + (n2.b - 0.5) * 0.22 + (n3.b - 0.5) * 0.08;
	float carbone = 1.0 - smoothstep(0.08, 0.3, d);
	alb = mix(alb, vec3(0.008, 0.007, 0.006), carbone * 0.88);
	ruv = mix(ruv, 0.85, carbone);
	met *= 1.0 - carbone;
	float labbro = (1.0 - smoothstep(0.09, 0.14, d)) * smoothstep(0.46, 0.66, n2.a * 0.6 + n3.r * 0.4);
	alb = mix(alb, vec3(0.28, 0.29, 0.3) * (0.5 + n3.a), labbro);
	met = mix(met, 0.85, labbro);
	ruv = mix(ruv, 0.45, labbro);
	float accese = (1.0 - smoothstep(0.1, 0.27, d)) * smoothstep(0.5, 0.66, n2.r * 0.45 + n3.g * 0.55) * (1.0 - labbro);
	emi += mix(vec3(0.6, 0.035, 0.0), vec3(1.0, 0.24, 0.012), smoothstep(0.35, 0.75, n3.r)) * accese * brace * tremolio * 2.4;

	if (!FRONT_FACING) {
		// dentro: nero di fumo, ordinate e correntini appena accennati, brace
		float ordinate = 1.0 - smoothstep(0.022, 0.045, abs(fract(v_loc.z / 0.52) - 0.5) * 0.52);
		float correntini = 1.0 - smoothstep(0.008, 0.024, abs(fract((v_loc.x + v_loc.y * 0.7) / 0.37) - 0.5) * 0.37);
		float telaio = max(ordinate, correntini * 0.5);
		alb = mix(vec3(0.006, 0.0055, 0.005) + vec3(0.012, 0.011, 0.009) * n2.g, vec3(0.04, 0.037, 0.026), telaio * (0.3 + n2.r));
		met = 0.2 * telaio;
		ruv = 0.75;
		spec = 0.1;
		ao = 0.45 + 0.35 * telaio;
		fn = 0.0;
		float fuoco = (1.0 - smoothstep(0.02, 0.4, d)) * smoothstep(0.62, 0.8, n2.r * 0.5 + n3.b * 0.5);
		emi = vec3(0.9, 0.12, 0.006) * fuoco * brace * tremolio * 1.6;
	}
	ALBEDO = alb;
	ROUGHNESS = clamp(ruv, 0.0, 1.0);
	METALLIC = met;
	SPECULAR = spec;
	AO = ao;
	EMISSION = emi;
	NORMAL_MAP = texture(tex_normali, UV).rgb;
	NORMAL_MAP_DEPTH = fn;
	FOG = v_aria;
}
