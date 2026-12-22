// La luce sulla terra sotto l'ombra di una nuvola, uguale per terreno e piante e per i due renderer. Il sole diretto non
// passa tutto via (resta una parte diffusa) e il cielo chiaro fra le nuvole aggiunge un riempimento azzurrino: la sabbia
// bianca in ombra resta a circa il 45% della luminanza che ha al sole, chiara e fredda, mai grigio cupo.
#define OMBRA_SOLE_MINIMO 0.24
#define OMBRA_RIEMPIMENTO 0.20
const vec3 OMBRA_TINTA = vec3(0.66, 0.99, 1.85);

// da sommare all'emissione (moltiplicato per il colore): 0 al sole. `passa` = sole_tra_nuvole, `sole` = luminanza del sole
vec3 ombra_chiara(float passa, vec3 colore_sole, float altezza_sole) {
	float piana = clamp(altezza_sole, 0.0, 1.0) * 0.85 + 0.17;
	return OMBRA_TINTA * (1.0 - clamp(passa, 0.0, 1.0)) * piana * OMBRA_RIEMPIMENTO * dot(colore_sole, vec3(0.2126, 0.7152, 0.0722));
}

// Con il sole basso il fogliame prende quasi solo la luce del cielo e a schermo diventa un buco nero: l'occhio invece
// si apre. Di quanto moltiplicare la luce del cielo su macchia e piante (1 con il sole alto, `quanta` in più all'alba).
float schiarita_fogliame(float altezza_sole, float quanta) {
	return 1.0 + quanta * (1.0 - smoothstep(0.07, 0.25, altezza_sole));
}
