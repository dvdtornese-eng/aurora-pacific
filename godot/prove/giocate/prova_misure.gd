extends "res://prove/nucleo/base_battaglia.gd"
## Il controllo della partita giocata (misure.gd): se i colpi passano accanto, se il nemico si supera subito o se lo schermo si riempie di
## tasti, deve accorgersene. Il 22/12 Davide non riusciva a colpire nessuno mentre tutte le prove erano verdi.

const Misure := preload("res://prove/giocate/misure.gd")
const PRETESE: String = "segno:20,primo:60,sorpassi:40,tasti:4,vuoto:60,cade:1.2,dura:6"


func _buone() -> Misure:
	var m: Misure = Misure.new()
	m.sparati = 400
	m.a_segno = 100
	m.primo_sparo = 20.0
	m.primo_abbattuto = 41.0
	m.agganci = 8
	m.sorpassi = 2
	m.tasti = 3
	m.vuoto = 40.0
	m.caduti[true] = [0.4, 2.5, 2.7, 3.1, 4.7]
	return m


func prova_una_partita_buona_passa() -> void:
	uguale(_buone().mancate(PRETESE, 300.0).size(), 0, "colpi a segno, un abbattimento, pochi tasti")


func prova_ogni_difetto_si_vede() -> void:
	var casi: Dictionary[String, Callable] = {
		"6 colpi su 100, come il 22/12": func(m: Misure) -> void: m.a_segno = 24,
		"nessuno sparo": func(m: Misure) -> void: m.sparati = 0,
		"nessun abbattimento": func(m: Misure) -> void: m.primo_abbattuto = -1.0,
		"il primo dopo due minuti": func(m: Misure) -> void: m.primo_abbattuto = 140.0,
		"sempre superato": func(m: Misure) -> void: m.sorpassi = 6,
		"otto tasti": func(m: Misure) -> void: m.tasti = 8,
		"due minuti nel vuoto": func(m: Misure) -> void: m.vuoto = 128.0,
		"caccia che cadono con due o tre colpi": func(m: Misure) -> void: m.caduti[true] = [0.1, 0.2, 0.3, 0.3, 2.9],
		"caccia che non cadono mai": func(m: Misure) -> void: m.caduti[true] = [2.0, 7.5, 8.0, 9.0],
		"schermo mai guardato": func(m: Misure) -> void: m.tasti = 0,
	}
	for che: String in casi:
		var m: Misure = _buone()
		casi[che].call(m)
		verifica(m.mancate(PRETESE, 300.0).size() >= 1, che)
	verifica(_buone().mancate("segn:20", 300.0).size() == 1, "una soglia scritta male non passa in silenzio")


## contati nel motore vero: chi sta in coda, chi passa oltre
func prova_conta_la_coda_e_il_sorpasso() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("val", "d3a", "nemici", 1, [0, 3000, -200], 0, {"tipo": "pattuglia", "punti": [[0, 3000, -9000]]})]))
	var m: Misure = Misure.new()
	var lui: Aereo = b.aerei[1]
	var io: Aereo = b.giocatore
	lui.pos = io.pos + io.avanti() * 200.0
	lui.assetto = io.assetto
	for i: int in 60:
		m.passo(b)
	uguale(m.agganci, 1, "uno solo in coda")
	vicino(m.in_coda_s, 1.0, 0.01, "un secondo in coda")
	lui.pos = io.pos - io.avanti() * 50.0
	m.passo(b)
	uguale(m.sorpassi, 1, "superato")
	m.passo(b)
	uguale(m.sorpassi, 1, "e si conta una volta")
