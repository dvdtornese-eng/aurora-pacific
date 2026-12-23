extends Prova
## La bozza dello studio delle missioni (avvio/bozza.gd): si apre solo se è buona, si vola, e non salva niente.
## `bozza_op3-m1.json` è fatta con le stesse funzioni della pagina dello studio (nave, contraerea, caccia, bombardieri, tempo, ora).

const FILE: String = "res://prove/base/bozza_op3-m1.json"
const CARRIERA: String = "user://prova_bozza/"


func _testo(missione: Variant, base: String = "op3-m1") -> String:
	return JSON.stringify({"studio": 1, "base": base, "missione": missione})


func _cambiata(cambia: Callable) -> String:
	var m: Dictionary = Campagna.missione(&"op3-m1")
	cambia.call(m)
	return _testo(m)


func prova_ogni_missione_del_gioco_passa_come_bozza() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Bozza.leggi(_testo(Campagna.missione(id), String(id)))
		verifica(m.get("id") == String(id), "%s: rifiutata come bozza, ed è una missione del gioco" % id)


func prova_una_bozza_che_non_va_non_si_apre() -> void:
	var cattive: Dictionary[String, String] = {
		"vuota": "", "rotta": "{\"base\": \"op3-m1\", \"missio", "non un oggetto": "[1, 2]", "senza missione": "{\"base\": \"op3-m1\"}",
		"base che non c'è": _testo({}, "op99-x"), "base che è un percorso": _testo({}, "../../project"),
		"percorso in un tipo": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["tipo"] = "../../mezzi/aerei/f4f"),
		"risorsa scelta da chi scrive": _cambiata(func(m: Dictionary) -> void: m["ambiente"]["mappa"] = "res://dati/mappe/midway"),
		"cartella dell'utente": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["carico"] = "user://x"),
		"aereo che non c'è": _cambiata(func(m: Dictionary) -> void: m["giocatore"]["tipo"] = "concorde"),
		"nave che non c'è": _cambiata(func(m: Dictionary) -> void: m["navi"] = [{"id": "n", "tipo": "titanic"}]),
		"mappa che non c'è": _cambiata(func(m: Dictionary) -> void: m["ambiente"]["mappa"] = "atlantide"),
		"campo che una missione non ha": _cambiata(func(m: Dictionary) -> void: m["scuola"] = true),
		"campo del tipo sbagliato": _cambiata(func(m: Dictionary) -> void: m["gruppi"] = {}),
		"senza il giocatore": _cambiata(func(m: Dictionary) -> void: m.erase("giocatore")),
		"troppi aerei": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["quanti"] = 5000),
		"troppo lunga": "{\"base\": \"op3-m1\", \"x\": \"%s\"}" % "a".repeat(Bozza.LUNGA_AL_MASSIMO),
	}
	for che: String in cattive:
		verifica(Bozza.leggi(cattive[che]).is_empty(), "si apre una bozza cattiva: " + che)
	uguale(Bozza.chiesta({}), "", "senza chiederla non c'è nessuna bozza")
	uguale(Bozza.leggi(Bozza.chiesta({"bozza": "user://non_c_e.json"})), {}, "un file che non c'è")


func prova_le_parole_scritte_nello_studio_prendono_il_posto_di_quelle_del_gioco() -> void:
	var righe: Dictionary = {"op3-m1.titolo": "IL MIO TITOLO", "op3-m1.briefing": ["Prima frase.", "Seconda frase."],
		"op3-m1.obiettivo.difendi": "Salva gli hangar."}
	var scritta: String = JSON.stringify({"base": "op3-m1", "missione": Campagna.missione(&"op3-m1"), "testi": righe})
	verifica(not Bozza.leggi(scritta).is_empty(), "la bozza con le parole non si apre")
	var titolo: String = Campagna.testo(&"op3-m1.titolo", &"it")
	var voce: bool = TestiMissione.recitata(&"op3-m1_briefing")
	Bozza.apri(Bozza.testi(scritta))
	uguale(TestiMissione.testo("op3-m1.titolo"), "IL MIO TITOLO", "titolo")
	uguale(TestiMissione.testo("op3-m1.obiettivo.difendi"), "Salva gli hangar.", "obiettivo")
	uguale(TestiMissione.frasi(&"op3-m1_briefing", "op3-m1.briefing"), PackedStringArray(["Prima frase.", "Seconda frase."]), "briefing")
	uguale(TestiMissione.recitata(&"op3-m1_briefing"), false, "la voce registrata dice le parole di prima")
	Bozza.chiudi()
	uguale(Campagna.testo(&"op3-m1.titolo", &"it"), titolo, "uscendo dalla bozza tornano le parole del gioco")
	uguale(TestiMissione.recitata(&"op3-m1_briefing"), voce, "uscendo dalla bozza torna la voce")
	for cattive: Variant in [{"op3-m1.radio.aiuto": "x"}, {"op3-m1.inventata": "x"}, {"op3-m2.titolo": "x"}, {"op3-m1.titolo": ["x"]},
			{"op3-m1.briefing": "x"}, {"op3-m1.titolo": ""}, {"op3-m1.titolo": "a".repeat(Bozza.RIGA_LUNGA + 1)}, ["x"]]:
		var d: Dictionary = {"base": "op3-m1", "missione": Campagna.missione(&"op3-m1"), "testi": cattive}
		verifica(Bozza.leggi(JSON.stringify(d)).is_empty(), "si aprono parole cattive: %s" % str(cattive).left(60))


func prova_la_bozza_dello_studio_si_vola_nel_motore_vero() -> void:
	var m: Dictionary = Bozza.leggi(FileAccess.get_file_as_string(FILE))
	verifica(not m.is_empty(), "la bozza dello studio non si apre")
	var originale: Battaglia = Battaglia.new()
	originale.prepara(Campagna.missione(&"op3-m1"), 3)
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	var comandi: ComandiVolo = ComandiVolo.new()
	for i: int in 600:
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
	verifica(b.aerei.size() > originale.aerei.size(), "gli aerei aggiunti nello studio non ci sono")


func _impronte(cartella: String, dentro: Dictionary) -> Dictionary:
	for f: String in DirAccess.get_files_at(cartella):
		dentro[cartella.path_join(f)] = FileAccess.get_md5(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		if not d in ["logs", "shader_cache", "vulkan"]:
			_impronte(cartella.path_join(d), dentro)
	return dentro


## la richiesta dell'integratore: con --bozza=<file> si vola, si vince, e sul disco e sull'account non cambia niente
func prova_una_bozza_non_salva_niente() -> void:
	var vera: ServizioLocale = ServizioLocale.new(CARRIERA)
	Archivio.apri(vera)
	Archivio.cambia_pilota("Prova", "UNO")
	var prima_carriera: String = JSON.stringify(vera.leggi_carriera())
	var prima: Dictionary = _impronte("user://", {})
	verifica(prima.has(CARRIERA + "carriera.json"), "la carriera di prova è su disco")

	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.argomenti = PackedStringArray(["--bozza=" + FILE])
	g.nuova_partita = func() -> Partita: return PartitaFinta.new()
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	radice.add_child(g)
	if g.scena != &"briefing":
		await g.scena_cambiata
	uguale(g.scena, &"briefing", "la bozza si apre sul suo briefing, senza menu")
	verifica(Bozza.aperta and Archivio.conto() is Bozza.Ospite, "il conto vero è ancora al suo posto")
	verifica(g.find_children("Bozza", "CanvasLayer", false, false).size() == 1, "manca la scritta che dice che è una bozza")
	uguale(float(g.missione["ambiente"]["ora"]), 17.5, "si gioca la missione cambiata, non quella del gioco")

	g._chiede(&"vola")
	while g.scena != &"volo":
		await g.scena_cambiata
	var p: Partita = Sessione.partita
	p.esito = &"vittoria"
	p.finita = true
	Sessione.un_passo()
	while g.scena != &"debriefing":
		await g.scena_cambiata
	await fotogrammi(5)
	var immagine: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	verifica(not Cinegiornale.ricorda(&"op3-m1", 9.0, "aereo", immagine), "la bozza lascia una foto nel cinegiornale")
	uguale(_impronte("user://", {}), prima, "giocando la bozza è cambiato qualcosa sul disco")

	g._chiede(&"menu")
	while g.scena != &"menu":
		await g.scena_cambiata
	verifica(not Bozza.aperta and not Archivio.conto() is Bozza.Ospite, "tornati al menu si è ancora nella bozza")
	verifica(Sessione.ripresa == null and g.find_children("Bozza", "CanvasLayer", false, false).is_empty(), "resta qualcosa della bozza")
	uguale(float(g.missione["ambiente"]["ora"]), float(Campagna.missione(&"op3-m1")["ambiente"]["ora"]), "resta scelta la bozza invece della missione")
	uguale(JSON.stringify(ServizioLocale.new(CARRIERA).leggi_carriera()), prima_carriera, "la carriera vera è cambiata")
	await fotogrammi(3)                     # si è ancora dentro il segnale del cambio di scena
	g.free()
	Sessione.chiudi()
	Archivio.chiudi()
	Mondo.imposta(12.0, 0.0, 0.0)
