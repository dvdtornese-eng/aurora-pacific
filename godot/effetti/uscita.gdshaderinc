// L'ultimo passo degli effetti trasparenti nel browser (renderer Compatibility). Le conversioni di colore sono quelle di
// comune/colore.gdshaderinc (`al_motore`, `NEL_BROWSER`), che arriva con aria.gdshaderinc.
// Lì la curva dello schermo (ACES) sta già in ogni materiale e le trasparenze si sommano DOPO: un colore moltiplicato per la copertura
// uscirebbe nero, slavato o con gli orli rossi e viola (la curva taglia i valori piccoli, canale per canale). Quindi nel browser questi
// materiali sono tutti `blend_mix`: ALBEDO è il colore pieno e qui si sceglie quanto copre, in modo che si veda quello che si vede con
// gli altri renderer. Confronto: docs/godot/g1/effetti/LEGGIMI.md, «Nel browser».
#ifndef USCITA_INCLUSA
#define USCITA_INCLUSA

// quanto è chiaro quello che sta dietro, rispetto all'aria in quella direzione: cielo pieno sopra l'orizzonte; il mare si scurisce
// quanto più lo si guarda dall'alto (misurato sulle foto: metà a 6 gradi, un decimo a 25)
float uscita_dietro(float altezza) {
	return max(exp(min(altezza, 0.0) * 5.5), 0.08);
}

// da luce lineare a come si vede sullo schermo (ACES, bianco a 6, più sRGB): misurata il 22/12 e approssimata
vec3 uscita_schermo(vec3 luce) {
	vec3 x = 9.6 * pow(max(luce, vec3(1e-5)), vec3(1.25));
	return x / (1.0 + x);
}

// il contrario
vec3 uscita_luce(vec3 visto) {
	return pow(visto / (1.0 - visto) / 9.6, vec3(0.8));
}

// `c` colore lineare già moltiplicato per la copertura `a`, `fondo` il colore di ciò che sta dietro.
// Rende il colore pieno per ALBEDO e la copertura per ALPHA
vec4 uscita_mista(vec3 c, float a, vec3 fondo) {
	// l'esposizione che cielo.gd dà alla scena: di notte e in tempesta la curva parte da valori più alti
	float posa = mix(1.0, 1.95, buio) * mix(1.0, 1.3, tempesta);
	c *= posa;
	fondo *= posa;
	float luce = max(c.r, max(c.g, c.b)), dietro = dot(fondo, vec3(0.3, 0.5, 0.2));
	// chi copre: se è più chiaro del fondo copre di più; il fumo scuro contro il cielo un po' meno, perché sullo schermo il nero pesa di più
	float copre = max(a, luce / (luce + dietro + 0.12));
	vec3 pieno = (c + (copre - a) * fondo) / max(copre, 1e-3);
	copre = pow(copre, 1.0 + 0.7 * clamp(1.0 - luce / max(a * dietro, 1e-4), 0.0, 1.0));
	// la luce pura, molto più forte di quanto copre, deve sommarsi: si copre il meno possibile con il colore più acceso che, su questo
	// fondo, dà lo stesso risultato. Con il suo colore vero, fioco, l'alone di uno scoppio spegnerebbe il cuore che ha dietro
	float pura = smoothstep(1.2, 3.0, luce / max(a, 1e-3));
	if (pura > 0.0) {
		const float PIENA = 0.985;
		vec3 prima = uscita_schermo(fondo), dopo = uscita_schermo(c + (1.0 - a) * fondo);
		vec3 serve = (dopo - prima) / max(PIENA - prima, vec3(0.05));
		float somma = clamp(max(max(serve.r, serve.g), max(serve.b, a)), 1e-3, 1.0);
		pieno = mix(pieno, uscita_luce(clamp((dopo - (1.0 - somma) * prima) / somma, vec3(0.0), vec3(PIENA))), pura);
		copre = mix(copre, somma, pura);
	}
	return vec4(al_motore(pieno / posa), copre);
}

#endif
