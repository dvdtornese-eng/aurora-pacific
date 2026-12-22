// L'orizzonte vero. La gonna del mare, oltre MARE_PIEGA, si alza piano fino a finire alla depressione
// sqrt(2 · quota / raggio) della Terra tonda (2,1 gradi da 4.300 m). La terra lontana si alza della stessa misura
// (`terra_alzata`): se resta piatta, da alta quota il mare le passa sopra e oltre 17 km si vede solo acqua.
// Gemella di MagliaMare.depressione_disegnata() e MagliaMare.alzata()
const float RAGGIO_TERRA = 6360000.0;
const float MARE_PIEGA = 16000.0;
const float MARE_FINE = 52000.0;
const float QUOTA_PIEGA = 100.0;     // sotto questa quota della camera non si piega niente

// x = depressione vera da cui si comincia ad alzare, y = di quanto si stringono le depressioni più piccole
vec2 mare_piegato(float quota) {
	float inizio = atan(quota, MARE_PIEGA);
	float fine = atan(quota, MARE_FINE);
	float meta = mix(fine, sqrt(2.0 * quota / RAGGIO_TERRA), smoothstep(100.0, 400.0, quota));
	return vec2(inizio, (inizio - meta) / max(inizio - fine, 1e-6));
}

// la quota a cui disegnare un punto della terra (nella scena) perché resti alto uguale sopra il mare che gli sta attorno.
// Oltre MARE_FINE il mare non c'è più: la pianura si ferma sulla riga dell'orizzonte e sporgono solo i monti
float terra_alzata(vec3 punto, vec3 occhio) {
	float piano = length(punto.xz - occhio.xz);
	if (piano < MARE_PIEGA || occhio.y < QUOTA_PIEGA) {
		return punto.y;
	}
	vec2 piega = mare_piegato(occhio.y);
	float mare = atan(occhio.y, piano);
	float disegnato = piega.x - (piega.x - max(mare, atan(occhio.y, MARE_FINE))) * piega.y;
	return occhio.y - piano * tan(atan(occhio.y - punto.y, piano) + disegnato - mare);
}

// quanto l'aria deve coprire almeno la terra a questa distanza: la pianura all'orizzonte è il cielo, i monti restano
float terra_coperta(vec3 punto, vec3 occhio) {
	return smoothstep(26000.0, MARE_FINE, length(punto - occhio)) * (1.0 - smoothstep(500.0, 2200.0, punto.y));
}
