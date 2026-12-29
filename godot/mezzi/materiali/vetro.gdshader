shader_type spatial;
// Il vetro dei tettucci: quasi invisibile di fronte, riflette il cielo di taglio e lancia il lampo del sole. Non getta ombra e non
// scrive la profondità. I riflessi si calcolano qui, dal cielo di aria.gdshaderinc: con l'alfa premoltiplicata di Godot lo
// shader non si compila sul renderer dei telefoni (4.8, 22/12/2026).
// Da dentro si vede solo con «dentro» = 1 (l'aereo di chi gioca visto dalla cabina, mezzi/viste/abitacolo.gd): due riflessi lunghi
// appena accennati e i graffi che si accendono contro sole.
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

varying vec4 v_aria;
varying vec3 v_posto;
varying vec3 v_maglia;

void vertex() {
	v_maglia = VERTEX;
	v_posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_aria = aria_verso(v_posto, CAMERA_POSITION_WORLD);
}

void fragment() {
	if (!FRONT_FACING) {
		if (dentro < 0.5) {
			discard;
		}
		vec3 verso = normalize(v_posto - CAMERA_POSITION_WORLD);
		// le fasce stanno sul vetro e scorrono quando l'aereo gira
		float s = v_maglia.x * 3.1 + v_maglia.y * 4.3 + verso.y * 1.6 + verso.x * 0.9;
		float fascia = pow(0.5 + 0.5 * sin(s * 2.3), 18.0) + 0.6 * pow(0.5 + 0.5 * sin(s * 5.1 + 1.7), 40.0);
		float contro = pow(max(dot(verso, sole_dir), 0.0), 24.0);
		float riga = v_maglia.x * 47.0 + v_maglia.y * 19.0 + sin(v_maglia.y * 31.0 + v_maglia.z * 17.0) * 0.8;
		float graffio = smoothstep(0.05, 0.0, abs(fract(riga) - 0.5)) * step(0.55, fract(sin(floor(riga) * 91.7) * 437.5));
		float a = clamp(0.022 + 0.11 * fascia + contro * (0.06 + 0.34 * graffio), 0.0, 0.45);
		vec3 luce = mix(cielo_colore(vec3(0.0, 1.0, 0.0)) * 1.5 + sole_colore * 0.10, sole_colore * 1.4, contro) * a;
#ifdef NEL_BROWSER
		vec4 esce = uscita_mista(luce, a, cielo_colore(vec3(verso.x, abs(verso.y), verso.z)));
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
		float copre = clamp(velo + taglio, 0.0, 0.85);
		// il colore si divide per quanto copre: l'alfa di Godot lo rimoltiplica
		vec3 luce = da_foto(tinta) * sole_colore * velo * 0.35 + cielo_colore(vec3(riflesso.x, abs(riflesso.y), riflesso.z)) * taglio + sole_colore * sole;
		float a = clamp(max(copre, sole * 0.5), 0.0, 0.95);
#ifdef NEL_BROWSER
		// dietro c'è l'abitacolo: scuro
		vec4 esce = uscita_mista(mix(luce, v_aria.rgb * a, v_aria.a), a, v_aria.rgb * 0.12);
		ALBEDO = esce.rgb;
		ALPHA = esce.a;
#else
		ALBEDO = luce / max(a, 0.02);
		ALPHA = a;
		FOG = v_aria;
#endif
	}
}
