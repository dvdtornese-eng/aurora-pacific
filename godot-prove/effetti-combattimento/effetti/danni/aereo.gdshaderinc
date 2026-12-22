// Il materiale degli aerei: rifà il materiale del .glb (colore, normali, ruvidità, metallo) e sopra ci disegna i danni.
// Lo includono aereo.gdshader (facce dietro nascoste), aereo_due_facce.gdshader e aereo_taglio.gdshader (#define TAGLIO).
// Un aereo mai colpito ha riga = -1: salta tutto e costa quanto un materiale normale.
#include "res://comune/aria.gdshaderinc"
#include "res://effetti/danni/danni.gdshaderinc"
#ifdef TAGLIO
#include "res://effetti/rottami/moto.gdshaderinc"
#endif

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
uniform mat4 aereo_da_maglia;      // vertici della maglia -> riferimento dell'aereo (metri, prua verso -Z, destra +X)
uniform mat3 maglia_da_aereo;      // il contrario, solo rotazione (per girare le normali piegate)

instance uniform int riga : instance_index(0) = -1;      // riga della tessitura dei danni; -1 = mai colpito
#ifdef TAGLIO
instance uniform int tagli : instance_index(1) = 0;      // bit dei tagli: 1 motore, 2 ala sinistra, 4 ala destra, 8 coda
instance uniform int pezzo : instance_index(2) = 0;      // 0 = l'aereo; altrimenti il bit del pezzo che vola
instance uniform float t_taglio : instance_index(3) = -1000.0;
instance uniform vec3 v0 : instance_index(4) = vec3(0.0);        // partenza del pezzo (mondo, m/s)
instance uniform vec4 giro : instance_index(5) = vec4(0.0, 0.0, 1.0, 0.0);   // asse (mondo) e velocità di rotazione
instance uniform vec3 perno : instance_index(6) = vec3(0.0);     // centro del pezzo, riferimento dell'aereo
uniform vec4 taglio = vec4(-3.0, 2.4, 2.3, 0.1);         // z del motore, |x| delle ali, z della coda, inclinazione ali
#endif

varying vec3 v_p;          // punto nel riferimento dell'aereo
varying vec3 v_vista;      // dal punto alla camera, stesso riferimento
varying vec4 v_aria;

void vertex() {
	v_p = (aereo_da_maglia * vec4(VERTEX, 1.0)).xyz;
	float s2 = dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	vec3 cam = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) / s2;
	v_vista = (aereo_da_maglia * vec4(cam, 1.0)).xyz - v_p;
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef TAGLIO
	if (pezzo != 0) {
		// il pezzo staccato: gira attorno al suo centro, rallenta e cade (tutto dal tempo)
		float t = max(tempo_mondo - t_taglio, 0.0);
		mat4 maglia_da = inverse(aereo_da_maglia);
		vec3 centro = (MODEL_MATRIX * (maglia_da * vec4(perno, 1.0))).xyz;
		float ang = moto_angolo(giro.w, t);
		vec3 nuovo = centro + moto_spostamento(v0, 0.35, t) + moto_ruota(mondo - centro, giro.xyz, ang);
		VERTEX += (nuovo - mondo) * mat3(MODEL_MATRIX) / s2;
		NORMAL = moto_ruota(mat3(MODEL_MATRIX) * NORMAL, giro.xyz, ang) * mat3(MODEL_MATRIX) / s2;
		TANGENT = moto_ruota(mat3(MODEL_MATRIX) * TANGENT, giro.xyz, ang) * mat3(MODEL_MATRIX) / s2;
		BINORMAL = moto_ruota(mat3(MODEL_MATRIX) * BINORMAL, giro.xyz, ang) * mat3(MODEL_MATRIX) / s2;
		mondo = nuovo;
	}
#endif
	v_aria = aria_verso(mondo, CAMERA_POSITION_WORLD);
}

#ifdef TAGLIO
// quanto il punto sta DENTRO la parte che il taglio porta via (> 0), senza lo strappo
float regione(int quale, vec3 p) {
	if (quale == 1) { return taglio.x - p.z; }
	if (quale == 2) { return min(-p.x - taglio.y - p.z * taglio.w, taglio.z - p.z); }
	if (quale == 4) { return min(p.x - taglio.y - p.z * taglio.w, taglio.z - p.z); }
	return p.z - taglio.z;
}
#endif

void fragment() {
	vec3 alb = colore.rgb * texture(tex_colore, UV).rgb;
	float ruv = dot(texture(tex_ruvido, UV), canale_ruvido) * ruvidita;
	float met = dot(texture(tex_metallo, UV), canale_metallo) * metallicita;
	float spec = specolare;
	float ao = 1.0;
	vec3 emi = vec3(0.0);
	vec3 piega = vec3(0.0);      // di quanto si piega la normale, riferimento dell'aereo
	float fn = forza_normali;
	float passo = length(fwidth(v_p));   // metri coperti da un pixel
#ifdef TAGLIO
	float bordo = 100.0;         // metri dal taglio più vicino
	bool tagliato = tagli != 0;
	if (tagliato) {
		vec4 nt = textureLod(rumore, v_p * 0.23, 0.0);
		vec4 nt2 = textureLod(rumore, v_p * 0.9, 0.0);
		float strappo = (nt.g - 0.5) * 0.85 + (nt.b - 0.5) * 0.3 + (nt2.b - 0.5) * 0.14;
		if (pezzo != 0) {
			float d = regione(pezzo, v_p) + strappo;
			if (d <= 0.0) { discard; }
			bordo = d;
		} else {
			float d = -100.0;
			for (int b = 1; b <= 8; b *= 2) {
				if ((tagli & b) != 0) { d = max(d, regione(b, v_p) + strappo); }
			}
			if (d > 0.0) { discard; }
			bordo = -d;
		}
	}
#endif
	bool colpito = riga >= 0;
	if (colpito) {
		vec3 ng = normalize(cross(dFdy(v_p), dFdx(v_p)) + vec3(1e-9));
		if (dot(ng, v_vista) < 0.0) { ng = -ng; }
		danni(riga, v_p, ng, normalize(v_vista), passo, tempo_mondo, alb, ruv, met, spec, ao, emi, piega, fn);
	}
#ifdef TAGLIO
	if (tagliato) {
		float eta = tempo_mondo - t_taglio;
		float brace = 1.0 - smoothstep(1.5, 7.0, eta);
		vec4 n1 = textureLod(rumore, v_p * 1.7, lod_di(passo, 1.7));
		vec4 n2 = textureLod(rumore, v_p * 0.55, lod_di(passo, 0.55));
		if (bordo < 0.9) {
			float fumo = 1.0 - smoothstep(0.1, 0.75, bordo + (n2.g - 0.5) * 0.7);
			alb = mix(alb, alb * 0.1 + vec3(0.004), fumo * 0.92);
			ruv = mix(ruv, 0.85, fumo);
			met *= 1.0 - fumo * 0.85;
			// labbro di lamiera nuda, strappata, piegata
			float labbro = 1.0 - smoothstep(0.03, 0.05 + 0.14 * smoothstep(0.45, 0.75, n1.b), bordo);
			alb = mix(alb, vec3(0.45, 0.46, 0.47) * (0.55 + 0.9 * n1.a), labbro);
			met = mix(met, 0.9, labbro);
			ruv = mix(ruv, 0.36, labbro);
			piega += (n1.rgb - 0.5) * 2.2 * (1.0 - smoothstep(0.02, 0.3, bordo));
			float accese = (1.0 - smoothstep(0.02, 0.16, bordo)) * smoothstep(0.52, 0.74, n1.g + (n1.a - 0.5) * 0.3);
			emi += mix(vec3(0.65, 0.04, 0.0), vec3(1.0, 0.27, 0.015), n1.r) * accese * brace * 2.6;
		}
		if (!FRONT_FACING) {
			// l'interno: ordinate e correntini appena visibili, nero di fumo, brace vicino allo strappo
			float ordinate = 1.0 - smoothstep(0.035, 0.035 + passo * 3.0, abs(fract(v_p.z / 0.42) - 0.5) * 0.42);
			float correntini = 1.0 - smoothstep(0.012, 0.012 + passo * 3.0, abs(fract((v_p.x + v_p.y * 0.7) / 0.26) - 0.5) * 0.26);
			float telaio = max(ordinate, correntini * 0.8);
			alb = mix(vec3(0.007, 0.0065, 0.006), vec3(0.075, 0.07, 0.05), telaio * (0.4 + n2.b));
			alb *= 0.35 + 0.65 * smoothstep(0.0, 0.5, bordo);
			met = 0.2 * telaio;
			ruv = 0.75;
			spec = 0.1;
			ao = 0.45 + 0.4 * telaio;
			fn = 0.0;
			piega = vec3(0.0);
			float fuoco = (1.0 - smoothstep(0.0, 0.55, bordo)) * smoothstep(0.55, 0.8, n1.r * 0.5 + n1.b * 0.5);
			emi = vec3(0.9, 0.12, 0.006) * fuoco * brace * 1.8;
		}
	}
#endif
	ALBEDO = alb;
	ROUGHNESS = clamp(ruv, 0.0, 1.0);
	METALLIC = met;
	SPECULAR = spec;
	AO = ao;
	EMISSION = emi;
	NORMAL_MAP = texture(tex_normali, UV).rgb;
	NORMAL_MAP_DEPTH = fn;
	if (dot(piega, piega) > 1e-6) {
		vec3 giu = (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * (maglia_da_aereo * piega), 0.0)).xyz;
		NORMAL = normalize(NORMAL + normalize(giu) * min(length(piega), 2.5));
	}
	FOG = v_aria;
}
