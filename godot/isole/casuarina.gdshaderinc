// La casuarina: il modello dell'albero vero (una latifoglia) diventa alto, a palchi, con ciuffi di aghi pendenti. La usano la
// pianta vicina (pianta.gdshader) e chi le scatta la fotografia per quella lontana (cuoci/foto_albero.gdshader).
// Nelle foto delle piante le foglie hanno tutte la stessa tinta molto verde (rapporto verde/rosso 2,6; il legno 0,75), così la
// compressione dei telefoni non le scambia per corteccia (cuoci/foglie_e_legno.py): da lì si prende solo la luminosità.
const vec3 FOGLIA_VERA = vec3(0.80, 1.24, 0.15);         // la tinta che avevano, a luminosità 1

float quanto_foglia(vec3 foto) {
	return smoothstep(0.88, 1.40, foto.g / max(foto.r, 0.004));
}

const vec3 CASUARINA_LEGNO = vec3(1.9, 1.78, 1.6);
// metri del modello compresi nelle due fotografie: lato (e pianta, quadrata), altezza
const vec2 FOTO_LATO = vec2(12.8, 12.8);

// si stringe in punta e si spezza in palchi, diversi da albero a albero
vec3 casuarina_forma(vec3 v, vec2 posto) {
	if (v.y > 3.0) {
		float palco = sin(v.y * 2.1 + mod(posto.x * 0.7 + posto.y * 0.9, TAU));
		v.xz *= mix(1.05, 0.45, smoothstep(5.0, 11.0, v.y)) * (1.0 + 0.28 * palco);
		v.y *= 1.0 + 0.10 * smoothstep(5.0, 11.0, v.y);
	}
	return v;
}

// strisce sottili, diverse da colonna a colonna. Lontano, quando sono più fini del pixel, resta il ritaglio normale
float casuarina_aghi(vec2 uv) {
	float colonna = uv.x * 190.0 + sin(uv.y * 37.0) * 0.8;
	float ago = step(0.42, fract(sin(floor(colonna) * 91.3 + floor(uv.y * 23.0 + floor(colonna) * 0.37) * 17.7) * 43758.5));
	return mix(ago, 1.0, smoothstep(0.35, 1.1, fwidth(colonna)));
}
