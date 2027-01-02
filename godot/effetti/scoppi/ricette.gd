class_name RicetteScoppi
extends RefCounted
## Di che cosa è fatto ogni scoppio, colonna o incendio: solo numeri. Gli strati si leggono dal primo che nasce all'ultimo.
## Misure in metri e secondi per scala 1; la grandezza moltiplica i raggi, le velocità vanno con scala^0,75 e i tempi con
## scala^0,25 (uno scoppio grande sembra grande perché è lento). Colori come si vedono (sRGB), lo shader li vuole lineari.
##
## Un effetto: fogli [a, b], durata (quando il posto torna libero), lampo {colore, forza, raggio, secondi}, scossa (0..1),
## raggio_scossa, strati. Uno strato:
##   n quante · ritardo, vita, r0, r1, vel, angolo, giro, forza: [minimo, massimo] · disegno "a", "b" o una cella di minuti
##   forma sfera | asse | scintilla | anello (l'onda d'urto: un cerchio piatto che si allarga; `asse_piega` lo inclina) · stretto (0..0,6: colonna più sottile) · posto raggio della nuvola di nascita · schiaccia (altezza della nuvola: 1 = palla)
##   cono: gradi attorno al `verso` in cui partono · eredita: quanta velocità prendono da chi scoppia · attrito · spinta (+ sale)
##   vento · cresce (esponente) · compare, sparisce (frazioni di vita) · contatto · tempo (esponente dei fotogrammi)
##   acqua: acqua sollevata, non fumo: pieghe in ombra e niente bianco pieno (shader) · neutro: 0..1, quanto il sole perde la sua tinta sul fumo (vale per tutto l'effetto; all'alba era color mattone) · emissione · spegne · giorno (quanto prende la luce) · sotto (acceso dal fuoco sotto) e cala (quanto in fretta) · ripete
##   primo (0..1: da che punto del filmato si parte; 0,5 di «scoppio» è solo fumo) · posa (s, scintille)
##   fisso (non si dirada sui telefoni) · in_fila: metri di qua e di là del punto, lungo il `verso` (aerei parcheggiati)
##   in_scala: la vita cresce con la grandezza (colonne: una piccola è più bassa, non più rada)
##   salva: quanti scoppi insieme, in fila a un centinaio di metri (quattro cannoni = quattro nuvolette)
##   sparpaglia: chi rinasce cambia posto entro questi metri · lontano: sfuma quando chi guarda è a meno di questi metri
##   dirada: 0..1, quanto sparisce ciò che riempirebbe lo schermo (fumo che si attraversa volando); non per le scintille
##   senza_aria: 0..1 di foschia in meno, per ciò che deve guidare da molto lontano
##   pelle: prende il colore di chi è colpito, `tinta` è il metallo sotto (solo colpetti)
##   tinta, tinta2 (a caso fra le due) · opacita · fino_a: oltre questa distanza lo strato non si fa · alzata: metri sopra il punto

## foglio: raggio della cella (m), punto che sta sul centro, esponente con cui sono presi i fotogrammi, durata vera
const FOGLI: Dictionary[StringName, Dictionary] = {
	&"scoppio": {"raggio": 10.69, "tempo": 1.5, "durata": 2.5},
	&"flak": {"raggio": 6.11, "tempo": 1.6, "durata": 3.0},
	&"fumo": {"raggio": 6.04, "tempo": 1.0, "durata": 5.0},
	&"fiamma": {"raggio": 3.25, "tempo": 1.0, "durata": 1.2},
	&"acqua": {"raggio": 24.5, "tempo": 1.42, "durata": 4.0},
	&"terra": {"raggio": 13.0, "tempo": 1.42, "durata": 3.5},
}

## Le misure di ogni scoppio a scala 1, in metri di diametro disegnato: lampo (un fotogramma), palla di fuoco (sotto il secondo), fumo
## appena formato (poi si allarga fino a una volta e mezzo). Chi ritocca una ricetta resta qui dentro (prove/effetti/prova_misure.gd)
const MISURE: Dictionary[StringName, Dictionary] = {
	&"colpo_20mm": {"ricetta": &"granata", "lampo": 4.5, "fuoco": 0.0, "fumo": 5.0},
	&"flak": {"ricetta": &"flak", "lampo": 7.0, "fuoco": 8.0, "fumo": 12.0},
	&"aereo": {"ricetta": &"aereo", "lampo": 17.0, "fuoco": 16.0, "fumo": 19.0},
	&"bomba_terra": {"ricetta": &"bomba_terra", "lampo": 33.0, "fuoco": 29.0, "fumo": 36.0},
	&"bomba_nave": {"ricetta": &"bomba_nave", "lampo": 35.0, "fuoco": 43.0, "fumo": 45.0},
}
## quanta parte del quadro di una particella è disegnata davvero
const PIENO: float = 0.75

const PUNTO: int = 0
const SCINTILLA: int = 1
const LAMPO: Array = [2, 3, 4]
const SCHEGGE: Array = [15]              # pezzetti di lamiera. L'altro disegno, il 14, è tutto di pezzi scuri: da vicino sembravano puntini neri

## la vernice di chi è colpito, misurata sulle texture (il colore più frequente). Chi non c'è prende quella della sua parte
const PELLE: Dictionary[StringName, Color] = {
	&"a6m": Color("#a29f88"), &"b25": Color("#53503b"), &"p38": Color("#54513b"), &"p40": Color("#4c5038"), &"f4u": Color("#2e3c49"), &"f6f": Color("#22364c"),
}
const PELLE_PARTE: Array[Color] = [Color("#354a3c"), Color("#5a717e")]        ## Giappone, Stati Uniti
const PELLE_NAVE: Color = Color("#6b747a")
const BAGLIORE: int = 8
## l'alone di lampi, scoppi e fuochi (29/12, a parità di costo): il bagliore a schermo intero nel browser resta
## spento per la fluidità, qui è una particella sola dell'effetto, al posto di una scintilla o di una fiamma
const ALONE: Color = Color(1.0, 0.66, 0.36)

const TUTTE: Dictionary[StringName, Dictionary] = {
	# un aereo che salta in aria: lampo, palla di fuoco che si apre, fuliggine che resta, schegge accese
	&"aereo": {
		"fogli": [&"scoppio", &"fumo"], "durata": 11.0, "lampo": {"colore": Color(1.0, 0.62, 0.28), "forza": 9.0, "raggio": 130.0, "secondi": 0.55},
		"scossa": 0.9, "raggio_scossa": 450.0,
		"strati": [
			{"disegno": "b", "primo": 0.3, "n": 9, "ritardo": [0.25, 0.9], "vita": [6.5, 10.5], "r0": [3.0, 4.5], "r1": [9.0, 13.0], "posto": 5.0, "vel": [3.0, 9.0], "eredita": 0.42,
				"attrito": 1.1, "spinta": 3.2, "vento": 0.9, "contatto": 2.0, "compare": 0.07, "sparisce": 0.35, "tinta": Color("#302b29"), "tinta2": Color("#4f4a45"), "opacita": 0.85, "dirada": 0.85, "sotto": 0.9, "cala": 9.0, "giro": [-0.08, 0.08], "angolo": [-3.1, 3.1]},
			# spento il fuoco, la palla lascia il posto al fumo morbido prima di diventare una zolla nera ritagliata
			{"disegno": "a", "n": 1, "vita": [2.1, 2.3], "r0": [8.0, 8.8], "r1": [10.0, 11.0], "eredita": 0.42, "attrito": 1.1, "spinta": 1.2, "vento": 0.6,
				"contatto": 2.0, "compare": 0.0, "sparisce": 0.36, "tinta": Color("#4c4642"), "tempo": 1.05, "sotto": 1.5, "cala": 2.4, "emissione": 2.6, "spegne": 4.5, "angolo": [-0.5, 0.5]},
			{"disegno": "a", "n": 4, "ritardo": [0.03, 0.28], "vita": [1.5,2.0], "r0": [4.0, 6.0], "r1": [5.0, 7.5], "posto": 4.0, "vel": [5.0, 15.0], "eredita": 0.5, "attrito": 1.5, "spinta": 1.0, "vento": 0.6,
				"contatto": 2.0, "compare": 0.0, "sparisce": 0.36, "tinta": Color("#4b4540"), "tempo": 1.0, "sotto": 1.5, "cala": 2.4, "emissione": 2.6, "spegne": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.35, 0.35]},
			# volute in più, più piccole e che girano, con gli stessi tempi di quelle grandi: solo dove le particelle sono piene (`ricco`)
			{"disegno": "a", "ricco": true, "n": 2, "ritardo": [0.03, 0.2], "vita": [1.5, 2.0], "r0": [2.6, 3.4], "r1": [4.0, 5.0], "posto": 2.0, "vel": [4.0, 9.0], "eredita": 0.5, "attrito": 1.5, "spinta": 1.0, "vento": 0.6,
				"contatto": 2.0, "compare": 0.0, "sparisce": 0.36, "tinta": Color("#4b4540"), "tempo": 1.0, "sotto": 1.5, "cala": 2.4, "emissione": 2.6, "spegne": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.9, 0.9]},
			{"disegno": LAMPO, "n": 2, "vita": [0.045, 0.06], "r0": [8.0, 9.0], "r1": [11.0, 12.0], "eredita": 0.6, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.10, 0.12], "r0": [17.0, 18.0], "r1": [12.0, 13.0], "eredita": 0.6, "emissione": 0.55, "giorno": 0.0, "sparisce": 0.1, "tinta": Color(1.0, 0.72, 0.42)},
			{"disegno": SCHEGGE, "n": 6, "vita": [1.3, 2.2], "r0": [0.9, 1.3], "r1": [1.0, 1.4], "vel": [16.0, 36.0], "eredita": 0.6, "attrito": 0.9, "spinta": -9.8, "vento": 0.2,
				"compare": 0.01, "sparisce": 0.75, "tinta": Color("#9aa0a2"), "angolo": [-3.1, 3.1], "giro": [-7.0, 7.0], "fino_a": 900.0},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 9, "vita": [0.7, 1.9], "r0": [0.12, 0.22], "r1": [0.05, 0.08], "vel": [28.0, 75.0], "eredita": 0.6, "attrito": 1.3, "spinta": -9.8, "vento": 0.2,
				"posa": 0.030, "emissione": 1.8, "spegne": 1.6, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.62, 0.25), "fino_a": 900.0},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [0.5, 0.5], "r0": [3.0, 3.0], "r1": [34.0, 34.0], "alzata": 0.0, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#dfe4e6"), "opacita": 0.5, "asse_piega": 0.8},
		],
	},
	# un aereo colpito a morte che non salta in aria: il motore o il serbatoio scoppia, una fiammata corta che gli va dietro, scintille, poco fumo
	# che si dirada subito (Davide, 24/12: «lo sparo, l'esplosione… deve stimolare»; 25/12: niente fumo che copre la vista)
	&"vampata": {
		"fogli": [&"scoppio", &"fumo"], "durata": 3.2, "cresce": 4.5, "lampo": {"colore": Color(1.0, 0.6, 0.28), "forza": 6.0, "raggio": 90.0, "secondi": 0.35},
		"scossa": 0.35, "raggio_scossa": 260.0,
		"strati": [
			{"disegno": "b", "primo": 0.3, "n": 3, "ritardo": [0.22, 0.6], "vita": [1.5, 2.3], "r0": [1.4, 2.0], "r1": [3.2, 4.6], "posto": 2.0, "vel": [1.0, 4.0], "eredita": 0.6, "attrito": 0.9, "spinta": 1.0, "vento": 0.9,
				"contatto": 2.0, "compare": 0.1, "sparisce": 0.2, "tinta": Color("#302b29"), "tinta2": Color("#4f4a45"), "opacita": 0.7, "dirada": 0.95, "sotto": 0.9, "cala": 9.0, "angolo": [-3.1, 3.1], "giro": [-0.1, 0.1]},
			{"disegno": "a", "n": 1, "vita": [1.45, 1.65], "r0": [3.8, 4.4], "r1": [5.4, 5.9], "eredita": 0.88, "attrito": 0.5, "spinta": 1.0, "vento": 0.4,
				"contatto": 2.0, "compare": 0.0, "sparisce": 0.36, "tinta": Color("#4c4642"), "dirada": 0.7, "tempo": 1.05, "sotto": 1.3, "cala": 7.0, "emissione": 2.2, "spegne": 2.4, "angolo": [-0.5, 0.5]},
			{"disegno": "a", "n": 3, "ritardo": [0.03, 0.30], "vita": [1.0, 1.4], "r0": [1.7, 2.6], "r1": [2.4, 3.5], "posto": 1.6, "vel": [3.0, 8.0], "eredita": 0.8, "attrito": 0.8, "spinta": 1.0, "vento": 0.4,
				"contatto": 2.0, "compare": 0.0, "sparisce": 0.36, "tinta": Color("#4b4540"), "dirada": 0.7, "tempo": 1.0, "sotto": 1.3, "cala": 7.0, "emissione": 2.2, "spegne": 2.2, "angolo": [-3.1, 3.1]},
			{"disegno": LAMPO, "n": 1, "vita": [0.045, 0.06], "r0": [2.6, 3.2], "r1": [3.8, 4.6], "eredita": 0.95, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "tinta": Color(1.0, 0.72, 0.42), "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.10, 0.12], "r0": [12.0, 14.0], "r1": [8.0, 9.0], "eredita": 0.9, "emissione": 0.55, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 13, "vita": [0.6, 1.6], "r0": [0.09, 0.16], "r1": [0.03, 0.05], "vel": [22.0, 60.0], "eredita": 0.8, "attrito": 1.2, "spinta": -9.8, "vento": 0.2,
				"posa": 0.030, "emissione": 1.8, "spegne": 1.4, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.56, 0.22), "fino_a": 1200.0},
		],
	},
	# contraerea: lampo piccolo, nuvoletta nera frastagliata che resta appesa
	# nuvole grigio-viola, come nei filmati di Midway che ha mandato Davide (23/12)
	&"flak": {
		"fogli": [&"flak", &"fumo"], "durata": 9.0, "lampo": {"colore": Color(1.0, 0.7, 0.4), "forza": 4.0, "raggio": 60.0, "secondi": 0.16}, "scossa": 0.5, "raggio_scossa": 160.0,
		"strati": [
			# (29/12) riferimento la scena del ponte di «Devotion»: un lampo piccolo e secco, poi fumo grigio spento che si allarga morbido e si
			# scioglie. Prima era una zolla marrone e nera coi bordi netti, ferma in aria per dieci secondi
			{"disegno": "b", "primo": 0.3, "n": 5, "ritardo": [0.02, 0.14], "vita": [4.0, 7.0], "r0": [2.0, 2.8], "r1": [6.0, 8.5], "posto": 2.2, "vel": [1.0, 4.5], "attrito": 1.4, "spinta": 0.1, "vento": 1.0,
				"compare": 0.03, "sparisce": 0.06, "tinta": Color("#48494b"), "tinta2": Color("#85878b"), "opacita": 0.5, "dirada": 0.9, "angolo": [-3.1, 3.1], "giro": [-0.14, 0.14]},
			{"disegno": "a", "primo": -0.30, "n": 1, "vita": [0.65, 0.9], "r0": [2.2, 2.6], "r1": [4.6, 5.4], "cresce": 0.3, "attrito": 1.0, "vento": 1.0, "compare": 0.0, "sparisce": 0.05, "tinta": Color("#494a4b"), "opacita": 0.75, "dirada": 0.6, "emissione": 1.05, "spegne": 2.0, "sotto": 0.5, "cala": 26.0, "angolo": [-3.1, 3.1]},
			{"disegno": LAMPO, "n": 1, "vita": [0.045, 0.06], "r0": [2.6, 3.2], "r1": [4.0, 4.8], "emissione": 2.0, "giorno": 0.0, "sparisce": 0.5, "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.07, 0.09], "r0": [13.0, 15.0], "r1": [9.0, 10.0], "emissione": 0.5, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 6, "vita": [0.25, 0.55], "r0": [0.05, 0.08], "r1": [0.02, 0.03], "vel": [50.0, 110.0], "attrito": 4.0, "spinta": -9.8, "posa": 0.016,
				"emissione": 1.5, "spegne": 1.5, "giorno": 0.0, "sparisce": 0.4, "tinta": Color(1.0, 0.6, 0.25), "fino_a": 450.0},
		],
	},
	# un aereo che entra in acqua: colonna, corona larga, nebbia; il carburante che brucia è un altro effetto
	&"tuffo": {
		"fogli": [&"acqua", &"fumo"], "durata": 7.0, "scossa": 0.35, "raggio_scossa": 250.0,
		"strati": [
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 1, "vita": [3.4, 3.8], "r0": [15.0, 17.0], "r1": [15.0, 17.0], "asse_piega": 0.35, "tempo": 1.42, "attrito": 1.0, "vento": 0.25, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#eef5f8"), "contatto": 0.5},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 3, "ritardo": [0.03, 0.22], "vita": [2.4, 3.2], "r0": [8.0, 12.0], "r1": [8.0, 12.0], "posto": 5.0, "schiaccia": 0.0, "asse_piega": 0.8, "tempo": 1.42, "vento": 0.25, "compare": 0.0, "sparisce": 0.70,
				"tinta": Color("#e6eff4"), "contatto": 0.5},
			{"disegno": "b", "acqua": true, "n": 6, "ritardo": [0.5, 1.5], "vita": [3.2, 5.0], "r0": [3.5, 5.0], "r1": [8.0, 12.0], "posto": 6.0, "schiaccia": 0.4, "alzata": 4.0, "vel": [0.5, 2.5], "spinta": -0.25, "attrito": 0.9, "vento": 1.0,
				"compare": 0.25, "sparisce": 0.35, "tinta": Color("#f4f8fa"), "opacita": 0.30, "contatto": 5.0, "angolo": [-3.1, 3.1]},
		],
	},
	# bomba in mare: la colonna alta e bianca col cuore scuro
	&"bomba_mare": {
		"fogli": [&"acqua", &"fumo"], "durata": 9.0, "lampo": {"colore": Color(1.0, 0.85, 0.65), "forza": 3.0, "raggio": 60.0, "secondi": 0.12}, "scossa": 0.7, "raggio_scossa": 420.0,
		"strati": [
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 2, "vita": [4.4, 4.8], "r0": [39.0, 44.0], "r1": [39.0, 44.0], "asse_piega": 0.08, "tempo": 1.42, "vento": 0.2, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#cdd9e0"), "contatto": 0.5},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 4, "ritardo": [0.05, 0.30], "vita": [3.0, 4.0], "r0": [19.0, 28.0], "r1": [19.0, 28.0], "posto": 6.0, "schiaccia": 0.0, "asse_piega": 0.55, "tempo": 1.42, "vento": 0.2, "compare": 0.0, "sparisce": 0.70,
				"tinta": Color("#bccad3"), "contatto": 0.5},
			{"disegno": "b", "acqua": true, "n": 10, "ritardo": [0.8, 2.2], "vita": [4.0, 6.5], "r0": [5.0, 7.0], "r1": [11.0, 17.0], "posto": 8.0, "schiaccia": 1.3, "alzata": 12.0, "vel": [0.5, 3.0], "spinta": -0.6, "attrito": 0.8, "vento": 1.0,
				"compare": 0.25, "sparisce": 0.35, "tinta": Color("#f2f6f8"), "opacita": 0.34, "contatto": 9.0, "angolo": [-3.1, 3.1]},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [1.0, 1.0], "r0": [8.0, 8.0], "r1": [78.0, 78.0], "alzata": 1.5, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#f4f8fa"), "opacita": 0.38, "acqua": true},
		],
	},
	# bomba a terra: lampo, fuoco basso, getti di terra e sabbia, polvere che resta
	&"bomba_terra": {
		"fogli": [&"terra", &"scoppio"], "durata": 14.0, "lampo": {"colore": Color(1.0, 0.65, 0.32), "forza": 10.0, "raggio": 140.0, "secondi": 0.45}, "scossa": 0.9, "raggio_scossa": 450.0,
		"strati": [
			{"disegno": "b", "primo": 0.52, "tempo": 0.8, "n": 7, "ritardo": [0.10, 0.45], "vita": [7.0, 11.0], "r0": [6.0, 8.0], "r1": [15.0, 23.0], "posto": 10.0, "schiaccia": 0.15, "alzata": 2.0, "vel": [5.0, 13.0], "attrito": 1.1, "spinta": 0.25, "vento": 0.8,
				"compare": 0.05, "sparisce": 0.30, "tinta": Color("#b3a48e"), "tinta2": Color("#978873"), "opacita": 0.8, "contatto": 2.0, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "b", "primo": 0.52, "tempo": 0.8, "n": 4, "ritardo": [0.5, 1.3], "vita": [8.0, 12.0], "r0": [7.0, 10.0], "r1": [17.0, 25.0], "posto": 5.0, "schiaccia": 1.4, "alzata": 13.0, "vel": [1.0, 4.0], "attrito": 0.9, "spinta": 0.7, "vento": 1.0,
				"compare": 0.12, "sparisce": 0.30, "tinta": Color("#998c7b"), "tinta2": Color("#7f7468"), "opacita": 0.75, "contatto": 2.0, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "a", "forma": "asse", "n": 1, "vita": [3.8, 4.2], "r0": [30.0, 33.0], "r1": [30.0, 33.0], "asse_piega": 0.05, "tempo": 1.42, "vento": 0.3, "compare": 0.0, "sparisce": 0.8, "tinta": Color("#8a7963"), "contatto": 0.5},
			{"disegno": "a", "forma": "asse", "n": 4, "ritardo": [0.02, 0.15], "vita": [2.6, 3.6], "r0": [15.0, 23.0], "r1": [15.0, 23.0], "posto": 7.0, "schiaccia": 0.0, "asse_piega": 0.75, "tempo": 1.42, "vento": 0.3, "compare": 0.0, "sparisce": 0.8,
				"tinta": Color("#7c6c58"), "contatto": 0.5},
			{"disegno": "b", "n": 3, "vita": [1.7, 2.4], "r0": [12.0, 15.0], "r1": [15.0, 20.0], "posto": 3.0, "schiaccia": 0.6, "alzata": 6.0, "vel": [3.0, 9.0], "cono": 80.0, "attrito": 1.4, "spinta": 2.5, "vento": 0.5, "compare": 0.0, "sparisce": 0.6,
				"tinta": Color("#6b625a"), "tempo": 1.25, "sotto": 0.8, "cala": 7.0, "emissione": 1.6, "spegne": 5.0, "contatto": 1.5, "angolo": [-0.6, 0.6]},
			{"disegno": LAMPO, "n": 2, "vita": [0.045, 0.06], "r0": [12.0, 14.0], "r1": [19.0, 23.0], "alzata": 4.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "angolo": [-0.8, 0.8]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.12, 0.14], "r0": [28.0, 32.0], "r1": [20.0, 22.0], "alzata": 6.0, "emissione": 0.5, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 18, "vita": [0.6, 1.8], "r0": [0.12, 0.22], "r1": [0.03, 0.05], "vel": [25.0, 70.0], "cono": 75.0, "attrito": 1.0, "spinta": -9.8, "posa": 0.030,
				"emissione": 1.8, "spegne": 1.6, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.6, 0.25), "fino_a": 900.0},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [0.8, 0.8], "r0": [6.0, 6.0], "r1": [62.0, 62.0], "alzata": 1.0, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#b3a48e"), "opacita": 0.7},
		],
	},
	# bomba su nave, deposito, aereo a terra: fuoco che si gonfia e sale, fumo nero grasso
	&"bomba_nave": {
		"fogli": [&"scoppio", &"fumo"], "durata": 20.0, "lampo": {"colore": Color(1.0, 0.6, 0.28), "forza": 11.0, "raggio": 170.0, "secondi": 0.6}, "scossa": 1.0, "raggio_scossa": 500.0,
		"strati": [
			{"disegno": "b", "primo": 0.3, "n": 20, "ritardo": [0.2, 8.0], "a_passo": true, "vita": [9.0, 13.0], "r0": [10.0, 13.0], "r1": [17.0, 25.0], "posto": 3.0, "schiaccia": 0.5, "alzata": 2.0, "vel": [1.0, 9.0], "cono": 24.0, "attrito": 0.8, "spinta": 2.4, "vento": 1.0,
				"compare": 0.08, "sparisce": 0.45, "tinta": Color("#3d3835"), "tinta2": Color("#58514c"), "opacita": 0.92, "contatto": 1.5, "sotto": 0.45, "cala": 14.0, "neutro": 0.55, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			# il fumo che la palla di fuoco lascia quando si spegne, alto quanto lei: senza, dopo tre secondi spariva di colpo e ne restava un mucchietto
			{"disegno": "b", "primo": 0.12, "n": 8, "ritardo": [0.9, 1.7], "vita": [7.0, 10.0], "r0": [13.0, 17.0], "r1": [23.0, 31.0], "posto": 13.0, "schiaccia": 1.1, "alzata": 21.0, "vel": [1.0, 4.0], "attrito": 0.8, "spinta": 2.0, "vento": 1.0,
				"compare": 0.10, "sparisce": 0.22, "tinta": Color("#3d3835"), "tinta2": Color("#58514c"), "opacita": 0.85, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "a", "n": 2, "vita": [2.8, 3.3], "r0": [22.0, 24.0], "r1": [26.0, 29.0], "alzata": 5.0, "posto": 2.0, "vel": [2.0, 5.0], "cono": 40.0, "attrito": 1.2, "spinta": 6.5, "vento": 0.6, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#625a55"), "tempo": 1.22, "sotto": 1.1, "cala": 9.0, "emissione": 2.6, "spegne": 8.0, "contatto": 1.5, "angolo": [-0.5, 0.5]},
			{"disegno": "a", "n": 6, "ritardo": [0.04, 0.8], "vita": [1.8, 2.7], "r0": [10.0, 14.0], "r1": [14.0, 20.0], "alzata": 5.0, "posto": 7.0, "vel": [6.0, 16.0], "cono": 85.0, "attrito": 1.4, "spinta": 2.5, "vento": 0.6, "compare": 0.0, "sparisce": 0.7, "tinta": Color("#5e5651"), "tempo": 1.25, "sotto": 1.1, "cala": 9.0, "emissione": 2.6, "spegne": 6.0, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.3, 0.3]},
			{"disegno": "a", "ricco": true, "n": 3, "ritardo": [0.04, 0.8], "vita": [1.8, 2.7], "r0": [6.0, 8.0], "r1": [9.0, 12.0], "alzata": 6.0, "posto": 5.0, "vel": [8.0, 18.0], "cono": 85.0, "attrito": 1.4, "spinta": 2.5, "vento": 0.6,
				"compare": 0.0, "sparisce": 0.7, "tinta": Color("#5e5651"), "tempo": 1.25, "sotto": 1.1, "cala": 9.0, "emissione": 2.6, "spegne": 6.0, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.8, 0.8]},
			{"disegno": LAMPO, "n": 2, "vita": [0.045, 0.06], "r0": [13.0, 15.0], "r1": [20.0, 24.0], "alzata": 5.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.14, 0.16], "r0": [30.0, 34.0], "r1": [22.0, 25.0], "alzata": 8.0, "emissione": 0.5, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 21, "vita": [0.8, 2.4], "r0": [0.12, 0.24], "r1": [0.04, 0.06], "vel": [28.0, 95.0], "cono": 85.0, "attrito": 1.1, "spinta": -9.8, "posa": 0.030,
				"emissione": 1.8, "spegne": 1.5, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.6, 0.25), "fino_a": 1200.0},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [0.85, 0.85], "r0": [6.0, 6.0], "r1": [66.0, 66.0], "alzata": 1.5, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#dfe4e6"), "opacita": 0.5},
		],
	},
	# la granata di una nave che cade in mare (navi contro navi): un getto alto e sottile, un filo di fumo scuro alla base, niente lampo
	&"granata_mare": {
		"fogli": [&"acqua", &"fumo"], "durata": 7.0, "scossa": 0.3, "raggio_scossa": 250.0,
		"strati": [
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 1, "vita": [3.4, 3.8], "r0": [25.0, 28.0], "r1": [25.0, 28.0], "stretto": 0.55, "asse_piega": 0.04, "tempo": 1.42, "vento": 0.25, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#e4ecf0"), "contatto": 0.5},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 2, "ritardo": [0.05, 0.22], "vita": [2.4, 3.2], "r0": [13.0, 18.0], "r1": [13.0, 18.0], "stretto": 0.45, "posto": 3.0, "schiaccia": 0.0, "asse_piega": 0.15, "tempo": 1.42, "vento": 0.25, "compare": 0.0, "sparisce": 0.70,
				"tinta": Color("#d3dde2"), "contatto": 0.5},
			{"disegno": "b", "n": 2, "ritardo": [0.08, 0.3], "vita": [2.0, 3.0], "r0": [2.0, 3.0], "r1": [6.0, 9.0], "posto": 2.0, "alzata": 3.0, "vel": [3.0, 7.0], "cono": 40.0, "attrito": 1.0, "spinta": 1.0, "vento": 1.0,
				"compare": 0.08, "sparisce": 0.35, "tinta": Color("#4a4540"), "opacita": 0.6, "contatto": 2.0, "angolo": [-3.1, 3.1]},
			{"disegno": "b", "acqua": true, "n": 3, "ritardo": [0.7, 1.6], "vita": [2.8, 4.2], "r0": [3.0, 4.0], "r1": [7.0, 10.0], "posto": 3.0, "schiaccia": 0.8, "alzata": 8.0, "vel": [0.5, 2.0], "spinta": -0.5, "attrito": 0.9, "vento": 1.0,
				"compare": 0.25, "sparisce": 0.35, "tinta": Color("#f2f6f8"), "opacita": 0.28, "contatto": 5.0, "angolo": [-3.1, 3.1]},
			{"disegno": PUNTO, "forma": "anello", "acqua": true, "n": 1, "vita": [0.8, 0.8], "r0": [4.0, 4.0], "r1": [32.0, 32.0], "alzata": 1.2, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#f4f8fa"), "opacita": 0.38},
		],
	},
	# la granata di una nave a segno: un colpo secco e corto, schegge e scintille, poco fumo. Non la palla di fuoco di una bomba
	&"granata_nave": {
		"fogli": [&"scoppio", &"fumo"], "durata": 8.0, "lampo": {"colore": Color(1.0, 0.65, 0.32), "forza": 6.0, "raggio": 80.0, "secondi": 0.22}, "scossa": 0.5, "raggio_scossa": 280.0,
		"strati": [
			{"disegno": "b", "primo": 0.3, "n": 7, "ritardo": [0.12, 0.9], "vita": [4.0, 6.5], "r0": [3.0, 4.5], "r1": [8.0, 12.0], "posto": 2.5, "alzata": 2.0, "vel": [3.0, 10.0], "cono": 65.0, "attrito": 1.1, "spinta": 2.0, "vento": 1.0,
				"compare": 0.06, "sparisce": 0.35, "tinta": Color("#3d3835"), "tinta2": Color("#58514c"), "opacita": 0.85, "contatto": 1.5, "sotto": 0.7, "cala": 10.0, "angolo": [-3.1, 3.1], "giro": [-0.12, 0.12]},
			{"disegno": "a", "n": 1, "vita": [0.85, 0.95], "r0": [7.0, 8.0], "r1": [9.0, 10.0], "alzata": 3.0, "spinta": 3.0, "compare": 0.0, "sparisce": 0.5, "tinta": Color("#625a55"), "tempo": 1.05, "sotto": 1.1, "cala": 5.0, "emissione": 2.6, "spegne": 3.0, "contatto": 1.5, "angolo": [-0.5, 0.5]},
			{"disegno": "a", "n": 3, "ritardo": [0.02, 0.18], "vita": [0.6, 0.9], "r0": [3.0, 4.0], "r1": [4.5, 6.0], "alzata": 2.0, "posto": 2.0, "vel": [10.0, 22.0], "cono": 80.0, "attrito": 2.0, "spinta": 2.0, "compare": 0.0, "sparisce": 0.5, "tinta": Color("#5e5651"), "tempo": 1.0, "sotto": 1.1, "cala": 5.0, "emissione": 2.6, "spegne": 2.5, "contatto": 1.5, "angolo": [-3.1, 3.1]},
			{"disegno": LAMPO, "n": 1, "vita": [0.045, 0.06], "r0": [8.0, 9.0], "r1": [12.0, 14.0], "alzata": 3.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.10, 0.12], "r0": [17.0, 19.0], "r1": [12.0, 13.0], "alzata": 4.0, "emissione": 0.5, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCHEGGE, "n": 6, "vita": [1.2, 2.2], "r0": [0.9, 1.3], "r1": [1.0, 1.4], "vel": [14.0, 34.0], "cono": 75.0, "attrito": 0.9, "spinta": -9.8, "vento": 0.2, "compare": 0.01, "sparisce": 0.75, "tinta": Color("#9aa0a2"), "angolo": [-3.1, 3.1], "giro": [-7.0, 7.0], "fino_a": 900.0},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 18, "vita": [0.5, 1.5], "r0": [0.10, 0.18], "r1": [0.03, 0.05], "vel": [30.0, 80.0], "cono": 75.0, "attrito": 1.2, "spinta": -9.8, "posa": 0.030,
				"emissione": 1.8, "spegne": 1.6, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.6, 0.25), "fino_a": 1200.0},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [0.55, 0.55], "r0": [3.0, 3.0], "r1": [24.0, 24.0], "alzata": 1.0, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#dfe4e6"), "opacita": 0.5},
		],
	},
	# il deposito che salta (munizioni di una nave, carburante a terra): la palla grande e poi, per tre secondi, le secondarie una dopo l'altra
	# lì attorno, ognuna con le sue scintille, sotto una colonna nera. Tutto in un disegno solo
	&"deposito": {
		"fogli": [&"scoppio", &"fumo"], "durata": 20.0, "lampo": {"colore": Color(1.0, 0.6, 0.28), "forza": 12.0, "raggio": 220.0, "secondi": 0.7}, "scossa": 1.0, "raggio_scossa": 700.0,
		"strati": [
			{"disegno": "b", "primo": 0.3, "n": 14, "ritardo": [0.2, 7.0], "a_passo": true, "vita": [9.0, 13.0], "r0": [11.0, 14.0], "r1": [20.0, 28.0], "posto": 8.0, "schiaccia": 0.4, "alzata": 3.0, "vel": [2.0, 10.0], "cono": 28.0, "attrito": 0.8, "spinta": 2.6, "vento": 1.0,
				"compare": 0.08, "sparisce": 0.45, "tinta": Color("#3d3835"), "tinta2": Color("#58514c"), "opacita": 0.92, "contatto": 1.5, "sotto": 0.6, "cala": 10.0, "neutro": 0.55, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "b", "primo": 0.12, "n": 8, "ritardo": [0.9, 2.4], "vita": [7.0, 10.0], "r0": [14.0, 19.0], "r1": [25.0, 34.0], "posto": 16.0, "schiaccia": 1.1, "alzata": 27.0, "vel": [1.0, 5.0], "attrito": 0.8, "spinta": 2.0, "vento": 1.0,
				"compare": 0.10, "sparisce": 0.22, "tinta": Color("#3d3835"), "tinta2": Color("#58514c"), "opacita": 0.85, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "a", "n": 2, "vita": [2.8, 3.3], "r0": [25.0, 28.0], "r1": [31.0, 35.0], "alzata": 7.0, "posto": 3.0, "vel": [2.0, 6.0], "cono": 40.0, "attrito": 1.2, "spinta": 7.0, "vento": 0.6, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#625a55"), "tempo": 1.22, "sotto": 1.1, "cala": 9.0, "emissione": 2.6, "spegne": 8.0, "contatto": 1.5, "angolo": [-0.5, 0.5]},
			{"disegno": "a", "n": 6, "ritardo": [0.04, 0.5], "vita": [1.8, 2.7], "r0": [11.0, 15.0], "r1": [16.0, 22.0], "alzata": 6.0, "posto": 8.0, "vel": [8.0, 20.0], "cono": 85.0, "attrito": 1.4, "spinta": 2.5, "vento": 0.6, "compare": 0.0, "sparisce": 0.7, "tinta": Color("#5e5651"), "tempo": 1.25, "sotto": 1.1, "cala": 9.0, "emissione": 2.6, "spegne": 6.0, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.3, 0.3]},
			{"disegno": "a", "n": 6, "fisso": true, "ritardo": [0.6, 3.2], "a_passo": true, "vita": [1.6, 2.2], "r0": [14.0, 20.0], "r1": [22.0, 31.0], "posto": 28.0, "schiaccia": 0.12, "alzata": 6.0, "vel": [2.0, 7.0], "cono": 60.0, "attrito": 1.2, "spinta": 4.0, "vento": 0.6, "compare": 0.0, "sparisce": 0.5, "tinta": Color("#5e5651"), "tempo": 1.1, "sotto": 1.1, "cala": 6.0, "emissione": 2.8, "spegne": 3.5, "contatto": 1.5, "angolo": [-3.1, 3.1]},
			{"disegno": LAMPO, "n": 2, "vita": [0.045, 0.06], "r0": [15.0, 17.0], "r1": [23.0, 27.0], "alzata": 6.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.4, "angolo": [-3.1, 3.1]},
			{"disegno": BAGLIORE, "n": 1, "vita": [0.14, 0.16], "r0": [32.0, 34.0], "r1": [24.0, 26.0], "alzata": 10.0, "emissione": 0.5, "giorno": 0.0, "sparisce": 0.1, "tinta": ALONE},
			{"disegno": SCHEGGE, "n": 6, "ritardo": [0.0, 2.0], "a_passo": true, "vita": [1.6, 2.8], "r0": [1.2, 1.8], "r1": [1.3, 1.9], "posto": 14.0, "alzata": 6.0, "vel": [20.0, 45.0], "cono": 70.0, "attrito": 0.8, "spinta": -9.8, "vento": 0.2, "compare": 0.01, "sparisce": 0.75, "tinta": Color("#9aa0a2"), "angolo": [-3.1, 3.1], "giro": [-7.0, 7.0], "fino_a": 900.0},
			{"disegno": SCINTILLA, "forma": "scintilla", "n": 17, "ritardo": [0.0, 3.0], "vita": [0.8, 2.4], "r0": [0.14, 0.26], "r1": [0.04, 0.06], "posto": 18.0, "schiaccia": 0.3, "alzata": 5.0, "vel": [30.0, 95.0], "cono": 85.0, "attrito": 1.1, "spinta": -9.8, "posa": 0.030,
				"emissione": 1.8, "spegne": 1.5, "giorno": 0.0, "sparisce": 0.6, "tinta": Color(1.0, 0.6, 0.25), "fino_a": 1200.0},
			{"disegno": PUNTO, "forma": "anello", "n": 2, "ritardo": [0.0, 1.4], "a_passo": true, "vita": [1.1, 1.1], "r0": [8.0, 8.0], "r1": [95.0, 95.0], "alzata": 2.0, "cresce": 0.5, "compare": 0.0, "sparisce": 0.15, "tinta": Color("#dfe4e6"), "opacita": 0.5},
		],
	},
	# ciò che continua a bruciare: fiamme basse, colonna nera che il vento piega e che resta finché la si spegne
	&"incendio": {
		"fogli": [&"fiamma", &"fumo"], "durata": 0.0, "lampo": {}, "scossa": 0.0,
		"strati": [
			{"disegno": "b", "primo": 0.25, "n": 36, "ritardo": [0.0, 20.0], "a_passo": true, "vita": [20.0, 20.0], "r0": [3.8, 4.8], "r1": [15.0, 22.0], "cresce": 0.72, "posto": 1.6, "schiaccia": 0.2, "alzata": 3.0, "vel": [2.5, 4.0], "cono": 12.0, "attrito": 0.22, "spinta": 1.15, "vento": 1.0,
				"compare": 0.03, "sparisce": 0.30, "tinta": Color("#25211f"), "tinta2": Color("#3d3733"), "opacita": 0.95, "sotto": 1.4, "cala": 16.0, "neutro": 0.4, "contatto": 0.6, "angolo": [-3.1, 3.1], "giro": [-0.07, 0.07], "ripete": true},
			{"disegno": "a", "forma": "asse", "n": 8, "ritardo": [0.0, 1.2], "a_passo": true, "vita": [1.2, 1.2], "r0": [1.7, 5.0], "r1": [1.7, 5.0], "posto": 4.2, "schiaccia": 0.0, "asse_piega": 0.38, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#5a4a40"), "contatto": 0.4, "ripete": true},
			{"disegno": BAGLIORE, "n": 1, "fisso": true, "vita": [1.2, 1.2], "r0": [11.0, 11.0], "r1": [11.0, 11.0], "alzata": 3.0, "emissione": 0.3, "giorno": 0.0, "compare": 0.0, "sparisce": 1.0, "tinta": ALONE, "ripete": true},
		],
	},
	# un siluro contro lo scafo: la colonna più alta di tutte, sporca alla base, e quasi niente fuoco: lo scoppio è sott'acqua
	&"siluro": {
		"fogli": [&"acqua", &"fumo"], "durata": 11.0, "lampo": {"colore": Color(1.0, 0.82, 0.6), "forza": 4.0, "raggio": 90.0, "secondi": 0.14}, "scossa": 0.9, "raggio_scossa": 600.0,
		"strati": [
			{"disegno": "b", "n": 6, "ritardo": [0.15, 0.7], "vita": [6.0, 9.0], "r0": [5.0, 7.0], "r1": [12.0, 17.0], "posto": 9.0, "schiaccia": 0.2, "alzata": 4.0, "vel": [3.0, 9.0], "cono": 70.0, "attrito": 0.9, "spinta": 1.4, "vento": 1.0,
				"compare": 0.08, "sparisce": 0.35, "tinta": Color("#4a4540"), "tinta2": Color("#6f6962"), "opacita": 0.8, "contatto": 2.0, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08]},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 2, "vita": [5.4, 5.8], "r0": [62.0, 68.0], "r1": [62.0, 68.0], "stretto": 0.45, "asse_piega": 0.05, "tempo": 1.42, "vento": 0.2, "compare": 0.0, "sparisce": 0.72, "tinta": Color("#e4ecf0"), "contatto": 0.5},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 5, "ritardo": [0.04, 0.35], "vita": [3.4, 4.6], "r0": [28.0, 44.0], "r1": [28.0, 44.0], "stretto": 0.4, "posto": 5.0, "schiaccia": 0.0, "asse_piega": 0.18, "tempo": 1.42, "vento": 0.2, "compare": 0.0, "sparisce": 0.70,
				"tinta": Color("#d3dde2"), "tinta2": Color("#a9b0b2"), "contatto": 0.5},
			{"disegno": "b", "acqua": true, "n": 10, "ritardo": [1.0, 2.8], "vita": [4.5, 7.0], "r0": [6.0, 8.0], "r1": [13.0, 20.0], "posto": 10.0, "schiaccia": 1.6, "alzata": 16.0, "vel": [0.5, 3.0], "spinta": -0.7, "attrito": 0.8, "vento": 1.0,
				"compare": 0.25, "sparisce": 0.35, "tinta": Color("#f2f6f8"), "opacita": 0.30, "contatto": 10.0, "angolo": [-3.1, 3.1]},
			{"disegno": PUNTO, "forma": "anello", "n": 1, "vita": [1.2, 1.2], "r0": [8.0, 8.0], "r1": [66.0, 66.0], "alzata": 1.5, "cresce": 0.5, "compare": 0.0, "sparisce": 0.35, "tinta": Color("#f4f8fa"), "opacita": 0.6, "acqua": true},
		],
	},
	# l'aria che esce da uno scafo che va giù: gobbe di schiuma basse, una dopo l'altra, pochi getti e un po' di nebbia. Niente fuoco
	&"ribolle": {
		"fogli": [&"acqua", &"fumo"], "durata": 10.0, "scossa": 0.0, "raggio_scossa": 1.0,
		"strati": [
			{"disegno": "b", "acqua": true, "primo": 0.1, "n": 24, "ritardo": [0.0, 7.0], "a_passo": true, "vita": [1.1, 1.9], "r0": [1.6, 2.6], "r1": [4.0, 6.5], "cresce": 0.5, "posto": 13.0, "schiaccia": 0.0, "vel": [2.0, 4.5], "cono": 35.0, "spinta": -4.5, "attrito": 1.0, "vento": 0.2, "compare": 0.12, "sparisce": 0.35,
				"tinta": Color("#f6fafb"), "tinta2": Color("#dbe8ec"), "opacita": 0.85, "contatto": 0.8, "angolo": [-3.1, 3.1]},
			{"disegno": "a", "acqua": true, "forma": "asse", "n": 9, "ritardo": [0.0, 6.5], "a_passo": true, "vita": [1.4, 2.2], "r0": [3.0, 5.5], "r1": [3.0, 5.5], "posto": 10.0, "schiaccia": 0.0, "asse_piega": 0.6, "tempo": 1.3, "vento": 0.2, "compare": 0.10, "sparisce": 0.7,
				"tinta": Color("#eaf3f6"), "tinta2": Color("#cfe0e4"), "opacita": 0.85, "contatto": 0.6},
			{"disegno": "b", "acqua": true, "n": 6, "ritardo": [0.5, 5.0], "a_passo": true, "vita": [3.0, 4.5], "r0": [4.0, 6.0], "r1": [9.0, 13.0], "posto": 10.0, "schiaccia": 0.1, "alzata": 2.0, "vel": [0.3, 1.5], "spinta": 0.05, "attrito": 0.9, "vento": 1.0,
				"compare": 0.3, "sparisce": 0.35, "tinta": Color("#f4f8fa"), "opacita": 0.22, "contatto": 3.0, "angolo": [-3.1, 3.1]},
		],
	},
	# i cannoni di bordo: vampa larga e corta, fumo bruno che il vento porta via
	&"salva": {
		"fogli": [&"flak", &"fumo"], "durata": 6.0, "lampo": {"colore": Color(1.0, 0.7, 0.4), "forza": 7.0, "raggio": 90.0, "secondi": 0.14}, "scossa": 0.4, "raggio_scossa": 300.0,
		"strati": [
			{"disegno": "b", "n": 5, "ritardo": [0.02, 0.18], "vita": [3.0, 5.5], "r0": [1.6, 2.6], "r1": [6.0, 9.0], "posto": 1.0, "vel": [14.0, 34.0], "cono": 16.0, "attrito": 2.2, "spinta": 0.35, "vento": 1.0,
				"compare": 0.03, "sparisce": 0.2, "tinta": Color("#8d7f70"), "tinta2": Color("#a89c8e"), "opacita": 0.7, "contatto": 1.0, "angolo": [-3.1, 3.1], "giro": [-0.1, 0.1]},
			{"disegno": "a", "n": 1, "vita": [0.9, 1.1], "r0": [4.0, 5.0], "r1": [5.0, 6.0], "vel": [18.0, 22.0], "cono": 3.0, "attrito": 3.0, "vento": 1.0, "compare": 0.0, "sparisce": 0.4, "tinta": Color("#8d7f70"), "emissione": 1.05, "angolo": [-3.1, 3.1]},
			{"disegno": LAMPO, "n": 1, "vita": [0.05, 0.07], "r0": [4.0, 5.0], "r1": [6.0, 7.0], "emissione": 1.8, "giorno": 0.0, "sparisce": 0.5, "angolo": [-3.1, 3.1]},
		],
	},
	# carburante sull'acqua dopo un tuffo: come l'incendio ma basso, largo e più breve
	&"fuoco_mare": {
		"fogli": [&"fiamma", &"fumo"], "durata": 0.0, "lampo": {}, "scossa": 0.0,
		"strati": [
			{"disegno": "b", "n": 16, "ritardo": [0.0, 12.0], "a_passo": true, "vita": [12.0, 12.0], "r0": [1.8, 2.6], "r1": [9.0, 13.0], "cresce": 0.72, "posto": 4.0, "schiaccia": 0.0, "alzata": 2.0, "vel": [1.5, 3.0], "cono": 12.0, "attrito": 0.25, "spinta": 0.95, "vento": 1.0,
				"compare": 0.04, "sparisce": 0.28, "tinta": Color("#332e2b"), "tinta2": Color("#4c4540"), "opacita": 0.9, "sotto": 1.4, "cala": 14.0, "contatto": 0.6, "angolo": [-3.1, 3.1], "giro": [-0.07, 0.07], "ripete": true},
			{"disegno": "a", "forma": "asse", "n": 7, "ritardo": [0.0, 1.2], "a_passo": true, "vita": [1.2, 1.2], "r0": [1.8, 3.6], "r1": [1.8, 3.6], "posto": 6.0, "schiaccia": 0.0, "asse_piega": 0.2, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#5a4a40"), "contatto": 0.3, "ripete": true},
			{"disegno": BAGLIORE, "n": 1, "fisso": true, "vita": [1.2, 1.2], "r0": [11.0, 11.0], "r1": [11.0, 11.0], "alzata": 2.0, "emissione": 0.3, "giorno": 0.0, "compare": 0.0, "sparisce": 1.0, "tinta": ALONE, "ripete": true},
		],
	},
	# un hangar: fiamme su tutta la pianta, che escono alte dal tetto sfondato. Il fumo di questi tre fa la stessa strada della «colonna»,
	# che gli sta sempre sopra: qui c'è solo il primo tratto, quello che si guarda da vicino
	&"rogo": {
		"fogli": [&"fiamma", &"fumo"], "durata": 0.0, "lampo": {}, "scossa": 0.0,
		"strati": [
			{"disegno": "b", "n": 24, "fisso": true, "ritardo": [0.0, 15.0], "a_passo": true, "vita": [15.0, 15.0], "r0": [7.0, 10.0], "r1": [32.0, 44.0], "cresce": 0.6, "posto": 18.0, "schiaccia": 0.1, "alzata": 9.0, "vel": [7.5, 10.5], "cono": 8.0, "attrito": 0.06, "spinta": 0.3, "vento": 0.8,
				"compare": 0.04, "sparisce": 0.35, "tinta": Color("#1d1a18"), "tinta2": Color("#332e2a"), "opacita": 0.96, "sotto": 1.5, "cala": 9.0, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.06, 0.06], "ripete": true},
			{"disegno": "a", "forma": "asse", "n": 17, "fisso": true, "ritardo": [0.0, 1.7], "a_passo": true, "vita": [1.7, 1.7], "r0": [6.0, 13.0], "r1": [6.0, 13.0], "posto": 22.0, "schiaccia": 0.0, "asse_piega": 0.12, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#4a3c33"), "contatto": 0.6, "ripete": true},
			{"disegno": BAGLIORE, "n": 1, "fisso": true, "vita": [1.2, 1.2], "r0": [20.0, 20.0], "r1": [20.0, 20.0], "alzata": 8.0, "emissione": 0.3, "giorno": 0.0, "compare": 0.0, "sparisce": 1.0, "tinta": ALONE, "ripete": true},
		],
	},
	# aerei parcheggiati ala contro ala: un fuoco per ognuno, in fila; `verso` è la direzione della fila
	&"fila": {
		"fogli": [&"fiamma", &"fumo"], "durata": 0.0, "lampo": {}, "scossa": 0.0,
		"strati": [
			{"disegno": "b", "n": 30, "fisso": true, "in_fila": 22.0, "ritardo": [0.0, 13.0], "vita": [13.0, 13.0], "r0": [3.0, 4.6], "r1": [19.0, 27.0], "cresce": 0.65, "posto": 3.0, "schiaccia": 0.05, "alzata": 3.5, "vel": [6.0, 9.0], "cono": 8.0, "attrito": 0.06, "spinta": 0.3, "vento": 0.8,
				"compare": 0.04, "sparisce": 0.35, "tinta": Color("#211d1b"), "tinta2": Color("#3a3430"), "opacita": 0.95, "sotto": 1.4, "cala": 10.0, "contatto": 0.8, "angolo": [-3.1, 3.1], "giro": [-0.07, 0.07], "ripete": true},
			{"disegno": "a", "forma": "asse", "n": 20, "fisso": true, "in_fila": 25.0, "ritardo": [0.0, 1.3], "vita": [1.3, 1.3], "r0": [2.6, 6.0], "r1": [2.6, 6.0], "posto": 2.2, "schiaccia": 0.0, "asse_piega": 0.2, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#5a4a40"), "contatto": 0.4, "ripete": true},
		],
	},
	# la nafta di una nave squarciata che brucia sull'acqua del porto: isole di fuoco basse e larghe, fumo che striscia prima di salire
	&"nafta": {
		"fogli": [&"fiamma", &"fumo"], "durata": 0.0, "lampo": {}, "scossa": 0.0,
		"strati": [
			{"disegno": "b", "n": 30, "fisso": true, "ritardo": [0.0, 18.0], "a_passo": true, "vita": [18.0, 18.0], "r0": [9.0, 13.0], "r1": [34.0, 48.0], "cresce": 0.6, "posto": 42.0, "schiaccia": 0.0, "alzata": 5.0, "vel": [5.0, 9.0], "cono": 10.0, "attrito": 0.06, "spinta": 0.3, "vento": 0.8,
				"compare": 0.06, "sparisce": 0.35, "tinta": Color("#1b1816"), "tinta2": Color("#302b28"), "opacita": 0.95, "sotto": 1.5, "cala": 9.0, "contatto": 1.5, "angolo": [-3.1, 3.1], "giro": [-0.06, 0.06], "ripete": true},
			{"disegno": "a", "forma": "asse", "n": 34, "fisso": true, "ritardo": [0.0, 1.5], "vita": [1.5, 1.5], "r0": [4.0, 11.0], "r1": [4.0, 11.0], "posto": 58.0, "schiaccia": 0.0, "asse_piega": 0.25, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#4a3c33"), "contatto": 0.4, "ripete": true},
		],
	},
}

## ciò che si vede da molto lontano e dura: tutti gli esemplari in un disegno solo (colonne/colonne.gd). `righe` = particelle di ognuno
const LUNGHE: Dictionary[StringName, Dictionary] = {
	# la colonna di un grande incendio, alta due chilometri: sotto sbuffi fitti, sopra pochi e grandi, stessa strada per tutti e due.
	# Fra uno sbuffo e il successivo ci sono sempre meno metri del suo raggio: se no si vedono le palle
	&"colonna": {"righe": 62, "fogli": [&"fiamma", &"fumo"], "strati": [
		{"disegno": "b", "primo": 0.12, "n": 26, "fisso": true, "in_scala": true, "ritardo": [0.0, 364.0], "a_passo": true, "vita": [364.0, 364.0], "r0": [44.0, 56.0], "r1": [380.0, 470.0], "cresce": 0.55, "posto": 14.0, "schiaccia": 0.0, "alzata": 10.0, "vel": [8.0, 10.0], "cono": 4.0, "attrito": 0.06, "spinta": 0.30, "vento": 0.8,
			"compare": 0.14, "sparisce": 0.50, "tinta": Color("#38322d"), "tinta2": Color("#4d4640"), "opacita": 0.94, "senza_aria": 0.50, "angolo": [-3.1, 3.1], "giro": [-0.006, 0.006], "ripete": true},
		{"disegno": "b", "n": 30, "fisso": true, "in_scala": true, "ritardo": [0.0, 56.0], "a_passo": true, "vita": [56.0, 56.0], "r0": [24.0, 32.0], "r1": [118.0, 145.0], "cresce": 0.55, "posto": 14.0, "schiaccia": 0.0, "alzata": 12.0, "vel": [8.0, 10.0], "cono": 4.0, "attrito": 0.06, "spinta": 0.30, "vento": 0.8,
			"compare": 0.02, "sparisce": 0.55, "tinta": Color("#1d1a17"), "tinta2": Color("#302a26"), "opacita": 0.97, "senza_aria": 0.50, "sotto": 1.5, "cala": 20.0, "contatto": 3.0, "angolo": [-3.1, 3.1], "giro": [-0.03, 0.03], "ripete": true},
		{"disegno": "a", "forma": "asse", "n": 6, "fisso": true, "ritardo": [0.0, 2.4], "a_passo": true, "vita": [2.4, 2.4], "r0": [16.0, 27.0], "r1": [16.0, 27.0], "posto": 18.0, "schiaccia": 0.0, "asse_piega": 0.1, "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#3a2e28"), "contatto": 1.0, "ripete": true},
	]},
	# il fumogeno dei mortai: segna un punto a chi sta in volo. Bianco pieno, alto un centinaio di metri, piegato dal vento; nasce in
	# pochi secondi, perché chi guarda deve poter dire quale è nato per ultimo. Niente fiamma sotto
	&"fumogeno": {"righe": 32, "fogli": [&"fiamma", &"fumo"], "strati": [
		{"disegno": "b", "n": 22, "fisso": true, "in_scala": true, "ritardo": [0.0, 22.0], "a_passo": true, "vita": [22.0, 22.0], "r0": [7.0, 9.0], "r1": [30.0, 38.0], "cresce": 0.60, "posto": 3.0, "schiaccia": 0.0, "alzata": 4.0, "vel": [7.0, 8.5], "cono": 5.0, "attrito": 0.10, "spinta": 0.28, "vento": 0.8,
			"compare": 0.02, "sparisce": 0.50, "tinta": Color("#e9e7e1"), "tinta2": Color("#f6f4ef"), "opacita": 0.93, "senza_aria": 0.30, "contatto": 3.0, "angolo": [-3.1, 3.1], "giro": [-0.05, 0.05], "ripete": true},
		{"disegno": "b", "n": 10, "fisso": true, "in_scala": true, "ritardo": [0.0, 9.0], "a_passo": true, "vita": [9.0, 9.0], "r0": [6.0, 9.0], "r1": [17.0, 23.0], "cresce": 0.50, "posto": 9.0, "schiaccia": 0.2, "alzata": 4.0, "vel": [1.5, 3.0], "cono": 70.0, "attrito": 0.45, "spinta": 0.10, "vento": 0.7,
			"compare": 0.06, "sparisce": 0.55, "tinta": Color("#dddad3"), "tinta2": Color("#efede7"), "opacita": 0.85, "senza_aria": 0.30, "contatto": 3.0, "angolo": [-3.1, 3.1], "giro": [-0.08, 0.08], "ripete": true},
	]},
	# il cielo sopra un porto attaccato: scoppi neri che si aprono e restano appesi in un velo di fumo, traccianti che salgono da ogni
	# parte. È scena: chi ferisce è la contraerea della simulazione, e per questo vicino a chi guarda non scoppia niente
	&"sbarramento": {"righe": 172, "fogli": [&"flak", &"fumo"], "strati": [
		{"disegno": "b", "primo": 0.3, "n": 16, "fisso": true, "ritardo": [0.0, 60.0], "a_passo": true, "vita": [60.0, 60.0], "r0": [90.0, 130.0], "r1": [210.0, 300.0], "posto": 800.0, "schiaccia": 0.35, "alzata": 1150.0, "sparpaglia": 700.0, "lontano": 500.0, "attrito": 1.0, "vento": 0.8,
			"compare": 0.3, "sparisce": 0.5, "tinta": Color("#68646a"), "tinta2": Color("#827d84"), "opacita": 0.27, "angolo": [-3.1, 3.1], "ripete": true},
		{"disegno": "b", "primo": 0.10, "tempo": 0.55, "n": 112, "fisso": true, "salva": 4, "ritardo": [0.0, 38.0], "vita": [38.0, 38.0], "r0": [17.0, 24.0], "r1": [46.0, 74.0], "cresce": 0.40, "posto": 850.0, "schiaccia": 0.3, "alzata": 1200.0, "sparpaglia": 900.0, "lontano": 300.0, "attrito": 1.0, "vento": 0.8,
			"compare": 0.01, "sparisce": 0.20, "tinta": Color("#3c393e"), "tinta2": Color("#5b565d"), "opacita": 0.90, "senza_aria": 0.0, "angolo": [-3.1, 3.1], "ripete": true},
		{"disegno": "a", "primo": -0.30, "n": 20, "fisso": true, "salva": 4, "ritardo": [0.0, 3.6], "vita": [3.6, 3.6], "r0": [12.0, 16.0], "r1": [19.0, 26.0], "cresce": 0.4, "posto": 850.0, "schiaccia": 0.3, "alzata": 1200.0, "sparpaglia": 900.0, "lontano": 260.0, "attrito": 1.0, "vento": 0.8,
			"compare": 0.0, "sparisce": 0.25, "tempo": 1.6, "tinta": Color("#524e55"), "tinta2": Color("#6a666d"), "emissione": 1.08, "angolo": [-3.1, 3.1], "ripete": true},
		{"disegno": SCINTILLA, "forma": "scintilla", "n": 24, "fisso": true, "ritardo": [0.0, 3.1], "a_passo": true, "vita": [3.1, 3.1], "r0": [0.30, 0.36], "r1": [0.20, 0.24], "posto": 350.0, "schiaccia": 0.0, "sparpaglia": 450.0, "lontano": 160.0, "vel": [620.0, 780.0], "cono": 24.0, "attrito": 0.30, "spinta": -9.8, "vento": 0.0,
			"posa": 0.055, "emissione": 1.7, "spegne": 0.5, "giorno": 0.0, "compare": 0.02, "sparisce": 0.8, "tinta": Color(1.0, 0.42, 0.16), "ripete": true},
	]},
}

## gli scoppi contraerei visti da lontano (Davide, 24/12: «la cortina di esplosioni sopra le navi, per capire dove stanno gli aerei»): uno per
## evento, tutti in un disegno solo, ad anello (scoppi.gd, `cortina`). Da vicino c'è l'effetto intero «flak». Raggi grandi: a 5 km si devono
## ancora contare
const CORTINA: Dictionary = {"fogli": [&"flak", &"fumo"], "strati": [
	{"disegno": "b", "primo": 0.3, "n": 1, "ritardo": [0.04, 0.12], "vita": [6.0, 9.0], "r0": [11.0, 14.0], "r1": [30.0, 40.0], "attrito": 1.0, "spinta": 0.1, "vento": 1.0,
		"compare": 0.02, "sparisce": 0.12, "tinta": Color("#45464b"), "tinta2": Color("#63656a"), "opacita": 0.78, "senza_aria": 0.55, "angolo": [-3.1, 3.1], "giro": [-0.1, 0.1]},
	{"disegno": "a", "primo": -0.30, "n": 1, "vita": [0.9, 1.3], "r0": [9.0, 11.0], "r1": [18.0, 22.0], "cresce": 0.3, "attrito": 1.0, "vento": 1.0, "compare": 0.0, "sparisce": 0.05,
		"tinta": Color("#6a6b70"), "emissione": 1.05, "senza_aria": 0.55, "angolo": [-3.1, 3.1]},
	# il lampo: di giorno un punto di luce che scatta, non una pallina arancione (29/12); al buio cresce e resta (scoppi.gd, `cortina`)
	{"disegno": BAGLIORE, "n": 1, "vita": [0.05, 0.08], "r0": [10.0, 13.0], "r1": [5.0, 6.0], "emissione": 2.6, "giorno": 0.0, "sparisce": 0.2, "tinta": Color(1.0, 0.80, 0.52)},
]}

## colpi e schizzi piccoli: tanti insieme, tutti in un disegno solo (scoppi.gd, `colpetto`)
const COLPETTI: Dictionary[StringName, Dictionary] = {
	# un proiettile sulla lamiera: un lampo secco e poche scintille, e basta. Una raffica buona sono venti centri al secondo: con fumo e
	# pezzetti a ogni colpo l'aereo inseguito spariva (Davide, 22/12: «meno fumi, meno cose»)
	# Arancio acceso, non crema: contro il cielo chiaro dell'orizzonte il crema non si vedeva (25/12)
	# Da lontano cresce (`cresce` in Scoppi.colpetto): a grandezza vera, a 300 metri, su un telefono è mezzo pixel
	&"lamiera": {"strati": [
		{"disegno": LAMPO, "n": 1, "vita": [0.07, 0.10], "r0": [1.0, 1.3], "r1": [1.4, 1.75], "eredita": 1.0, "attrito": 0.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.5, "tinta": Color(1.0, 0.60, 0.26), "angolo": [-3.1, 3.1]},
		{"disegno": SCINTILLA, "forma": "scintilla", "n": 6, "fisso": true, "vita": [0.22, 0.60], "r0": [0.045, 0.070], "r1": [0.012, 0.02], "vel": [14.0, 42.0], "cono": 70.0, "eredita": 0.92, "attrito": 1.6, "spinta": -9.8, "posa": 0.020, "emissione": 1.9, "spegne": 1.0, "giorno": 0.0, "sparisce": 0.5, "tinta": Color(1.0, 0.52, 0.18), "fino_a": 900.0},
	]},
	# ogni tanto, insieme al lampo: la lamiera che si strappa, con un velo di fumo (Effetti, `STRAPPO`)
	&"strappo": {"strati": [
		{"disegno": "b", "primo": 0.25, "n": 1, "vita": [0.35, 0.50], "r0": [0.35, 0.50], "r1": [1.0, 1.4], "vel": [1.0, 4.0], "eredita": 0.72, "attrito": 1.8, "compare": 0.05, "sparisce": 0.1, "tinta": Color("#a9a49d"), "opacita": 0.2, "lontano": 16.0, "angolo": [-3.1, 3.1]},
		{"disegno": SCHEGGE, "n": 2, "vita": [0.6, 0.9], "r0": [0.40, 0.55], "r1": [0.8, 1.1], "vel": [5.0, 13.0], "cono": 70.0, "eredita": 0.86, "attrito": 0.9, "spinta": -9.8, "cresce": 0.8, "compare": 0.01, "sparisce": 0.7, "pelle": true, "lontano": 6.0, "tinta": Color("#9aa0a2"), "angolo": [-3.1, 3.1], "giro": [-7.0, 7.0], "fino_a": 250.0},
	]},
	# un 20 mm che scoppia sulla lamiera
	&"granata": {"strati": [
		{"disegno": "b", "primo": 0.25, "n": 2, "vita": [0.7, 1.2], "r0": [0.8, 1.2], "r1": [2.4, 3.6], "posto": 0.35, "vel": [1.0, 5.0], "eredita": 0.74, "attrito": 1.6, "compare": 0.05, "sparisce": 0.1, "tinta": Color("#6f6962"), "opacita": 0.42, "lontano": 16.0, "angolo": [-3.1, 3.1]},
		{"disegno": SCHEGGE, "n": 2, "vita": [0.8, 1.4], "r0": [0.50, 0.70], "r1": [1.0, 1.3], "vel": [6.0, 16.0], "cono": 90.0, "eredita": 0.84, "attrito": 0.9, "spinta": -9.8, "cresce": 0.8, "compare": 0.01, "sparisce": 0.7, "pelle": true, "lontano": 6.0, "tinta": Color("#9aa0a2"), "angolo": [-3.1, 3.1], "giro": [-8.0, 8.0], "fino_a": 600.0},
		{"disegno": LAMPO, "n": 1, "vita": [0.10, 0.14], "r0": [1.6, 2.1], "r1": [2.3, 3.0], "eredita": 1.0, "attrito": 0.0, "emissione": 1.9, "giorno": 0.0, "sparisce": 0.5, "tinta": Color(1.0, 0.84, 0.55), "angolo": [-3.1, 3.1]},
		{"disegno": SCINTILLA, "forma": "scintilla", "n": 11, "vita": [0.25, 0.75], "r0": [0.035, 0.06], "r1": [0.01, 0.02], "vel": [16.0, 52.0], "cono": 90.0, "eredita": 0.92, "attrito": 1.6, "spinta": -9.8, "posa": 0.022, "emissione": 1.9, "spegne": 1.0, "giorno": 0.0, "sparisce": 0.5, "tinta": Color(1.0, 0.66, 0.3), "fino_a": 1200.0},
	]},
	# un proiettile in mare: una colonnina sottile, più alta che larga. Si parte dal dodicesimo disegno: i primi sono un blocchetto bianco (Davide: «senza cubetti»)
	&"mare": {"strati": [
		{"disegno": "a", "acqua": true, "forma": "asse", "primo": 0.36, "n": 1, "vita": [0.9, 1.2], "r0": [2.6, 3.6], "r1": [2.6, 3.6], "asse_piega": 0.10, "tempo": 1.42, "vento": 0.2, "compare": 0.0, "sparisce": 0.7, "tinta": Color("#eef5f8"), "contatto": 0.12},
	]},
	# un proiettile a terra: sbuffo di sabbia che scatta in su
	&"terra": {"strati": [
		{"disegno": "b", "primo": 0.2, "n": 2, "vita": [0.9, 1.6], "r0": [0.35, 0.6], "r1": [1.6, 2.5], "vel": [2.0, 7.0], "cono": 30.0, "attrito": 2.8, "spinta": 0.3, "vento": 0.8, "compare": 0.04, "sparisce": 0.2, "tinta": Color("#b0a08a"), "opacita": 0.75, "contatto": 0.3, "angolo": [-3.1, 3.1]},
		{"disegno": SCINTILLA, "forma": "scintilla", "n": 2, "vita": [0.2, 0.4], "r0": [0.025, 0.035], "r1": [0.01, 0.015], "vel": [10.0, 26.0], "cono": 60.0, "attrito": 1.5, "spinta": -9.8, "posa": 0.02, "emissione": 1.7, "spegne": 1.0, "giorno": 0.0, "sparisce": 0.5, "tinta": Color(1.0, 0.7, 0.36), "fino_a": 300.0},
	]},
	# dietro a un carro o a una jeep in marcia (veicoli_visti.gd): chiara, bassa, si scioglie in due secondi
	&"polvere": {"strati": [
		{"disegno": "b", "primo": 0.3, "n": 1, "vita": [1.5, 2.3], "r0": [0.7, 1.0], "r1": [2.6, 3.8], "vel": [0.6, 1.6], "cono": 40.0, "eredita": 1.0, "attrito": 1.6, "spinta": 0.15, "vento": 0.8, "compare": 0.12, "sparisce": 0.15, "tinta": Color("#80817c"), "opacita": 0.36, "contatto": 0.5, "angolo": [-3.1, 3.1], "giro": [-0.2, 0.2]},
	]},
	# sotto un aereo che corre o passa raso (Effetti._raso): a terra la polvere si alza ai lati, sull'acqua una nebbiolina bassa.
	# `lontano`: chi ci sta dentro con la camera non ne resta accecato
	&"polverone": {"strati": [
		{"disegno": "b", "primo": 0.5, "n": 1, "vita": [1.5, 2.4], "r0": [0.9, 1.4], "cresce": 0.7, "r1": [4.2, 6.2], "vel": [3.0, 6.0], "cono": 25.0, "eredita": 0.62, "attrito": 1.1, "spinta": 0.25, "vento": 0.8, "compare": 0.02, "sparisce": 0.2, "tinta": Color("#ab9c7c"), "tinta2": Color("#978a6f"), "opacita": 0.26, "contatto": 0.6, "lontano": 5.0, "angolo": [-3.1, 3.1], "giro": [-0.3, 0.3]},
	]},
	# la fumata di un cannone delle portaerei: esce dritta dalla canna, si allarga e il vento la porta via. Resta più piccola della nave
	&"fumata": {"strati": [
		{"disegno": "b", "primo": 0.3, "n": 3, "ritardo": [0.02, 0.10], "vita": [2.2, 3.8], "r0": [1.0, 1.7], "cresce": 0.6, "r1": [4.5, 7.0], "vel": [10.0, 30.0], "cono": 11.0, "eredita": 0.4, "attrito": 2.2, "spinta": 0.35, "vento": 1.0, "compare": 0.03, "sparisce": 0.2, "tinta": Color("#8d7f70"), "tinta2": Color("#a89c8e"), "opacita": 0.62, "contatto": 1.0, "angolo": [-3.1, 3.1], "giro": [-0.1, 0.1]},
	]},
	&"nebbia_mare": {"strati": [
		{"disegno": "b", "acqua": true, "primo": 0.72, "n": 1, "vita": [0.9, 1.6], "r0": [1.3, 1.9], "r1": [4.4, 6.4], "vel": [3.0, 6.5], "cono": 25.0, "eredita": 0.68, "attrito": 1.1, "spinta": -0.8, "vento": 1.0, "compare": 0.02, "sparisce": 0.2, "tinta": Color("#f2f6f8"), "opacita": 0.12, "contatto": 0.6, "lontano": 5.0, "angolo": [-3.1, 3.1], "giro": [-0.3, 0.3]},
	]},
	# la gomma ferma che tocca e prende di colpo la velocità della pista: uno sbuffo chiaro per ruota (Davide, 16/12)
	&"gomma": {"strati": [
		{"disegno": "b", "primo": 0.25, "n": 2, "vita": [0.45, 0.85], "r0": [0.25, 0.40], "r1": [1.3, 2.1], "vel": [0.5, 3.0], "cono": 60.0, "eredita": 0.3, "attrito": 2.2, "spinta": 0.4, "vento": 1.0, "compare": 0.03, "sparisce": 0.15, "tinta": Color("#cfcbc4"), "opacita": 0.6, "angolo": [-3.1, 3.1]},
	]},
}
const FOGLI_COLPETTI: Array[StringName] = [&"acqua", &"fumo"]

## gli aerei e le navi colpiti: strati scritti a mano a mano da aerei.gd e navi.gd, un disegno per mezzo
const AEREI: Dictionary = {"fogli": [&"fiamma", &"fumo"], "strati": [
	# 0: fumo sottile o vapore   1: fumo denso   2: fumo acceso dal fuoco   3: fiamma attaccata all'aereo
	# i primi tre compaiono tardi (quando si toccano fra loro): fino a lì il fumo è il nastro
	{"disegno": "b", "primo": 0.30, "vita": [3.0, 4.2], "r0": [0.6, 0.9], "r1": [6.6, 8.6], "attrito": 3.0, "spinta": 0.4, "vento": 0.9, "cresce": 0.6, "compare": 0.70, "sparisce": 0.55, "tinta": Color("#a5a29d"), "tinta2": Color("#bdbab6"), "opacita": 0.40, "contatto": 1.0, "dirada": 0.88, "angolo": [-3.1, 3.1], "giro": [-0.2, 0.2]},
	{"disegno": "b", "primo": 0.30, "vita": [4.6, 6.0], "r0": [0.8, 1.2], "r1": [8.0, 11.5], "attrito": 3.0, "spinta": 0.6, "vento": 0.9, "cresce": 0.6, "compare": 0.50, "sparisce": 0.45, "tinta": Color("#34302e"), "tinta2": Color("#46423e"), "opacita": 0.80, "contatto": 1.0, "dirada": 0.88, "angolo": [-3.1, 3.1], "giro": [-0.2, 0.2]},
	{"disegno": "b", "primo": 0.30, "vita": [5.0, 6.4], "r0": [1.0, 1.5], "r1": [10.0, 14.0], "attrito": 3.0, "spinta": 0.8, "vento": 0.9, "cresce": 0.6, "compare": 0.42, "sparisce": 0.45, "tinta": Color("#2b2825"), "tinta2": Color("#3e3a37"), "opacita": 0.90, "contatto": 1.0, "dirada": 0.88, "angolo": [-3.1, 3.1], "giro": [-0.2, 0.2]},
	{"disegno": "a", "forma": "asse", "vita": [1.2, 1.2], "r0": [1.6, 2.2], "r1": [1.6, 2.2], "compare": 0.0, "sparisce": 1.0, "emissione": 1.05, "tinta": Color("#4a3c33"), "ripete": true, "opacita": 0.95},
	# 4: la colonna nera di una nave   5: le fiamme sul ponte   6: il vapore quando il mare arriva sul fuoco
	{"disegno": "b", "vita": [19.0, 21.0], "r0": [4.0, 5.4], "r1": [15.0, 22.0], "vel": [2.5, 4.0], "attrito": 0.22, "spinta": 1.15, "vento": 1.0, "cresce": 0.55, "compare": 0.03, "sparisce": 0.30, "tinta": Color("#25211f"), "tinta2": Color("#3d3733"), "opacita": 0.95,
		"sotto": 1.4, "cala": 16.0, "contatto": 0.6, "angolo": [-3.1, 3.1], "giro": [-0.07, 0.07]},
	{"disegno": "a", "forma": "asse", "vita": [1.2, 1.2], "r0": [5.6, 8.6], "r1": [5.6, 8.6], "compare": 0.0, "sparisce": 1.0, "emissione": 1.0, "tinta": Color("#5a4a40"), "contatto": 0.4, "ripete": true},
	{"disegno": "b", "acqua": true, "primo": 0.2, "vita": [3.5, 6.0], "r0": [2.0, 3.2], "r1": [10.0, 16.0], "attrito": 0.9, "spinta": 1.6, "vento": 1.0, "compare": 0.08, "sparisce": 0.25, "tinta": Color("#dfe4e6"), "opacita": 0.36, "contatto": 4.0, "angolo": [-3.1, 3.1], "giro": [-0.1, 0.1]},
	# 7: il chiarore che trema ai piedi di un fuoco sul ponte
	{"disegno": BAGLIORE, "vita": [0.8, 0.8], "r0": [9.0, 9.0], "r1": [9.0, 9.0], "emissione": 0.34, "giorno": 0.0, "compare": 0.0, "sparisce": 1.0, "tinta": ALONE, "ripete": true},
]}
