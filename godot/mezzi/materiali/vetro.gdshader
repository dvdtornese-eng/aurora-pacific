shader_type spatial;
// Il vetro dei tettucci: quasi invisibile di fronte, riflette il cielo di taglio e lancia il lampo del sole. Non getta ombra e non
// scrive la profondità. I riflessi si calcolano qui, dal cielo di aria.gdshaderinc: con l'alfa premoltiplicata di Godot lo
// shader non si compila sul renderer dei telefoni (4.8, 22/12/2026).
// Da dentro si vede solo con «dentro» = 1 (l'aereo di chi gioca visto dalla cabina, mezzi/viste/abitacolo.gd): due riflessi lunghi
// appena accennati. Il sole in faccia lo fa cielo/abbaglio.gd: qui niente righe e quasi niente in più contro sole, se no i
// pannelli, anche sovrapposti, si staccano a rettangoli.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded, fog_disabled;     // la trasparenza nel browser: vedi effetti/uscita.gdshaderinc
#else
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded;
#endif

#include "res://comune/aria.gdshaderinc"
#include "res://effetti/uscita.gdshaderinc"

uniform vec3 tinta : source_color = vec3(0.30, 0.36, 0.38);
uniform float velo : hint_range(0.0, 1.0) = 0.06;       // polvere e graffi: quanto si vede il vetro di fronte
uniform float lampo : hint_range(0.0, 8.0) = 2.5;
uniform float dentro = 0.0;
// il muso a vetri coi suoi telai (scheda «vetro_muso», B-17E): davanti a muso_z, spicchi attorno all'asse e anelli. Spento: muso_z lontanissimo
uniform float muso_z = -1000.0;
uniform float muso_asse_y = 0.0;
uniform float muso_spicchi = 10.0;
uniform vec2 muso_anelli = vec2(0.0);
uniform float muso_velo = 0.18;
uniform vec3 telaio : source_color = vec3(0.24, 0.25, 0.19);

varying vec4 v_aria;
varying vec3 v_posto;
varying vec3 v_maglia;

void vertex() {
	v_maglia = VERTEX;
	v_posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_aria = aria_verso(v_posto, CAMERA_POSITION_WORLD);
}

void fragment() {
	float nel_muso = step(v_maglia.z, muso_z);
	float filo = 0.0;
	if (nel_muso > 0.5) {
		vec2 q = vec2(v_maglia.x, v_maglia.y - muso_asse_y);
		float spicchio = atan(q.x, q.y) / 6.28318530718 * muso_spicchi;
		float d = abs(spicchio - round(spicchio)) * 6.28318530718 / muso_spicchi * length(q);      // m dal montante più vicino
		d = min(d, min(abs(v_maglia.z - muso_anelli.x), abs(v_maglia.z - muso_anelli.y)));
		filo = 1.0 - smoothstep(0.014, 0.022, d);
	}
	if (filo > 0.5) {
		// il telaio è di metallo verniciato: pieno, anche quello dall'altra parte del muso
		vec3 luce = da_foto(telaio) * (sole_colore * 0.45 + cielo_colore(vec3(0.0, 1.0, 0.0)) * 0.55) * (FRONT_FACING ? 1.0 : 0.6);
#ifdef NEL_BROWSER
		vec4 esce = uscita_mista(gradazione(mix(luce, v_aria.rgb, v_aria.a)), 1.0, gradazione(v_aria.rgb));
		ALBEDO = esce.rgb;
		ALPHA = 0.96;
#else
		ALBEDO = luce;
		ALPHA = 0.96;
		FOG = v_aria;
#endif
	} else if (dentro > 0.5 && FRONT_FACING) {
		// da dentro le lastre rivolte al pilota (il blindovetro) non si disegnano: sopra il tettuccio si staccavano a rettangolo
		discard;
	} else if (!FRONT_FACING) {
		if (dentro < 0.5) {
			discard;
		}
		vec3 verso = normalize(v_posto - CAMERA_POSITION_WORLD);
		// le fasce stanno sul vetro e scorrono quando l'aereo gira
		float s = v_maglia.x * 3.1 + v_maglia.y * 4.3 + verso.y * 1.6 + verso.x * 0.9;
		float fascia = pow(0.5 + 0.5 * sin(s * 2.3), 18.0) + 0.6 * pow(0.5 + 0.5 * sin(s * 5.1 + 1.7), 40.0);
		float contro = pow(max(dot(verso, sole_dir), 0.0), 24.0);
		float a = 0.022 + 0.11 * fascia + 0.008 * contro;
		vec3 luce = mix(cielo_colore(vec3(0.0, 1.0, 0.0)) * 1.5 + sole_colore * 0.10, sole_colore * 1.4, contro * 0.15) * a;
#ifdef NEL_BROWSER
		vec4 esce = uscita_mista(gradazione(luce / max(a, 0.02)) * a, a, gradazione(cielo_colore(vec3(verso.x, abs(verso.y), verso.z))));
		ALBEDO = esce.rgb;
		ALPHA = esce.a;
#else
		ALBEDO = luce / a;
		ALPHA = a;
#endif
	} else {
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 sguardo = normalize(v_posto - CAMERA_POSITION_WORLD);
		vec3 riflesso = reflect(sguardo, n);
		float taglio = 0.04 + 0.96 * pow(1.0 - clamp(dot(-sguardo, n), 0.0, 1.0), 5.0);
		// il disco del sole più un alone: col solo disco (mezzo grado o poco più) sul tettuccio non lo si vedeva quasi mai
		float verso_sole = max(dot(riflesso, sole_dir), 0.0);
		float sole = (pow(verso_sole, 900.0) + 0.22 * pow(verso_sole, 60.0)) * lampo;
		float sporco = mix(velo, muso_velo, nel_muso);
		float copre = clamp(sporco + taglio, 0.0, 0.85);
		// il colore si divide per quanto copre: l'alfa di Godot lo rimoltiplica
		vec3 luce = da_foto(tinta) * sole_colore * sporco * mix(0.35, 1.0, nel_muso) + cielo_colore(vec3(riflesso.x, abs(riflesso.y), riflesso.z)) * taglio + sole_colore * sole;
		float a = clamp(max(copre, sole * 0.5), 0.0, 0.95);
#ifdef NEL_BROWSER
		// dietro c'è l'abitacolo: scuro
		vec4 esce = uscita_mista(gradazione(mix(luce / max(a, 0.02), v_aria.rgb, v_aria.a)) * a, a, gradazione(v_aria.rgb * 0.12));
		ALBEDO = esce.rgb;
		ALPHA = esce.a;
#else
		ALBEDO = luce / max(a, 0.02);
		ALPHA = a;
		FOG = v_aria;
#endif
	}
}
