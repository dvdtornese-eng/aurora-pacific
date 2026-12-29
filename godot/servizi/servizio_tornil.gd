class_name ServizioTornil
extends ServizioConto
## La carriera nell'account di tornil.it. La copia di lavoro resta sul dispositivo (ServizioLocale) e si gioca sempre,
## anche senza rete; con l'accesso fatto le due si uniscono in secondo piano. Il sito numera le scritture («giro»): se un
## altro dispositivo ha scritto nel frattempo, risponde con la sua carriera, si unisce e si riprova.

var locale: ServizioLocale
var chiamate: ChiamateTornil
var attesa_s: float = 2.0          ## le modifiche vicine partono insieme
var riprova_s: float = 30.0        ## primo ritentativo; poi raddoppia
var riprova_max_s: float = 300.0
var riguarda_s: float = 5.0        ## tornando nell'app

var _epoca: int = 0                # esci() la alza: le risposte rimaste per strada si ignorano
var _occupato: bool = false
var _accesso: bool = false
var _modifiche: int = 0
var _lette: int = 0
var _errori: int = 0
var _prenotazione: int = 0
var _ultimo_ms: int = -1000000
var _futura: bool = false
var _uscendo: bool = false
var _non_uscito: bool = false     # nel browser: l'uscita chiesta non è arrivata al sito


func _init(cartella: String = "user://", indirizzo_di_prova: String = "") -> void:
	locale = ServizioLocale.new(cartella)
	chiamate = ChiamateTornil.new(indirizzo_di_prova)
	chiamate.sveglia.connect(_sveglia)
	chiamate.sonno.connect(_sonno)
	chiamate.linea.connect(_linea_tornata)
	# i cookie non si conservano: chi era entrato deve rientrare
	stato = _senza_sessione()


func nome() -> String:
	return locale.conto


func collegato() -> bool:
	return chiamate.utente != ""


func avviso() -> String:
	if _non_uscito:
		return "non_uscito"
	return "futura" if _futura else locale.avviso()


func leggi_carriera() -> Dictionary:
	return locale.leggi_carriera()


func scrivi_carriera(c: Dictionary) -> bool:
	var fatto: bool = locale.scrivi_carriera(c)
	_modifiche += 1
	if collegato():
		if stato != Stato.ERRORE:
			_prenota(attesa_s)
		elif _passati(riprova_s):
			sincronizza()
	return fatto


func accedi(utente: String, password: String) -> Dictionary:
	if _accesso:
		return {"ok": false, "codice": 0}
	_accesso = true
	var prima: Stato = stato
	var epoca: int = _epoca
	_metti(Stato.IN_CORSO)
	var r: Dictionary = await chiamate.accedi(utente, password)
	_accesso = false
	if epoca != _epoca:
		chiamate.dimentica()
		return {"ok": false, "codice": 0}
	if r["codice"] != 200:
		_metti(prima)
		return {"ok": false, "codice": r["codice"]}
	# ciò che era per strada (una ripresa, un salvataggio di prima) non riguarda più nessuno
	_epoca += 1
	_prenotazione += 1
	_occupato = false
	_non_uscito = false
	_collega()
	@warning_ignore("missing_await")
	sincronizza()
	return {"ok": true, "codice": 200}


func esci() -> void:
	if chiamate.web and collegato():
		# nel browser il cookie è del sito e lo chiude solo il sito: se la richiesta non arriva si resta dentro, e lo si dice
		# (se no alla riapertura si rientrava da soli nell'account da cui si era «usciti»)
		if _uscendo:
			return
		_uscendo = true
		var codice: int = await chiamate.chiudi_sessione()
		_uscendo = false
		_non_uscito = _passeggero(codice)
		if _non_uscito:
			stato_cambiato.emit(stato)
			return
		chiamate.dimentica()
	_epoca += 1
	_prenotazione += 1
	_occupato = false
	_futura = false
	@warning_ignore("missing_await")
	chiamate.esci()
	locale.segna_uscito()
	_metti(Stato.OSPITE)


func riprendi() -> void:
	if _accesso:
		return
	var epoca: int = _epoca
	_ultimo_ms = Time.get_ticks_msec()
	var codice: int = await _riconosci()
	if epoca != _epoca:
		return
	if codice == 200:
		_errori = 0
		sincronizza()
	elif _passeggero(codice):
		# senza linea la sessione può essere ancora buona: si richiede più avanti, e intanto non la si dice scaduta
		if not collegato():
			_metti(Stato.ERRORE)
		_riprova_dopo(codice)


func sincronizza() -> void:
	if _occupato or not collegato():
		return
	_occupato = true
	_prenotazione += 1
	var epoca: int = _epoca
	_ultimo_ms = Time.get_ticks_msec()
	_metti(Stato.IN_CORSO)
	var codice: int = await _allinea(epoca)
	if epoca != _epoca:
		return
	_occupato = false
	if codice == 200:
		_errori = 0
		_non_uscito = false
		_metti(Stato.CONNESSO)
		if _modifiche != _lette:
			_prenota(attesa_s)
	elif codice == 401:
		chiamate.dimentica()
		_metti(Stato.SCADUTO)
	else:
		_metti(Stato.ERRORE)
		push_warning("[conto] carriera non sincronizzata (codice %d)" % codice)
		# rifiuti che non cambiano ripetendo (403, 404, 413, versione nuova): niente tentativi a raffica
		if codice not in [403, 404, 413, 426]:
			_riprova_dopo(codice)


## si è in classifica da quando la si guarda la prima volta: aprendola si segnano i punti della carriera, se sono più di quelli che
## il sito conosce. Nient'altro ci mette nessuno
func classifica() -> Dictionary:
	var epoca: int = _epoca
	if chiamate.web:
		# la sessione è del sito: può essere tornata la linea, o un'altra scheda può aver cambiato account
		var prima: String = locale.conto
		var codice: int = await _riconosci()
		if epoca != _epoca:
			return {"codice": 0}
		if codice != 200:
			return {"codice": codice}
		if prima != locale.conto:
			await sincronizza()
	if not collegato():
		return super()
	var r: Dictionary = await chiamate.classifica()
	var punti: int = locale.leggi_carriera()["punti"]
	if epoca == _epoca and r["codice"] == 200 and punti > (0 if r["mio"] == null else int(r["mio"])):
		var s: Dictionary = await chiamate.segna(punti)
		if epoca == _epoca:
			r = await chiamate.classifica() if s["codice"] == 200 else s
	if epoca != _epoca:
		return {"codice": 0}
	if r["codice"] == 401:
		chiamate.dimentica()
		_metti(Stato.SCADUTO)
	return r


func chiudi() -> void:
	_epoca += 1
	_prenotazione += 1
	_occupato = false
	chiamate.chiudi()


## nel browser la sessione è del sito: la si richiede → 200 (e la carriera è di quell'account), 401 non c'è nessuno,
## altro: non si sa
func _riconosci() -> int:
	var epoca: int = _epoca
	var s: Dictionary = await chiamate.sessione()
	if epoca != _epoca:
		return 0
	if s["codice"] != 200:
		return s["codice"]
	if s["utente"] == "":
		chiamate.dimentica()
		_metti(_senza_sessione())
		return 401
	_collega()
	return 200


# guasti che possono passare da soli
static func _passeggero(codice: int) -> bool:
	return codice <= 0 or codice == 429 or codice >= 500


func _riprova_dopo(codice: int) -> void:
	var fra: float = minf(riprova_s * pow(2.0, _errori), riprova_max_s)
	_errori += 1
	_prenota(fra * (4.0 if codice == 429 else 1.0))


func _senza_sessione() -> Stato:
	return Stato.SCADUTO if locale.conto != "" and not locale.uscito else Stato.OSPITE


func _collega() -> void:
	if locale.passa_a(chiamate.utente):
		carriera_cambiata.emit()


# la carriera di qui e quella dell'account diventano una → 200 oppure il motivo per cui non è andata
func _allinea(epoca: int) -> int:
	if chiamate.web:
		# nel browser un'altra scheda può aver cambiato account: si controlla di chi è la sessione
		var s: Dictionary = await chiamate.sessione()
		if epoca != _epoca or s["codice"] != 200:
			return s["codice"]
		if s["utente"] == "":
			return 401
		_collega()
	var r: Dictionary = await chiamate.scarica()
	if epoca != _epoca or r["codice"] != 200:
		return r["codice"]
	if chiamate.web:
		# la lettura non porta il nome: se intanto un'altra scheda ha cambiato account, quei dati non sono di questa carriera
		var di_chi: String = chiamate.utente
		var s: Dictionary = await chiamate.sessione()
		if epoca != _epoca or s["codice"] != 200:
			return s["codice"]
		if s["utente"] != di_chi:
			return 409
	var remota: Variant = r["dati"]
	var giro: int = r["giro"]
	for tentativo: int in 4:
		var mia: Dictionary = locale.leggi_carriera()
		_lette = _modifiche
		var sua: Variant = DocumentoCarriera.pulisci(remota)
		# anche con l'account vuoto si passa dall'unione: dà la data ai traguardi già meritati, così nessuno riscrive dopo
		var unita: Dictionary = DocumentoCarriera.unisci(mia, mia if sua == null else sua)
		if not DocumentoCarriera.uguali(unita, mia):
			locale.scrivi_carriera(unita)
			carriera_cambiata.emit()
		_futura = DocumentoCarriera.versione_futura(remota)
		if _futura:
			return 426
		if sua != null and DocumentoCarriera.uguali(unita, sua):
			return 200
		var m: Dictionary = await chiamate.manda(unita, giro)
		if epoca != _epoca or m["codice"] != 200:
			return m["codice"]
		if m["salvato"]:
			return 200
		remota = m["dati"]
		giro = m["giro"]
	return 409


func _prenota(secondi: float) -> void:
	_prenotazione += 1
	# il tempo vero, anche in pausa e col rallentatore
	var t: SceneTreeTimer = (Engine.get_main_loop() as SceneTree).create_timer(maxf(0.001, secondi), true, false, true)
	t.timeout.connect(_scattata.bind(_prenotazione))


func _scattata(quale: int) -> void:
	if quale != _prenotazione:
		return
	if collegato():
		sincronizza()
	else:
		@warning_ignore("missing_await")
		riprendi()


func _linea_tornata() -> void:
	_errori = 0
	if collegato():
		sincronizza()
	elif chiamate.web:
		riprendi()


func _passati(secondi: float) -> bool:
	return Time.get_ticks_msec() - _ultimo_ms > int(secondi * 1000.0)


func _sveglia() -> void:
	if not _passati(riguarda_s):
		return
	if collegato():
		sincronizza()
	elif chiamate.web:
		riprendi()


# si passa a un'altra app con qualcosa da mandare: parte subito (è comunque già salvato qui)
func _sonno() -> void:
	if collegato() and stato != Stato.ERRORE and _modifiche != _lette:
		sincronizza()
