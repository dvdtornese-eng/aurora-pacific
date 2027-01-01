class_name Principale
extends Node
## Il primo nodo del gioco e il percorso del giocatore: menu → briefing → volo → debriefing → menu. Una sola scena viva alla volta.
## Le schermate (area interfaccia) non si conoscono fra loro: chiedono con il segnale  chiede(azione: StringName, dati: Dictionary)
##   gioca {missione, difficolta}   vola   riprova   riprendi (dall'ultimo punto di ripresa, se Sessione.ripresa c'è)   menu   vai {scena}   esci
## e ricevono, se ce l'hanno,  imposta_missione(dati: Dictionary)  e, dopo il volo,  imposta_esito(p: Partita).
## Da riga di comando, dopo `--`:  --scena=volo  --missione=op3-m1  --seme=7  --profilo=mobile   (servono a prove, foto e misure)
## Nei voli liberi anche  --aereo=f6f  --carico=pieno
## Con ?bozza=1 nel browser o --bozza=<file> si prova una missione dello studio (avvio/bozza.gd): non salva niente.

signal scena_cambiata(nome: StringName)

const SCENE: Dictionary[StringName, String] = {
	&"menu": "res://interfaccia/menu.tscn",
	&"briefing": "res://interfaccia/briefing.tscn",
	&"volo": "res://avvio/scena_volo.tscn",
	&"debriefing": "res://interfaccia/debriefing.tscn",
	&"hangar": "res://interfaccia/hangar.tscn",
}
const PARTITA_VERA: String = "res://nucleo/battaglia.gd"
const COMANDI: String = "res://comandi/comandi_giocatore.gd"
const SEGNI_SCUOLA: String = "res://modi/segni_scuola.gd"        ## per percorso, come FINALE: nominano la battaglia, e all’apertura si leggerebbe tutta
const CONTROLLO_VISTA: String = "res://avvio/controllo_vista.gd"
const MISSIONI: String = "res://dati/campagna/missioni/%s.json"
const FINALE: String = "res://foto/ripresa_finale.gd"
const FILMATI: String = "res://dati/campagna/filmati/%s.json"
const DOPO_LA_FINE: float = 5.0            ## secondi in cui si vola ancora, dopo l'esito
const SMESSA: float = 0.4                  ## e quando è chi gioca a dire basta (battaglia infinita)
const PRIMA_DELLA_RIPRESA: float = 2.5     ## e quelli prima di rivedere la giocata migliore, se è pronta; nei voli liberi subito
const ATTESA: String = "res://interfaccia/attesa/attesa.tscn"

var scena: StringName = &""
var attuale: Node = null
var missione: Dictionary = {}              ## i dati della missione scelta
var seme: int = 0
## le prove ci mettono una partita e dei comandi finti
var nuova_partita: Callable = func() -> Partita: return _crea(PARTITA_VERA) as Partita
var nuovi_comandi: Callable = func() -> SorgenteComandi: return _crea(COMANDI) as SorgenteComandi
var argomenti: PackedStringArray = OS.get_cmdline_user_args()   ## le prove ci mettono i loro

var _scorta: Scorta = null                 ## dal briefing in poi, finché si resta su quella missione
var _musica_schermate: MusicaMenu = null   ## una sola per tutte le schermate, così passa dall'una all'altra senza buchi
var _da_ripresa: bool = false
var _scarico: Scarico = null               ## nel browser, mentre arriva la missione
var _preparate: Dictionary[StringName, bool] = {}   ## nel browser, le missioni di cui si è già preparato il volo: gli shader restano
var _finale: Node = null                   ## la giocata migliore, rivista prima del risultato (RipresaFinale: nasce col primo volo)
var _chiesta: StringName = &""             ## il cambio in corso: l'ultima richiesta vince
var _marchio: CanvasLayer = null           ## la scritta «bozza», finché se ne prova una

@onready var sipario: Sipario = $Sipario


func _ready() -> void:
	Sessione.partita_finita.connect(_partita_finita)
	Impostazioni.cambiata.connect(func(gruppo: StringName, chiave: StringName) -> void:
		if gruppo == &"gioco" and chiave == &"danni_nemici":
			FaseProva.applica(Sessione.partita))
	var opzioni: Dictionary[String, String] = {}
	for a: String in argomenti:
		opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if opzioni.has("profilo"):
		Impostazioni.salva_su_disco = false
		Impostazioni.scrivi("grafica/profilo", opzioni["profilo"])
	seme = opzioni.get("seme", "0").to_int()
	var scritta: String = "" if opzioni.has("missione") else Bozza.chiesta(opzioni)
	var bozza: Dictionary = Bozza.leggi(scritta)
	var schieramento: Dictionary = Bozza.scenario(scritta) if bozza.is_empty() else {}
	if not bozza.is_empty():               # prima di ogni schermata: nessuna deve leggere la carriera vera
		Bozza.apri(Bozza.testi(scritta), bozza, {}, Bozza.filmato(scritta))
		missione = bozza
	elif not schieramento.is_empty():
		_apri_battaglia(schieramento)
	if Bozza.aperta:
		_marchio = Bozza.marchio()
		add_child(_marchio)
	if opzioni.has("missione"):
		scegli(StringName(opzioni["missione"]), {"aereo": opzioni.get("aereo", ""), "carico": opzioni.get("carico", "pulito")})
	var da_bozza: StringName = &"volo" if Modi.ha(StringName(missione.get("id", ""))) or not esiste(&"briefing") else &"briefing"
	var prima: StringName = StringName(opzioni.get("scena", da_bozza if Bozza.aperta else &"menu" if esiste(&"menu") else &"volo"))
	# all'avvio del gioco vero la schermata d'attesa sta sopra tutto finché risorse e shader non sono pronti.
	# Prove (senza schermo), foto e misure che chiedono una scena o una missione vanno dritte.
	var attesa: Attesa = null
	if not opzioni.has("scena") and not opzioni.has("missione") and not Bozza.aperta and Attesa.serve():
		attesa = (load(ATTESA) as PackedScene).instantiate() as Attesa
		add_child(attesa)
		await attesa.pronta
	if opzioni.has("missione"):
		await _fai_arrivare()
	elif Bozza.aperta and not await _fai_arrivare():
		_lascia_la_bozza()
		prima = &"menu" if esiste(&"menu") else &"volo"
	await vai(prima)
	if attesa != null:
		attesa.congeda()
		# si guarda il menu: intanto scende ciò che servirà alla prossima missione
		Pacchetti.anticipa_dal_menu()


func _exit_tree() -> void:
	_lascia_la_bozza()


## dalla bozza si torna al gioco vero: la partita in sospeso era sua e non si riprende, e resta scelta la missione com'è nel gioco
func _gioca_la_mia(testo: String) -> void:
	var mia: Dictionary = Bozza.leggi(testo)
	var schieramento: Dictionary = Bozza.scenario(testo) if mia.is_empty() else {}
	if mia.is_empty() and schieramento.is_empty():
		return
	_lascia_la_bozza()
	var prima: Dictionary = missione
	if schieramento.is_empty():
		Bozza.apri(Bozza.testi(testo), mia, {}, Bozza.filmato(testo))
		missione = mia
	else:
		_apri_battaglia(schieramento)
	_preparate.erase(StringName(missione["id"]))  # il volo si prepara con ciò che c'è dentro la tua
	if not await _fai_arrivare():
		missione = prima
		Bozza.chiudi()
		return
	Sessione.ripresa = null                  # il punto di ripresa di prima era di un'altra missione
	_marchio = Bozza.marchio("Your mission: nothing is saved")
	add_child(_marchio)
	vai(&"volo" if Modi.ha(StringName(missione["id"])) or not esiste(&"briefing") else &"briefing")


## lo scenario tuo: la battaglia aperta di sempre con quello schieramento, con l'aereo e il carico scelti per i voli liberi
func _apri_battaglia(schieramento: Dictionary) -> void:
	var scelte: Dictionary = {"aereo": String(SceltaVolo.aereo_libero(SceltaVolo.aereo)), "carico": String(SceltaVolo.carico),
		"difficolta": Impostazioni.leggi("gioco/difficolta"), "scenario": schieramento["id"]}
	Bozza.apri({}, {}, schieramento)         # dopo aver letto l'hangar: da qui la carriera è quella vuota
	missione = Modi.missione(&"atollo", scelte)


func _lascia_la_bozza() -> void:
	if not Bozza.aperta:
		return
	Bozza.chiudi()
	_preparate.erase(StringName(missione.get("id", "")))
	Sessione.ripresa = null
	_da_ripresa = false
	if _marchio != null:
		_marchio.queue_free()
		_marchio = null


## un oggetto di un'altra area, o niente se quell'area non ha ancora consegnato
static func _crea(via: String) -> RefCounted:
	if not ResourceLoader.exists(via):
		push_warning("manca ancora " + via)
		return null
	return (load(via) as GDScript).new() as RefCounted


static func esiste(nome: StringName) -> bool:
	return SCENE.has(nome) and ResourceLoader.exists(SCENE[nome])


## carica i dati della missione, o fa scrivere un volo libero nuovo con le scelte del menu (Modi). Falso se non c'è
func scegli(id_missione: StringName, scelte: Dictionary = {}) -> bool:
	if Modi.ha(id_missione):
		missione = Modi.missione(id_missione, scelte)
		_preparate.erase(id_missione)       # aerei e posto cambiano a ogni volo
		return true
	var via: String = MISSIONI % id_missione
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via)) if FileAccess.file_exists(via) else null
	missione = SceneSalvate.missione(String(id_missione), d) if d is Dictionary else { "id": String(id_missione) }      # come salvata nella Regia
	return d is Dictionary


## nel browser ciò che serve alla missione scelta arriva adesso, prima del briefing, e il volo si prepara la prima volta che la si
## sceglie. Falso se chi gioca ci rinuncia; dove il gioco è intero non aspetta niente. Prima si lascia ciò che serviva a quella di prima
func _fai_arrivare() -> bool:
	if _scarico != null:                    # ne sta già arrivando una
		return false
	var servono: Array[StringName] = Pacchetti.della_missione(missione)
	var tempi: Array[Array] = Pacchetti.in_due_tempi(missione)      # prima del decollo il minimo, il resto intanto che si vola
	var subito: Array[StringName] = tempi[0]
	Pacchetti.dopo = tempi[1]
	if Pacchetti.mancano(subito).is_empty() and (_preparate.has(StringName(missione["id"])) or not Attesa.solo_menu()):
		missione = Modi.col_cielo(missione)
		return true
	Pacchetti.lascia(servono)
	Traduzioni.prepara()                    # ci si può arrivare prima di ogni schermata
	var id: StringName = StringName(missione["id"])
	_scarico = Scarico.new(TestiMissione.testo("%s.titolo" % missione["id"]), id)
	_scarico.arrivo = 1.0 if _preparate.has(id) else _scarico.arrivo
	add_child(_scarico)
	var arrivati: bool = await _scarico.porta(subito)
	if arrivati:
		missione = Modi.col_cielo(missione)
	if arrivati and not _preparate.has(id):
		await _scarico.prepara(id)
		_preparate[id] = true
	_scarico.queue_free()
	_scarico = null
	return arrivati


## cambia scena dietro al sipario. Le schermate che non ci sono ancora si saltano
func vai(nome: StringName) -> void:
	_chiesta = nome
	if attuale != null:
		# costruire il mondo del volo tiene fermo il gioco per un attimo: sul nero lo si dice
		await sipario.chiudi(Traduzioni.t("LOADING") if nome == &"volo" else "")
	if _chiesta != nome or not is_inside_tree():
		return
	Sessione.chiudi()
	if attuale != null:
		remove_child(attuale)
		attuale.queue_free()
		attuale = null
	if nome != scena:
		Vestito.dimentica()
	_provvedi(nome)
	_musica_di(nome)
	attuale = (load(SCENE[nome]) as PackedScene).instantiate()
	scena = nome
	if nome == &"volo":
		(attuale as ScenaVolo).missione = missione
	if attuale.has_signal(&"chiede"):
		attuale.connect(&"chiede", _chiede)
	add_child(attuale)
	move_child(sipario, -1)
	if nome == &"volo":
		_comincia_il_volo()
	elif attuale.has_method(&"imposta_missione"):
		attuale.call(&"imposta_missione", missione)
	print("SCENA ", nome)
	scena_cambiata.emit(nome)
	# il primo fotogramma prepara shader e texture: si alza il sipario solo quando è passato
	for i: int in 2:
		await get_tree().process_frame
		if not is_inside_tree():            # il gioco si sta chiudendo
			return
	sipario.apri()


## la colonna sonora fuori dal volo (Davide, 23/12: «non c'è musica nel menu»); in volo la fa il direttore dell'audio
func _musica_di(nome: StringName) -> void:
	if nome == &"volo":
		if _musica_schermate != null:
			_musica_schermate.lascia()
			_musica_schermate = null
		return
	if _musica_schermate == null:
		_musica_schermate = MusicaMenu.new()
		add_child(_musica_schermate)
	_musica_schermate.sotto_le_voci(nome == &"briefing")


## al briefing si comincia a caricare il volo; in volo e al rapporto finale si tiene, per chi riprova; altrove si butta
func _provvedi(nome: StringName) -> void:
	if _scorta != null and nome == &"volo":
		_scorta.smetti()
	elif _scorta != null and nome != &"debriefing":
		_scorta.butta()
		_scorta = null
	if nome == &"briefing":
		_scorta = Scorta.new(missione, Impostazioni.profilo_grafico())
		add_child(_scorta)


func _chiede(azione: StringName, dati: Dictionary = {}) -> void:
	match azione:
		&"gioca":
			var prima: Dictionary = missione
			scegli(StringName(dati.get("missione", "")), dati)
			missione.merge(dati, true)
			if not await _fai_arrivare():
				missione = prima            # dal rapporto finale si può ancora riprovare quella
				return
			_lascia_la_bozza()
			vai(&"briefing" if esiste(&"briefing") and not Modi.ha(StringName(missione["id"])) else &"volo")
		&"mia":                              # una missione tua, pubblicata nello studio: si gioca senza salvare niente
			await _gioca_la_mia(String(dati.get("testo", "")))
		&"vola", &"riprova":
			if azione == &"riprova" and Modi.ha(StringName(missione.get("id", ""))):
				_un_altro()
			if await _fai_arrivare():       # di solito c'è già tutto; non se nel frattempo se n'era scelta un'altra
				vai(&"volo")
		&"riprendi":
			if not await _fai_arrivare():
				return
			_da_ripresa = Sessione.ripresa != null
			vai(&"volo")
		&"vai":
			if StringName(dati["scena"]) == &"menu":
				_chiede(&"menu")
				return
			vai(StringName(dati["scena"]))
		&"menu":
			if Bozza.aperta:
				_lascia_la_bozza()
				scegli(StringName(missione["id"]))
			vai(&"menu" if esiste(&"menu") else &"volo")
		&"esci":
			get_tree().quit()
		_:
			push_error("azione sconosciuta: " + azione)


## «riprova» in un volo libero: stesse scelte, un'altra battaglia
func _un_altro() -> void:
	var scelte: Dictionary = (missione["scelte"] as Dictionary).duplicate()
	scelte.erase("seme")
	scegli(StringName(missione["id"]), scelte)


func _comincia_il_volo() -> void:
	if _finale == null:                     # col suo nome il menu si porterebbe dietro la battaglia intera (prova_attesa)
		_finale = (load(FINALE) as GDScript).new() as Node
		add_child(_finale)
	var comandi: SorgenteComandi = nuovi_comandi.call() as SorgenteComandi
	if _da_ripresa:                         # niente apertura: si è già in volo
		_da_ripresa = false
		if Sessione.riprendi(comandi):
			FaseProva.applica(Sessione.partita)     # il punto di ripresa può avere la scelta di prima
			return
	var p: Partita = nuova_partita.call() as Partita
	if p == null:
		return
	missione["volo"] = {"profilo": Impostazioni.leggi("volo/profilo"), "aiuti": Impostazioni.leggi("volo/aiuti")}
	if not missione.has("difficolta"):
		missione["difficolta"] = Impostazioni.leggi("gioco/difficolta")
	RegoleOfficina.in_missione(Archivio.officina(), missione)
	FaseProva.metti(missione)
	Sessione.inizia(p, missione, seme if seme != 0 else (randi() & 0x7fffffff) + 1, comandi)
	if OS.has_feature("web") and _la_prova_chiede_il_giro():   # il controllo prima di pubblicare (avvio/controllo_vista.gd)
		attuale.add_child((load(CONTROLLO_VISTA) as GDScript).new() as Node)
	if missione.has("scuola"):
		attuale.add_child((load(SEGNI_SCUOLA) as GDScript).new(attuale) as Node)
	var f: Filmato = apertura_di(String(missione.get("id", "")))
	if f != null:
		(attuale as ScenaVolo).regia.proietta(f)


## il filmato d'apertura, null se non c'è: quello della missione; in una bozza quello scelto nello studio (chi quel filmato
## cerca e non c'è più viene saltato dalla regia)
static func apertura_di(id: String) -> Filmato:
	if Bozza.aperta and Bozza.apertura is Dictionary:
		return Filmato.da_dizionario({"id": id, "comandi_fermi": true, "inquadrature": Bozza.apertura["inquadrature"]})
	var scelto: Dictionary = SceneSalvate.filmato(id)      # quello scelto nella Regia per la missione salvata, o nessuno
	if scelto.has("apertura"):
		return Filmato.da_dizionario({"id": id, "comandi_fermi": true, "inquadrature": scelto["apertura"]["inquadrature"]}) if scelto["apertura"] is Dictionary else null
	var via: String = FILMATI % id
	if (Bozza.aperta and Bozza.apertura != "originale") or not FileAccess.file_exists(via):
		return null
	return Filmato.da_file(via)


func _partita_finita(_esito: StringName) -> void:
	if scena != &"volo" or Sessione.in_ripresa():
		return
	var p: Partita = Sessione.partita
	# il risultato si salva subito: chiudere il gioco nei secondi dopo, o lasciare la rivista, non lo deve perdere
	if esiste(&"debriefing"):
		FineVolo.conta(p, missione)
	if _finale != null and _finale.call(&"pronta"):
		_finale.call(&"prepara")
		var fine: int = p.passo_n
		var almeno: int = 0 if Modi.ha(p.missione) else int(PRIMA_DELLA_RIPRESA / Partita.DT)
		while get_tree().paused or p.passo_n < fine + almeno or (not _finale.call(&"arrivata") and p.passo_n < fine + int(DOPO_LA_FINE / Partita.DT)):
			await get_tree().process_frame
			if not is_inside_tree() or Sessione.partita != p or scena != &"volo":
				return
		await _finale.call(&"mostra", attuale, sipario)
		if not is_inside_tree() or Sessione.partita == null or not Sessione.in_ripresa() or scena != &"volo":
			return                             # se n'è andato dalla pausa
	else:
		await get_tree().create_timer(SMESSA if p.smessa else DOPO_LA_FINE, false, false, true).timeout
		if not is_inside_tree() or Sessione.partita != p or scena != &"volo":
			return
	if not esiste(&"debriefing"):
		_chiede(&"menu")
		return
	await vai(&"debriefing")
	if attuale.has_method(&"imposta_esito"):
		attuale.call(&"imposta_esito", p)
		SceltaVolo.anticipa()                  # il rapporto ha già scelto la missione dopo: intanto scende


## vero solo nella pagina di prova (127.0.0.1 e ?controllo=1): mai sul sito
static func _la_prova_chiede_il_giro() -> bool:
	var luogo: JavaScriptObject = JavaScriptBridge.get_interface("location")
	return luogo != null and str(luogo.hostname) == "127.0.0.1" and str(luogo.search).contains("controllo=1")
