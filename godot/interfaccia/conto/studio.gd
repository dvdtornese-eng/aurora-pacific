class_name SchermoStudio
extends PannelloMenu
## Il tasto «Studio» del menu, solo per l'amministratore: la pagina dove si costruiscono le missioni (laboratorio/) e, da giocare
## qui, quelle pubblicate là. Prima le campagne, per capitolo e numero (l'ordine lo dà il sito), poi le partite singole.

signal scelta(documento: String)      ## la missione pubblicata da volare, com'è scritta (la legge Bozza)

var chiamate: ChiamateTornil = null
var esito: Dictionary = {}            ## vuoto finché il sito non risponde (ChiamateTornil.studio_pubblicate)
var _avviso: String = ""
var _in_arrivo: bool = false


func _init(c: ChiamateTornil = null) -> void:
	super("Studio", _righe)
	chiamate = c


func _ready() -> void:
	chiedi()


func chiedi() -> void:
	esito = {}
	_mostra()
	var arrivato: Dictionary = await chiamate.studio_pubblicate()
	if not is_inside_tree():
		return
	esito = arrivato
	_mostra()


## si scarica la versione pubblicata; se il gioco non la sa leggere lo si dice e si resta qui
func prendi(id: int) -> void:
	if _in_arrivo:
		return
	_in_arrivo = true
	_avviso = ""
	var r: Dictionary = await chiamate.studio_pubblicata(id)
	_in_arrivo = false
	if not is_inside_tree():
		return
	if r["codice"] == 200 and not (Bozza.leggi(r["documento"]).is_empty() and Bozza.scenario(r["documento"]).is_empty()):
		scelta.emit(r["documento"])
		return
	_avviso = "This mission does not open: publish it again from the studio."
	_mostra()


func _mostra() -> void:
	if _scorri == null:                # non ancora impaginato
		return
	aggiorna()
	primo_fuoco()


func _righe(c: VBoxContainer, p: float) -> void:
	c.add_child(RigheMenu.voce(Traduzioni.t("OPEN THE STUDIO"), Traduzioni.t("Make your missions, campaigns and single games"), false, PaginaWeb.apri_studio, p))
	c.add_child(RigheMenu.titoletto(Traduzioni.t("YOUR MISSIONS"), p))
	if _avviso != "":
		c.add_child(RigheMenu.testo(Traduzioni.t(_avviso), p, 15.0, TemaUI.AMBRA))
	if esito.is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("LOADING"), p, 15.0))
	elif int(esito["codice"]) != 200:
		c.add_child(RigheMenu.testo(Traduzioni.t("The site is not answering. Try again later."), p, 15.0, TemaUI.CREMA))
		c.add_child(RigheMenu.voce(Traduzioni.t("TRY AGAIN"), "", false, chiedi, p))
	elif (esito["missioni"] as Array).is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("Nothing published yet: press «Pubblica» in the studio."), p, 15.0, TemaUI.CREMA))
	else:
		_missioni(c, p)


func _missioni(c: VBoxContainer, p: float) -> void:
	var sotto: String = ""
	for m: Dictionary in esito["missioni"]:
		var nome: String = m["campagna"] if m["capitolo"] == "" else "%s · %s" % [m["campagna"], m["capitolo"]]
		if m["campagna"] == "":
			nome = Traduzioni.t("SINGLE GAMES")
		if nome != sotto:
			sotto = nome
			c.add_child(RigheMenu.titoletto(nome, p))
		var riga: Button = RigheMenu.voce(m["titolo"], Traduzioni.t("MISSION {}", [m["numero"]]) if m["numero"] > 0 else "", false, prendi.bind(m["id"]), p)
		riga.name = "Mia%d" % m["id"]
		c.add_child(riga)
