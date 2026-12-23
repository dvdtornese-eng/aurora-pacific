shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
// Aurora Pacific 3D: il rovescio sotto una nuvola grossa, visto da lontano, da vicino e da dentro (vedi rovesci.gd).
// La maglia è un cilindro che copre soltanto: quanta pioggia c'è lungo lo sguardo si calcola, così i bordi sono sfumati e non c'è
// un muro da attraversare. MODEL_MATRIX sono numeri grezzi, in coordinate VERE:
//   colonna 0 = centro sul mare (x, z) e raggio · 1 = altezza, quanto è fitta, raggio della nuvola · 2 = quanto pende (x, z per metro) e
//   seme · 3 = 1 se chi guarda è dentro
#include "res://comune/aria.gdshaderinc"

const float FITTA = 0.0030;            // quanta luce ferma un metro di pioggia nel cuore

uniform float dentro = 0.0;            // 0 fuori, 1 nel cuore: da dentro ha il colore della foschia

varying vec3 punto;                    // sulla maglia (scena)
varying flat vec4 forma;               // centro (scena), raggio, altezza
varying flat vec4 modo;                // quanto è fitta, raggio della nuvola, seme, 1 = la camera è dentro
varying flat vec2 pende;
varying float faccia;                  // 0 la parete, 1 il coperchio, 2 il fondo

void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, c = MODEL_MATRIX[2].xyz;
	forma = vec4(a.xy - origine.xz, a.z, b.x);
	modo = vec4(b.y, b.z, c.z, MODEL_MATRIX[3].x);
	pende = c.xy;
	faccia = UV.x;
	float y = max(VERTEX.y * b.x, 5.0);          // il fondo sta appena sopra le onde: così la pioggia copre anche il mare
	// il cilindro ha pochi lati: un po' più largo, perché ci stia dentro tutto il cerchio
	punto = vec3(forma.x + VERTEX.x * a.z * 1.03 + pende.x * y, y, forma.y + VERTEX.z * a.z * 1.03 + pende.y * y);
	VERTEX = (VIEW_MATRIX * vec4(punto, 1.0)).xyz;
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
			dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec3 occhio = CAMERA_POSITION_WORLD, dir = normalize(punto - occhio);
	// la parete vicina (o il coperchio, per chi sta sopra)
	bool davanti = faccia < 0.5 ? dot(punto.xz - forma.xy - pende * punto.y, dir.xz - pende * dir.y) < 0.0 : (faccia < 1.5 && occhio.y > forma.w);
	float a = 0.0;
	vec3 tinta = vec3(0.0);
	if (davanti != (modo.w > 0.5)) {              // da fuori si disegna la parete vicina, da dentro quella lontana
		// raddrizzato (la pioggia che pende torna un cilindro dritto), lo sguardo resta una retta
		vec2 o = occhio.xz - forma.xy - pende * occhio.y, d = dir.xz - pende * dir.y;
		float R = forma.z, aa = max(dot(d, d), 1e-5), bb = dot(o, d), oo = dot(o, o);
		float disc = bb * bb - aa * (oo - R * R);
		if (disc > 0.0) {
			float t0 = max((-bb - sqrt(disc)) / aa, 0.0), t1 = (-bb + sqrt(disc)) / aa;
			float giu = abs(dir.y) < 1e-4 ? 1e-4 : dir.y;
			float ya = -occhio.y / giu, yb = (forma.w - occhio.y) / giu;
			t0 = max(t0, min(ya, yb));
			t1 = min(t1, max(ya, yb));
			if (t1 > t0) {
				// la pioggia è fitta nel cuore e si dirada verso il bordo (1 - r²/R²): somma esatta lungo il tratto
				float strada = (t1 - t0) - (aa * (t1 * t1 * t1 - t0 * t0 * t0) / 3.0 + bb * (t1 * t1 - t0 * t0) + oo * (t1 - t0)) / (R * R);
				float medio = 0.5 * (t0 + t1);
				float y = occhio.y + dir.y * medio;
				// le righe: stanno ferme sulla parete di fondo e scendono
				vec2 fondo = (o + d * t1) / R;
				float largo = grana(fondo * 3.5 + modo.z * 17.0 + tempo_mondo * 0.02), fili = grana(fondo * 13.0 + modo.z * 5.0);
				float scende = grana(vec2(grana(fondo * 9.0) * 40.0, punto.y * 0.006 + tempo_mondo * 0.30));
				float righe = mix(0.95, 0.45 + 0.75 * largo + 0.35 * fili * (0.4 + scende), smoothstep(0.55, 0.95, length(fondo)));      // si vedono sulla parete, non guardando in giù
				// di quanto lo sguardo passa a lato dell'asse (-1..1): orli sfrangiati e cima a ciuffi, se no la colonna è un rettangolo
				float fianco = (o.x * d.y - o.y * d.x) / (sqrt(aa) * R);
				float frangia = grana(vec2(fianco * 2.3 + modo.z * 7.0, y * 0.0018 + modo.z)) * 0.65
						+ grana(vec2(fianco * 7.0, y * 0.004 - tempo_mondo * 0.05)) * 0.35;
				float orli = modo.w > 0.5 ? 1.0 : smoothstep(1.0, 0.10, abs(fianco) + (frangia - 0.5) * 0.9);
				float cima = y / forma.w + (grana(vec2(fianco * 3.5 + modo.z * 3.0, modo.z * 11.0)) - 0.5) * 0.6;
				float quota = 1.0 - smoothstep(0.40, 1.0, cima);                        // in alto si perde nella nuvola
				if (occhio.y > forma.w && dir.y < 0.0) {
					// da sopra, la sua nuvola lo copre
					vec2 q = o + d * ((forma.w - occhio.y) / dir.y);
					quota *= smoothstep(modo.y * 0.75, modo.y * 1.05, length(q));
				}
				a = 1.0 - exp(-FITTA * modo.x * max(strada, 0.0) * mix(righe, 1.0, dentro * 0.7));
				a *= quota * orli;
				vec3 cielo = cielo_colore(normalize(vec3(dir.x, max(dir.y, 0.03), dir.z)));
				float grigio = dot(cielo, vec3(0.25, 0.60, 0.15));
				// controluce di una nuvola piena d'acqua: più scuro del cielo dietro e quasi senza colore
				tinta = mix(mix(vec3(grigio), cielo, 0.35) * mix(0.36, 0.52, scende * fili), mix(vec3(grigio), cielo, 0.30) * mix(0.90, 0.82 + 0.14 * scende * largo, smoothstep(0.55, 0.95, length(fondo))), dentro);
				tinta *= 1.0 + 0.45 * (1.0 - dentro) * exp(-max(y, 0.0) / 45.0);            // gli spruzzi dove batte sul mare
				// col sole alle spalle, l'arcobaleno: un cerchio a 42 gradi dal punto opposto al sole
				float arco = (acos(clamp(dot(dir, -sole_dir), -1.0, 1.0)) - 0.700) / 0.036;
				vec3 iride = clamp(1.0 - abs(vec3(arco) - vec3(0.80, 0.50, 0.18)) * vec3(3.2, 3.6, 3.6), 0.0, 1.0);
				tinta += iride * sole_colore * 0.058 * (1.0 - buio) * (1.0 - dentro) * smoothstep(0.1, 0.6, a);
				vec4 aria = aria_verso(occhio + dir * t0, occhio);
				tinta = mix(tinta, aria.rgb, aria.a);
			}
		}
	}
	ALBEDO = al_motore(tinta);
	ALPHA = clamp(a, 0.0, 0.97);
}
