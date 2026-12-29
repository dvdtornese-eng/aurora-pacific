class_name InterfacciaVolo
extends CanvasLayer
## L'interfaccia in volo (la monta ScenaVolo): HUD, pausa, e il passaggio degli ingressi ai comandi del giocatore.
## «Ricomincia» e «menu principale» li esegue Principale, che contiene la scena di volo.

signal lasciato(per: StringName)    ## dalla pausa: `volo` = ricomincia, `menu` = confermato di uscire

const PAUSA: PackedScene = preload("res://interfaccia/pausa/pausa.tscn")
const SGUARDO_TORNA: float = 9.0     ## quanto svelto torna avanti lo sguardo lasciato
const SALTA_DOPO: float = 0.6        ## s: chi sta ancora toccando il menu non salta l'apertura senza volerlo
const COMPARE: float = 0.4           ## s: gli strumenti tornano con una dissolvenza quando il filmato lascia i comandi

var pausa: PausaVolo = null
var foglio: FoglioMissione = null   ## il taccuino degli obiettivi, quando è aperto (il gioco intanto è fermo)
var mappa: MappaIntera = null       ## la mappa a tutto schermo della Battaglia aperta (il gioco intanto è fermo)
var _taccuino_di: Partita = null    ## il volo a cui il taccuino è già stato mostrato alla partenza
var regia: Regia = null              ## la camera: le si chiede e basta
var _dietro: bool = false            ## l'ultima cosa detta a `guarda_dietro`
var _bersaglio: bool = false         ## e a `guarda_bersaglio`: si dice solo quando il tasto cambia
var _sguardo: bool = false           ## lo sguardo della regia l'ha spostato il dito
var _nel_filmato: float = -1.0       ## da quanti secondi c'è un filmato; -1 = nessuno
var _puntatore_preso: bool = false   ## nel browser: il mouse è nostro finché Esc non lo libera
var _da_parte_fra: float = FineVolo.OGNI_S    ## quanto manca a rimettere da parte il volo in corso
var _lasciata: Partita = null                   ## quella da cui si è usciti dalla pausa
@onready var hud: HudVolo = $Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	Traduzioni.prepara()
	ComandiGiocatore.registra_azioni()
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.partita_finita.connect(_partita_finita)
	Sessione.partita_chiusa.connect(_partita_chiusa)
	get_viewport().size_changed.connect(_schermo_cambiato)
	Input.joy_connection_changed.connect(_controller_cambiato)
	PaginaWeb.ascolta(_pagina_cambiata)
	PaginaWeb.schermo_acceso(true)
	hud.visible = Sessione.partita != null


func imposta_camera(c: Camera3D) -> void:
	hud.camera = c


func imposta_scena(s: ScenaVolo) -> void:
	hud.scena = s
	regia = s.regia
	hud.regia = regia


func evento(e: Evento) -> void:
	hud.evento(e)
	var c: ComandiGiocatore = _comandi()
	if c != null and Sessione.partita.giocatore != null:
		c.evento(e, Sessione.partita.giocatore.id)


## durante un filmato niente strumenti: si guarda
func fotogramma(delta: float) -> void:
	hud.filmato = in_filmato()
	_nel_filmato = maxf(_nel_filmato, 0.0) + delta if hud.filmato else -1.0
	# l'immagine dell'HUD è premoltiplicata: la dissolvenza tocca anche i colori
	var a: float = 0.0 if hud.filmato else minf(hud.modulate.a + delta / COMPARE, 1.0)
	hud.modulate = Color(a, a, a, a)
	_camera(delta)
	_da_parte_fra -= delta
	if _da_parte_fra <= 0.0:
		_metti_da_parte()
	_puntatore_perso()
	hud.aggiorna(delta)
	# il taccuino si mostra una volta per volo, appena i comandi sono di chi gioca (dopo l'eventuale filmato d'apertura)
	if Sessione.partita != _taccuino_di and _in_volo() and hud.visible and not hud.filmato and _comandi() != null:      # non nelle riprese né coi piloti finti delle prove
		_taccuino_di = Sessione.partita
		apri_taccuino(true)


func in_filmato() -> bool:
	return (regia != null and regia.filmato != null) or Sessione.in_ripresa()


## ciò che le dita chiedono alla camera: guardare dietro finché si tiene, e lo sguardo trascinato
func _camera(delta: float) -> void:
	if regia == null:
		return
	var c: ComandiGiocatore = _comandi()
	_guarda_dietro(not in_filmato() and c != null and c.guarda_dietro())
	_guarda_bersaglio(not in_filmato() and c != null and c.guarda_bersaglio())
	if c == null:
		return
	if not c.sguardo_tenuto:
		c.sguardo = c.sguardo.lerp(Vector2.ZERO, 1.0 - exp(-SGUARDO_TORNA * delta))
		if c.sguardo.length() < 0.01:
			c.sguardo = Vector2.ZERO
	# senza un dito sopra, lo sguardo è di chi altro lo usa (foto, replay): si scrive solo quando lo si è mosso
	if c.sguardo != Vector2.ZERO or _sguardo:
		regia.sguardo = c.sguardo
		_sguardo = c.sguardo != Vector2.ZERO


func _guarda_dietro(si: bool) -> void:
	if si != _dietro and regia != null:
		_dietro = si
		regia.guarda_dietro(si)


func _guarda_bersaglio(si: bool) -> void:
	if si != _bersaglio and regia != null:
		_bersaglio = si
		regia.guarda_bersaglio(si)


func _comandi() -> ComandiGiocatore:
	return Sessione.sorgente as ComandiGiocatore


func _in_volo() -> bool:
	return Sessione.partita != null and not Sessione.partita.finita


func _unhandled_input(e: InputEvent) -> void:
	if pausa != null or foglio != null or (mappa != null and not mappa.in_chiusura) or not _in_volo():
		return
	var finto: bool = e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION
	if in_filmato():
		_durante_il_filmato(e, finto)
		return
	if regia != null and regia.bomba.attiva and not finto and _torna_dalla_bomba(e):
		get_viewport().set_input_as_handled()
		return
	var premuto: StringName = &""
	if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		premuto = hud.pulsante_interfaccia((e as InputEventScreenTouch).position)
	elif e is InputEventMouseButton and not finto and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		premuto = hud.pulsante_interfaccia((e as InputEventMouseButton).position)
	if premuto == &"pausa" or e.is_action_pressed(&"vola_pausa"):
		apri_pausa()
	elif premuto == &"carta" or e.is_action_pressed(&"vola_mappa"):
		if hud.aperta:
			apri_mappa()
		else:
			hud.ingrandisci()
	elif (premuto == &"taccuino" or e.is_action_pressed(&"vola_taccuino")) \
			and FoglioMissione.serve(Sessione.partita.missione, hud.dati_missione()):
		apri_taccuino(false)
	elif e.is_action_pressed(&"vola_visuale"):
		# la visuale cambia quando si lascia: tenendo il tasto ci si guarda attorno (ComandiGiocatore.visuale_giu)
		if _comandi() != null:
			_comandi().visuale_giu(e)
		else:
			cambia_visuale()
	elif e.is_action_released(&"vola_visuale") and _comandi() != null:
		if _comandi().visuale_su():
			cambia_visuale()
	else:
		var c: ComandiGiocatore = _comandi()
		if c == null:
			return
		c.ricevi(e)
		# col mouse vero si vola col puntatore preso: il primo clic lo cattura, Esc (pausa) lo libera
		if e is InputEventMouseButton and not finto and e.pressed and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	get_viewport().set_input_as_handled()


## mentre si guarda dove cade la bomba: un tocco fuori dai tasti riporta subito all'aereo (e il dito vale già per volare);
## i tasti delle visuali fanno solo quello, senza cambiare visuale
func _torna_dalla_bomba(e: InputEvent) -> bool:
	if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		var dove: Vector2 = (e as InputEventScreenTouch).position
		var c: ComandiGiocatore = _comandi()
		if hud.pulsante_interfaccia(dove) == &"" and c != null and not c.su_un_tasto(dove):
			regia.torna_al_volo()
	elif e.is_action_pressed(&"vola_visuale") or e.is_action_pressed(&"vola_dietro"):
		regia.torna_al_volo()
		return e.is_action_pressed(&"vola_visuale")
	return false


## durante un filmato un tocco qualsiasi lo salta. Il lasciare arriva sempre ai comandi; il premere solo se l'aereo è ancora
## di chi gioca (nella ripresa di un abbattimento sì, nell'apertura no)
func _durante_il_filmato(e: InputEvent, finto: bool) -> void:
	if finto:
		return
	if e.is_action_pressed(&"vola_pausa"):
		apri_pausa()
		get_viewport().set_input_as_handled()
		return
	var premuto: bool = (e is InputEventScreenTouch or e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo()
	var fermi: bool = Sessione.comandi_fermi      # da leggere prima: saltando il filmato l'aereo torna subito di chi gioca
	if premuto and _nel_filmato > SALTA_DOPO:
		regia.salta()
	var c: ComandiGiocatore = _comandi()
	if c != null and not (premuto and fermi):
		c.ricevi(e)
	if premuto:
		get_viewport().set_input_as_handled()


func cambia_visuale() -> void:
	if regia != null:
		regia.cambia_vista()


## nel browser Esc libera il puntatore e il tasto non arriva al gioco: chi l'ha premuto voleva la pausa
func _puntatore_perso() -> void:
	if not PaginaWeb.web:
		return
	var preso: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _puntatore_preso and not preso:
		apri_pausa()
	else:
		_puntatore_preso = preso


## il controller si è spento o è fuori portata: l'aereo non resta senza pilota
func _controller_cambiato(quale: int, collegato: bool) -> void:
	var c: ComandiGiocatore = _comandi()
	if not collegato and c != null and c.controller_perso(quale):
		apri_pausa()


## nel browser: altra app, altra scheda, telefono bloccato
func _pagina_cambiata(in_vista: bool) -> void:
	if not in_vista:
		apri_pausa()


## lascia tutti i comandi e il puntatore
func _rilascia() -> void:
	_puntatore_preso = false
	_guarda_dietro(false)
	if regia != null:
		_bersaglio = false
		regia.bersaglio.chiudi()
	if _sguardo:
		regia.sguardo = Vector2.ZERO
		_sguardo = false
	var c: ComandiGiocatore = _comandi()
	if c != null:
		c.rilascia()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## alla partenza di una missione di campagna, e toccando il riquadro in alto (o col tasto O)
func apri_taccuino(alla_partenza: bool) -> void:
	if foglio != null or mappa != null or pausa != null or not _in_volo() or in_filmato():
		return
	var dati: Dictionary = hud.dati_missione()
	if not FoglioMissione.serve(Sessione.partita.missione, dati):
		return
	_rilascia()
	get_tree().paused = true
	foglio = FoglioMissione.new()
	foglio.col_dito = hud.schermo_a_tocco()
	foglio.prepara(dati, hud.obiettivi.stati, alla_partenza, hud.k, hud.area)
	add_child(foglio)
	foglio.chiuso.connect(chiudi_taccuino)
	hud.guida.letti(foglio.pagina.righe)
	hud.coperto = true
	hud.visible = false


func chiudi_taccuino() -> void:
	if foglio == null:
		return
	foglio.set_process_input(false)      # finché non è tolto davvero non deve mangiare il tocco dopo
	foglio.hide()
	foglio.queue_free()
	foglio = null
	hud.coperto = false
	hud.visible = Sessione.partita != null and not hud.filmato
	if pausa == null:
		get_tree().paused = false


## toccando la carta, o con M e col tasto della mappa sul controller: tutta la mappa, col gioco fermo (Davide, 29/12)
func apri_mappa() -> void:
	if mappa != null or foglio != null or pausa != null or not _in_volo() or in_filmato():
		return
	_rilascia()
	get_tree().paused = true
	mappa = hud.mappa_intera()
	var c: Variant = Archivio.conto()      # sul sito, nella Battaglia aperta: da qui si va a cambiare la scena
	mappa.regia = c is ServizioTornil and (c as ServizioTornil).chiamate.ha_regia() \
			and Sessione.partita is Battaglia and (Sessione.partita as Battaglia).dati_missione().has("infinita")
	mappa.modifica.connect(func() -> void: PaginaWeb.apri_studio("modi/%s.json" % ModoAtollo.di_oggi()))
	add_child(mappa)
	mappa.chiusa.connect(chiudi_mappa)
	hud.coperto = true
	hud.visible = false


func chiudi_mappa() -> void:
	if mappa == null:
		return
	mappa.set_process_input(false)
	mappa.hide()
	mappa.queue_free()
	mappa = null
	hud.coperto = false
	hud.visible = Sessione.partita != null and not hud.filmato
	if pausa == null:
		get_tree().paused = false


func apri_pausa() -> void:
	if pausa != null or not _in_volo():
		return
	chiudi_taccuino()
	chiudi_mappa()
	_rilascia()
	get_tree().paused = true
	_metti_da_parte()               # anche quando la pagina va dietro: poi il telefono può chiuderla
	pausa = PAUSA.instantiate() as PausaVolo
	pausa.k = hud.k
	pausa.area = hud.area
	pausa.scena = hud.scena
	if FoglioMissione.serve(Sessione.partita.missione, hud.dati_missione()):
		pausa.missione = hud.dati_missione()
		pausa.stati = hud.obiettivi.stati
	pausa.con_inclinazione = hud.schermo_a_tocco() and ComandiGiocatore.inclinazione_possibile()
	pausa.senza_fine = Sessione.partita is Battaglia and (Sessione.partita as Battaglia).infinita != null
	add_child(pausa)
	pausa.riprendi.connect(chiudi_pausa)
	pausa.fotografa.connect(func(si: bool) -> void: hud.visible = not si)
	pausa.ricomincia.connect(_lascia.bind(&"volo"))
	pausa.menu_principale.connect(_lascia.bind(&"menu"))
	pausa.basta.connect(_basta)


func chiudi_pausa() -> void:
	if pausa == null:
		return
	pausa.queue_free()
	pausa = null
	get_tree().paused = false


## la battaglia infinita la finisce chi gioca: i punti si contano e si vede com'è andata
func _basta() -> void:
	chiudi_pausa()
	(Sessione.partita as Battaglia).infinita.smetti(Sessione.partita as Battaglia)


## esce da questo volo: `volo` lo rifà da capo, `menu` torna alla prima schermata
func _lascia(per: StringName) -> void:
	chiudi_pausa()
	_lasciata = Sessione.partita      # mentre si va al menu la partita è ancora lì: non va rimessa da parte
	FineVolo.butta()
	lasciato.emit(per)
	var su: Principale = _principale()
	if su != null and per == &"menu":
		su._chiede(&"menu")     # dalla regia: una prova dello studio va chiusa, se no il menu resta sulla sua carriera vuota
	elif su != null:
		su.vai(per)
	else:
		Sessione.chiudi()      # scena di volo aperta da sola, in prova


func _principale() -> Principale:
	var su: Node = get_parent()
	while su != null and not su is Principale:
		su = su.get_parent()
	return su as Principale


## il volo in corso messo da parte: se il gioco si chiude a metà, al menu dopo conta lo stesso (FineVolo.recupera)
func _metti_da_parte() -> void:
	_da_parte_fra = FineVolo.OGNI_S
	if Sessione.partita == null or Sessione.partita == _lasciata:
		return
	var su: Principale = _principale()
	if su != null:
		FineVolo.sospendi(Sessione.partita, su.missione)


## telefono girato durante la pausa (l'HUD si è già ridisposto)
func _schermo_cambiato() -> void:
	if pausa != null:
		pausa.ridisponi(hud.k, hud.area)
	if foglio != null:
		foglio.punto = hud.k
		foglio.area = hud.area
		foglio.disponi()
	if mappa != null:
		mappa.k = hud.k
		mappa.area = hud.area
		mappa.disponi()


func _partita_iniziata(_p: Partita) -> void:
	chiudi_pausa()
	chiudi_taccuino()
	chiudi_mappa()
	hud.azzera()
	hud.visible = true


func _partita_finita(_esito: StringName) -> void:
	_rilascia()


func _partita_chiusa() -> void:
	chiudi_pausa()
	chiudi_taccuino()
	chiudi_mappa()
	_taccuino_di = null
	_rilascia()
	hud.visible = false


func _notification(cosa: int) -> void:
	# app in secondo piano, telefonata, finestra che perde il fuoco: niente resta premuto e il volo si ferma
	if cosa in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		_rilascia()
		apri_pausa()


func _exit_tree() -> void:
	PaginaWeb.non_ascoltare(_pagina_cambiata)
	PaginaWeb.schermo_acceso(false)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
