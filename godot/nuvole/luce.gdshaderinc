// La luce delle nuvole, una sola per la marcia (volume/componi.gdshader) e per i cartelli dei telefoni
// (sagome/sagoma.gdshader): stessi colori, stesso aspetto. Si include dopo comune/aria.gdshaderinc.
// Il lato al sole è un bianco caldo; l'ombra e la base prendono solo la luce del cielo, azzurro-grigia, mai marrone.
// prove/mondo/prova_nuvole.gd legge queste costanti e controlla il rapporto fra sole e ombra.
#ifndef NUVOLE_LUCE_INCLUSA
#define NUVOLE_LUCE_INCLUSA

const float NUV_SOLE = 1.14;                       // quanto del sole torna all'occhio da una faccia piena al sole
const float NUV_BIANCO = 0.10;                     // il colore del sole avvicinato al bianco (le nuvole rimandano tutto)
const vec2 NUV_CIELO = vec2(0.32, 0.30);           // luce del cielo rispetto al sole: con il sole basso, con il sole alto
const float NUV_AZZURRO = 0.45;                    // quanto l'ombra prende il colore dello zenit
const float NUV_FONDO = 0.06;                      // sole che arriva comunque nel punto più coperto
const float NUV_AVANTI = 1.6;                      // l'orlo d'argento guardando verso il sole
const float NUV_ROVESCIO = 0.24;                   // sole sul fianco voltato dall'altra parte, a grandi masse
const vec3 NUV_PESI = vec3(0.2126, 0.7152, 0.0722);

// il colore del sole sulle nuvole
vec3 nuvola_sole() {
	vec3 bianco = dot(sole_colore, NUV_PESI) * vec3(1.05, 1.0, 0.93);
	return mix(sole_colore, bianco, NUV_BIANCO) * NUV_SOLE * mix(1.0, 0.25, tempesta);
}

// la luce del cielo: sulla cima (dall'alto) e sul piede (dal mare)
void nuvola_cielo(out vec3 cima, out vec3 piede) {
	vec3 zenit = cielo_colore(vec3(0.0, 1.0, 0.0));
	vec3 tinta = mix(vec3(1.0), zenit / max(dot(zenit, NUV_PESI), 1e-5), NUV_AZZURRO);
	// sotto il coperto la luce è grigia
	tinta = mix(tinta, vec3(0.95, 1.0, 1.07), smoothstep(0.45, 0.9, copertura));
	float livello = dot(nuvola_sole(), NUV_PESI) * mix(NUV_CIELO.x, NUV_CIELO.y, smoothstep(0.3, 0.9, sole_dir.y));
	// al crepuscolo e col temporale resta almeno la luce del cielo
	livello = max(livello, dot(luce_cielo(vec3(0.0, 1.0, 0.0)), NUV_PESI) * 1.5);
	cima = tinta * livello;
	piede = tinta * vec3(0.90, 1.02, 1.0) * livello * 0.70;
}

#endif
