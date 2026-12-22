// La luce delle nuvole, una sola per la marcia (volume/componi.gdshader) e per i cartelli dei telefoni
// (sagome/sagoma.gdshader): stessi colori, stesso aspetto. Si include dopo comune/aria.gdshaderinc.
// Il lato al sole è un bianco caldo; l'ombra e la base prendono solo la luce del cielo, azzurro-grigia, mai marrone.
// prove/mondo/prova_nuvole.gd legge queste costanti e controlla il rapporto fra sole e ombra.
#ifndef NUVOLE_LUCE_INCLUSA
#define NUVOLE_LUCE_INCLUSA

const float NUV_SOLE = 1.14;                       // quanto del sole torna all'occhio da una faccia piena al sole
const float NUV_BIANCO = 0.10;                     // il colore del sole avvicinato al bianco (le nuvole rimandano tutto)
const vec2 NUV_CIELO = vec2(0.36, 0.30);           // luce del cielo rispetto al sole: con il sole basso, con il sole alto
const float NUV_AZZURRO = 0.45;                    // quanto l'ombra prende il colore dello zenit
const float NUV_FONDO = 0.06;                      // sole che arriva comunque nel punto più coperto
const float NUV_AVANTI = 1.6;                      // l'orlo d'argento guardando verso il sole
const float NUV_ROVESCIO = 0.24;                   // sole sul fianco voltato dall'altra parte, a grandi masse
const vec3 NUV_PESI = vec3(0.2126, 0.7152, 0.0722);
// tramonto e alba: sotto i 10 gradi di sole l'effetto è pieno, sopra i 17,5 non c'è (seno dell'altezza)
const vec2 NUV_BASSO = vec2(0.174, 0.300);
const float NUV_SATURO = 1.55;                     // quanto si satura la luce diretta con il sole basso
const float NUV_RIFLESSO = 0.15;                   // luce calda dell'orizzonte che sale sotto i ventri
const float NUV_ORLO = 0.7;                        // l'orlo incandescente verso il sole basso

// 0 sole alto (o notte, o coperto), 1 sole sull'orizzonte
float nuvola_basso() {
	float y = aria_sole_vero().y;
	return (1.0 - smoothstep(NUV_BASSO.x, NUV_BASSO.y, y)) * smoothstep(-0.12, -0.02, y) * (1.0 - smoothstep(0.45, 0.9, copertura));
}

// il colore del sole sulle nuvole
vec3 nuvola_sole() {
	vec3 bianco = dot(sole_colore, NUV_PESI) * vec3(1.05, 1.0, 0.93);
	vec3 c = mix(sole_colore, bianco, NUV_BIANCO) * NUV_SOLE * mix(1.0, 0.25, tempesta);
	// con il sole basso la luce attraversa molta più aria: più satura, a parità di forza
	float forza = max(dot(c, NUV_PESI), 1e-5);
	vec3 satura = pow(c / forza, vec3(mix(1.0, NUV_SATURO, nuvola_basso())));
	return satura * forza / dot(satura, NUV_PESI);
}

// la luce del cielo: sulla cima (dall'alto) e sul piede (dal mare)
void nuvola_cielo(out vec3 cima, out vec3 piede) {
	vec3 zenit = cielo_colore(vec3(0.0, 1.0, 0.0));
	vec3 tinta = mix(vec3(1.0), zenit / max(dot(zenit, NUV_PESI), 1e-5),
			// al mattino (sole a 15-20 gradi) l'ombra è meno fredda: la nuvola resta di un bianco caldo, non grigio
			NUV_AZZURRO * mix(0.66, 1.0, smoothstep(0.28, 0.60, aria_sole_vero().y)));
	// sotto il coperto la luce è grigia
	tinta = mix(tinta, vec3(0.95, 1.0, 1.07), smoothstep(0.45, 0.9, copertura));
	float livello = dot(nuvola_sole(), NUV_PESI) * mix(NUV_CIELO.x, NUV_CIELO.y, smoothstep(0.3, 0.9, sole_dir.y));
	// al crepuscolo e col temporale resta almeno la luce del cielo
	livello = max(livello, dot(luce_cielo(vec3(0.0, 1.0, 0.0)), NUV_PESI) * 1.5);
	cima = tinta * livello;
	piede = tinta * vec3(0.90, 1.02, 1.0) * livello * 0.70;
}

// l'orizzonte acceso dalla parte del sole: l'oro (l'arancio, il rosa) di tramonto e alba
vec3 nuvola_oro() {
	vec3 s = aria_sole_vero();
	return cielo_colore(normalize(vec3(s.x, 0.06, s.z)));
}

// le luci di una nuvola vista in direzione `dir` (dalla camera alla nuvola) e a distanza `dist`: verso il sole basso
// arancio e oro che crescono con la distanza, alle spalle rosa-pesca, sotto viola-azzurro con il riflesso caldo
void nuvola_luci(vec3 dir, float dist, out vec3 sole, out vec3 alto, out vec3 basso) {
	sole = nuvola_sole();
	nuvola_cielo(alto, basso);
	float b = nuvola_basso();
	if (b <= 0.0) {
		return;
	}
	vec3 s = aria_sole_vero();
	float davanti = dot(normalize(dir.xz + vec2(1e-5, 0.0)), normalize(s.xz + vec2(1e-5, 0.0)));
	float verso = max(davanti, 0.0);
	sole *= mix(vec3(1.0), vec3(1.04, 0.90, 1.18), b * max(-davanti, 0.0));
	sole *= mix(vec3(1.0), vec3(1.12, 0.96, 0.80), b * verso);
	// il corpo della nuvola controluce è scuro e viola-azzurro: è l'oro dietro e sotto a staccarlo
	float controluce = b * (0.35 + 0.65 * verso);
	alto *= mix(vec3(1.0), vec3(0.66, 0.58, 0.78), controluce);
	basso *= mix(vec3(1.0), vec3(0.80, 0.60, 0.72), controluce);
	vec3 oro = nuvola_oro();
	basso += oro * NUV_RIFLESSO * b * (0.45 + 0.55 * verso);
	// lontane, verso il sole: arancio e oro
	float caldo = b * verso * verso * (0.05 + 0.80 * smoothstep(1800.0, 11000.0, dist));
	alto = mix(alto, oro * vec3(0.62, 0.52, 0.40), caldo);
	basso = mix(basso, oro * vec3(0.55, 0.38, 0.28), caldo);
}


#endif
