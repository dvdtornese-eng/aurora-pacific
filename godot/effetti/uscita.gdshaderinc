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

// da luce lineare a come si vede sullo schermo (ACES, bianco a 6, più sRGB): misurata il 22/12, è 9,6 · luce^1,25
vec3 uscita_schermo(vec3 luce) {
	vec3 x = 9.6 * luce * sqrt(sqrt(luce));
	return x / (1.0 + x);
}

// `c` colore lineare già moltiplicato per la copertura `a`, `fondo` il colore di ciò che sta dietro.
// Rende il colore pieno per ALBEDO e la copertura per ALPHA: mischiati sullo schermo danno la somma che negli altri renderer si fa in luce.
// La strada esatta è giusta per uno strato solo ma lascia nel colore un po' del fondo: otto sbuffi di fumo nero uno sull'altro
// diventavano viola col cielo dietro. Quella col colore proprio è giusta per tanti strati. Si va dalla prima (luce pura, veli) alla
// seconda (corpi che coprono); misurato su 8 corpi, 4 fondi, da 1 a 8 strati: errore medio 0,02, senza salti di tinta
vec4 uscita_mista(vec3 c, float a, vec3 fondo) {
	const float PIENA = 0.985;
	// l'esposizione che cielo.gd dà alla scena: di notte e in tempesta la curva parte da valori più alti
	float posa = mix(1.0, 1.95, buio) * mix(1.0, 1.3, tempesta);
	c = max(c, vec3(0.0)) * posa;
	fondo = max(fondo, vec3(1e-4)) * posa;
	vec3 prima = uscita_schermo(fondo), cambia = uscita_schermo(c + (1.0 - a) * fondo) - prima;
	// il colore proprio. La luce pura (copertura zero) viene il più accesa possibile e copre appena: con il suo colore vero, fioco,
	// l'alone di uno scoppio spegnerebbe il cuore che ha dietro
	vec3 proprio = min(uscita_schermo(c / max(a, 0.002)), vec3(PIENA)), passo = proprio - prima, peso = passo * passo + 0.002;
	// strada esatta: copre quel che chiede il canale più esigente, mai così poco che il colore pieno passi il bianco o il nero
	vec3 quote = max((cambia * passo + a * 0.002) / peso, max(cambia / max(PIENA - prima, vec3(0.05)), -cambia / prima));
	float esatta = clamp(max(max(quote.r, quote.g), quote.b), 1e-3, 1.0);
	vec3 col_fondo = clamp(prima + cambia / esatta, vec3(0.0), vec3(PIENA));
	// strada del colore proprio: la copertura che sbaglia meno sui tre canali insieme
	float propria = clamp((dot(cambia, passo) + a * 0.002) / (dot(passo, passo) + 0.002), 1e-3, 1.0);
	float corpo = clamp(2.0 * a / (a + max(max(c.r, c.g), c.b) + 1e-6), 0.0, 1.0) * min(a / 0.3, 1.0);
	float copre = mix(esatta, propria, corpo);
	vec3 pieno = mix(col_fondo * esatta, proprio * propria, corpo) / copre;
	// la curva al contrario, direttamente nel sRGB che il motore vuole
	pieno = pow(pieno / (1.0 - pieno) / 9.6, vec3(1.0 / 3.0)) * pow(posa, -1.0 / 2.4);
	return vec4(max(1.055 * pieno - 0.055, vec3(0.0)), copre);
}

#endif
