// La striscia dell'alba (strumenti/interfaccia/alba/unisci.py): da una direzione al suo punto nell'immagine. Il mezzo è il sole.
// Quanto cielo copre, in gradi: gli stessi numeri di unisci.py.
const float ALBA_MEZZA = 116.0;
const float ALBA_GIU = -9.0;
const float ALBA_ALTO = 45.0;
const float ALBA_STRINGE = 1.45;        // si vede più cielo di quello vero: le nuvole alte entrano nel portone

vec2 alba_uv(vec3 d, vec3 sole) {
	float a = degrees(atan(sole.x * d.z - sole.z * d.x, sole.x * d.x + sole.z * d.z)) * ALBA_STRINGE;       // in senso orario visto dall'alto
	float e = degrees(asin(clamp(d.y, -1.0, 1.0))) * ALBA_STRINGE;
	return clamp(vec2(0.5 + a / (ALBA_MEZZA * 2.0), (ALBA_ALTO - e) / (ALBA_ALTO - ALBA_GIU)), vec2(0.002, 0.004), vec2(0.998, 0.996));
}
