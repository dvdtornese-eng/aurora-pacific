@abstract
class_name Partita
extends RefCounted
## Una partita intera, dal via alla fine: la simulazione vista da fuori. La realizza Battaglia (area volo-ia).
## Regole: passo fisso, stesso seme e stessi comandi = stessa partita su ogni dispositivo (replay e classifiche).

## Cresce a ogni modifica che cambia l'esito di una partita: i replay fatti con un altro numero non si riproducono.
const VERSIONE_REGOLE: int = 1
const DT: float = 1.0 / 60.0

var seme: int = 1
var missione: StringName = &""     ## chiave in dati/campagna/, vuoto = volo libero
var passo_n: int = 0
var finita: bool = false
var esito: StringName = &""        ## vittoria, sconfitta, abbandono
var mondo: MondoSim = MondoSim.new()
var giocatore: Aereo = null
var aerei: Array[Aereo] = []
var navi: Array[Nave] = []
var altri: Array[Mezzo] = []       ## siluri, veicoli, installazioni
var eventi: Array[Evento] = []     ## solo quelli dell'ultimo passo: Sessione li distribuisce subito dopo


## prepara la partita dai dati della missione (vuoto = volo libero)
@abstract func prepara(dati_missione: Dictionary, seme_partita: int) -> void

## fa avanzare tutto di DT. `c` sono i comandi del giocatore in questo passo: non va conservato, va letto e basta
@abstract func passo(c: ComandiVolo) -> void


func secondi() -> float:
	return passo_n * DT


func mezzo(id: int) -> Mezzo:
	for a: Aereo in aerei:
		if a.id == id:
			return a
	for n: Nave in navi:
		if n.id == id:
			return n
	for m: Mezzo in altri:
		if m.id == id:
			return m
	return null
