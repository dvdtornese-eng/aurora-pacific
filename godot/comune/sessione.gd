extends Node
## La partita in corso e il suo orologio. È l'unico posto che fa avanzare la simulazione e che ne distribuisce gli eventi.
##   ordine di un passo: comandi -> Partita.passo -> passo_fatto -> un segnale `evento` per ogni cosa successa
## Il rallentatore usa Engine.time_scale (rallenta anche le particelle), la pausa get_tree().paused.

signal partita_iniziata(p: Partita)
signal passo_fatto
signal evento(e: Evento)
signal partita_finita(esito: StringName)
signal partita_chiusa

var partita: Partita = null
var sorgente: SorgenteComandi = null
var registrazione: Registrazione = null
var comandi: ComandiVolo = ComandiVolo.new()   ## quelli dell'ultimo passo: li leggono cloche in cabina e HUD
var _rivede: bool = false


func inizia(p: Partita, dati_missione: Dictionary, seme: int, chi_comanda: SorgenteComandi) -> void:
	chiudi()
	p.seme = seme
	p.missione = StringName(dati_missione.get("id", ""))
	p.prepara(dati_missione, seme)
	registrazione = Registrazione.new()
	registrazione.missione = p.missione
	registrazione.seme = seme
	_rivede = false
	_avvia(p, chi_comanda)


## rifà una partita registrata. Falso se è di un'altra versione delle regole: verrebbe diversa
func rivedi(p: Partita, dati_missione: Dictionary, r: Registrazione) -> bool:
	if r.regole != Partita.VERSIONE_REGOLE:
		return false
	chiudi()
	p.seme = r.seme
	p.missione = r.missione
	p.prepara(dati_missione, r.seme)
	registrazione = r
	_rivede = true
	_avvia(p, null)
	return true


func _avvia(p: Partita, chi_comanda: SorgenteComandi) -> void:
	partita = p
	sorgente = chi_comanda
	comandi.azzera()
	partita_iniziata.emit(p)


func chiudi() -> void:
	if partita == null:
		return
	partita = null
	sorgente = null
	Engine.time_scale = 1.0
	get_tree().paused = false
	partita_chiusa.emit()


func _physics_process(_delta: float) -> void:
	un_passo()


## un passo di simulazione. Pubblico per le prove, che lo chiamano senza aspettare l'orologio
func un_passo() -> void:
	if partita == null or partita.finita:
		return
	if _rivede:
		if partita.passo_n >= registrazione.passi():
			return
		registrazione.leggi(partita.passo_n, comandi)
	else:
		if sorgente != null:
			sorgente.leggi(comandi, partita.passo_n)
		registrazione.aggiungi(comandi)
	partita.eventi.clear()
	partita.passo(comandi)
	partita.passo_n += 1
	passo_fatto.emit()
	for e: Evento in partita.eventi:
		e.passo = partita.passo_n
		evento.emit(e)
	if partita.finita:
		partita_finita.emit(partita.esito)
