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
var ripresa: Partita = null                    ## il ritratto dell'ultimo punto da cui si può ricominciare
var comandi_fermi: bool = false                ## durante i filmati l'aereo vola dritto da solo, chi gioca non lo tocca
var _rifatti: ComandiVolo = ComandiVolo.new()
var _rivede: bool = false
var _ripresa_finale: bool = false
var _fine_detta: bool = false


func inizia(p: Partita, dati_missione: Dictionary, seme: int, chi_comanda: SorgenteComandi) -> void:
	chiudi()
	SchedaMezzo.ripieghi = dati_missione.get("ripiego_modelli", {})
	p.seme = seme
	p.missione = StringName(dati_missione.get("id", ""))
	p.prepara(dati_missione, seme)
	registrazione = Registrazione.new()
	registrazione.missione = p.missione
	registrazione.seme = seme
	ripresa = null
	_rivede = false
	_avvia(p, chi_comanda)


## ricomincia dall'ultimo punto di ripresa della partita appena giocata, quante volte si vuole. Falso se non ce n'è uno
func riprendi(chi_comanda: SorgenteComandi) -> bool:
	if ripresa == null:
		return false
	var p: Partita = ripresa.istantanea()
	chiudi()
	registrazione.dati.resize(p.passo_n * Registrazione.BYTE_PASSO)      # i comandi fin lì sono gli stessi: il replay resta intero
	_rivede = false
	_avvia(p, chi_comanda)
	return true


## rifà una partita registrata. Falso se è di un'altra versione delle regole: verrebbe diversa
func rivedi(p: Partita, dati_missione: Dictionary, r: Registrazione) -> bool:
	if r.regole != Partita.VERSIONE_REGOLE:
		return false
	chiudi()
	SchedaMezzo.ripieghi = dati_missione.get("ripiego_modelli", {})
	p.seme = r.seme
	p.missione = r.missione
	p.prepara(dati_missione, r.seme)
	registrazione = r
	_rivede = true
	_avvia(p, null)
	return true


## rivede la partita appena giocata a partire da un suo ritratto, con i comandi registrati da lì in poi (RipresaFinale)
func rigioca(ritratto: Partita) -> void:
	chiudi()
	_rivede = true
	_ripresa_finale = true
	_avvia(ritratto, null)


## manda avanti una copia della partita coi comandi registrati, senza che nessuno la veda o la senta (RipresaFinale)
func rifai_un_passo(copia: Partita) -> void:
	registrazione.leggi(copia.passo_n, _rifatti)
	copia.eventi.clear()
	copia.passo(_rifatti)
	copia.passo_n += 1


## si sta guardando un pezzo di ciò che si è appena giocato: niente strumenti, e chi premia o parla alla radio non lo fa due volte
func in_ripresa() -> bool:
	return partita != null and _ripresa_finale


func _avvia(p: Partita, chi_comanda: SorgenteComandi) -> void:
	partita = p
	sorgente = chi_comanda
	_fine_detta = false
	comandi.azzera()
	partita_iniziata.emit(p)


func chiudi() -> void:
	if partita == null:
		return
	partita = null
	sorgente = null
	comandi_fermi = false
	_ripresa_finale = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	partita_chiusa.emit()


func _physics_process(_delta: float) -> void:
	un_passo()


## un passo di simulazione. Pubblico per le prove, che lo chiamano senza aspettare l'orologio
func un_passo() -> void:
	if partita == null:
		return
	if _rivede:
		if partita.passo_n >= registrazione.passi():
			return
		registrazione.leggi(partita.passo_n, comandi)
	else:
		if comandi_fermi:
			partita.tieni_dritto(comandi)
		elif sorgente != null:
			sorgente.leggi(comandi, partita.passo_n)
		registrazione.aggiungi(comandi)
	partita.eventi.clear()
	partita.passo(comandi)
	partita.passo_n += 1
	passo_fatto.emit()
	for e: Evento in partita.eventi:
		e.passo = partita.passo_n
		evento.emit(e)
	if partita != null and partita.ripresa_chiesta:
		partita.ripresa_chiesta = false
		if not _rivede:
			ripresa = partita.istantanea()
	# l'esito si dice una volta sola; la partita va avanti finché la scena non cambia, così l'aereo non si ferma a mezz'aria
	if partita != null and partita.finita and not _fine_detta:
		_fine_detta = true
		partita_finita.emit(partita.esito)
