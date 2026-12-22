class_name InterfacciaVolo
extends CanvasLayer
## L'interfaccia in volo (la monta ScenaVolo): HUD, pausa, e il passaggio degli ingressi ai comandi del giocatore.
## «Ricomincia» e «menu principale» li esegue Principale, che contiene la scena di volo.

signal lasciato(per: StringName)    ## dalla pausa: `volo` = ricomincia, `menu` = confermato di uscire

const PAUSA: PackedScene = preload("res://interfaccia/pausa/pausa.tscn")
const SALTA_DOPO: float = 0.6       ## s: chi sta ancora toccando il menu non salta l'apertura senza volerlo
const COMPARE: float = 0.4          ## s: gli strumenti tornano con una dissolvenza quando il filmato lascia i comandi

var pausa: PausaVolo = null
var _nel_filmato: float = -1.0      ## da quanti secondi c'è un filmato; -1 = nessuno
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
	hud.visible = Sessione.partita != null


func imposta_camera(c: Camera3D) -> void:
	hud.camera = c


func imposta_scena(s: ScenaVolo) -> void:
	hud.scena = s


func evento(e: Evento) -> void:
	hud.evento(e)
	var c: ComandiGiocatore = _comandi()
	if c != null and Sessione.partita.giocatore != null:
		c.evento(e, Sessione.partita.giocatore.id)


## durante un filmato niente strumenti: si guarda
func fotogramma(delta: float) -> void:
	if in_filmato():
		_nel_filmato = maxf(_nel_filmato, 0.0) + delta
		hud.visible = false
		hud.modulate.a = 0.0
		return
	_nel_filmato = -1.0
	hud.modulate.a = minf(hud.modulate.a + delta / COMPARE, 1.0)
	hud.aggiorna(delta)


func in_filmato() -> bool:
	return hud.scena != null and hud.scena.regia.filmato != null


## un tocco, un clic o un tasto salta il filmato e dà subito i comandi
func _salta_filmato(e: InputEvent) -> bool:
	var tocca: bool = (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) \
			or (e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and (e as InputEventMouseButton).pressed) \
			or (e is InputEventKey and (e as InputEventKey).pressed and not e.is_echo()) \
			or (e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed)
	if tocca and _nel_filmato > SALTA_DOPO:
		hud.scena.regia.salta()
	return tocca


func _comandi() -> ComandiGiocatore:
	return Sessione.sorgente as ComandiGiocatore


func _in_volo() -> bool:
	return Sessione.partita != null and not Sessione.partita.finita


func _unhandled_input(e: InputEvent) -> void:
	if pausa != null or not _in_volo():
		return
	if in_filmato() and not e.is_action_pressed(&"vola_pausa"):
		var fermi: bool = Sessione.comandi_fermi
		if _salta_filmato(e) and fermi:
			get_viewport().set_input_as_handled()
		if fermi:
			return       # nella ripresa di un abbattimento invece si continua a pilotare: il tocco vale anche come comando
	var finto: bool = e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION
	var premuto: StringName = &""
	if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		premuto = hud.pulsante_interfaccia((e as InputEventScreenTouch).position)
	elif e is InputEventMouseButton and not finto and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		premuto = hud.pulsante_interfaccia((e as InputEventMouseButton).position)
	if premuto == &"pausa" or e.is_action_pressed(&"vola_pausa"):
		apri_pausa()
	elif premuto == &"visuale" or e.is_action_pressed(&"vola_visuale"):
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


func cambia_visuale() -> void:
	if hud.scena != null:
		var r: Regia = hud.scena.regia
		r.vista = Regia.Vista.CABINA if r.vista == Regia.Vista.INSEGUI else Regia.Vista.INSEGUI


## lascia tutti i comandi e il puntatore
func _rilascia() -> void:
	var c: ComandiGiocatore = _comandi()
	if c != null:
		c.rilascia()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func apri_pausa() -> void:
	if pausa != null or not _in_volo():
		return
	_rilascia()
	get_tree().paused = true
	pausa = PAUSA.instantiate() as PausaVolo
	pausa.k = hud.k
	pausa.area = hud.area
	pausa.con_inclinazione = hud.schermo_a_tocco()
	add_child(pausa)
	pausa.riprendi.connect(chiudi_pausa)
	pausa.ricomincia.connect(_lascia.bind(&"volo"))
	pausa.menu_principale.connect(_lascia.bind(&"menu"))


func chiudi_pausa() -> void:
	if pausa == null:
		return
	pausa.queue_free()
	pausa = null
	get_tree().paused = false


## esce da questo volo: `volo` lo rifà da capo, `menu` torna alla prima schermata
func _lascia(per: StringName) -> void:
	chiudi_pausa()
	lasciato.emit(per)
	var su: Node = get_parent()
	while su != null and not su is Principale:
		su = su.get_parent()
	if su != null:
		(su as Principale).vai(per)
	else:
		Sessione.chiudi()      # scena di volo aperta da sola, in prova


## telefono girato durante la pausa (l'HUD si è già ridisposto)
func _schermo_cambiato() -> void:
	if pausa != null:
		pausa.ridisponi(hud.k, hud.area)


func _partita_iniziata(_p: Partita) -> void:
	chiudi_pausa()
	hud.azzera()
	hud.visible = true


func _partita_finita(_esito: StringName) -> void:
	_rilascia()


func _partita_chiusa() -> void:
	chiudi_pausa()
	_rilascia()
	hud.visible = false


func _notification(cosa: int) -> void:
	# app in secondo piano, telefonata, finestra che perde il fuoco: niente resta premuto e il volo si ferma
	if cosa in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		_rilascia()
		apri_pausa()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
