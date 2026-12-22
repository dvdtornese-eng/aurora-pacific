class_name SchermoClassifica
extends PannelloMenu
## La classifica dei punti di carriera fra chi ha un account di tornil.it. È amichevole: i punti li dice il gioco e il sito non può
## rigiocare i voli, quindi qui non si promette niente di certificato.

signal accedi                     ## chi non è entrato vuole farlo

var esito: Dictionary = {}        ## vuoto finché il sito non risponde (vedi ServizioConto.classifica)


func _init() -> void:
	super("LEADERBOARD", _righe)


func _ready() -> void:
	chiedi()


func chiedi() -> void:
	esito = {}
	_mostra()
	var arrivato: Dictionary = await Archivio.conto().classifica()
	if not is_inside_tree():
		return
	esito = arrivato
	_mostra()


func _mostra() -> void:
	if _scorri == null:                # non ancora impaginato
		return
	aggiorna()
	primo_fuoco()


func _righe(c: VBoxContainer, p: float) -> void:
	if esito.is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("LOADING"), p, 15.0))
		return
	match int(esito["codice"]):
		200:
			_piloti(c, p)
		401:
			c.add_child(RigheMenu.testo(Traduzioni.t("The leaderboard compares the career points of pilots with a tornil.it account."), p, 15.0, TemaUI.CREMA))
			c.add_child(RigheMenu.voce(Traduzioni.t("SIGN IN"), "", false, func() -> void: accedi.emit(), p))
		var codice:
			c.add_child(RigheMenu.testo(Traduzioni.t("No connection: try again." if codice == 0 else "The site is not answering. Try again later."), p, 15.0, TemaUI.CREMA))
			c.add_child(RigheMenu.voce(Traduzioni.t("TRY AGAIN"), "", false, chiedi, p))


func _piloti(c: VBoxContainer, p: float) -> void:
	var righe: Array = esito["righe"]
	var mio: Variant = esito["mio"]
	if righe.is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("Nobody here yet: finish a mission and be the first."), p, 15.0, TemaUI.CREMA))
	# il sito non dice quale riga è la mia: si accende solo se è l'unica coi miei punti
	var uguali: int = righe.filter(func(r: Dictionary) -> bool: return r["punti"] == mio).size()
	for i: int in righe.size():
		var h: HBoxContainer = RigheMenu.dato("%d. %s" % [i + 1, righe[i]["nome"]], str(righe[i]["punti"]), p)
		(h.get_child(0) as Label).size_flags_stretch_ratio = 2.0
		if uguali == 1 and righe[i]["punti"] == mio:
			h.name = "Io"
			for l: Node in h.get_children():
				(l as Label).add_theme_color_override("font_color", TemaUI.AMBRA)
		c.add_child(h)
	if mio != null:
		c.add_child(RigheMenu.titoletto(Traduzioni.t("YOUR POINTS: {}", [mio]), p))
	c.add_child(RigheMenu.testo(Traduzioni.t("A friendly board: you are on it from the first time you open this page."), p))
